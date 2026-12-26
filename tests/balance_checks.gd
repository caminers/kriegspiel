extends SceneTree
## Headless check of the bars that show how each fight is going (scripts/balance.gd): who writes
## about which fight, how his view of it is coloured, how long the news rides and when a bar goes.
##   godot --headless --path . --script res://tests/balance_checks.gd

var game = null
var frame := 0
var failed := 0


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed += 1
	print("%s  %s" % ["ok  " if ok else "FAIL", what])


func _fresh(who: String) -> void:
	if game != null:
		root.remove_child(game)
		game.free()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	var ui = game.ui
	for i in ui.seat_list.size():
		if str(ui.seat_list[i]["label"]).contains(who):
			ui.seat_pick.select(i)
	ui._brief()
	ui.enemy_pick.select(1)
	ui._begin()


func _unit(under: String, kind: String = "infantry"):
	for c in game.counters:
		if c.active and c.kind == kind and game.command.key_of(c.path).contains(under):
			return c
	push_error("no unit under " + under)
	return null


## One pulse in which the two fire on each other from a few hundred metres.
func _pulse(a, b, loss_a: int, loss_b: int, minutes: float = 3.0) -> void:
	game.combat.pulse += 1
	game.game_seconds += minutes * 60.0
	b.center = a.center + Vector2(4.0, 0.0)
	for pair in [[a, b], [b, a]]:
		pair[0].firing = true
		pair[0].fire_on = pair[1]
	a.men -= loss_a
	b.men -= loss_b
	game.balance.note_pulse()


func _cease(a, b) -> void:
	for c in [a, b]:
		c.firing = false
		c.fire_on = null


func _process(_delta: float) -> bool:
	frame += 1
	if frame < 3:
		return false

	_fresh("Moltke")
	var bal = game.balance
	var ours = _unit("7th Division")
	var foe = _unit("North Army|II Corps")
	_pulse(ours, foe, 0, 0)
	var key: String = bal._answers_for(ours)["key"]
	_check("Moltke hears of a fight from the division's commander", key.ends_with("7th Division") and bal.live.has(key))
	_check("the first word is on its way and not yet known", bal.riding.size() == 1 and bal.known.is_empty() and bal.showing().is_empty())
	var ride: float = float(bal.riding[0]["arrives"]) - game.game_seconds
	_check("it takes a rider's time", absf(ride - ours.center.distance_to(game.seat_hq["prussia"].center) / game.COURIER_SPEED) < 1.0)
	game.game_seconds += ride + 1.0
	bal.arrivals()
	_check("then the bar stands, with the hour it was written", bal.known.has(key) and game.game_seconds - float(bal.known[key]["written"]) >= ride)
	_check("a fight nobody has lost by is even", bal.band(bal.live[key]["share"]) == 1)

	for i in 6:
		_pulse(ours, foe, 250, 0)
	_check("a brigade that loses men for nothing is losing", bal.band(bal.live[key]["share"]) == 0)
	_check("the player does not know it before the rider is in", int(bal.known[key]["band"]) != 0 and bal.riding.any(func(n) -> bool: return n["band"] == 0))
	game.true_view = true
	_check("the true view shows it at once", bal.showing().size() == 1 and int(bal.showing()[0]["band"]) == 0)
	game.true_view = false
	game.game_seconds += 7200.0
	bal.arrivals()
	_check("when he is in, the bar says losing", int(bal.known[key]["band"]) == 0)

	_cease(ours, foe)
	for i in 5:
		game.combat.pulse += 1
		bal.note_pulse()
	_check("a fight that is over is still shown until the player hears of it", bal.live.is_empty() and bal.known.has(key))
	game.game_seconds += 7200.0
	bal.arrivals()
	_check("and then its bar goes", bal.known.is_empty())

	var bold := {"aggression": 10, "caution": 2, "staff": 10}
	var careful := {"aggression": 3, "caution": 8, "staff": 10}
	var poor := {"aggression": 5, "caution": 5, "staff": 4}
	_check("a bold man sees the same fight brighter than a careful one", bal.judged(0.5, bold, 0.0) > 0.5 and bal.judged(0.5, careful, 0.0) < 0.5)
	_check("a good staff is not out, a poor one may be either way",
		bal.judged(0.5, {"aggression": 5, "caution": 5, "staff": 10}, 1.0) == 0.5 and bal.judged(0.5, poor, 1.0) > 0.5 and bal.judged(0.5, poor, -1.0) < 0.5)

	_fresh("Gablenz")
	bal = game.balance
	ours = _unit("X Corps")
	foe = _unit("7th Division")
	_pulse(ours, foe, 0, 0)
	_check("a corps commander without divisions hears from his brigades", bal.live.size() == 1 and bal.live.values()[0].has("unit") and bal.riding.size() == 1)
	_cease(ours, foe)
	var other = _unit("North Army|II Corps")
	var foe2 = _unit("8th Division")
	_pulse(other, foe2, 0, 0)
	_check("nobody writes to him about another corps' fight", bal.live.size() == 2 and bal.riding.all(func(n) -> bool: return not str(n["key"]).contains("II Corps")))
	game.game_seconds += 7200.0
	bal.arrivals()
	bal.known.values()[0]["at"] = Vector2(game.rig.position.x, game.rig.position.z)
	bal._pad.size = Vector2(1600, 900)
	bal._find_room()
	bal.arrange()
	_check("his bar has a place on the screen", bal.placed.size() == 1)
	game._on_key(KEY_N)
	_check("N takes the bars away", not bal.shown)

	print("balance_checks: %s" % ("all passed" if failed == 0 else "%d FAILED" % failed))
	return true
