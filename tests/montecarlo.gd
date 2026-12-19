extends SceneTree
## Monte Carlo test against history. Plays a whole battle headless, once per seed, with every
## formation doing what it did on the day (a timed script in tests/history/), and writes one
## line of JSON per run: losses, prisoners, guns, when each place fell, what broke and why.
## tools/montecarlo_report.py turns those lines into a comparison with the historical figures.
##
##   godot --headless --path . --script res://tests/montecarlo.gd -- --seeds=1-50 --out=/tmp/mc.jsonl
##
## Options (after the bare --):
##   --seeds=1-50 or --seeds=3,7,9   which seeds to run (default 1-10)
##   --script=res://tests/history/koniggratz_1866.json
##   --out=path                      append results here (default: print to stdout)
##   --detail                        also split expected fire into rifles and guns (slower)
##   --pairs                         also write hits by victim, firer, weapon, range, state and hour
##   --log=path                      write every combat report of every run, with its time, to this file
##   --trace=path                    write where every unit is every ten minutes (tab separated)
##   --set=NAME=VALUE                try a calibration change without editing the game: see _apply_set()
##
## Scripted orders go straight to the troops: no couriers and no obedience checks, so the only
## chance left is the combat dice. The loop below mirrors main.gd's _process (march, contacts,
## combat pulse); keep the two in step if that changes.

const Combat := preload("res://scripts/combat.gd")
const STEP := 20.0              # game seconds per step, the same as the contact check in main.gd
const SIDES := ["prussia", "austria", "saxony"]

var script_path := "res://tests/history/koniggratz_1866.json"
var out_path := ""
var seeds: Array = []
var detail := false
var pairs := false
var log_path := ""
var trace_path := ""
var trace_file: FileAccess = null
var log_file: FileAccess = null
var overrides: Array = []
var plan := {}
var game = null
var frame := 0
var standing := {}              # counter -> its latest scripted order
var stats := {}
var stragglers := 1.0


func _initialize() -> void:
	seeds = range(1, 11)
	for arg in OS.get_cmdline_user_args():
		var kv := str(arg).split("=", true, 1)
		match kv[0]:
			"--seeds":
				seeds = _parse_seeds(kv[1])
			"--script":
				script_path = kv[1]
			"--out":
				out_path = kv[1]
			"--detail":
				detail = true
			"--pairs":
				pairs = true
			"--log":
				log_path = kv[1]
			"--trace":
				trace_path = kv[1]
			"--set":
				overrides.append(kv[1])
	plan = JSON.parse_string(FileAccess.get_file_as_string(script_path))
	if plan == null:
		push_error("cannot read %s" % script_path)
		quit(1)
		return
	if log_path != "":
		log_file = FileAccess.open(log_path, FileAccess.WRITE)
	if trace_path != "":
		trace_file = FileAccess.open(trace_path, FileAccess.WRITE)
	plan["events"].sort_custom(func(a, b): return _seconds(a["at"]) < _seconds(b["at"]))


func _parse_seeds(text: String) -> Array:
	var out: Array = []
	for part in text.split(","):
		if part.contains("-"):
			var ends := part.split("-")
			out.append_array(range(int(ends[0]), int(ends[1]) + 1))
		else:
			out.append(int(part))
	return out


func _seconds(clock: String) -> float:
	var hm := clock.split(":")
	return float(hm[0]) * 3600.0 + float(hm[1]) * 60.0


func _clock(seconds: float) -> String:
	var t := int(seconds)
	return "%02d:%02d" % [(t / 3600) % 24, (t / 60) % 60]


func _process(_delta: float) -> bool:
	frame += 1
	if frame < 3:
		return false
	if seeds.is_empty():
		return true
	var seed_value: int = seeds.pop_front()
	var started := Time.get_ticks_msec()
	var result := _run(seed_value)
	result["wall_s"] = (Time.get_ticks_msec() - started) / 1000.0
	var line := JSON.stringify(result)
	if out_path == "":
		print(line)
	else:
		var f := FileAccess.open(out_path, FileAccess.READ_WRITE if FileAccess.file_exists(out_path) else FileAccess.WRITE)
		f.seek_end()
		f.store_line(line)
		f.close()
		print("seed %d done in %.0f s: lost %s" % [seed_value, result["wall_s"], JSON.stringify(result["lost"])])
	return false


# ------------------------------------------------------------ calibration ----

## --set=NAME=VALUE changes one number for this batch only, so a proposal can be tried before
## anyone edits the game. Names:
##   fire.<side>            multiply every infantry Fire rating of that side
##   guns.<side>            multiply every gun Fire rating of that side
##   morale.<side>          add to every Morale rating of that side
##   formation.<side>.<key> set a formation number (fire, d_small, d_art)
##   supply.<side>.<key>    set a supply number (rounds, reserve, rpm, gun_rounds, gun_reserve, gun_rpm)
##   reactions.all=0        switch local initiative (scripts/reactions.gd) off altogether
##   reactions.<name>       set one of its numbers: counter_on, support_on (0 or 1), shock_scale,
##                          support_leash
##   stragglers             share of the men a routed unit sheds each pulse who are really lost (1 = as the
##                          game has it; 0.25 hands three in four back to the unit). Constants inside
##                          combat.gd cannot be changed from here, so this one is undone after each pulse.
func _apply_set(scenario: Dictionary) -> void:
	for o in overrides:
		var kv := str(o).split("=", true, 1)
		var name := kv[0].split(".")
		var value := float(kv[1])
		match name[0]:
			"fire", "guns", "morale":
				_scale_ratings(scenario, name[0], name[1], value)
			"stragglers":
				stragglers = value
			"reactions":
				var rx = game.combat.reactions
				if name[1] == "all" and value <= 0.0:
					game.combat.reactions = null
				elif rx != null:
					rx.set(name[1], value)
			"combat":
				game.combat.set(name[1], value)
			"formation":
				scenario["ratings"][name[1]]["formation"][name[2]] = value
			"supply":
				scenario["ratings"][name[1]]["supply"][name[2]] = value
			_:
				push_error("unknown --set name %s" % kv[0])


func _scale_ratings(scenario: Dictionary, what: String, side: String, value: float) -> void:
	var rows: Array = []
	var gun_rows: Array = []
	for slot in ["infantry", "guard", "cavalry"]:
		if scenario["ratings"][side].has(slot):
			rows.append(scenario["ratings"][side][slot])
	gun_rows.append(scenario["ratings"][side]["guns"])
	for u in scenario["units"]:
		if u["side"] != side:
			continue
		if u.has("rating"):
			rows.append(u["rating"])
		if u.has("gun_rating"):
			gun_rows.append(u["gun_rating"])
		for r in u.get("battalion_ratings", []):
			rows.append(r)
	match what:
		"fire":
			for r in rows:
				r["fire"] = float(r["fire"]) * value
		"guns":
			for r in gun_rows:
				r["fire"] = float(r["fire"]) * value
		"morale":
			for r in rows + gun_rows:
				r["morale"] = float(r["morale"]) + value


# -------------------------------------------------------------- one battle ----

func _run(seed_value: int) -> Dictionary:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	if not overrides.is_empty():
		# The scenario is read in _ready, so the changes go into the live dictionaries and every
		# counter is equipped again from them.
		_apply_set(game.scenario)
		for c in game.counters:
			game.combat.equip(c)
	game.combat.seed_value = seed_value
	game.combat.tally_pairs = pairs
	game.umpire_mode = true
	game.game_seconds = _seconds(plan["start"])
	standing.clear()
	_reset_stats()
	var events: Array = plan["events"].duplicate()
	var end := _seconds(plan["end"])
	var pulse_clock := 0.0
	var next_snapshot: float = game.game_seconds
	var next_minute: float = game.game_seconds
	while game.game_seconds < end:
		while not events.is_empty() and _seconds(events[0]["at"]) <= game.game_seconds:
			_issue(events.pop_front())
		if game.game_seconds >= next_minute:
			next_minute += 60.0
			_resume_orders()
			_watch()
			game.combat.tally_hour = int(_clock(game.game_seconds).substr(0, 2))
			if trace_file != null and int(game.game_seconds) % 600 == 0:
				_trace(seed_value)
		if game.game_seconds >= next_snapshot:
			next_snapshot += 1800.0
			_snapshot()
		game.game_seconds += STEP
		for c in game.counters:
			if c.active:
				c.advance(STEP)
		game._check_contacts()
		pulse_clock += STEP
		while pulse_clock >= Combat.PULSE_MIN * 60.0:
			pulse_clock -= Combat.PULSE_MIN * 60.0
			_pulse()
	_snapshot()
	var result := _result(seed_value)
	root.remove_child(game)
	game.free()
	game = null
	return result


func _reset_stats() -> void:
	stats = {"cause": {}, "events": {}, "fire_split": {}, "timeline": [], "captures": [], "watch": {}, "leaders_lost": []}
	for s in SIDES:
		stats["cause"][s] = {"fire": 0, "melee": 0, "prisoners": 0, "missing": 0}
		stats["events"][s] = {}
		stats["fire_split"][s] = {"rifles": 0.0, "guns": 0.0}
	for w in plan["watch"]:
		stats["watch"][w["name"]] = {"first_taken": "", "held_from": "", "now": "empty", "retaken": false}


func _world(at: Array) -> Vector2:
	return Vector2(float(at[0]) * 10.0, game.terrain.size.y - float(at[1]) * 10.0)


func _matches(c, e: Dictionary) -> bool:
	var parts: PackedStringArray = str(e["who"]).split("/")
	for i in parts.size():
		if i >= c.path.size():
			return false
		var have := str(c.path[i])
		if parts[i] == "":
			if have != "":
				return false
		elif not have.begins_with(parts[i]):
			return false
	if e.has("units"):
		var named := false
		for n in e["units"]:
			if str(c.info["name"]).begins_with(str(n)):
				named = true
		if not named:
			return false
	return e.get("kinds", ["infantry", "artillery"]).has(c.kind)


## Give one scripted order to every unit it names. The formation keeps its arrangement
## (drawn in by "spread"); batteries halt "standoff_km" short of the objective and never assault.
func _issue(e: Dictionary) -> void:
	var units: Array = []
	var mid := Vector2.ZERO
	for c in game.counters:
		if c.active and _matches(c, e):
			units.append(c)
			mid += c.center
	if units.is_empty():
		push_error("script order at %s matches no unit: %s" % [e["at"], e["who"]])
		return
	if str(e["task"]) == "deploy":
		# Break the brigade into its battalions (the player's B key) so that later orders can
		# name them: the record sometimes has one battalion in a village and the rest elsewhere.
		for c in units:
			if c.parent_counter == null and c.info.get("battalions", []).size() > 0:
				standing.erase(c)
				game._break_down(c, true)
		return
	var rx = game.combat.reactions
	if str(e["task"]) == "hold":
		# Troops kept where they stand by order (a reserve, a garrison, a rearguard) do not go
		# off to support their neighbours on their own: the game's order to hold at freedom
		# "level" (scripts/reactions.gd). Any later order lifts it.
		if rx != null:
			rx.note_order(units, "hold", int(e.get("level", 2)))
		return
	if rx != null:
		for c in units:
			rx.holds.erase(c)
	mid /= float(units.size())
	var to := _world(e["to"])
	var spread := float(e.get("spread", 1.0))
	var standoff := float(e.get("standoff_km", plan.get("guns_standoff_km", 1.2))) * 10.0
	var task: String = e["task"]
	for c in units:
		var target: Vector2 = to + (c.center - mid) * spread
		var stance := "attack" if task == "attack" else "advance"
		if c.kind == "artillery" or c.kind == "hq":
			stance = "advance"
			if task != "retreat" and c.kind == "artillery":
				target -= (to - mid).normalized() * standoff
		target.x = clampf(target.x, 0.5, game.terrain.size.x - 0.5)
		target.y = clampf(target.y, 0.5, game.terrain.size.y - 0.5)
		standing[c] = {"target": target, "stance": stance, "retries": int(plan.get("attack_retries", 1)),
			"withdraw": task == "retreat"}
		_march(c)


func _march(c) -> void:
	var o: Dictionary = standing[c]
	# A broken brigade is past attacking or advancing, but its brigadier is taking it out of
	# the fight: battalions he has in hand go where an order to retreat sends them.
	if c.morale_state >= Combat.RETREATING or (game.combat.brigade_of(c).broken and not bool(o.get("withdraw", false))):
		return                                      # past obeying: taken up again when it has rallied
	c.stance = o["stance"]
	c.withdrawing = bool(o.get("withdraw", false))
	if not (c.withdrawing and c.blocked):
		c.blocked = false                           # in contact, a retreat has to break off first
	c.order_march(o["target"])


## A brigade that was driven back takes up its order again once it has re-formed. A repulsed
## attack is renewed only "attack_retries" times; after that the brigade stays where it rallied.
func _resume_orders() -> void:
	for c in standing.keys():
		if not is_instance_valid(c) or not c.active:
			continue
		var o: Dictionary = standing[c]
		if c.has_order or c.blocked or c.morale_state >= Combat.RETREATING \
				or (game.combat.brigade_of(c).broken and not bool(o.get("withdraw", false))):
			continue
		if o.has("withdraw") and not o["withdraw"] and c.withdrawing:
			c.withdrawing = false
		if c.center.distance_to(o["target"]) < 0.5:
			continue
		if o["stance"] == "attack":
			if int(o["retries"]) <= 0:
				standing.erase(c)
				continue
			o["retries"] = int(o["retries"]) - 1
		_march(c)


func _side(c) -> String:
	return str(c.info["side"])


func _bump(side: String, what: String, by: int = 1) -> void:
	stats["events"][side][what] = int(stats["events"][side].get(what, 0)) + by


## One combat pulse, with the books kept on what each side lost to what.
func _pulse() -> void:
	var combat = game.combat
	var before := {}
	for c in game.counters:
		if c.active and c.kind != "hq":
			before[c] = [c.men, c.prisoners, c.missing]
	if detail:
		combat._los_cache.clear()
		for a in before:
			if a.morale_state >= Combat.RETREATING or (a.kind != "infantry" and a.guns <= 0):
				continue
			var t = combat._target_for(a, before.keys())
			if t == null:
				continue
			var both: float = combat.fire_per_minute(a, t)
			var guns: int = a.guns
			a.guns = 0
			var rifles: float = combat.fire_per_minute(a, t)
			a.guns = guns
			stats["fire_split"][_side(t)]["rifles"] += rifles * Combat.PULSE_MIN
			stats["fire_split"][_side(t)]["guns"] += (both - rifles) * Combat.PULSE_MIN
	combat.resolve(game.counters)
	var melee := {}
	var last := ""
	var second := false
	for e in combat.events:
		var u = e["unit"]
		var text: String = e["text"]
		var side := _side(u)
		var repeat := text == last
		last = text
		if e.has("limbered") or e.has("drew_off"):
			standing.erase(u)                           # it stays where it has gone until it is ordered again
		var m := RegEx.create_from_string("Losses (\\d+) and (\\d+)").search(text)
		if m != null:
			# The same line is logged twice: first for the attacker, then for the defender.
			second = repeat
			melee[u] = int(melee.get(u, 0)) + int(m.get_string(2 if second else 1))
		if e.has("leader_lost"):
			stats["leaders_lost"].append({"at": _clock(game.game_seconds), "side": side, "text": text})
		if repeat:
			continue
		if log_file != null:
			log_file.store_line("%d %s [%s] %s" % [game.combat.seed_value, _clock(game.game_seconds), side, text])
		var g := RegEx.create_from_string("(\\d+) guns were taken").search(text)
		if g != null:
			stats["captures"].append({
				"at": _clock(game.game_seconds), "by": side, "unit": u.info["name"], "guns": int(g.get_string(1))})
		for key in _EVENT_WORDS:
			if text.contains(key):
				_bump(side, _EVENT_WORDS[key])
	combat.events.clear()
	for c in before:
		var was: Array = before[c]
		var lost: int = int(was[0]) - c.men
		if lost <= 0:
			continue
		var side := _side(c)
		var pris: int = c.prisoners - int(was[1])
		var miss: int = c.missing - int(was[2])
		if stragglers < 1.0 and miss > 0:
			var back := int(round(miss * (1.0 - stragglers)))
			c.men += back
			c.missing -= back
			miss -= back
			lost -= back
		var hand: int = mini(int(melee.get(c, 0)), maxi(0, lost - pris - miss))
		stats["cause"][side]["prisoners"] += pris
		stats["cause"][side]["missing"] += miss
		stats["cause"][side]["melee"] += hand
		stats["cause"][side]["fire"] += maxi(0, lost - pris - miss - hand)


## Phrases in combat.gd's reports -> what to count. Counted for the side of the unit reporting.
const _EVENT_WORDS := {
	"is shaken": "shaken",
	"is falling back": "fell_back",
	"has broken and is running": "routed",
	"broke up under fire before contact": "attack_broke_up",
	"who gave way before contact": "attack_won_no_contact",
	"who broke before contact": "charge_won_no_contact",
	"turned back before contact": "charge_turned_back",
	"the attackers were routed": "melee_AR",
	"the attackers were thrown back in disorder": "melee_AR",
	"the defenders were thrown out in disorder": "melee_DR",
	"too strong to storm": "attack_held",
	"the attack was repulsed": "melee_AP",
	"neither side gave way": "melee_SO",
	"the defenders were driven back": "melee_DB",
	"the defenders were routed": "melee_DR",
	"surrounded and surrendered": "melee_DS",
	"is out of ammunition": "ammo_out",
	"ammunition is running low": "ammo_low",
	"is tiring": "tired",
	"is exhausted": "exhausted",
	"is broken (2d6": "brigade_broken",
	"has rallied": "rallied",
	"is spent as a fighting force": "spent",
	"is riding down the fugitives": "pursuit",
	"can no longer carry out its order": "order_dead",
	"has limbered up to take a position farther back": "limbered_up",
	"has drawn off out of the fire": "drew_off",
}


## Who holds each watched place: formed infantry (or guns) of one side and none of the other.
## A village is measured by the village itself: formed infantry within VILLAGE_KM of it, and
## guns or troops standing farther off do not count. The histories call a village taken while
## formed enemy troops still stand a few hundred metres away (Chlum at 14:45: Staff pp. 221, 224).
const VILLAGE_KM := 0.25        # the game's village (combat.gd gives a village a 250 m radius)

func _watch() -> void:
	for w in plan["watch"]:
		var at := _world(w["at"])
		var village: bool = str(w.get("kind", "")) == "village"
		var r := (VILLAGE_KM if village else float(w["r_km"])) * 10.0
		var blue := false
		var white := false
		for c in game.counters:
			if not c.active or c.kind == "hq" or c.kind == "cavalry" or c.morale_state >= Combat.RETREATING:
				continue
			if c.center.distance_to(at) > r:
				continue
			if _side(c) == "prussia":
				if c.kind == "infantry":
					blue = true
			elif c.kind == "infantry" or (c.guns > 0 and not village):
				white = true
		var now := "empty"
		if blue and white:
			now = "contested"
		elif blue:
			now = "prussia"
		elif white:
			now = "austria"
		var s: Dictionary = stats["watch"][w["name"]]
		if now == "prussia":
			if s["first_taken"] == "":
				s["first_taken"] = _clock(game.game_seconds)
			if s["held_from"] == "":
				s["held_from"] = _clock(game.game_seconds)
		elif now != "empty":
			if now == "austria" and s["first_taken"] != "":
				s["retaken"] = true                     # the other side got back in for a time
			s["held_from"] = ""
		s["now"] = now


## Where every unit is, every ten minutes: seed, clock, side, formation, name, km east, km north,
## men, marching or halted. For checking arrivals against the record.
func _trace(seed_value: int) -> void:
	for c in game.counters:
		if c.active and c.kind != "hq":
			trace_file.store_line("%d\t%s\t%s\t%s\t%s\t%.2f\t%.2f\t%d\t%s" % [seed_value, _clock(game.game_seconds), _side(c),
				"/".join(c.path), c.info["name"], c.center.x / 10.0, (game.terrain.size.y - c.center.y) / 10.0, int(c.men),
				"marching" if c.has_order else "halted"])


func _snapshot() -> void:
	var row := {"at": _clock(game.game_seconds)}
	for s in SIDES:
		row[s] = 0
	for c in game.counters:
		if c.active and c.kind != "hq":
			row[_side(c)] += c.men_start - c.men
	stats["timeline"].append(row)


func _result(seed_value: int) -> Dictionary:
	var out := {"seed": seed_value, "set": overrides, "lost": {}, "prisoners": {}, "missing": {}, "guns_lost": {}, "guns_taken": {},
		"start": {}, "infantry": {}, "cartridges": {}, "guns": {}, "shells": {}, "formations": {}, "state": {}, "fatigue": {}, "ammo": {}}
	for s in SIDES:
		for k in ["lost", "prisoners", "missing", "guns_lost", "guns_taken", "start", "infantry", "cartridges", "guns", "shells"]:
			out[k][s] = 0
		out["state"][s] = [0, 0, 0, 0]
		out["fatigue"][s] = [0, 0, 0]
		out["ammo"][s] = [0, 0, 0]
	for c in game.counters:
		if not c.active or c.kind == "hq":
			continue
		var s := _side(c)
		var lost: int = c.men_start - c.men
		out["start"][s] += c.men_start
		out["lost"][s] += lost
		out["prisoners"][s] += c.prisoners
		out["missing"][s] += c.missing
		out["guns_lost"][s] += int(c.info["guns"]) - c.guns
		out["guns_taken"][s] += c.guns_taken
		out["state"][s][c.morale_state] += 1
		out["fatigue"][s][game.combat.fatigue_state(c)] += 1
		out["ammo"][s][game.combat.ammo_of(c)] += 1
		# Ammunition used: cartridges by every infantryman, rounds by every gun that began the day.
		var supply: Dictionary = game.scenario["ratings"][s].get("supply", {})
		if c.kind == "infantry":
			out["infantry"][s] += c.men_start
			out["cartridges"][s] += c.men_start * (
				c.rounds_full - c.rounds + float(supply.get("reserve", 40.0)) - c.reserve_rounds)
		if int(c.info["guns"]) > 0:
			out["guns"][s] += int(c.info["guns"])
			out["shells"][s] += int(c.info["guns"]) * (
				c.shells_full - c.shells + float(supply.get("gun_reserve", 60.0)) - c.reserve_shells)
		# Losses by army, by corps and by division, keyed "side|army|corps|division".
		var key := s
		for part in c.path:
			if str(part) == "":
				continue
			key += "|" + str(part).split(" (")[0]
			out["formations"][key] = int(out["formations"].get(key, 0)) + lost
	for k in ["cause", "events", "timeline", "captures", "watch", "leaders_lost"]:
		out[k] = stats[k]
	if detail:
		out["fire_split"] = stats["fire_split"]
	out["fire_tally"] = game.combat.fire_tally
	if pairs:
		out["pair_tally"] = game.combat.pair_tally
	return out
