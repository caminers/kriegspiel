extends RefCounted
## The commanders above the corps: an army commander, and the commander-in-chief over several
## armies, when the computer plays them (research/opponent-ai-design.md).
##
## Each of these headquarters runs the same loop on its own clock: bring its picture up to
## date, see whether what it has ordered still answers, and if not write orders to its
## subordinates. The orders ride by courier and pass the recipient's three checks like the
## player's; a corps that receives one carries it out with its own staff (scripts/staff.gd).
##
## What a headquarters knows:
##   - of the enemy, what troops under it have seen, once a rider could have brought it in;
##   - of its own formations, where and how they were when the last rider left them.
## It knows nothing else. The enemy's commander-in-chief takes his task from the scenario's
## "missions"; an army commander takes his from the order his chief sends him.
##
## The plans are the period's own. To attack: every formation goes for the part of the enemy
## nearest it, so that formations coming from different sides close on him concentrically; a
## careful or skilful chief holds the nearest back to fix the enemy in front until those with
## further to go are up; one formation is kept in reserve. To defend: stand; send the reserve
## to meet an enemy closing on a flank; counter-attack the key of the position when it is
## lost; and go back when the counter-attack has failed, the line of retreat is threatened
## or nothing formed is left. Plans change on events, not on a count of casualties.
##
## Every number is a first guess for playtesting.

const Combat := preload("res://scripts/combat.gd")
const Command := preload("res://scripts/command.gd")

const SAMPLE_EVERY := 60.0
const FRESH := 1200.0             # a sighting this recent is "there now"
const AROUND_OBJECTIVE := 60.0    # the enemy within 6 km of the objective is the enemy to be attacked
const FLANK_BODY := 15.0          # a formation 1.5 km or more off the axis comes in on a flank
const AROUND_FRONT := 20.0        # the enemy within 2 km either side of a formation's road is in its front
const FIX_SHORT := 15.0           # a fixing formation halts 1.5 km short
const RESERVE_BEHIND := 30.0      # the reserve follows 3 km behind
const LATE_BY := 2700.0           # the flank is "late" if it needs 45 minutes more than the centre
const CLOSE_ENOUGH := 20.0        # ... and "up" when within 2 km of its objective, or fighting
const SAME_ORDER := 10.0          # an objective within 1 km of the last one given is the same order
const ORDER_GAP := 1800.0         # no second order to a formation within half an hour, unless events call for it
const RESEND_AFTER := 1200.0      # no acknowledgement twenty minutes after a rider could be back: the order is sent again, once
const SPENT := 0.5                # a formation with half its infantry shaken or broken is spent
const KEY_HELD := 4.0             # ... and formed infantry of his own within 400 m of it holds it
const KEY_REACH := 6.0            # an enemy within 600 m of the key of the position threatens it
const COUNTER_AGAIN := 2700.0
const THREAT_MEN := 3000.0        # a body this strong closing on a flank calls for the reserve
const THREAT_FAR := 40.0
const FACED_WITHIN := 8.0         # formed infantry within 800 m of the line from the enemy to the key stands in his way
const THREAT_NEAR := 15.0
const ROAD_REACH := 20.0          # an enemy within 2 km of the line of retreat threatens it
const COVER_FOR := 1200.0         # the cavalry covers a retreat for twenty minutes before it follows
const MARCH := 4000.0 / 3600.0 / 100.0   # map units a second, for working out who arrives when

var game = null
var combat = null
var staff = null
var hqs := {}                     # formation key -> the headquarters' record
var chiefs := {}                  # camp -> true when its commander-in-chief is played here and not by the record
var inbox: Array = []             # reports on the road to a headquarters: {"at", ...}
var log: Array = []               # every decision: {"at", "hq", "text"}
var _sample_at := 0.0


func _init(p_game) -> void:
	game = p_game
	combat = p_game.combat
	staff = p_game.staff


# ------------------------------------------------------------- who commands whom ----

## Give the camp's commander-in-chief and his army commanders a mind of their own. With
## `chief` false only the commanders under the top one think, and only once an order reaches
## them (the player's own army commanders).
func take_command(camp: String, chief: bool) -> void:
	var seat = null
	for c in game.counters:
		if c.kind == "hq" and str(c.info.get("seat", "")) == camp:
			seat = c
	if seat == null:
		return
	var prefix: Array = Array(str(seat.info["hq_of"]).split("|"))
	var top := _make(prefix, str(seat.info["side"]), seat, camp)
	if top["bodies"].is_empty():
		return
	if chief:
		chiefs[camp] = true
		hqs[top["key"]] = top
		var mission: Dictionary = game.scenario.get("missions", {}).get(camp, {})
		var at: Vector2 = _place(str(mission.get("key", "")))
		if at != Vector2.INF:
			top["mission"] = {"task": "attack" if str(mission.get("posture", "defend")) == "attack" else "hold",
				"at": at, "label": str(mission["key"]), "level": 4}
			top["next"] = game.game_seconds + _think_time(top["cmd"])
	for b in top["bodies"]:
		var counter = game.hq_by_key.get(b["key"], null)
		if counter == null:
			continue
		var sub := _make(b["prefix"], b["side"], counter, camp)
		if sub["bodies"].size() >= 2:
			hqs[sub["key"]] = sub
			b["thinks"] = true


func _place(name: String) -> Vector2:
	for p in game.scenario["places"]:
		if str(p["name"]) == name:
			return Vector2(float(p["at"][0]) * 10.0, game.terrain.size.y - float(p["at"][1]) * 10.0)
	return Vector2.INF


func _think_time(cmd: Dictionary) -> float:
	return maxf(3.0, 12.0 - float(cmd.get("energy", 5))) * 60.0


func _make(prefix: Array, side: String, counter, camp: String) -> Dictionary:
	var cmd: Dictionary = game.command.commander_for(prefix, side)
	var hq := {"key": Command.key_of(prefix), "prefix": prefix, "side": side, "camp": camp, "cmd": cmd, "counter": counter,
		"bodies": [], "mission": {}, "next": INF, "orders": {}, "flags": {}, "plan": {}, "diary": [],
		"every": maxf(10.0, 30.0 - 2.0 * float(cmd.get("energy", 5))) * 60.0}
	var roots: Array = []
	var own := false
	for c in game.counters:
		if c.kind != "hq" and c.parent_counter == null and Combat.camp(str(c.info["side"])) == camp and _under(c, prefix):
			own = true
	if own:
		roots = [prefix]
	else:
		# A headquarters with no troops of its own (the Royal Headquarters): the armies are under it.
		var seen := {}
		for c in game.counters:
			if c.kind != "hq" and Combat.camp(str(c.info["side"])) == camp and not seen.has(str(c.path[0])):
				seen[str(c.path[0])] = true
				roots.append([c.path[0]])
		for r in roots:
			_add_body(hq, r, camp)
		return hq
	_descend(hq, prefix, camp)
	return hq


## The formations directly under a headquarters that have a commander of their own. A level
## with no commander (a corps without a headquarters) is looked through to the one below.
func _descend(hq: Dictionary, prefix: Array, camp: String) -> void:
	var children: Array = []
	var seen := {}
	for c in game.counters:
		if c.kind == "hq" or c.parent_counter != null or Combat.camp(str(c.info["side"])) != camp or not _under(c, prefix):
			continue
		if c.path.size() <= prefix.size():
			continue
		var child: Array = c.path.slice(0, prefix.size() + 1)
		var key := Command.key_of(child)
		if not seen.has(key):
			seen[key] = true
			children.append(child)
	for child in children:
		if game.scenario["commanders"].has(Command.key_of(child)):
			_add_body(hq, child, camp)
		elif child.size() < 3:
			_descend(hq, child, camp)


func _add_body(hq: Dictionary, prefix: Array, camp: String) -> void:
	var units := _units(prefix, camp)
	if units.is_empty():
		return
	var foot := 0
	var horse := 0
	for c in units:
		if c.kind == "infantry":
			foot += c.men
		elif c.kind == "cavalry":
			horse += c.men
	var side: String = units[0].info["side"]
	hq["bodies"].append({"key": Command.key_of(prefix), "prefix": prefix, "side": side,
		"cmd": game.command.commander_for(prefix, side), "kind": "infantry" if foot > 0 else ("cavalry" if horse > 0 else "guns"),
		"thinks": false, "samples": []})


func _under(c, prefix: Array) -> bool:
	if c.path.size() < prefix.size():
		return false
	for i in prefix.size():
		if str(c.path[i]) != str(prefix[i]):
			return false
	return true


func _units(prefix: Array, camp: String) -> Array:
	var out: Array = []
	for c in game.counters:
		if c.active and c.kind != "hq" and Combat.camp(str(c.info["side"])) == camp and _under(c, prefix):
			out.append(c)
	return out


func thinks(key: String) -> bool:
	return hqs.has(key)


## True for troops whose commander-in-chief is played here: the record leaves them alone.
func runs(c) -> bool:
	return chiefs.has(Combat.camp(str(c.info["side"])))


# ------------------------------------------------------------- what it knows ----

func _sample() -> void:
	var now: float = game.game_seconds
	for key in hqs:
		var hq: Dictionary = hqs[key]
		var all: Array = []
		for b in hq["bodies"]:
			var units := _units(b["prefix"], hq["camp"])
			all.append_array(units)
			var mid := Vector2.ZERO
			var men := 0.0
			var start := 0.0
			var foot := 0.0
			var bad := 0.0
			var busy := 0.0
			var engaged := 0.0
			var stands := PackedVector2Array()
			for c in units:
				if c.kind == "infantry" and c.morale_state < Combat.RETREATING and not combat.brigade_of(c).broken:
					stands.append(c.center)
				mid += c.center
				men += float(c.men)
				start += float(c.men_start)
				if c.kind == "infantry":
					foot += float(c.men)
					if c.morale_state >= Combat.SHAKEN or combat.brigade_of(c).broken:
						bad += float(c.men)
				if c.blocked or c.firing or c.in_melee or c.under_fire:
					busy += float(c.men)
				if c.kind == "infantry" and (c.blocked or c.firing or c.in_melee):
					engaged += float(c.men)                 # shelled at long range is not engaged
			if units.is_empty():
				continue
			b["samples"].append({"t": now, "mid": mid / float(units.size()), "men": men, "start": start,
				"bad": bad / maxf(1.0, foot) if foot > 0.0 else 0.0, "busy": busy / maxf(1.0, men), "engaged": engaged / maxf(1.0, foot) if foot > 0.0 else 0.0, "stands": stands})
			if b["samples"].size() > 90:
				b["samples"].pop_front()
		if not all.is_empty() and is_instance_valid(hq["counter"]):
			staff._look("hq:" + str(key), {"cmd": hq["cmd"]}, all, hq["counter"].center)


## A formation as its superior knows it: the state of things when the last rider left it.
func _seen(hq: Dictionary, b: Dictionary) -> Dictionary:
	var now: float = game.game_seconds
	var best := {}
	for s in b["samples"]:
		if float(s["t"]) + s["mid"].distance_to(hq["counter"].center) / game.COURIER_SPEED <= now:
			best = s
	if best.is_empty() and not b["samples"].is_empty():
		best = b["samples"][0]                          # where it stood when the day began, which he knows
	return best


func _contacts(hq: Dictionary, max_age: float = FRESH) -> Array:
	var out: Array = []
	for k in staff.known("hq:" + str(hq["key"]), max_age):
		if k["formed"]:
			out.append(k)
	return out


func _near(p: Vector2) -> String:
	var name: String = game.parser.near_name(p)
	return name if name != "" else "the point marked"


func _note(hq: Dictionary, text: String) -> void:
	log.append({"at": game.game_seconds, "hq": str(hq["cmd"]["name"]), "key": str(hq["key"]), "text": text})
	hq["diary"].append({"at": game.game_seconds, "text": text})
	game._say("COMMAND %s: %s" % [hq["cmd"]["name"], text], INF)


func _wary(cmd: Dictionary) -> bool:
	return int(cmd.get("aggression", 5)) < 7 and int(cmd.get("caution", 5)) >= 6


func _bold(cmd: Dictionary) -> bool:
	return int(cmd.get("aggression", 5)) >= 7


# ------------------------------------------------------------- orders in and out ----

## An order has reached a headquarters that thinks for itself, and its commander has made up
## his mind about it (main.gd, _execute): it becomes his task.
func receive(o: Dictionary, result: Dictionary) -> void:
	var hq: Dictionary = hqs[str(o["key"])]
	var plan: Dictionary = result["plan"]
	var last := {}
	for s in plan["steps"]:
		if s["at"] != null:
			last = s
	if last.is_empty():
		return
	var task := str(last["task"])
	var response := str(result["response"])
	if response == "substitute":
		task = "hold"                                   # he does something of his own instead: he stands where he is
		last = {"task": "hold", "at": hq["counter"].center, "label": _near(hq["counter"].center)}
	elif response == "exceed" and task == "advance":
		task = "attack"
	var fix := false
	for l in plan["limits"]:
		if str(l["kind"]) == "no_attack":
			fix = true
	if task == "attack" and fix:
		task = "advance"
	if not ["attack", "advance", "hold", "withdraw"].has(task):
		task = "advance"
	var old: Dictionary = hq["mission"]
	var same: bool = not old.is_empty() and str(old["task"]) == task and old["at"].distance_to(last["at"]) <= SAME_ORDER
	hq["mission"] = {"task": task, "at": old["at"] if same else last["at"], "label": str(last.get("label", "")), "level": int(o["level"]),
		"order": o, "from_player": not o.get("ai", false)}
	if same:
		_note(hq, "the order repeats the task he has: his arrangements stand.")
		return
	# A new task. What he has arranged for the old one falls; a retreat once begun is not undone
	# by an order written before it was known.
	hq["flags"] = {}
	hq["plan"] = {}
	hq["next"] = game.game_seconds + _think_time(hq["cmd"])
	_note(hq, "takes as his task: %s %s." % [task, _near(last["at"])])


## The order reached its man; his acknowledgement is back at the headquarters at `back`.
func acknowledged(o: Dictionary, back: float) -> void:
	for key in hqs:
		var hq: Dictionary = hqs[key]
		if hq["counter"] == o.get("from", null):
			var prev: Dictionary = hq["orders"].get(str(o["key"]).get_slice(">", 0), {})
			if not prev.is_empty():
				prev["ack"] = back


## A subordinate's report has come in. Its words go in the diary; a call for help is acted on.
func report(o: Dictionary, who: String, body: String, tag: String, arrives: float) -> void:
	inbox.append({"at": arrives, "order": o, "who": who, "body": body, "tag": tag})


func _read_reports() -> void:
	for r in inbox.duplicate():
		if float(r["at"]) > game.game_seconds:
			continue
		inbox.erase(r)
		var o: Dictionary = r["order"]
		var from = o.get("from", null)
		for key in hqs:
			var hq: Dictionary = hqs[key]
			if hq["counter"] == from:
				hq["diary"].append({"at": game.game_seconds, "text": "%s reports: %s" % [r["who"], r["body"]]})
				if str(r["tag"]) == "support" or str(r["tag"]) == "spent":
					hq["flags"]["help:" + str(o["key"]).get_slice(">", 0)] = game.game_seconds
					hq["next"] = minf(float(hq["next"]), game.game_seconds + 300.0)


func _level(hq: Dictionary) -> int:
	var comfort: Array = game.scenario["nations"][str(hq["side"])].get("comfort", [2, 3])
	return int(comfort[0]) if int(comfort[0]) >= 3 else int(comfort[1])


## Write an order to a subordinate and send it. `how` is "attack", "fix", "move", "hold" or
## "withdraw". Returns false when the same order stands already or it is too soon to change it.
func _order(hq: Dictionary, b: Dictionary, how: String, at: Vector2, why: String, pressing: bool = false) -> bool:
	var prev: Dictionary = hq["orders"].get(b["key"], {})
	if not prev.is_empty():
		if str(prev["how"]) == how and prev["at"].distance_to(at) <= SAME_ORDER:
			# The same order stands. If no word has come back that it arrived, it is sent again, once: riders are lost.
			var s := _seen(hq, b)
			var heard: bool = prev.has("ack") and float(prev["ack"]) <= game.game_seconds
			if heard or prev.get("again", false) or s.is_empty() \
					or game.game_seconds - float(prev["time"]) < 2.0 * s["mid"].distance_to(hq["counter"].center) / game.COURIER_SPEED + RESEND_AFTER:
				return false
			prev["again"] = true
			_note(hq, "no word has come from %s (%s) that the order reached him: it is sent again." % [b["cmd"]["name"], str(b["prefix"].back())])
			game.order_from_headquarters(hq["counter"], b["prefix"], str(b["side"]), prev["text"], prev["at"], _level(hq), str(prev["words"]))
			return true
		if not pressing and game.game_seconds - float(prev["time"]) < ORDER_GAP:
			return false
	var text := ""
	match how:
		"attack":
			text = "Attack the point I have marked so that %s." % why
		"fix":
			text = "Advance to the point I have marked. Do not attack."
		"move":
			text = "Advance to the point I have marked."
		"hold":
			text = "Hold the point I have marked."
		_:
			text = "Withdraw to the point I have marked."
	var words: String = {"attack": "attack towards", "fix": "advance on and hold the enemy in front, without attacking, short of",
		"move": "move up to", "hold": "hold", "withdraw": "withdraw to"}.get(how, how)
	var was := _seen(hq, b)
	hq["orders"][b["key"]] = {"how": how, "at": at, "time": game.game_seconds, "text": text, "words": "%s %s" % [words, _near(at)],
		"from": was["mid"] if not was.is_empty() else at}
	_note(hq, "orders %s (%s) to %s %s: %s." % [b["cmd"]["name"], str(b["prefix"].back()), words, _near(at), why])
	game.order_from_headquarters(hq["counter"], b["prefix"], str(b["side"]), text, at, _level(hq),
		"%s %s" % [words, _near(at)])
	return true


func _tell_player(hq: Dictionary, body: String) -> void:
	# An army commander under the player says what he has decided, as any subordinate reports.
	if hq["mission"].get("from_player", false):
		game._send_report(str(hq["cmd"]["name"]), hq["counter"].center, body, 0.0, "", game.dispatches.about_unit(hq["counter"]), "own_way")


# ------------------------------------------------------------- the loop ----

func tick() -> void:
	var now: float = game.game_seconds
	if now >= _sample_at:
		_sample_at = now + SAMPLE_EVERY
		_sample()
	_read_reports()
	for key in hqs:
		var hq: Dictionary = hqs[key]
		if hq["mission"].is_empty() or now < float(hq["next"]) or not is_instance_valid(hq["counter"]):
			continue
		hq["next"] = now + float(hq["every"])
		match str(hq["mission"]["task"]):
			"attack":
				_attack(hq, false)
			"advance":
				_attack(hq, true)
			"hold":
				_defend(hq)
			_:
				_withdraw(hq, hq["mission"]["at"], "ordered back")


func _foot(hq: Dictionary) -> Array:
	var out: Array = []
	for b in hq["bodies"]:
		if str(b["kind"]) == "infantry" and not _seen(hq, b).is_empty():
			out.append(b)
	return out


## The attack: each formation on the part of the enemy nearest it.
func _attack(hq: Dictionary, fix_only: bool) -> void:
	if hq["flags"].has("retreating"):
		return
	var cmd: Dictionary = hq["cmd"]
	var objective: Vector2 = hq["mission"]["at"]
	var foot := _foot(hq)
	if foot.is_empty():
		return
	var centre := Vector2.ZERO
	var weight := 0.0
	for b in foot:
		var s := _seen(hq, b)
		centre += s["mid"] * float(s["men"])
		weight += float(s["men"])
	centre /= maxf(1.0, weight)
	var axis := (objective - centre).normalized() if centre.distance_to(objective) > 1.0 else Vector2(0, -1)
	var right := Vector2(-axis.y, axis.x)
	var enemy: Array = []
	for k in _contacts(hq, 3600.0):
		if k["at"].distance_to(objective) <= AROUND_OBJECTIVE:
			enemy.append(k)
	var left_end = null
	var right_end = null
	for k in enemy:
		var lat: float = (k["at"] - objective).dot(right)
		if left_end == null or lat < (left_end["at"] - objective).dot(right):
			left_end = k
		if right_end == null or lat > (right_end["at"] - objective).dot(right):
			right_end = k
	# Who is spent, who is fresh.
	var fit: Array = []
	var spent: Array = []
	for b in foot:
		if float(_seen(hq, b)["bad"]) >= SPENT:
			spent.append(b)
		else:
			fit.append(b)
	if fit.is_empty():
		if not hq["flags"].has("stalled"):
			hq["flags"]["stalled"] = true
			_note(hq, "every formation is spent: the attack on %s cannot be renewed." % _near(objective))
			_tell_player(hq, "My formations are spent and I cannot renew the attack on %s." % _near(objective))
		return
	# The plan is made once, when the task is taken up, and kept: who is in reserve, which
	# formations come in on a flank and against what. It changes on events only (below).
	var plan: Dictionary = hq["plan"]
	if plan.is_empty():
		plan["axis"] = axis
		plan["jobs"] = {}
		if fit.size() >= 4 or (fit.size() == 3 and _wary(cmd)):
			var far = null
			for b in fit:
				if far == null or _seen(hq, b)["mid"].distance_to(objective) > _seen(hq, far)["mid"].distance_to(objective):
					far = b
			plan["reserve"] = str(far["key"])
	axis = plan["axis"]
	right = Vector2(-axis.y, axis.x)
	var reserve = null
	for b in fit:
		if str(b["key"]) == str(plan.get("reserve", "")):
			reserve = b
	var jobs: Array = []
	for b in fit:
		if b == reserve:
			continue
		var s := _seen(hq, b)
		if not plan["jobs"].has(b["key"]):
			# Where the formation stands, measured across the line from the objective, says where it comes in.
			var lat: float = (s["mid"] - objective).dot(right)
			var job := {"at": objective, "part": "centre"}
			if absf(lat) >= FLANK_BODY:
				job["part"] = "flank"
				var end = right_end if lat > 0.0 else left_end
				if end != null and absf((end["at"] - objective).dot(right)) >= SAME_ORDER and (end["at"] - objective).dot(right) * lat > 0.0:
					job["at"] = end["at"]
			plan["jobs"][b["key"]] = job
		var job: Dictionary = plan["jobs"][b["key"]]
		# A flank formation that has reached the enemy's end and finds it clear turns inward on the objective.
		if job["at"] != objective and s["mid"].distance_to(job["at"]) <= CLOSE_ENOUGH and float(s["busy"]) < 0.2:
			var clear := true
			for k in _contacts(hq):
				if k["at"].distance_to(job["at"]) <= SAME_ORDER:
					clear = false
			if clear:
				_note(hq, "%s has the enemy's flank at %s: it turns in on %s." % [str(b["prefix"].back()), _near(job["at"]), _near(objective)])
				job["at"] = objective
		jobs.append({"body": b, "at": job["at"], "part": job["part"], "needs": s["mid"].distance_to(job["at"]) / MARCH,
			"away": s["mid"].distance_to(job["at"]), "busy": float(s["busy"])})
	# Formations with far less distance to go than the furthest do not attack alone: they
	# close up to the enemy and hold him in front until the others are up, so that all go in
	# together and from more than one side ("fix frontally, neighbours take the flank",
	# research/opponent-ai-design.md). Who waits is settled with the plan. A bold chief does
	# not wait, unless he is a master of his trade. Once the attack has gone in it is not called back.
	var slowest := 0.0
	for j in jobs:
		slowest = maxf(slowest, float(j["needs"]))
	if not plan.has("waits"):
		plan["waits"] = []
		for j in jobs:
			if slowest - float(j["needs"]) > LATE_BY:
				plan["waits"].append(str(j["body"]["key"]))
	var late_up := true
	for j in jobs:
		j["waits"] = plan["waits"].has(str(j["body"]["key"]))
		if not j["waits"] and float(j["away"]) > CLOSE_ENOUGH and float(j["busy"]) < 0.2:
			late_up = false
	var hold_centre: bool = not plan["waits"].is_empty() and not late_up and not plan.get("centre_in", false) \
		and (not _bold(cmd) or int(cmd.get("skill", 5)) >= 8)
	if plan.get("fixing", false) and not hold_centre:
		_note(hq, "the formations that had furthest to come are up: all attack together.")
	plan["fixing"] = hold_centre
	if not hold_centre:
		plan["centre_in"] = true
	var said := PackedStringArray()
	for j in jobs:
		var b: Dictionary = j["body"]
		var how := "attack"
		var why := "the enemy at %s is beaten" % _near(objective)
		if j["part"] == "flank":
			why = "the enemy's flank is turned"
		if fix_only or (hold_centre and j["waits"]):
			how = "fix"
			why = "he is held in front until the rest of the army is up" if not fix_only else "he is held there"
		var at: Vector2 = j["at"]
		if how == "fix":
			# Short of the first of the enemy on his road, not of the objective behind them. The
			# place is chosen once.
			var job: Dictionary = plan["jobs"][b["key"]]
			if not job.has("fix_at"):
				var mid: Vector2 = _seen(hq, b)["mid"]
				var way: Vector2 = (j["at"] - mid).normalized()
				var first: Vector2 = j["at"]
				for k in _contacts(hq, 3600.0):
					var along: float = (k["at"] - mid).dot(way)
					if along > 0.0 and along < (first - mid).dot(way) and k["at"].distance_to(mid + way * along) <= AROUND_FRONT:
						first = mid + way * along
				job["fix_at"] = first - way * minf(FIX_SHORT, mid.distance_to(first))
			at = job["fix_at"]
		if _order(hq, b, how, at, why, how == "attack" and str(hq["orders"].get(b["key"], {}).get("how", "")) == "fix"):
			said.append("%s to %s %s" % [str(b["prefix"].back()), "attack towards" if how == "attack" else "hold the enemy in front short of", _near(at)])
	if reserve != null and not plan.has("reserve_in"):
		_order(hq, reserve, "move", objective - axis * (RESERVE_BEHIND + FIX_SHORT), "it is to follow in reserve")
	# A formation that has called for help, or is spent: the reserve goes in for it.
	var needy: Array = spent.duplicate()
	for b in fit:
		if hq["flags"].has("help:" + str(b["key"])):
			needy.append(b)
	if reserve != null and not needy.is_empty() and not plan.has("reserve_in"):
		var b: Dictionary = needy[0]
		var at: Vector2 = hq["orders"].get(b["key"], {}).get("at", objective)
		plan["reserve_in"] = true
		hq["flags"].erase("help:" + str(b["key"]))
		_order(hq, reserve, "attack", at, "%s is relieved" % str(b["prefix"].back()), true)
		said.append("the reserve, %s, to go in for %s" % [str(reserve["prefix"].back()), str(b["prefix"].back())])
	if not said.is_empty():
		_tell_player(hq, "I have ordered %s." % ", ".join(said))


## The defence of a position.
func _defend(hq: Dictionary) -> void:
	if hq["flags"].has("retreating"):
		_withdraw(hq, hq["flags"]["retreat_to"], "")
		return
	var cmd: Dictionary = hq["cmd"]
	var key_at: Vector2 = hq["mission"]["at"]
	var now: float = game.game_seconds
	var contacts := _contacts(hq)
	if contacts.is_empty():
		return
	var foot := _foot(hq)
	# The reserve is what stood behind the key of the position, away from the enemy, when he was
	# first reported: the formations in the line are not pulled out of it to go elsewhere.
	var plan: Dictionary = hq["plan"]
	if not plan.has("reserve"):
		var toward := Vector2.ZERO
		for k in contacts:
			toward += k["at"] - key_at
		toward = toward.normalized()
		plan["reserve"] = []
		for b in foot:
			if (_seen(hq, b)["mid"] - key_at).dot(toward) < 0.0:
				plan["reserve"].append(str(b["key"]))
		if not plan["reserve"].is_empty():
			var names := PackedStringArray()
			for b in foot:
				if plan["reserve"].has(str(b["key"])):
					names.append(str(b["prefix"].back()))
			_note(hq, "the enemy is reported towards %s. In reserve behind %s: %s." % [_near(key_at + toward * 30.0), _near(key_at), ", ".join(names)])
	var reserve: Array = []
	var spent := 0
	for b in foot:
		var s := _seen(hq, b)
		if float(s["bad"]) >= SPENT:
			spent += 1
			continue
		if plan["reserve"].has(str(b["key"])) and float(s["engaged"]) < 0.2 and not hq["orders"].has(b["key"]):
			reserve.append(b)
	# Is the key of the position lost?
	var at_key: Array = []
	for k in contacts:
		if k["at"].distance_to(key_at) <= KEY_REACH and now - float(k["seen"]) <= 600.0:
			at_key.append(k)
	var holders_ok := false
	for b in foot:
		for at in _seen(hq, b)["stands"]:
			if at.distance_to(key_at) <= KEY_HELD:
				holders_ok = true
	var key_lost: bool = not at_key.is_empty() and not holders_ok
	if not key_lost:
		hq["flags"].erase("key_lost_at")
	elif not hq["flags"].has("key_lost_at"):
		hq["flags"]["key_lost_at"] = now
		_note(hq, "%s is reported lost." % _near(key_at))
	# The line of retreat.
	var road: Vector2 = _retreat_point(hq)
	var road_cut := false
	if road != Vector2.INF:
		var from: Vector2 = hq["counter"].center
		for k in contacts:
			if float(k["men"]) < THREAT_MEN:
				continue
			var t := clampf((k["at"] - from).dot(road - from) / maxf(1.0, from.distance_squared_to(road)), 0.0, 1.0)
			if t > 0.25 and k["at"].distance_to(from.lerp(road, t)) <= ROAD_REACH:
				road_cut = true
	var counter_failed := false
	if hq["flags"].has("countered"):
		for b in foot:
			if str(b["key"]) == str(hq["flags"]["countered"]) and float(_seen(hq, b)["bad"]) >= SPENT:
				counter_failed = true
		if key_lost and now - float(hq["flags"]["countered_at"]) >= COUNTER_AGAIN and reserve.is_empty():
			counter_failed = true
	var nothing_left: bool = reserve.is_empty() and spent * 2 >= foot.size() and foot.size() > 0
	# Go back?
	var why := ""
	if key_lost and counter_failed:
		why = "%s is lost and the counter-attack has failed" % _near(key_at)
	elif road_cut:
		why = "the enemy is closing on the line of retreat"
	elif nothing_left:
		why = "half the army is beaten and nothing formed is left in reserve"
	elif key_lost and reserve.is_empty() and (_wary(cmd) or now - float(hq["flags"]["key_lost_at"]) >= COUNTER_AGAIN):
		why = "%s is lost and there is no reserve to retake it" % _near(key_at)
	if why != "" and road != Vector2.INF:
		hq["flags"]["retreating"] = now
		hq["flags"]["retreat_to"] = road
		_note(hq, "%s: the army is to retreat on %s." % [why, _near(road)])
		_withdraw(hq, road, why)
		return
	# Retake the key.
	if key_lost and not reserve.is_empty():
		if _wary(cmd) and not hq["flags"].has("key_seen"):
			hq["flags"]["key_seen"] = now
			hq["next"] = now + 600.0
			_note(hq, "the enemy is reported in %s. He will be sure of it before he lets the reserve go." % _near(key_at))
			return
		if not hq["flags"].has("countered") or now - float(hq["flags"]["countered_at"]) >= COUNTER_AGAIN:
			reserve.sort_custom(func(a, b): return _seen(hq, a)["mid"].distance_to(key_at) < _seen(hq, b)["mid"].distance_to(key_at))
			var going: Array = reserve.slice(0, 2 if _bold(cmd) else 1)
			for b in going:
				_order(hq, b, "attack", key_at, "%s is retaken" % _near(key_at), true)
			hq["flags"]["countered"] = str(going[0]["key"])
			hq["flags"]["countered_at"] = now
			return
	# An enemy closing on a flank that nobody faces.
	var front := Vector2.ZERO
	for k in contacts:
		front += k["at"] - key_at
	for k in contacts:
		if float(k["men"]) < THREAT_MEN or not k.get("closing", false):
			continue
		var sector := int(round(rad_to_deg((k["at"] - key_at).angle()) / 45.0))
		if hq["flags"].has("threat%d" % sector):
			continue
		var nearest := INF
		for b in foot:
			nearest = minf(nearest, _seen(hq, b)["mid"].distance_to(k["at"]))
		if nearest > THREAT_FAR:
			continue
		var faced := false
		for b in foot:
			if plan["reserve"].has(str(b["key"])) and not hq["orders"].has(b["key"]):
				continue                                # a formation still in reserve faces nobody
			for at in _seen(hq, b)["stands"]:
				var t: float = (at - key_at).dot(k["at"] - key_at) / maxf(1.0, key_at.distance_squared_to(k["at"]))
				if at.distance_to(k["at"]) <= THREAT_NEAR or (t >= 0.15 and t <= 1.0 and at.distance_to(key_at.lerp(k["at"], t)) < FACED_WITHIN):
					faced = true
		if faced:
			continue
		hq["flags"]["threat%d" % sector] = now
		if reserve.is_empty():
			_note(hq, "about %d of the enemy are closing from %s and there is no reserve to meet them." % [int(round(float(k["men"]) / 500.0)) * 500, _near(k["at"])])
			continue
		reserve.sort_custom(func(a, b): return _seen(hq, a)["mid"].distance_to(k["at"]) < _seen(hq, b)["mid"].distance_to(k["at"]))
		var gap: Vector2 = k["at"] - key_at
		var stand: Vector2 = key_at + gap.normalized() * minf(20.0, maxf(8.0, gap.length() - 12.0))
		_order(hq, reserve[0], "hold", stand, "the enemy closing from %s is met" % _near(k["at"]), true)
		return
	# A formation that has called for help.
	for b in foot:
		if hq["flags"].has("help:" + str(b["key"])) and not reserve.is_empty():
			hq["flags"].erase("help:" + str(b["key"]))
			var helper: Dictionary = reserve[0]
			if helper != b:
				_order(hq, helper, "move", _seen(hq, b)["mid"], "%s is supported" % str(b["prefix"].back()), true)
				return


func _retreat_point(hq: Dictionary) -> Vector2:
	var roads: Dictionary = game.scenario.get("retreat", {})
	var name := str(hq["prefix"][0])
	if not roads.has(name):
		return Vector2.INF
	return Vector2(float(roads[name][0]) * 10.0, game.terrain.size.y - float(roads[name][1]) * 10.0)


## The retreat: the infantry and guns go first; the cavalry stands to cover them, then follows.
func _withdraw(hq: Dictionary, to: Vector2, why: String) -> void:
	var now: float = game.game_seconds
	var started: float = hq["flags"].get("retreating", now)
	hq["flags"]["retreating"] = started
	hq["flags"]["retreat_to"] = to
	hq["next"] = minf(float(hq["next"]), now + 600.0)
	for b in hq["bodies"]:
		if str(b["kind"]) == "cavalry" and now - started < COVER_FOR:
			continue
		_order(hq, b, "withdraw", to, why if why != "" else "the army is going back", true)
