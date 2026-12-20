extends SceneTree
## Plays the battle as a game, headless: takes a seat from the opening screen, writes an order,
## runs the day to its end and prints the result screen. Run once for an army commander of each
## side and once for a corps commander, so that every path a player can take is loaded and run.
##   godot --headless --path . --script res://tests/battle_play.gd
##   ... -- --seat=Benedek --hours=3      (one seat, a shorter day)

var seats := ["Moltke", "Benedek", "Prince August"]
var hours := 10.5
var enemy := "thinks"
var armies := false
var order := "Attack Chlum so that the enemy centre is broken."
var own_order := true
var frame := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := str(arg).split("=", true, 1)
		if kv[0] == "--seat":
			seats = [kv[1]]
		elif kv[0] == "--hours":
			hours = float(kv[1])
		elif kv[0] == "--armies":
			armies = true                               # one order to each army: "--armies" or "--armies=Hold Chlum."
			if kv.size() > 1:
				order = kv[1]
		elif kv[0] == "--enemy":
			enemy = kv[1]                               # "thinks" (the default) or "record"
		elif kv[0] == "--no-order":
			own_order = false                           # the player gives no order: his troops stand


func _process(_delta: float) -> bool:
	frame += 1
	if frame < 3:
		return false
	if seats.is_empty():
		return true
	_play(seats.pop_front())
	return false


func _play(who: String) -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	var ui = game.ui
	var pick := -1
	for i in ui.seat_list.size():
		if str(ui.seat_list[i]["label"]).contains(who):
			pick = i
	if pick < 0:
		push_error("no seat for " + who)
		return
	ui.seat_pick.select(pick)
	ui._brief()
	print("\n================ ", ui.seat_list[pick]["label"])
	print(ui.briefing.text)
	ui.enemy_pick.select(0 if enemy == "thinks" else 1)
	ui._begin()
	var hidden := 0
	var foes := 0
	for c in game.counters:
		if game._command_side(c.info["side"]) != game.player_side:
			foes += 1
			hidden += 0 if c.visible else 1
	print("Enemy counters hidden at the start: %d of %d" % [hidden, foes])
	# --armies: the same order to each of his armies (or, for an army commander, his whole command).
	var done := {}
	for c in game.counters:
		if armies and c.kind == "infantry" and game.commands(c) and not done.has(str(c.path[0])):
			done[str(c.path[0])] = true
			game._select(c)
			game.scope = c.path.size()
			game._refresh_group()
			game._open_order_panel(order)
			print(game.order_title.text)
			game._send_order()
	# One order to the first formation of his own that is not his headquarters.
	for c in game.counters:
		if own_order and not armies and c.kind == "infantry" and game.commands(c):
			game._select(c)
			game.scope = 1
			game._refresh_group()
			game._update_hud()
			print(game.hud.text)
			game._open_order_panel("Attack Chlum so that the enemy centre is broken.")
			print(game.order_title.text)
			print(game.order_readback.text)
			game._send_order()
			break
	# An order to somebody else's troops must be refused.
	for c in game.counters:
		if c.kind == "infantry" and game._command_side(c.info["side"]) == game.player_side and not game.commands(c):
			game._select(c)
			game._open_order_panel("Hold your present position.")
			print("Order panel open for another man's troops: ", game.order_panel.visible)
			break
	game._select(null)
	game.paused = false
	game.rate_index = 3
	var started := Time.get_ticks_msec()
	var sight_ms := 0
	var steps := int(hours * 3600.0 / 20.0)
	for i in steps:
		game._process(20.0 / 300.0)                 # 20 game seconds a step, as the history test does
		if game.battle_over:
			break
		if i % 540 == 0:
			var t0 := Time.get_ticks_msec()
			game._refresh_sight()
			sight_ms = maxi(sight_ms, Time.get_ticks_msec() - t0)
			var seen := 0
			for c in game.counters:
				if c.active and c.visible and game._command_side(c.info["side"]) != game.player_side:
					seen += 1
			print("%s  enemy counters in sight %d, last-seen marks %d" % [game._clock(game.game_seconds), seen, game.ghosts.size()])
			for c in game.counters:                 # the display for every kind of counter, as the player has it
				if c.active and c.visible:
					game._select(c)
			game._select(null)
	if not game.battle_over:
		game.end_battle("Ended by the test at %s." % game._clock(game.game_seconds))
	print("Played in %.0f s; slowest sight check %d ms" % [(Time.get_ticks_msec() - started) / 1000.0, sight_ms])
	print("Decisions taken by the staffs of the player's subordinates: ", game.staff.log.size())
	for i in mini(12, game.staff.log.size()):
		print("  %s  %s: %s" % [game._clock(game.staff.log[i]["at"]), game.staff.log[i]["hq"], game.staff.log[i]["text"]])
	if game.high != null:
		print("Decisions of the commanders the computer plays: ", game.high.log.size())
		for i in mini(60, game.high.log.size()):
			print("  %s  %s: %s" % [game._clock(game.high.log[i]["at"]), game.high.log[i]["hq"], game.high.log[i]["text"]])
	print("Reports that reached the player: ", game.report_lines().size())
	var text: String = ui.result_bbcode(game.result())
	var strip := RegEx.create_from_string("\\[/?[a-z_]+(=[^\\]]*)?\\]")
	print(strip.sub(text.replace("[/cell]", " | "), "", true).substr(0, 2600))
	root.remove_child(game)
	game.free()
