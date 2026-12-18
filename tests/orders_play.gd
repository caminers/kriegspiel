extends SceneTree
## Free-text orders in play: each rule agreed in the design is staged and checked.
## Steps, limits and a reserve; limits that hold troops back; misreads that get a place,
## a clause or the scale wrong; character filling the gap in a vague order; a question that
## goes unanswered; a counter-order; a courier recalled on the road.
##   godot --headless --path . --script res://tests/orders_play.gd

var game = null
var frame := 0
var failures := 0


func _initialize() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)


func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func unit(name: String):
	for c in game.counters:
		if c.info["name"] == name and c.parent_counter == null:
			return c
	return null


## Write an order to the unit as the player would, and return it ready to ride.
func write(to, text: String) -> Dictionary:
	game._close_order_panel()
	game._select(to)
	game._open_order_panel(text)
	if game.order_parse["blocked"]:
		print("    BLOCKED: " + str(game.order_parse["readback"]))
	return game._compose_order()


## Have the commander act on it at once, obeying to the letter, with no dice.
func obey(o: Dictionary, response: String = "comply") -> Dictionary:
	var result := {"understood": true, "response": response, "delay_min": 0.0, "explain": ""}
	result["plan"] = game._plan_from(o)
	game._execute(o, result)
	return result


func run(minutes: float) -> void:
	game.paused = false
	game.rate_index = 2
	for i in int(minutes * 10.0):
		game._process(0.1)                          # 6 seconds of battle a call
	game.paused = true


## Where a named village or wood lies on the map, in world units.
func _place(place_name: String) -> Vector2:
	for p in game.scenario["places"] + game.scenario["woods"]:
		if p["name"] == place_name:
			return Vector2(float(p["at"][0]) * 10.0, game.terrain.size.y - float(p["at"][1]) * 10.0)
	push_error("no place called " + place_name)
	return Vector2.ZERO



func _process(_delta: float) -> bool:
	frame += 1
	if frame < 3:
		return false
	var H: float = game.terrain.size.y

	print("Steps, a reserve and a limit (Example 2)")
	var b14 = unit("14th Brigade")
	var o := write(b14, "March through Benatek, form up south of the village, and attack the north edge of the Swiepwald with two battalions. Keep the rest in reserve behind Benatek. Do not go beyond the southern edge of the wood.")
	obey(o)
	var m = game._mission_for(str(o["key"]))
	check(not b14.active and b14.sub_counters.size() == 6, "the brigade deploys its six battalions")
	check(m != null and m["main"].size() == 2 and m["reserve"].size() == 4, "two battalions go forward, four are kept in reserve")
	check(m != null and m["plan"]["steps"].size() == 3 and int(m["step"]) == 0, "three steps, starting with the first")
	run(150.0)
	var benatek := _place("Benatek")
	var wood_ry := 0.0
	for w in game.scenario["woods"]:
		if w["name"] == "Swiepwald":
			wood_ry = float(w["radius_km"][1]) * 10.0
	var wood_n := _place("Swiepwald") + Vector2(0.0, -wood_ry)
	var wood_s := _place("Swiepwald") + Vector2(0.0, wood_ry)
	var near_wood := 0
	var past := 0
	for c in m["main"]:
		if is_instance_valid(c) and c.center.distance_to(wood_n) < 8.0:
			near_wood += 1
		if is_instance_valid(c) and c.center.y > wood_s.y + 1.0:
			past += 1
	var held := 0
	for c in m["reserve"]:
		if is_instance_valid(c) and c.center.distance_to(benatek) < 12.0:
			held += 1
	check(int(m["step"]) >= 2, "the steps were taken in turn")
	check(near_wood >= 1, "the attacking battalions reached the north edge of the wood")
	check(past == 0, "nobody went beyond the southern edge")
	check(held >= 3, "the reserve stands behind Benatek")

	print("\nA limit holds the troops back")
	var b15 = unit("15th Brigade")
	o = write(b15, "Attack Chlum. Do not go beyond Sadowa.")
	obey(o, "exceed")
	m = game._mission_for(str(o["key"]))
	var sadowa := _place("Sadowa")
	var d: Vector2 = (sadowa - m["origin"]).normalized()
	var over := 0.0
	for c in m["moving"]:
		over = maxf(over, (c.order_target - sadowa).dot(d))
	check(over <= 0.01, "even a commander who exceeds his orders is given a target no further than Sadowa")
	o = write(b15, "Do not attack.")
	obey(o)
	var stances_ok := true
	for c in m["moving"]:
		if c.stance == "attack":
			stances_ok = false
	check(game._mission_for(str(o["key"])) == m and m["plan"]["limits"].size() == 2 and stances_ok, "a later \"Do not attack\" is added to the same order, and the assault is off")

	print("\nMisreads get something in the order wrong")
	var b13 = unit("13th Brigade")
	o = write(b13, "March through Benatek and attack the north edge of the Swiepwald with two battalions. Keep the rest in reserve behind Benatek. Do not go beyond Cistowes.")
	var seen := {}
	for seed_value in 60:
		game.command.rng.seed = seed_value
		var plan: Dictionary = game._plan_from(o)
		var note: String = game._misread(plan)
		var kind := note.get_slice(":", 0)
		if not seen.has(kind):
			seen[kind] = note
	for k in seen:
		print("    " + str(seen[k]))
	check(seen.has("Misread, wrong place"), "wrong place")
	check(seen.has("Misread, dropped clause"), "dropped clause")
	check(seen.has("Misread, wrong scale"), "wrong scale")

	print("\nCharacter fills the gap in a vague order (Example 3)")
	var d8 = unit("15th Brigade")
	game._close_order_panel()
	game._select(d8)
	game._open_order_panel("To Horn: Support Fransecky.")
	o = game._compose_order()
	o["to"] = o["to"].duplicate()
	o["to"]["aggression"] = 8
	o["to"]["caution"] = 3
	var plan: Dictionary = game._plan_from(o)
	print("    " + str(plan["notes"]))
	check(plan["steps"][0]["task"] == "attack", "an aggressive commander joins the fight")
	o["to"]["aggression"] = 4
	o["to"]["caution"] = 8
	plan = game._plan_from(o)
	print("    " + str(plan["notes"]))
	check(plan["steps"][0]["task"] == "advance" and plan["steps"][0]["partial"], "a cautious one sends part of his force")
	o["to"]["caution"] = 4
	plan = game._plan_from(o)
	print("    " + str(plan["notes"]))
	check(plan["steps"][0]["task"] == "advance" and not plan["steps"][0]["partial"], "the others move up behind him")
	o["skipped"] = 1
	print("    " + game._question(o, plan))
	check(game._question(o, plan).contains("not through my superior"), "bypassed, he asks whether to act on it at all")
	o["skipped"] = 0
	print("    " + game._question(o, plan))
	check(game._question(o, plan).contains("join Fransecky"), "a commander who asks, asks the right question")

	print("\nA question that is never answered")
	var b5 = unit("5th Brigade")
	o = write(b5, "Take Mokrowous.")
	var result := {"understood": true, "response": "query", "delay_min": 5.0, "explain": "", "plan": game._plan_from(o)}
	game.queries[o["key"]] = {"order": o, "result": result, "question": "test", "deadline": game.game_seconds + 600.0}
	game._close_order_panel()
	game._select(b5)
	game._open_order_panel("Confirmed")
	check(not game.order_parse["blocked"] and str(game.order_parse["readback"]).contains("Confirm the order"), "\"Confirmed\" sends the same order again")
	game._close_order_panel()
	check(not b5.has_order, "he waits where he is while his question is out")
	run(12.0)
	check(not game.queries.has(o["key"]) and b5.has_order and b5.stance == "attack", "with no answer he acts on his own reading")

	print("\nOrder, counter-order, disorder (Example 6)")
	var b6 = unit("6th Brigade")
	o = write(b6, "Attack Dohalitz.")
	obey(o)
	run(5.0)
	var o2 := write(b6, "Halt, hold the Bistritz bridge instead.")
	game._deliver(o2, b6.center)
	var res2 = null
	for ex in game.pending:
		if ex["order"] == o2:
			res2 = ex["result"]
	if res2 == null and game.queries.has(o2["key"]):
		res2 = game.queries[o2["key"]]["result"]
	check(res2 != null and res2.get("counter", false), "a change of orders within the hour is slower")
	check(b6.has_order and b6.order_target.distance_to(_place("Dohalitz")) < 12.0, "until the new order takes effect he carries on with the old one")
	if res2 != null:
		res2["response"] = "comply"
		game.queries.erase(o2["key"])
		game.pending = game.pending.filter(func(ex): return ex["order"] != o2)
		game._execute(o2, res2)
		check(b6.disordered, "and his troops are disordered by it")
		check(game._mission_for(str(o2["key"]))["order"] == o2, "the new order has replaced the old")

	print("\nA courier recalled on the road")
	var far = unit("21st Brigade")
	if far == null:
		for c in game.counters:
			if c.kind == "infantry" and c.info["side"] == "prussia" and c.center.distance_to(game.seat_hq["prussia"].center) > 80.0:
				far = c
				break
	var before: int = game.pending.size()
	var sent := false
	for tries in 6:
		write(far, "Attack Chlum.")
		game._send_order()
		if game.couriers.size() > 0:
			sent = true
			break
	check(sent, "the courier sets out")
	run(3.0)
	game._recall_courier()
	run(40.0)
	var told := false
	for msg in game.messages:
		if str(msg["text"]).contains("has been recalled"):
			told = true
	check(game.couriers.is_empty() and told and not far.has_order, "the fast rider catches him and the order is never delivered")

	print("\nPassing an order down (Example 7)")
	var first_army = unit("5th Brigade")
	game._close_order_panel()
	game._select(first_army)
	game._open_order_panel("To Prince Friedrich Karl: First Army will cross the Bistritz at Sadowa and pin the Austrian centre. Do not push beyond the Holawald.")
	o = game._compose_order()
	check(not game.order_parse["blocked"] and o["label"] == "First Army", "addressed to First Army")
	var notes_before: int = game.messages.size()
	obey(o)
	var kids: Array = game._missions_for(str(o["key"]))
	var told_down := 0
	for i in range(notes_before, game.messages.size()):
		var line: String = game.messages[i]["text"]
		if is_inf(float(game.messages[i]["visible_at"])) and (line.contains("passes the order down") or line.begins_with("  ")):
			print("    [umpire] " + line)
			told_down += 1
		else:
			check(false, "the player should see none of this: " + line)
	check(kids.size() >= 4, "each corps gets its own version (%d of them)" % kids.size())
	check(told_down == kids.size() + 1, "the rewritten orders are in the umpire's notes only, one line each")
	run(45.0)
	var moving := 0
	for km in kids:
		for c in km["moving"]:
			if is_instance_valid(c) and c.has_order:
				moving += 1
	check(moving > 0, "the corps are on the march")

	print("\nSkipping the chain (Example 8)")
	game._close_order_panel()
	game._select(unit("13th Brigade"))
	game._open_order_panel("Attack Cistowes.")
	print("    " + str(game.order_readback.text).get_slice("\n", game.order_readback.text.get_slice_count("\n") - 1))
	print("    [ ] " + game.order_copies.text)
	check(game.order_copies.visible and game.order_copies.text.contains("Fransecky") and game.order_copies.text.contains("Friedrich Karl"), "the read-back warns who is bypassed and offers copies")
	o = game._compose_order()
	check(o["copied"] and int(o["skipped"]) == 0, "with copies he has no cause to wonder")
	game.order_copies.button_pressed = false
	o = game._compose_order()
	check(not o["copied"] and int(o["skipped"]) == 2, "without them two commanders are bypassed")
	game.order_copies.button_pressed = true

	print("\nReports (Example 10)")
	game._close_order_panel()
	game._select(unit("7th Division troops"))
	game.scope = 1
	game._refresh_group()
	game._open_order_panel("Report your situation.")
	check(not game.order_parse["blocked"], "\"Report your situation\" can be sent")
	o = game._compose_order()
	var n0: int = game.messages.size()
	game._deliver(o, unit("7th Division troops").center)
	var got := ""
	for i in range(n0, game.messages.size()):
		if str(game.messages[i]["text"]).contains(", written "):
			got = game.messages[i]["text"]
			check(float(game.messages[i]["visible_at"]) > game.game_seconds, "it rides back by courier")
	print("    " + got)
	check(got.begins_with("Fransecky to Royal Headquarters, written"), "the report is in his voice and timed")
	var routine := 0
	var done_reports := 0
	var met := 0
	for msg in game.messages:
		var line: String = msg["text"]
		if not is_inf(float(msg["visible_at"])) and line.contains(", written "):
			routine += 1
			if line.contains("Your order is carried out"):
				done_reports += 1
			if line.contains("I have met the enemy"):
				met += 1
				if met == 1:
					print("    " + line)
	print("    %d reports so far: %d on meeting the enemy, %d on orders carried out" % [routine, met, done_reports])
	check(done_reports >= 1, "a commander reports when his order is carried out")
	check(met >= 1, "and when he meets the enemy")
	var single := 0
	for msg in game.messages:
		# A commander's own report may say that a brigade of his is shaken; that is the channel.
		if not is_inf(float(msg["visible_at"])) and str(msg["text"]).contains("is shaken") and not str(msg["text"]).contains(", written "):
			single += 1
	check(single == 0, "single units being shaken no longer come to the player one by one")

	print("\nFAILURES: %d" % failures)
	return true
