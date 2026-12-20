extends RefCounted
## The staff at a headquarters: what makes a division or corps act as a formation and not as
## a handful of brigades that each walk to the same spot.
##
## It does two things for a commander who has been given an order (research/opponent-ai-design.md,
## "The same staff serves the player's own troops"):
##   1. Allots his troops to the task: infantry in line on the objective, a reserve behind it,
##      the batteries on ground that sees the objective, the cavalry behind a flank.
##   2. Thinks again as the fight goes on, from what his own troops have seen and sent back to
##      him: puts in the reserve where the line gives way, turns to meet an enemy on his flank,
##      weighs an objective found strongly held (goes round its open flank, waits for support,
##      or goes straight in, by his character), moves guns that have nothing to fire at, and
##      breaks off, or says he cannot hold, when his command is spent.
## What he may do on his own depends on the freedom level of his order; what he chooses
## depends on his ratings. Every departure is reported to the sender by courier.
##
## He knows of the enemy only what troops under him have seen (the picture), with the count
## of men as good as his staff. Nothing here draws on the command dice or the combat dice:
## the staff's few rolls are hashed from the scenario seed, the headquarters and the roll,
## so a battle fought without staffs plays exactly as it did before.
##
## Every number below is a first guess for playtesting unless a source is given.

const Combat := preload("res://scripts/combat.gd")

const LOOK_EVERY := 60.0          # seconds between updates of a headquarters' picture
const CONTACT_AGE := 3600.0       # a sighting an hour old is dropped (as the marks on the player's map are)
const FRESH := 900.0              # a sighting this recent counts as "the enemy is there now"
const NEAR_OBJECTIVE := 12.0      # enemy within 1.2 km of the objective is "holding" it
const LINE_GAP := 1.5             # interval between brigades in line, map units
const RESERVE_BACK := 8.0         # the reserve stands 800 m behind the line
const GUNS_NEAR := 10.0           # batteries come into action between 1,000 m ...
const GUNS_FAR := 18.0            # ... and 1,800 m of what they are to fire at (rifled guns' effective range is 2,200 m)
const GUNS_APART := 3.0
const FLANK_REACH := 20.0         # an enemy inside 2 km and off the axis of advance is a flank threat
const FLANK_NEAR := 10.0           # ... if he is within 1 km, or has come 300 m nearer since he was first seen
const CLOSING := 3.0
const FLANK_EVERY := 1200.0       # no more than one such alarm in twenty minutes
const FLANK_MEN := 1000           # ... if he is at least this strong
const NEIGHBOUR_COVERS := 8.0     # ... and no friendly troops outside the command stand within 800 m of him
const WEIGH_FROM := 25.0          # the objective is weighed once the line is within 2.5 km of it
const WEIGH_ODDS := 1.5           # men to one, as the commander counts them, wanted for a frontal attack
const COVER_COUNTS := 1.5         # an enemy in a village or wood counts for half as many again
const WAIT_BACK := 10.0           # a commander who waits for support halts 1 km short
const WAIT_LONGEST := 3600.0
const WAY_AHEAD := 15.0            # the enemy within 1.5 km ahead ...
const WAY_SIDE := 10.0             # ... and 1 km either side of his road is across it
const WAY_AGAIN := 1800.0          # weighed again no sooner than half an hour later
const BOLD_ODDS := 1.0            # a bold man attacks at once at even odds by his own count; below that even he waits
const SPENT_SHARE := 0.5          # half the infantry shaken or worse, no reserve left ...
const SPENT_LOSS := 0.2           # ... and a fifth of the men gone: the command is spent
const RALLY_BACK := 15.0
const GUN_DANGER := 5.0           # enemy infantry within 500 m of an uncovered battery: it goes back
const GUN_BACK := 8.0             # ... 800 m
const TURN_DEG := 10.0            # a halted unit turns this much each 20 seconds (30 degrees a minute, as on the march)

var game = null
var combat = null
var terrain = null
var states := {}                  # mission key -> what that headquarters has decided so far
var pictures := {}                # mission key -> {enemy uid: sighting}
var log: Array = []               # every decision, with its reasons: {"at", "hq", "text"}


func _init(p_game) -> void:
	game = p_game
	combat = p_game.combat
	terrain = p_game.terrain


# ------------------------------------------------------------- helpers ----

func _roll(key: String, what: String) -> float:
	return float(posmod(hash([combat.seed_value, "staff", key, what]), 10000)) / 10000.0


func _mid(units: Array) -> Vector2:
	var mid := Vector2.ZERO
	var n := 0
	for c in units:
		if is_instance_valid(c):
			mid += c.center
			n += 1
	return mid / float(maxi(1, n))


func _alive(units: Array) -> Array:
	var out: Array = []
	for c in units:
		if is_instance_valid(c) and c.active and c.morale_state < Combat.ROUTED:
			out.append(c)
	return out


func _right_of(dir: Vector2) -> Vector2:
	return Vector2(-dir.y, dir.x)


func _width(c) -> float:
	if c.frontage >= c.depth:
		return c.frontage
	return sqrt(c.area * c.deploy_ratio) if c.deploy_ratio > 0.0 else c.depth


func _near_name(p: Vector2) -> String:
	var place: String = game.parser.near_name(p) if game.parser != null else ""
	return place if place != "" else "my position"


func _names(units: Array) -> String:
	var parts := PackedStringArray()
	for c in units:
		parts.append(str(c.info["name"]))
	if parts.size() <= 1:
		return "".join(parts)
	return ", ".join(parts.slice(0, parts.size() - 1)) + " and " + parts[parts.size() - 1]


func _note(st: Dictionary, text: String) -> void:
	log.append({"at": game.game_seconds, "hq": str(st["cmd"]["name"]), "key": str(st["key"]), "text": text})
	game._say("STAFF %s: %s" % [st["cmd"]["name"], text], INF)


func _report(st: Dictionary, from: Vector2, body: String, tag: String = "") -> void:
	var was = game._reporting
	game._reporting = st.get("order", null)             # the report goes to whoever sent him the order
	game._send_report(str(st["cmd"]["name"]), from, body, 0.0, tag)
	game._reporting = was


func _rated(cmd: Dictionary, attribute: String) -> int:
	return int(cmd.get(attribute, 5))


func _bold(cmd: Dictionary) -> bool:
	return _rated(cmd, "aggression") >= 7 or cmd.get("traits", []).has("Lion")


func _wary(cmd: Dictionary) -> bool:
	return not _bold(cmd) and _rated(cmd, "caution") >= 6


func _free(st: Dictionary) -> bool:
	# A mission (level 3) or more leaves the how to him; so does his own initiative.
	return int(st["level"]) >= 3 or _rated(st["cmd"], "initiative") >= 7


func _thousands(n: float) -> String:
	if n < 1500.0:
		return "%d" % (int(round(n / 100.0)) * 100)
	return "%d,000" % int(round(n / 1000.0))


# ------------------------------------------------------------- the picture ----

## What this headquarters knows of the enemy: only what troops under it have seen, known to
## it after a rider has covered the ground from the troops to the commander.
func _look(key: String, st: Dictionary, units: Array, hq_at = null) -> void:
	var now: float = game.game_seconds
	var seen: Dictionary = pictures.get(key, {})
	pictures[key] = seen
	if units.is_empty():
		return
	var mine: String = Combat.camp(str(units[0].info["side"]))
	var mid: Vector2 = hq_at if hq_at != null else _mid(units)
	var spread: float = clampf(0.45 - 0.035 * float(_rated(st["cmd"], "staff")), 0.05, 0.4)
	for e in game.counters:
		if not e.active or e.kind == "hq" or Combat.camp(str(e.info["side"])) == mine:
			continue
		var by = null
		for u in units:
			if combat.sees(u, e):
				by = u
				break
		if by == null:
			continue
		var err: float = (_roll(key, "count%d" % e.uid) * 2.0 - 1.0) * spread
		var first: Vector2 = seen[e.uid]["first"] if seen.has(e.uid) else e.center
		var sight := {
			"uid": e.uid, "at": e.center, "seen": now, "first": first,
			"closing": first.distance_to(mid) - e.center.distance_to(mid) >= CLOSING,
			"known": now + by.center.distance_to(mid) / game.COURIER_SPEED,
			"men": float(e.men) * (1.0 + err), "guns": e.guns, "kind": e.kind,
			"formed": e.morale_state < Combat.RETREATING}
		# One rider at a time: a sighting on the road is not overtaken by a newer one, or an
		# enemy watched without a break would never be reported at all.
		if not seen.has(e.uid):
			seen[e.uid] = sight
		elif not seen[e.uid].has("next"):
			seen[e.uid]["next"] = sight
	for uid in seen.keys():
		var k: Dictionary = seen[uid]
		if k.has("next") and float(k["next"]["known"]) <= now and float(k["known"]) <= now:
			seen[uid] = k["next"]
			k = seen[uid]
		var newest: float = float(k["next"]["seen"]) if k.has("next") else float(k["seen"])
		if now - newest > CONTACT_AGE:
			seen.erase(uid)


## The sightings that have reached the commander, newest state of each enemy body.
func known(key: String, max_age: float = CONTACT_AGE) -> Array:
	var out: Array = []
	var now: float = game.game_seconds
	var seen: Dictionary = pictures.get(key, {})
	for uid in seen:
		var k: Dictionary = seen[uid]
		if float(k["known"]) <= now and now - float(k["seen"]) <= max_age:
			out.append(k)
	return out


func _around(contacts: Array, p: Vector2, reach: float, formed_only: bool = true) -> Array:
	var out: Array = []
	for k in contacts:
		if (not formed_only or k["formed"]) and p.distance_to(k["at"]) <= reach:
			out.append(k)
	return out


func _centre(contacts: Array) -> Vector2:
	var at := Vector2.ZERO
	var w := 0.0
	for k in contacts:
		at += k["at"] * maxf(1.0, float(k["men"]))
		w += maxf(1.0, float(k["men"]))
	return at / maxf(1.0, w)


func _men(contacts: Array) -> float:
	var n := 0.0
	for k in contacts:
		n += float(k["men"])
	return n


# ------------------------------------------------------------- allotment ----

func _state_for(key: String, order: Dictionary, cmd: Dictionary) -> Dictionary:
	var st: Dictionary = states.get(key, {})
	if st.is_empty() or st.get("order", null) != order:
		st = {"key": key, "order": order, "cmd": cmd, "level": int(order["level"]), "roles": {}, "slots": {},
			"missions": [], "mission_of": {}, "part_of": {}, "flags": {}, "look": 0.0, "next": 0.0,
			"every": maxf(4.0, 14.0 - float(_rated(cmd, "energy"))) * 60.0}
		states[key] = st
		pictures.erase(key)
	return st


func _part(units: Array) -> Dictionary:
	var men := {"infantry": 0, "artillery": 0, "cavalry": 0, "hq": 0}
	var width := 0.0
	var worst := 0.0
	for c in units:
		men[c.kind] = int(men.get(c.kind, 0)) + maxi(1, c.men)
		if c.kind == "infantry":
			width += _width(c) + (LINE_GAP if width > 0.0 else 0.0)
		worst = maxf(worst, float(c.morale_state) * 100.0 + c.fatigue)
	var kind := "hq"
	for k in ["infantry", "cavalry", "artillery"]:
		if int(men[k]) > 0 and (kind == "hq" or int(men[k]) > int(men[kind])):
			kind = k
	if int(men["infantry"]) > 0:
		kind = "infantry"                               # a body with infantry in it fights as infantry
	if width <= 0.0:
		for c in units:
			width = maxf(width, _width(c))
	return {"units": units, "kind": kind, "width": width, "at": _mid(units), "worst": worst}


## A step given to a mission of several units that has no parts of its own to pass the order
## to (a corps under an army order, which is played as one body): its commander's staff sets
## each unit. Returns unit -> {"at", "role"}; empty when the staff leaves the step alone.
func deploy(m: Dictionary, s: Dictionary, units: Array, target: Vector2) -> Dictionary:
	var out := {}
	var task := str(s["task"])
	if m["order"].has("unit") or units.size() < 2 or task == "withdraw":
		return out
	var has_infantry := false
	for c in units:
		if c.kind == "infantry":
			has_infantry = true
	if not has_infantry or str(m.get("role", "line")) == "guns" or str(m.get("role", "line")) == "cavalry":
		return out
	var st := _state_for(str(m["key"]), m["order"], m.get("cmd", m["order"]["to"]))
	st["missions"] = [m]
	var parts: Array = []
	for c in units:
		parts.append(_part([c]))
		st["mission_of"][c] = m
	var explicit: bool = not m["plan"]["reserve"].is_empty() or not m["reserve"].is_empty() or str(m.get("role", "line")) == "reserve"
	var places := _allot(st, explicit, task, str(s.get("label", "")), target, _mid(units), parts)
	for i in parts.size():
		out[units[i]] = places[i]
	return out


## An order that its recipient passes down to several subordinates: his staff gives each of
## them a part and a place relative to the objective. Returns, for each group in turn,
## {"offset", "role"}; empty when the staff leaves the order alone.
func allot_groups(o: Dictionary, plan: Dictionary, groups: Array, mid: Vector2, explicit: bool) -> Array:
	var last := {}
	for s in plan["steps"]:
		if s["at"] != null:
			last = s
	if last.is_empty() or str(last["task"]) == "withdraw" or groups.size() < 2:
		return []
	var st := _state_for(str(o["key"]), o, o["to"])
	st["missions"] = []
	var parts: Array = []
	for g in groups:
		parts.append(_part(g["units"]))
	var target: Vector2 = last["at"]
	var places := _allot(st, explicit, str(last["task"]), str(last.get("label", "")), target, mid, parts)
	var out: Array = []
	for i in parts.size():
		out.append({"offset": places[i]["at"] - target, "role": places[i]["role"]})
	return out


## The missions the groups were given, so that the staff can send their troops on later.
func adopt(key: String, m: Dictionary) -> void:
	if not states.has(key):
		return
	var st: Dictionary = states[key]
	st["missions"].append(m)
	for c in m["main"]:
		st["mission_of"][c] = m


## The allotment itself. Each part is one subordinate body (a brigade, a battery, a whole
## division); the answer gives each its place and its role: "line", "reserve", "guns",
## "cavalry" or "staff".
func _allot(st: Dictionary, explicit: bool, task: String, label: String, target: Vector2, mid: Vector2, parts: Array) -> Array:
	var key := str(st["key"])
	var cmd: Dictionary = st["cmd"]
	var everyone: Array = []
	for p in parts:
		everyone.append_array(p["units"])
	if float(st["look"]) <= 0.0:
		_look(key, st, _alive(everyone))
		for uid in pictures[key]:                       # what his troops see as the order arrives, he knows
			pictures[key][uid]["known"] = game.game_seconds
		st["look"] = game.game_seconds + LOOK_EVERY
	var foes := _around(known(key), target, 20.0)
	var dir := Vector2.ZERO
	if mid.distance_to(target) > 3.0:
		dir = (target - mid).normalized()
	elif not foes.is_empty() and _centre(foes).distance_to(mid) > 1.0:
		dir = (_centre(foes) - mid).normalized()
	else:
		for c in everyone:
			dir += c.forward()
		dir = dir.normalized() if dir.length() > 0.01 else Vector2(0, -1)
	var face := dir
	if not foes.is_empty() and _centre(foes).distance_to(target) > 2.0:
		face = (_centre(foes) - target).normalized()
		if face.dot(dir) < 0.0 and (task == "attack" or task == "advance"):
			face = dir
	var right := _right_of(dir)
	var inf: Array = []
	var art: Array = []
	var cav: Array = []
	var hqs: Array = []
	for i in parts.size():
		match str(parts[i]["kind"]):
			"infantry":
				inf.append(i)
			"artillery":
				art.append(i)
			"cavalry":
				cav.append(i)
			_:
				hqs.append(i)
	var lateral := func(i: int) -> float: return (parts[i]["at"] - mid).dot(right)
	# The reserve. None of the staff's choosing if the order itself named one.
	var back: Array = []
	if not explicit and inf.size() >= 2:
		var n := 0
		if inf.size() == 2:
			n = 1 if _rated(cmd, "caution") >= 7 and not _bold(cmd) else 0
		else:
			var share := 0.25 + (0.1 if _wary(cmd) else 0.0) - (0.1 if _bold(cmd) else 0.0)
			var side_name := str(parts[inf[0]]["units"][0].info["side"])
			if str(game.scenario["nations"][side_name].get("initiative", "")) == "low":
				share += 0.1                            # the large reserve of the Austrian disposition
			n = clampi(int(round(float(inf.size()) * share)), 1, inf.size() - 1)
		# Kept back: the troops in the worst state, then those furthest from the objective.
		var order: Array = inf.duplicate()
		order.sort_custom(func(a, b):
			var wa: float = float(parts[a]["worst"]) + parts[a]["at"].distance_to(target) * 0.5
			var wb: float = float(parts[b]["worst"]) + parts[b]["at"].distance_to(target) * 0.5
			return wa > wb)
		back = order.slice(0, n)
	var line: Array = []
	for i in inf:
		if not back.has(i):
			line.append(i)
	var places: Array = []
	places.resize(parts.size())
	# The line: side by side on the objective, each body keeping the side it is on now.
	line.sort_custom(func(a, b): return lateral.call(a) < lateral.call(b))
	var total := 0.0
	for i in line:
		total += float(parts[i]["width"])
	total += LINE_GAP * float(maxi(0, line.size() - 1))
	var x := -total * 0.5
	for i in line:
		var w: float = parts[i]["width"]
		places[i] = {"at": target + right * (x + w * 0.5), "role": "line"}
		x += w + LINE_GAP
	var half := maxf(total * 0.5, 2.0)
	back.sort_custom(func(a, b): return lateral.call(a) < lateral.call(b))
	var bx := -float(back.size() - 1) * 0.5
	for i in back:
		places[i] = {"at": target - dir * RESERVE_BACK + right * bx * (float(parts[i]["width"]) + LINE_GAP), "role": "reserve"}
		bx += 1.0
	# The guns.
	var aim := target
	var taken: Array = []
	var gun_words := PackedStringArray()
	var holding := _around(foes, target, NEAR_OBJECTIVE)
	if not holding.is_empty():
		aim = _centre(holding)
	for i in art:
		var site := Vector2.INF
		if task == "hold" or task == "form":
			site = _site_on_position(target, face, taken)
		elif not foes.is_empty() or task == "attack":
			site = _site_against(aim, dir, half, taken, known(key))
		if site == Vector2.INF:
			site = target - dir * 4.0 + right * (float(taken.size()) * GUNS_APART - half * 0.5)
		taken.append(site)
		places[i] = {"at": site, "role": "guns"}
		gun_words.append("%s (%d m)" % [_near_name(site), int(terrain.metres_at(site.x, site.y))])
	# The cavalry: behind the flank it is on now.
	var side := 1.0
	if not cav.is_empty() and lateral.call(cav[0]) < 0.0:
		side = -1.0
	for n in cav.size():
		places[cav[n]] = {"at": target + right * side * (half + 6.0) - dir * (6.0 + 4.0 * float(n)), "role": "cavalry"}
	for n in hqs.size():
		places[hqs[n]] = {"at": target - dir * 5.0 + right * 2.0 * float(n), "role": "staff"}
	st["task"] = task
	st["target"] = target
	st["dir"] = dir
	st["face"] = face
	st["half"] = half
	st["roles"] = {}
	st["slots"] = {}
	st["part_of"] = {}
	st["flags"] = {}
	for i in parts.size():
		var at: Vector2 = places[i]["at"]
		at = Vector2(clampf(at.x, 0.0, terrain.size.x), clampf(at.y, 0.0, terrain.size.y))
		places[i]["at"] = at
		for c in parts[i]["units"]:
			st["roles"][c] = places[i]["role"]
			st["slots"][c] = at + (c.center - parts[i]["at"])
			st["part_of"][c] = i
	st["next"] = game.game_seconds + float(st["every"])
	var part_names := func(list: Array) -> String:
		var all: Array = []
		for i in list:
			all.append_array(parts[i]["units"])
		return _names(all)
	var words := "to %s %s: line %s" % [task, label, part_names.call(line)]
	if not back.is_empty():
		words += "; reserve %s, %d m behind" % [part_names.call(back), int(RESERVE_BACK * 100.0)]
	if not art.is_empty():
		words += "; guns at %s" % ", ".join(gun_words)
	if not cav.is_empty():
		words += "; cavalry behind the %s flank" % ("right" if side > 0.0 else "left")
	if not foes.is_empty():
		words += ". Knows of about %s of the enemy within 2 km of the objective" % _thousands(_men(foes))
	_note(st, words + ".")
	return places


## A place for a battery that is to fire at `aim` in support of an advance along `dir`:
## between 1,000 and 1,800 m short of it, in sight of it, on the highest ground that offers,
## out of woods and villages, and for choice clear of the lane the infantry goes up.
func _site_against(aim: Vector2, dir: Vector2, half: float, taken: Array, foes: Array = []) -> Vector2:
	var best := Vector2.INF
	var best_score := -INF
	var right := _right_of(dir)
	var aim_m: float = terrain.metres_at(aim.x, aim.y)
	for ring in 3:
		var r := lerpf(GUNS_NEAR, GUNS_FAR, float(ring) / 2.0)
		for a in range(-60, 61, 10):
			var p: Vector2 = aim - dir.rotated(deg_to_rad(float(a))) * r
			if p.x < 1.0 or p.y < 1.0 or p.x > terrain.size.x - 1.0 or p.y > terrain.size.y - 1.0:
				continue
			if combat._in_wood(p) or combat._in_village(p):
				continue
			var crowded := false
			for t in taken:
				if p.distance_to(t) < GUNS_APART:
					crowded = true
			for k in foes:                              # not under the rifles of an enemy he knows of
				if p.distance_to(k["at"]) < GUNS_NEAR - 2.0:
					crowded = true
			if crowded:
				continue
			var lateral: float = absf((p - aim).dot(right))
			var score: float = terrain.metres_at(p.x, p.y) - aim_m - r * 0.5
			if not combat.line_of_sight(p, aim):
				score -= 1000.0                         # only if nowhere sees it: then the highest ground on the way
			if lateral >= half:
				score += 8.0                            # the infantry does not mask it
			if score > best_score:
				best_score = score
				best = p
	return best


## A place for a battery on a position to be held, facing `face`: the ground within 600 m
## that is highest and sees most of what lies in front.
func _site_on_position(at: Vector2, face: Vector2, taken: Array) -> Vector2:
	var best := Vector2.INF
	var best_score := -INF
	var looks: Array = []
	for a in [-35.0, 0.0, 35.0]:
		for r in [8.0, 14.0, 20.0]:
			looks.append(at + face.rotated(deg_to_rad(a)) * r)
	for dx in range(-6, 7, 2):
		for dz in range(-6, 7, 2):
			var p := at + Vector2(float(dx), float(dz))
			if p.x < 1.0 or p.y < 1.0 or p.x > terrain.size.x - 1.0 or p.y > terrain.size.y - 1.0:
				continue
			if combat._in_wood(p) or combat._in_village(p):
				continue
			var crowded := false
			for t in taken:
				if p.distance_to(t) < GUNS_APART:
					crowded = true
			if crowded:
				continue
			var sees := 0
			for q in looks:
				if combat.line_of_sight(p, q):
					sees += 1
			var score: float = terrain.metres_at(p.x, p.y) + 6.0 * float(sees) - p.distance_to(at)
			if score > best_score:
				best_score = score
				best = p
	return best


# ------------------------------------------------------------- thinking again ----

func tick() -> void:
	if not game.staff_on:
		return
	var now: float = game.game_seconds
	for key in states.keys():
		var st: Dictionary = states[key]
		var live := false
		for m in st["missions"]:
			if game.missions.has(m):
				live = true
		if not live:
			states.erase(key)
			pictures.erase(key)
			continue
		for c in st["roles"].keys():
			var m = st["mission_of"].get(c, null)
			var mine: bool = m != null and game.missions.has(m) and (m["main"].has(c) or m["reserve"].has(c))
			if not mine or not is_instance_valid(c) or not c.active or c.morale_state >= Combat.ROUTED:
				st["roles"].erase(c)                    # taken away by another order, or gone
		if st["roles"].size() < 2:
			continue
		if now >= float(st["look"]):
			st["look"] = now + LOOK_EVERY
			_look(key, st, st["roles"].keys())
			_guns_in_danger(st)
		_dress(st)
		if now >= float(st["next"]):
			st["next"] = now + float(st["every"])
			_think(st)


## A battery with formed enemy infantry inside rifle range and no infantry or cavalry of its own
## beside it limbers up and goes back out of range. Its own commander sees to this; he does not
## wait for the divisional staff. (A first guess, built here and not into the combat rules, so
## that the history test does not move. Hohenlohe's Letters on Artillery complain that Prussian
## batteries in 1866 went back too readily under infantry fire; cited from memory, to be checked.)
func _guns_in_danger(st: Dictionary) -> void:
	var now: float = game.game_seconds
	for c in _with_role(st, "guns"):
		if c.kind != "artillery" or c.morale_state >= Combat.RETREATING or c.guns <= 0:
			continue
		if now - float(st["flags"].get("gunback%d" % c.uid, -INF)) < 600.0:
			continue
		var foe = combat._formed_enemy_near(c, GUN_DANGER, true)
		if foe == null or not combat.sees(c, foe) or not combat.escort_of(c).is_empty():
			continue
		st["flags"]["gunback%d" % c.uid] = now
		st["flags"]["gun%d" % c.uid] = now
		var back: Vector2 = c.center + (c.center - foe.center).normalized() * GUN_BACK
		_send(st, c, back, "advance")
		_note(st, "%s has enemy infantry within %d m and nothing to cover it: limbers up and goes back towards %s." % [
			c.info["name"], int(combat.gap(c, foe) * 100.0), _near_name(back)])


## Halted troops turn to the front their commander has given them.
func _dress(st: Dictionary) -> void:
	var face: Vector2 = st["face"]
	var want := fposmod(rad_to_deg(atan2(face.x, -face.y)), 360.0)
	for c in st["roles"]:
		if st["roles"][c] == "staff" or c.has_order or c.blocked or c.firing or c.in_melee or c.under_fire:
			continue
		if c.morale_state != Combat.STEADY:
			continue
		var diff := fposmod(want - c.bearing + 180.0, 360.0) - 180.0
		if absf(diff) > 2.0:
			c.bearing = fposmod(c.bearing + clampf(diff, -TURN_DEG, TURN_DEG), 360.0)
			c.rebuild()


func _with_role(st: Dictionary, role: String) -> Array:
	var out: Array = []
	for c in st["roles"]:
		if st["roles"][c] == role:
			out.append(c)
	return out


func _send(st: Dictionary, c, at: Vector2, stance: String) -> void:
	var m: Dictionary = st["mission_of"][c]
	c.stance = "advance" if game._forbids_attack(m) else stance
	c.withdrawing = false
	c.blocked = false
	c.order_march(game._within_limits(m, at))
	if not m["done"] and not m["moving"].has(c):
		m["moving"].append(c)


func _wait(st: Dictionary, on: bool) -> void:
	for m in st["missions"]:
		m["staff_wait"] = on and str(m.get("role", "line")) == "line"


func _think(st: Dictionary) -> void:
	var contacts := known(str(st["key"]))
	if _wait_over(st, contacts):
		return
	if _commit_reserve(st):
		return
	if _flank(st, contacts):
		return
	if _weigh(st, contacts):
		return
	if _spent(st, contacts):
		return
	_guns(st, contacts)


## The reserve goes in where the line has given way, or where it is held and hard pressed.
func _commit_reserve(st: Dictionary) -> bool:
	var reserve: Array = []
	for c in _with_role(st, "reserve"):
		if c.morale_state == Combat.STEADY:
			reserve.append(c)
	if reserve.is_empty():
		return false
	var line := _with_role(st, "line")
	var gone = null
	var pressed = null
	for c in line:
		if c.morale_state >= Combat.RETREATING or combat.brigade_of(c).broken:
			gone = c
		elif c.blocked and c.under_fire and c.morale_state >= Combat.SHAKEN:
			pressed = c
	if gone == null and pressed == null:
		return false
	var cmd: Dictionary = st["cmd"]
	var going: Array = reserve
	if not _bold(cmd):                                  # one body of the reserve at a time
		going = []
		for c in reserve:
			if st["part_of"].get(c, -1) == st["part_of"].get(reserve[0], -2) or c == reserve[0]:
				going.append(c)
	var at: Vector2 = st["slots"].get(gone, st["target"]) if gone != null else pressed.center
	var stance := "attack" if str(st["task"]) == "attack" or _bold(cmd) else "advance"
	for i in going.size():
		var c = going[i]
		st["roles"][c] = "line"
		st["slots"][c] = at
		_send(st, c, at + _right_of(st["dir"]) * float(i) * (_width(c) + LINE_GAP), stance)
	var cause := "%s has been driven back" % gone.info["name"] if gone != null else "%s is hard pressed" % pressed.info["name"]
	_note(st, "%s near %s: commits the reserve (%s)%s." % [cause, _near_name(at), _names(going),
		"" if going.size() == reserve.size() else ", keeping the rest of it in hand"])
	_report(st, _mid(line), "%s near %s. I am putting in my reserve, %s." % [cause, _near_name(at), _names(going)])
	return true


## An enemy seen off to a flank or behind, whom nobody else is facing.
func _flank(st: Dictionary, contacts: Array) -> bool:
	var units: Array = st["roles"].keys()
	var fighting: Array = []
	for c in units:
		if st["roles"][c] != "staff":
			fighting.append(c)
	var mid := _mid(fighting)
	var dir: Vector2 = st["dir"]
	var right := _right_of(dir)
	var mine: String = Combat.camp(str(units[0].info["side"]))
	if game.game_seconds - float(st["flags"].get("flank_at", -INF)) < FLANK_EVERY:
		return false
	for k in contacts:
		if not k["formed"] or float(k["men"]) < float(FLANK_MEN) or game.game_seconds - float(k["seen"]) > FRESH:
			continue
		if st["flags"].has("flank%d" % int(k["uid"])):
			continue
		var rel: Vector2 = k["at"] - mid
		var dist := rel.length()
		if dist > FLANK_REACH or rel.dot(dir) > dist * 0.5:
			continue                                # in front: the line deals with him
		if dist > FLANK_NEAR and not k.get("closing", false):
			continue                                # standing off at a distance: no threat yet
		if absf(rel.dot(right)) < float(st["half"]) and rel.dot(dir) > 0.0:
			continue
		if k["at"].distance_to(st["target"]) <= NEAR_OBJECTIVE:
			continue                                # he is the objective's garrison, not a new threat
		var covered := false
		for f in game.counters:
			if f.active and f.kind != "hq" and not st["roles"].has(f) and Combat.camp(str(f.info["side"])) == mine \
					and f.morale_state < Combat.RETREATING and f.center.distance_to(k["at"]) <= NEIGHBOUR_COVERS:
				covered = true
		var faced := false
		for c in fighting:
			if c.blocked and c.center.distance_to(k["at"]) <= 8.0:
				faced = true
		if covered or faced:
			continue
		st["flags"]["flank%d" % int(k["uid"])] = true
		st["flags"]["flank_at"] = game.game_seconds
		var where := "right" if rel.dot(right) > 0.0 else "left"
		if rel.dot(dir) < -dist * 0.7:
			where = "rear"
		var what := "about %s %s" % [_thousands(float(k["men"])), {"infantry": "infantry", "cavalry": "cavalry", "artillery": "men with guns"}.get(k["kind"], "men")]
		var seen_at := "on my %s near %s" % ["%s flank" % where if where != "rear" else "rear", _near_name(k["at"])]
		if not _free(st):
			_note(st, "enemy (%s) %s. Tied by a level %d order and no man to act unasked: reports and carries on." % [what, seen_at, int(st["level"])])
			_report(st, mid, "The enemy, %s, has appeared %s. I carry on as ordered and ask for instructions." % [what, seen_at])
			return true
		var pick = null
		for c in _with_role(st, "reserve"):
			if c.morale_state == Combat.STEADY and (pick == null or c.center.distance_to(k["at"]) < pick.center.distance_to(k["at"])):
				pick = c
		if pick == null:
			for c in _with_role(st, "line"):
				if c.morale_state == Combat.STEADY and not c.blocked and not c.in_melee and not c.firing \
						and (pick == null or c.center.distance_to(k["at"]) < pick.center.distance_to(k["at"])):
					pick = c
		if pick == null:
			_note(st, "enemy (%s) %s, and nothing in hand to meet him: reports." % [what, seen_at])
			_report(st, mid, "The enemy, %s, has appeared %s. All my troops are engaged and I have nothing to meet him with." % [what, seen_at])
			return true
		var gap: Vector2 = k["at"] - pick.center
		var stand: Vector2 = k["at"] - gap.normalized() * minf(8.0, gap.length() * 0.5)
		st["roles"][pick] = "guard"
		_send(st, pick, stand, "advance")
		var gun = null
		for c in _with_role(st, "guns"):
			if not c.firing and not c.limbered and (gun == null or c.center.distance_to(k["at"]) < gun.center.distance_to(k["at"])):
				gun = c
		if gun != null:
			var site := _site_against(k["at"], gap.normalized(), 2.0, [], contacts)
			if site != Vector2.INF:
				_send(st, gun, site, "advance")
		_note(st, "enemy (%s) %s, nobody facing him: turns %s%s to meet him; the rest carry on." % [what, seen_at, pick.info["name"],
			" and %s" % gun.info["name"] if gun != null else ""])
		_report(st, mid, "The enemy, %s, has appeared %s. I have turned %s to face him and carry on with the rest." % [what, seen_at, pick.info["name"]])
		return true
	return false


## Before he closes with an objective he is to attack, the commander counts what he knows
## to be holding it. A bold man counts low and a careful one high.
func _weigh(st: Dictionary, contacts: Array) -> bool:
	if str(st["task"]) != "attack" or st["flags"].has("weighed") or st["flags"].has("waiting"):
		return false
	var line := _with_role(st, "line")
	if line.is_empty() or game._forbids_attack(st["mission_of"][line[0]]):
		return false
	var target: Vector2 = st["target"]
	var mid := _mid(line)
	var away := mid.distance_to(target)
	if away < 5.0:
		return false
	var holding: Array = []
	var in_way := false
	if away <= WEIGH_FROM:
		holding = _around(contacts, target, NEAR_OBJECTIVE)
	else:
		# Still far from the objective: the enemy across his road is weighed in the same way,
		# so that he does not walk into a stronger force because it is not the one he was sent against.
		if game.game_seconds - float(st["flags"].get("way", -INF)) < WAY_AGAIN:
			return false
		var on: Vector2 = (target - mid).normalized()
		for k in contacts:
			var along: float = (k["at"] - mid).dot(on)
			if k["formed"] and game.game_seconds - float(k["seen"]) <= FRESH and along > 0.0 and along <= WAY_AHEAD \
					and k["at"].distance_to(mid + on * along) <= WAY_SIDE:
				holding.append(k)
		in_way = true
	if holding.is_empty():
		return false
	for c in line:
		if c.in_melee:
			return false
	var cmd: Dictionary = st["cmd"]
	var own := 0.0
	for c in line + _with_role(st, "reserve"):
		if c.morale_state == Combat.STEADY:
			own += float(c.men)
	var counted := _men(holding) * (1.25 if _wary(cmd) and _rated(cmd, "caution") >= 7 else (0.8 if _bold(cmd) else 1.0))
	var cover: bool = combat._in_wood(_centre(holding)) or combat._in_village(_centre(holding))
	var odds := own / maxf(1.0, counted * (COVER_COUNTS if cover else 1.0))
	var place := _near_name(_centre(holding) if in_way else target)
	var says := "about %s of the enemy%s %s %s" % [_thousands(_men(holding)), " under cover" if cover else "", "across his road at" if in_way else "at", place]
	if in_way:
		st["flags"]["way"] = game.game_seconds
		if odds >= WEIGH_ODDS or not _free(st) or (_bold(cmd) and odds >= BOLD_ODDS):
			_note(st, "%s; odds %.1f to 1: goes on." % [says, odds])
			return false
		st["flags"]["waiting"] = game.game_seconds
		st["wait_at"] = _centre(holding)
		_wait(st, true)
		for c in line:
			c.halt()
		_note(st, "%s; odds %.1f to 1, short of %.1f. Halts, guns in action, and asks for support." % [says, odds, WEIGH_ODDS])
		_report(st, mid, "I find about %s of the enemy across my road at %s, more than I can drive off alone. I have halted with my guns in action and ask for support." % [
			_thousands(_men(holding)), place], "support")
		return true
	if odds >= WEIGH_ODDS:
		st["flags"]["weighed"] = true
		_note(st, "%s; counts his own odds at %.1f to 1: attacks as planned." % [says, odds])
		return false
	if not _free(st):
		st["flags"]["weighed"] = true
		_note(st, "%s; odds %.1f to 1, short of %.1f. A level %d order: attacks as ordered and says so." % [says, odds, WEIGH_ODDS, int(st["level"])])
		_report(st, mid, "I find %s. I attack as ordered." % says)
		return true
	# Go round him, if a flank of his is open and the commander has the skill to see it.
	var dir: Vector2 = st["dir"]
	var right := _right_of(dir)
	if _rated(cmd, "skill") >= 6 and line.size() >= 2:
		var lo = null
		var hi = null
		for k in holding:
			var lat: float = (k["at"] - target).dot(right)
			if lo == null or lat < (lo["at"] - target).dot(right):
				lo = k
			if hi == null or lat > (hi["at"] - target).dot(right):
				hi = k
		var open: Array = []
		for pair in [[-1.0, lo], [1.0, hi]]:
			var end: Dictionary = pair[1]
			var beyond := 0
			for k in contacts:
				if k["formed"] and not holding.has(k) and k["at"].distance_to(end["at"]) <= 12.0 \
						and (k["at"] - end["at"]).dot(right) * float(pair[0]) > 0.0:
					beyond += 1
			if beyond == 0:
				open.append(pair)
		if not open.is_empty():
			var choice: Array = open[0]
			if open.size() == 2 and (mid - target).dot(right) > 0.0:
				choice = open[1]                        # both open: the one on his own side of the objective
			var side: float = choice[0]
			var end: Dictionary = choice[1]
			var fix = line[0]
			for c in line:
				if (c.center - target).dot(right) * side < (fix.center - target).dot(right) * side:
					fix = c                             # the brigade furthest from the open flank holds him in front
			var going: Array = []
			for c in line:
				if c != fix:
					going.append(c)
			st["flags"]["weighed"] = true
			_send(st, fix, st["slots"].get(fix, target), "advance")
			for i in going.size():
				var c = going[i]
				_send(st, c, end["at"] + right * side * (2.0 + float(i) * 3.0), "attack")
				c.via = end["at"] + right * side * (8.0 + float(i) * 3.0) - dir * 4.0
				st["slots"][c] = end["at"]
			var flank_word := "right" if side < 0.0 else "left"   # the enemy's flank, as he faces us
			_note(st, "%s; odds %.1f to 1, short of %.1f. His %s is open: %s holds him in front, %s goes round by %s." % [
				says, odds, WEIGH_ODDS, flank_word, fix.info["name"], _names(going), _near_name(going[0].via)])
			_report(st, mid, "I find %s, too strong to take from the front. I hold him there with %s and take %s round his %s flank." % [
				says, fix.info["name"], _names(going), flank_word])
			return true
	# Too strong to take from the front and no way round: he does not throw his command at it.
	# He closes up, brings his guns into action and holds the enemy there while he asks for
	# support, which is the period's rule for a force that meets more than it can beat
	# ("advanced guard fixes with guns while the main body deploys; frontal fixing attack plus
	# flank attack by a neighbour", research/opponent-ai-design.md). Only a bold man who still
	# counts the fight about even goes in at once. (The even-odds mark is a guess.)
	if not _bold(cmd) or odds < BOLD_ODDS:
		st["flags"]["waiting"] = game.game_seconds
		_wait(st, true)
		for c in line:
			if c.center.distance_to(target) > WAIT_BACK:
				_send(st, c, st["slots"].get(c, target) - dir * WAIT_BACK, "advance")
			else:
				c.halt()
		_note(st, "%s; odds %.1f to 1, short of %.1f, no open flank seen. Halts %d m short, guns in action, and asks for support." % [
			says, odds, WEIGH_ODDS, int(WAIT_BACK * 100.0)])
		_report(st, mid, "I find %s. I have halted short of it with my guns in action and ask for support before I attack." % says, "support")
		return true
	st["flags"]["weighed"] = true
	_note(st, "%s; odds %.1f to 1, short of %.1f, no open flank seen. He thinks it near enough an even fight and attacks at once." % [says, odds, WEIGH_ODDS])
	_report(st, mid, "I find %s. I attack at once." % says)
	return true


## A commander who halted for support goes in when the odds have come right, when the enemy
## is no longer seen there, or when he has waited an hour.
func _wait_over(st: Dictionary, contacts: Array) -> bool:
	if not st["flags"].has("waiting"):
		return false
	var line := _with_role(st, "line")
	var target: Vector2 = st.get("wait_at", st["target"])   # the objective, or the enemy across his road
	var holding := _around(contacts, target, NEAR_OBJECTIVE)
	var fresh := _around(known(str(st["key"]), FRESH), target, NEAR_OBJECTIVE)
	var own := 0.0
	for c in line + _with_role(st, "reserve"):
		if c.morale_state == Combat.STEADY:
			own += float(c.men)
	var mine: String = Combat.camp(str(line[0].info["side"])) if not line.is_empty() else ""
	for f in game.counters:                             # support that has come up beside him
		if f.active and f.kind == "infantry" and not st["roles"].has(f) and Combat.camp(str(f.info["side"])) == mine \
				and f.morale_state == Combat.STEADY and f.center.distance_to(target) <= WEIGH_FROM:
			own += float(f.men)
	var cover: bool = not holding.is_empty() and (combat._in_wood(_centre(holding)) or combat._in_village(_centre(holding)))
	var odds := own / maxf(1.0, _men(holding) * 1.25 * (COVER_COUNTS if cover else 1.0))
	var why := ""
	if fresh.is_empty():
		why = "the enemy is no longer seen at %s" % _near_name(target)
	elif odds >= WEIGH_ODDS:
		why = "with the support now up the odds are %.1f to 1" % odds
	elif game.game_seconds - float(st["flags"]["waiting"]) >= WAIT_LONGEST:
		if _bold(st["cmd"]):
			why = "he has waited an hour and will wait no longer"
		elif not line.is_empty():
			# Anyone else holds on in front of the enemy and asks again.
			st["flags"]["waiting"] = game.game_seconds
			_note(st, "an hour gone and no support: still holds the enemy in front at %s and asks again." % _near_name(target))
			_report(st, _mid(line), "I still hold the enemy in front at %s with my guns in action. He is too strong for me to attack alone, and I ask again for support." % _near_name(target), "support")
	if why == "" or line.is_empty():
		return false
	st["flags"].erase("waiting")
	if st.has("wait_at"):
		st.erase("wait_at")                             # the objective itself is still to be weighed when he nears it
		st["flags"]["way"] = game.game_seconds
		target = st["target"]
	else:
		st["flags"]["weighed"] = true
	_wait(st, false)
	for c in line:
		if c.morale_state == Combat.STEADY:
			_send(st, c, st["slots"].get(c, target), "attack")
	_note(st, "%s: attacks." % why)
	_report(st, _mid(line), "I now attack %s." % _near_name(target))
	return true


## Half the infantry shaken or worse, a fifth of the men gone, no reserve, the enemy close.
func _spent(st: Dictionary, _contacts: Array) -> bool:
	if st["flags"].has("spent"):
		return false
	for c in _with_role(st, "reserve"):
		if c.morale_state == Combat.STEADY:
			return false
	var line := _with_role(st, "line") + _with_role(st, "guard")
	if line.is_empty():
		return false
	var men := 0.0
	var start := 0.0
	var bad := 0.0
	for c in line:
		men += float(c.men)
		start += float(c.men_start)
		if c.morale_state >= Combat.SHAKEN or combat.brigade_of(c).broken:
			bad += float(c.men)
	if start <= 0.0 or bad / maxf(1.0, men) < SPENT_SHARE or 1.0 - men / start < SPENT_LOSS:
		return false
	var mid := _mid(line)
	if _around(known(str(st["key"]), FRESH), mid, 10.0).is_empty():
		return false
	st["flags"]["spent"] = true
	st["flags"].erase("waiting")
	_wait(st, false)
	var lost := "I have lost about %s men and more than half my infantry is shaken" % _thousands(start - men)
	if _free(st) or _rated(st["cmd"], "caution") >= 7:
		var dir: Vector2 = st["dir"]
		var back := mid - dir * RALLY_BACK
		for c in st["roles"]:
			if st["roles"][c] == "staff" or c.morale_state >= Combat.RETREATING:
				continue
			_send(st, c, back + (c.center - mid), "advance")
			c.withdrawing = true
		st["face"] = dir
		_note(st, "the command is spent (%d%% lost, %d%% of the infantry shaken, no reserve): breaks off towards %s to re-form." % [
			int((1.0 - men / start) * 100.0), int(bad / maxf(1.0, men) * 100.0), _near_name(back)])
		_report(st, mid, "%s. I am breaking off and falling back towards %s to re-form." % [lost, _near_name(back)], "spent")
	else:
		_note(st, "the command is spent (%d%% lost, %d%% shaken, no reserve). Ordered to the letter: holds on and asks for help." % [
			int((1.0 - men / start) * 100.0), int(bad / maxf(1.0, men) * 100.0)])
		_report(st, mid, "%s. I hold on as ordered, but I cannot do so long without support." % lost, "spent")
	return true


## A battery standing idle with an enemy known but out of its sight or reach is moved to
## where it can fire on him. No report: this is the commander's daily work.
func _guns(st: Dictionary, contacts: Array) -> void:
	var now: float = game.game_seconds
	for c in _with_role(st, "guns"):
		if c.has_order or c.firing or c.limbered or c.blocked or c.morale_state != Combat.STEADY:
			continue
		if now - float(st["flags"].get("gun%d" % c.uid, -INF)) < 900.0:
			continue
		var near = null
		for k in contacts:
			if k["formed"] and now - float(k["seen"]) <= FRESH and (near == null or c.center.distance_to(k["at"]) < c.center.distance_to(near["at"])):
				near = k
		if near == null or c.center.distance_to(near["at"]) > 40.0:
			continue
		var reach: float = float(c.gun_rating["effective_m"]) / 100.0
		if c.center.distance_to(near["at"]) <= reach and combat.line_of_sight(c.center, near["at"]):
			continue
		var others: Array = []
		for o in _with_role(st, "guns"):
			if o != c:
				others.append(o.order_target if o.has_order else o.center)
		var dir: Vector2 = (near["at"] - c.center).normalized()
		var site := _site_against(near["at"], dir, 0.0, others, contacts)
		st["flags"]["gun%d" % c.uid] = now
		if site == Vector2.INF or site.distance_to(c.center) < 2.0:
			continue
		_send(st, c, site, "advance")
		_note(st, "%s has nothing in sight or reach: moves to %s (%d m) to fire on the enemy near %s." % [
			c.info["name"], _near_name(site), int(terrain.metres_at(site.x, site.y)), _near_name(near["at"])])
