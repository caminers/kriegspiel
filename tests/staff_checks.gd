extends SceneTree
## The staff at a headquarters (scripts/staff.gd): each thing it does is staged and checked.
## A division given an order sets its line, reserve, guns and cavalry; then it thinks again as
## its own troops report: reserve in, a flank met, a strong objective weighed three ways by
## three characters, a spent command broken off. With the staffs off, orders are carried out
## exactly as before.
##   godot --headless --path . --script res://tests/staff_checks.gd

var game = null
var frame := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func fresh(side: String = "prussia", staff_on: bool = true) -> void:
	if game != null:
		root.remove_child(game)
		game.free()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.player_side = side
	game.staff_on = staff_on
	game.command.rng.seed = 7
	# Subordinates may misread an order passed down to them (a rule of its own, checked in
	# orders_play.gd). Here every one of them is to have understood.
	for side_name in game.command.nations:
		game.command.nations[side_name]["understanding_mod"] = 12


func unit(name: String, formation: String = ""):
	for c in game.counters:
		if c.info["name"] == name and c.parent_counter == null and (formation == "" or str(c.path).contains(formation)):
			return c
	return null


func place(place_name: String) -> Vector2:
	for p in game.scenario["places"] + game.scenario["woods"]:
		if p["name"] == place_name:
			return Vector2(float(p["at"][0]) * 10.0, game.terrain.size.y - float(p["at"][1]) * 10.0)
	push_error("no place called " + place_name)
	return Vector2.ZERO


func put(c, at: Vector2, bearing: float = -1.0) -> void:
	c.center = at
	if bearing >= 0.0:
		c.bearing = bearing
	c.halt()


## Write an order to the formation the unit belongs to, as the player would.
func write(to, text: String, level: int = 0, traits: Dictionary = {}) -> Dictionary:
	game._close_order_panel()
	game._select(to)
	game.scope = 1
	game._refresh_group()
	game._open_order_panel(text)
	if game.order_parse["blocked"]:
		print("    BLOCKED: " + str(game.order_parse["readback"]))
	var o: Dictionary = game._compose_order()
	if level > 0:
		o["level"] = level
	o["to"] = o["to"].duplicate()
	for k in traits:
		o["to"][k] = traits[k]
	return o


func obey(o: Dictionary) -> void:
	var result := {"understood": true, "response": "comply", "delay_min": 0.0, "explain": ""}
	result["plan"] = game._plan_from(o)
	game._execute(o, result)
	for m in game.missions:                             # no waiting for each brigadier to get moving
		m["start_at"] = game.game_seconds
	game._tick_missions()


func run(minutes: float) -> void:
	game.paused = false
	game.rate_index = 2
	for i in int(minutes * 10.0):
		game._process(0.1)                              # 6 seconds of battle a call
	game.paused = true


func state(o: Dictionary) -> Dictionary:
	return game.staff.states.get(str(o["key"]), {})


func with_role(st: Dictionary, role: String) -> Array:
	var out: Array = []
	for c in st.get("roles", {}):
		if st["roles"][c] == role:
			out.append(c)
	return out


func said(from: int) -> String:
	var lines := PackedStringArray()
	for i in range(from, game.staff.log.size()):
		lines.append("    > %s: %s" % [game.staff.log[i]["hq"], game.staff.log[i]["text"]])
	return "\n".join(lines)


## Tell the headquarters of an enemy body as if its troops had just seen it.
func sight(o: Dictionary, e, men: float = -1.0) -> void:
	var key := str(o["key"])
	if not game.staff.pictures.has(key):
		game.staff.pictures[key] = {}
	game.staff.pictures[key][e.uid] = {"uid": e.uid, "at": e.center, "seen": game.game_seconds, "known": game.game_seconds,
		"men": men if men > 0.0 else float(e.men), "guns": e.guns, "kind": e.kind, "formed": true}


func reports(from: int) -> String:
	var lines := PackedStringArray()
	for i in range(from, game.messages.size()):
		var text := str(game.messages[i]["text"])
		if not text.begins_with("STAFF") and float(game.messages[i]["visible_at"]) < INF:
			lines.append("    report: " + text)
	return "\n".join(lines)


func _process(_delta: float) -> bool:
	frame += 1
	if frame < 3:
		return false

	print("A division sets its brigades, guns and reserve to the task")
	fresh()
	var b13 = unit("13th Brigade")
	var b14 = unit("14th Brigade")
	var guns7 = unit("7th Division troops")
	var o := write(b13, "Attack Maslowed so that the enemy's right is turned.")
	obey(o)
	var st := state(o)
	print(said(0))
	var maslowed := place("Maslowed")
	check(with_role(st, "line").size() == 2 and with_role(st, "guns").size() == 1, "both brigades in the line, the battery as guns")
	check(b13.order_target.distance_to(b14.order_target) > 5.0 and b13.order_target.distance_to(maslowed) < 8.0,
		"the brigades are to come up side by side on Maslowed, not on top of each other")
	var site: Vector2 = guns7.order_target
	var nearest := INF
	for k in game.staff.known(str(o["key"])):
		nearest = minf(nearest, site.distance_to(k["at"]))
	check(nearest >= 8.0, "the battery's place is out of rifle shot of every enemy the division knows of (nearest %d m)" % int(nearest * 100.0))
	check(site.distance_to(maslowed) <= 22.0, "and within effective range of the village (%d m; in sight of it: %s)" % [int(site.distance_to(maslowed) * 100.0), "yes" if game.combat.line_of_sight(site, maslowed) else "no, no clear ground offers with the enemy so near"])
	check(guns7.stance != "attack" and b13.stance == "attack", "the infantry is to attack; the guns are not sent in to storm")

	print("\nWith the staffs off the same order is carried out as before")
	fresh("prussia", false)
	b13 = unit("13th Brigade")
	guns7 = unit("7th Division troops")
	var was: Vector2 = guns7.center - b13.center
	o = write(b13, "Attack Maslowed so that the enemy's right is turned.")
	obey(o)
	check(game.staff.states.is_empty() and game.staff.log.is_empty(), "no staff takes it up")
	check(guns7.stance == "attack" and guns7.order_target.distance_to(place("Maslowed")) < 12.0, "the battery marches on the village with the rest, as it did")

	print("\nAn Austrian corps told to hold a position: line, reserve, guns on the height, cavalry behind a flank")
	fresh("austria")
	var appiano = unit("Brigade Appiano")
	o = write(appiano, "Hold Chlum.")
	obey(o)
	st = state(o)
	print(said(0))
	var chlum := place("Chlum")
	check(with_role(st, "line").size() >= 2 and with_role(st, "reserve").size() >= 1, "%d brigades in line and %d in reserve" % [with_role(st, "line").size(), with_role(st, "reserve").size()])
	var res = with_role(st, "reserve")[0] if not with_role(st, "reserve").is_empty() else null
	check(res != null and res.order_target.distance_to(chlum) > 6.0, "the reserve stands back from the line")
	var battery = with_role(st, "guns")[0] if not with_role(st, "guns").is_empty() else null
	check(battery != null and battery.order_target.distance_to(chlum) <= 9.0 and not game.combat._in_village(battery.order_target),
		"the corps guns are sited on the position, outside the village")
	check(with_role(st, "cavalry").size() == 1 and with_role(st, "cavalry")[0].order_target.distance_to(chlum) > 6.0, "the cavalry is behind a flank")

	print("\nThe line gives way: the reserve is put in, and the commander says so")
	var from: int = game.staff.log.size()
	var msg_from: int = game.messages.size()
	var failing = with_role(st, "line")[0]
	failing.morale_state = 2                            # retreating
	game.staff._think(st)
	print(said(from))
	print(reports(msg_from))
	check(res != null and st["roles"][res] == "line" and res.has_order, "the reserve brigade is ordered into the line")
	check(reports(msg_from).contains("reserve"), "a report of it is on its way to the sender")

	print("\nAn enemy appears on the flank: a commander with a mission meets him")
	fresh()
	b13 = unit("13th Brigade")
	b14 = unit("14th Brigade")
	var thom = unit("Brigade Thom")
	o = write(b13, "Attack Maslowed so that the enemy's right is turned.")
	obey(o)
	st = state(o)
	var mid7: Vector2 = (b13.center + b14.center) * 0.5
	var right7: Vector2 = Vector2(-st["dir"].y, st["dir"].x)
	put(thom, mid7 + right7 * 7.0)                      # 700 m off the division's right flank, nobody else near
	sight(o, thom)
	from = game.staff.log.size()
	msg_from = game.messages.size()
	game.staff._think(st)
	print(said(from))
	print(reports(msg_from))
	var guard := with_role(st, "guard")
	check(guard.size() == 1 and guard[0].order_target.distance_to(thom.center) < 9.0, "one brigade is turned to face him")
	check(with_role(st, "line").size() == 1 and with_role(st, "line")[0].stance == "attack", "the other carries on with the attack")
	check(reports(msg_from).contains("flank"), "and the sender is told")

	print("\nThe same, under detailed orders and a commander of no great initiative: he reports and carries on")
	fresh()
	b13 = unit("13th Brigade")
	b14 = unit("14th Brigade")
	thom = unit("Brigade Thom")
	o = write(b13, "Attack Maslowed.", 1, {"initiative": 4})
	obey(o)
	st = state(o)
	put(thom, (b13.center + b14.center) * 0.5 + Vector2(-st["dir"].y, st["dir"].x) * 7.0)
	sight(o, thom)
	msg_from = game.messages.size()
	from = game.staff.log.size()
	game.staff._think(st)
	print(said(from))
	print(reports(msg_from))
	check(with_role(st, "guard").is_empty() and with_role(st, "line").size() == 2, "nobody is turned aside")
	check(reports(msg_from).contains("ask for instructions"), "he asks for instructions")

	print("\nThe objective is found strongly held: three characters, and a fighter at two strengths of enemy")
	for who in [
			["a skilful man goes round the open flank", {"skill": 8, "aggression": 5, "caution": 5}, "flank"],
			["a careful man halts and asks for support", {"skill": 4, "aggression": 4, "caution": 8, "traits": []}, "support"],
			["a fighter who finds twice his strength also halts and asks for support", {"skill": 4, "aggression": 8, "caution": 3}, "support"],
			["a fighter who counts the fight about even goes straight in", {"skill": 4, "aggression": 8, "caution": 3}, "at once", "one brigade"]]:
		fresh()
		b13 = unit("13th Brigade")
		b14 = unit("14th Brigade")
		var saffran = unit("Brigade Saffran")
		var wurt = unit("Brigade Württemberg")
		maslowed = place("Maslowed")
		put(saffran, maslowed)
		put(wurt, maslowed + Vector2(6.0, 2.0))
		o = write(b13, "Attack Maslowed so that the enemy's right is turned.", 3, who[1])
		obey(o)
		st = state(o)
		if who.size() >= 4:
			game.staff.pictures[str(o["key"])].clear()  # he knows of the one brigade and no more
		sight(o, saffran)
		if who.size() < 4:
			sight(o, wurt)
		msg_from = game.messages.size()
		from = game.staff.log.size()
		game.staff._think(st)
		print(said(from))
		print(reports(msg_from))
		check(reports(msg_from).contains(str(who[2])), str(who[0]))
		if str(who[2]) == "flank":
			var fixing := 0
			var round := 0
			for c in [b13, b14]:
				if c.stance == "attack" and c.via != null:
					round += 1
				elif c.stance == "advance":
					fixing += 1
			check(fixing == 1 and round == 1, "one brigade holds him in front, the other is sent round")
		if str(who[2]) == "support":
			var waiting := 0
			for m in game.missions:
				if m.get("staff_wait", false):
					waiting += 1
			check(waiting == with_role(st, "line").size() and waiting >= 1, "the order is not reported as carried out while he waits (and, being careful, he had kept %d brigade in reserve)" % with_role(st, "reserve").size())
			game.staff.pictures[str(o["key"])].clear()  # the enemy is seen to have gone
			msg_from = game.messages.size()
			game.staff._think(st)
			print(reports(msg_from))
			check(b13.stance == "attack" and b13.has_order and reports(msg_from).contains("now attack"), "when the enemy is no longer seen there he goes in")

	print("\nA spent command: a commander with a mission breaks off; one under detailed orders holds and says he cannot for long")
	for level in [3, 1]:
		fresh()
		b13 = unit("13th Brigade")
		b14 = unit("14th Brigade")
		thom = unit("Brigade Thom")
		o = write(b13, "Attack Maslowed.", level, {"initiative": 5, "caution": 5})
		obey(o)
		st = state(o)
		for c in [b13, b14]:
			c.men = int(c.men_start * 0.7)
			c.morale_state = 1
		put(thom, (b13.center + b14.center) * 0.5 + st["dir"] * 5.0)
		sight(o, thom)
		st["flags"]["weighed"] = true
		msg_from = game.messages.size()
		from = game.staff.log.size()
		game.staff._think(st)
		print(said(from))
		print(reports(msg_from))
		if level == 3:
			check(b13.withdrawing and b14.withdrawing and reports(msg_from).contains("breaking off"), "level 3: he breaks off to re-form and reports it")
		else:
			check(not b13.withdrawing and reports(msg_from).contains("hold on as ordered"), "level 1: he holds on and asks for support")

	print("\nPlayed through: the 7th Division attacks Maslowed for an hour and a half")
	fresh()
	b13 = unit("13th Brigade")
	o = write(b13, "Attack Maslowed so that the enemy's right is turned.")
	obey(o)
	var draws_before: int = game.command.rng.state
	run(90.0)
	print(said(0))
	check(game.staff.log.size() >= 1, "the staff's decisions are in the log (%d)" % game.staff.log.size())
	var seen: Dictionary = game.staff.pictures.get(str(o["key"]), {})
	var blind := true
	for uid in seen:
		for e in game.counters:
			if e.uid == uid and game.combat.camp(e.info["side"]) == "prussia":
				blind = false
	check(blind, "its picture holds only enemy bodies (%d sighted in the last hour)" % seen.size())

	print("\n%s" % ("ALL STAFF CHECKS PASSED" if failures == 0 else "%d STAFF CHECK(S) FAILED" % failures))
	return true
