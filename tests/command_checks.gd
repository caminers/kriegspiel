extends SceneTree
## The commanders the computer plays above the corps (scripts/high_command.gd), checked in play.
## Three mornings of the battle are run from the opening screen:
##   A  the player is Benedek and gives no order; Moltke and his army commanders think;
##   B  the player is Moltke and orders each army to attack Chlum; Benedek thinks, and the
##      player's own army commanders turn his order into orders for their corps;
##   C  the player is Benedek with the enemy following the record, as before.
##   godot --headless --path . --script res://tests/command_checks.gd

var game = null
var frame := 0
var failures := 0
var stage := 0


func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func begin(seat: String, enemy: String) -> void:
	if game != null:
		root.remove_child(game)
		game.free()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.command.rng.seed = 7
	var ui = game.ui
	for i in ui.seat_list.size():
		if str(ui.seat_list[i]["label"]).contains(seat):
			ui.seat_pick.select(i)
	ui._brief()
	ui.enemy_pick.select(0 if enemy == "thinks" else 1)
	ui._begin()


func order_armies(text: String) -> void:
	var done := {}
	for c in game.counters:
		if c.kind == "infantry" and game.commands(c) and not done.has(str(c.path[0])):
			done[str(c.path[0])] = true
			game._select(c)
			game.scope = c.path.size()
			game._refresh_group()
			game._open_order_panel(text)
			game._send_order()
	game._select(null)


func run(hours: float) -> void:
	game.paused = false
	game.rate_index = 3
	for i in int(hours * 3600.0 / 20.0):
		game._process(20.0 / 300.0)


func said(by: String, word: String) -> Array:
	var out: Array = []
	for l in game.high.log:
		if str(l["hq"]).contains(by) and str(l["text"]).contains(word):
			out.append(l)
	return out


## The most orders any one headquarters wrote to any one subordinate.
func most_orders() -> int:
	var count := {}
	var most := 0
	for l in game.high.log:
		var t := str(l["text"])
		if t.begins_with("orders "):
			var k := str(l["hq"]) + ">" + t.get_slice(" to ", 0)
			count[k] = int(count.get(k, 0)) + 1
			most = maxi(most, int(count[k]))
	return most


func army_to_chlum(army: String) -> float:
	var chlum: Vector2 = game.high._place("Chlum")
	var sum := 0.0
	var n := 0
	for c in game.counters:
		if c.active and c.kind == "infantry" and str(c.path[0]) == army:
			sum += c.center.distance_to(chlum)
			n += 1
	return sum / maxf(1.0, float(n)) / 10.0


func _process(_delta: float) -> bool:
	frame += 1
	if frame < 3:
		return false
	stage += 1
	if stage == 1:
		_moltke_thinks()
	elif stage == 2:
		_benedek_thinks()
	elif stage == 3:
		_record()
	else:
		print("\n%s" % ("ALL COMMAND CHECKS PASSED" if failures == 0 else "%d COMMAND CHECK(S) FAILED" % failures))
		return true
	return false


func _moltke_thinks() -> void:
	print("\nA. The player is Benedek and stands; Moltke and his army commanders think")
	begin("Benedek", "thinks")
	check(game.high != null and game.high.chiefs.has("prussia"), "the Prussian commander-in-chief is played by the computer")
	var first: float = army_to_chlum("First Army")
	var second: float = army_to_chlum("Second Army")
	run(0.25)
	check(said("Moltke", "orders ").size() == 3, "by 08:15 Moltke has written one order to each of his three armies (%d)" % said("Moltke", "orders ").size())
	check(said("Moltke", "without attacking").size() == 1 and str(said("Moltke", "without attacking")[0]["text"]).contains("First Army"),
		"the First Army, which is nearest, is to hold the enemy in front and not attack until the others are up")
	var moved := false
	for c in game.counters:
		if c.kind == "infantry" and c.info["side"] == "prussia" and c.has_order:
			moved = true
	check(not moved, "nothing Prussian moves until an order has reached it: the record no longer moves them")
	run(4.25)
	var fk := said("Friedrich Karl", "takes as his task")
	check(fk.size() == 1 and float(fk[0]["at"]) > game.history.start_seconds() + 300.0,
		"Prince Friedrich Karl takes up his task once, after the rider has come and he has made up his mind (%s)" % (game._clock(fk[0]["at"]) if fk.size() > 0 else "never"))
	var cp := said("Crown Prince Friedrich Wilhelm", "takes as his task")
	check(cp.size() == 1 and fk.size() == 1 and float(cp[0]["at"]) > float(fk[0]["at"]),
		"the Crown Prince, 12 km off, has his later (%s)" % (game._clock(cp[0]["at"]) if cp.size() > 0 else "never"))
	check(said("Friedrich Karl", "orders ").size() >= 4, "Prince Friedrich Karl has written orders to his corps and divisions (%d)" % said("Friedrich Karl", "orders ").size())
	check(said("Friedrich Karl", "in reserve").size() >= 1, "he keeps one formation in reserve")
	check(most_orders() <= 3, "nobody has had more than three orders from his chief in the morning (most: %d)" % most_orders())
	check(army_to_chlum("First Army") < first - 0.5 and army_to_chlum("Second Army") < second - 1.0,
		"both armies have closed on Chlum: First %.1f to %.1f km, Second %.1f to %.1f km" % [first, army_to_chlum("First Army"), second, army_to_chlum("Second Army")])
	var told := 0
	for m in game.messages:
		if float(m["visible_at"]) != INF and (str(m["text"]).begins_with("COMMAND") or str(m["text"]).contains("Moltke")):
			told += 1
	check(told == 0, "the player is told nothing of what passes between the enemy's headquarters (%d lines)" % told)
	var known: Array = game.staff.known("hq:" + str(game.high.hqs.keys()[0]), 3600.0)
	var wrong := 0
	for k in known:
		for e in game.counters:
			if e.uid == k["uid"] and e.info["side"] == "prussia":
				wrong += 1
	check(known.size() > 0 and wrong == 0, "Moltke's picture holds enemy bodies his troops have reported, and only those (%d)" % known.size())
	var weighed := 0
	for l in game.staff.log:
		if str(l["text"]).contains("across his road"):
			weighed += 1
	check(weighed >= 1, "divisions weigh the enemy they find across their road before they go at him (%d times by 12:30)" % weighed)
	check(game.staff.log.size() > 0, "the corps and divisions under them carry the orders out with their own staffs (%d decisions)" % game.staff.log.size())


func _benedek_thinks() -> void:
	print("\nB. The player is Moltke and orders each army on Chlum; Benedek thinks")
	begin("Moltke", "thinks")
	order_armies("Attack Chlum so that the enemy centre is broken.")
	run(4.5)
	var own := said("Crown Prince Friedrich Wilhelm", "takes as his task") + said("Herwarth", "takes as his task") + said("Friedrich Karl", "takes as his task")
	check(own.size() >= 2, "the player's army commanders take his order as their task (%d of 3 by 12:30)" % own.size())
	var heard := 0
	for line in game.report_lines():
		if str(line).contains("I have ordered"):
			heard += 1
	check(heard >= 1, "and report to him what they have ordered (%d reports)" % heard)
	var res := said("Benedek", "In reserve behind")
	check(res.size() == 1, "Benedek names his reserve once the enemy is reported: %s" % (str(res[0]["text"]) if res.size() > 0 else "nothing"))
	var benedek: Dictionary = {}
	for key in game.high.hqs:
		if str(game.high.hqs[key]["cmd"]["name"]) == "Benedek":
			benedek = game.high.hqs[key]
	var reserve: Array = benedek.get("plan", {}).get("reserve", [])
	var pulled := 0
	for l in said("Benedek", "orders "):
		var from_reserve := false
		for key in reserve:
			if str(l["text"]).contains("(%s)" % str(key).get_slice("|", str(key).count("|"))):
				from_reserve = true
		if not from_reserve and not str(l["text"]).contains("withdraw"):
			pulled += 1
	check(pulled == 0, "he takes nothing out of his line to send elsewhere (%d orders to the line, %d in all)" % [pulled, said("Benedek", "orders ").size()])
	check(most_orders() <= 3, "nobody has had more than three orders from his chief in the morning (most: %d)" % most_orders())


func _record() -> void:
	print("\nC. The enemy follows the record")
	begin("Benedek", "record")
	run(1.5)
	check(game.high == null or game.high.chiefs.is_empty(), "no commander-in-chief thinks")
	var ordered := 0
	for c in game.counters:
		if c.kind == "infantry" and c.info["side"] == "prussia" and (c.has_order or c.firing):
			ordered += 1
	check(ordered > 0, "the Prussians move by the record as before (%d bodies marching or firing at 09:30)" % ordered)
