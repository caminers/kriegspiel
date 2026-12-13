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
	var benatek := Vector2(145.0, H - 149.0)
	var wood_n := Vector2(152.0, H - 138.0 - 7.0)
	var wood_s := Vector2(152.0, H - 138.0 + 7.0)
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
	var sadowa := Vector2(135.0, H - 125.0)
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
	check(b6.has_order and b6.order_target.distance_to(Vector2(134.0, H - 113.0)) < 12.0, "until the new order takes effect he carries on with the old one")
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

	print("\nFAILURES: %d" % failures)
	return true
