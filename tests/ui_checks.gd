extends SceneTree
## Headless check of the panels round the map (scripts/hud.gd and scripts/battle_ui.gd): begins a
## battle from three seats and presses everything a player can press, so script errors show up.
##   godot --headless --path . --script res://tests/ui_checks.gd

var game = null
var frame := 0
var seats := ["Moltke", "Gablenz", "Friedrich Karl"]
var failed := 0


func _initialize() -> void:
	_fresh()


func _fresh() -> void:
	if game != null:
		game.free()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed += 1
	print("%s  %s" % ["ok  " if ok else "FAIL", what])


func _process(_delta: float) -> bool:
	frame += 1
	if frame < 3:
		return false
	for who in seats:
		_fresh()
		_play(who)
	_garrisons()
	print("ui_checks: %s" % ("all passed" if failed == 0 else "%d FAILED" % failed))
	return true


## Every garrison of the opening positions as it is drawn: in bodies that stand clear of the
## houses and of each other, facing out, with all the unit's men in them.
func _garrisons() -> void:
	print("\n==== the garrisons")
	_fresh()
	var seen := 0
	for c in game.counters:
		if c.troops != null:
			c.troops.refresh()
		if c.kind != "infantry" or c.troops == null or c.troops._posture != "village":
			continue
		seen += 1
		var troops = c.troops
		var plan: Dictionary = troops.plans[troops._village]
		var boxes: Array = []
		var share := 0.0
		var clear := true
		var outward := true
		for b in troops._bodies():
			var box: PackedVector2Array = troops._box(b["world"], b["facing"], b["size"])
			clear = clear and troops._is_clear(box, plan["plots"]) and troops._is_clear(box, boxes)
			boxes.append(box)
			share += b["share"]
			var out_to: Vector2 = b["world"] - plan["mid"]
			if b["ranks"] == 2 and out_to.length() > 1.0 and out_to.dot(Vector2(sin(b["facing"]), -cos(b["facing"]))) < 0.0:
				outward = false
		_check("%s in %d bodies, clear of the houses and each other" % [c.info["name"], boxes.size()], clear)
		_check("its posts face out and hold all its men", outward and absf(share - 1.0) < 0.02)
	_check("there are garrisons to look at", seen > 3)


func _play(who: String) -> void:
	var ui = game.ui
	var hud = game.panels
	print("\n==== ", who)
	_check("the panels are away while the opening screen is up", not hud.card.visible and not hud.bar.visible)
	for i in ui.seat_list.size():
		if str(ui.seat_list[i]["label"]).contains(who):
			ui.seat_buttons[i].pressed.emit()
	_check("the seat button chose the seat", str(ui.seat_list[ui.seat_pick.selected]["label"]).contains(who))
	ui.enemy_buttons[1].pressed.emit()
	ui.pause_buttons[2].pressed.emit()
	_check("the choice buttons set the pickers", ui.enemy_pick.selected == 1 and ui.pause_pick.selected == 2)
	ui.enemy_buttons[0].pressed.emit()
	ui.pause_buttons[0].pressed.emit()
	ui._begin()
	_check("the panels are up in the battle", hud.card.visible and hud.bar.visible and hud.oob_panel.visible)
	_check("the top bar names the seat", hud.seat_label.text.contains(who))
	# The clock and the speed of the day.
	hud.run_button.pressed.emit()
	_check("the run button starts the clock", not game.paused)
	hud.rate_buttons[3].pressed.emit()
	_check("a speed button sets the rate", game.rate_index == 3)
	for i in 120:
		game._process(0.1)
	hud.run_button.pressed.emit()
	_check("the run button stops the clock", game.paused)
	_check("the clock is shown", hud.clock_label.text == game._clock(game.game_seconds))
	# The order of battle: every row can be picked, opened and shut.
	var rows: Array = game.formation_tree(hud.oob_open)
	_check("the order of battle lists the command (%d rows)" % rows.size(), rows.size() > 2)
	var picked := 0
	for n in rows:
		hud.pick_row(n, true)
		if n["unit"] != null:
			if game.selected == n["unit"] and game.scope == 0:
				picked += 1
		elif game.selected != null and game.scope > 0 and game._group_prefix() == n["prefix"]:
			picked += 1
		hud.oob_open[n["key"]] = not n["open"]
		hud.refresh()
	_check("every row selects what it names (%d of %d)" % [picked, rows.size()], picked == rows.size())
	var open_rows: Array = game.formation_tree(hud.oob_open)
	var men := 0
	for n in open_rows:
		if int(n["depth"]) == 0:
			men += int(n["men"])
	var truth := 0
	for c in game.counters:
		if c.active and c.kind != "hq" and game.commands(c):
			truth += c.men
	_check("the strengths add up to the command (%d men)" % truth, men == truth)
	# The selection card: the levels an order can go to, and the order form.
	var unit = null
	for c in game.counters:
		if c.active and c.kind == "infantry" and game.commands(c):
			unit = c
			break
	game._select(unit)
	var v: Dictionary = game.selection_view()
	_check("the card names the unit", str(v["title"]) == str(unit.info["name"]) and int(v["men"]) == unit.men)
	for lv in v["levels"]:
		game.set_scope(int(lv["scope"]))
		var w: Dictionary = game.selection_view()
		print("      level %s: %s, %s. %s" % [lv["label"], w["title"], w["strength"], w["to"]])
	game.set_scope(0)
	hud.order_button.pressed.emit()
	_check("the card's button opens the order form", game.order_panel.visible)
	game.order_text.text = "Hold Lipa."
	game._reparse()
	var view: Vector2 = game.get_viewport().get_visible_rect().size
	_check("the order form is inside the screen", game.order_panel.position.x + game.order_panel.get_combined_minimum_size().x <= view.x)
	game._staff_estimate()
	game.command.rng.seed = 1866       # by the rules one courier in 36 is lost; not this one
	game._send_order()
	_check("the order went", not game.order_panel.visible and game.couriers.size() > 0)
	hud.refresh()
	_check("the recall button is offered while a courier rides", hud.recall_button.visible)
	# The view menu, the true view, the keys, the small map, putting the panels away.
	for id in [0, 0, 1, 1, 1, 2, 3, 3, 4, 4, 5, 6]:
		hud._view_menu(id)
	hud.true_button.pressed.emit()
	_check("the true view button turns it on", game.true_view)
	v = game.selection_view()
	_check("the true view adds the umpire's lines", v["detail"].size() > 0)
	hud.true_button.pressed.emit()
	hud._game_menu(0)
	_check("the keys are listed", ui.help.visible)
	ui.toggle_help()
	game.look_at_point(Vector2(100.0, 100.0))
	_check("the small map's click moves the view", absf(game.rig.position.x - 100.0) < 0.01)
	_check("the view has four corners on the ground", game.view_corners().size() == 4)
	hud.toggle_all()
	_check("F2 puts the panels away", not hud.card.visible and hud.bar.visible)
	hud.toggle_all()
	# An enemy, as the player sees him.
	for c in game.counters:
		if c.active and c.visible and game._command_side(c.info["side"]) != game.player_side:
			game._select(c)
			print("      enemy: ", game.selection_view()["title"])
			break
	_dispatches()
	_trays()
	game._select(null)
	hud.refresh()
	_check("with nothing selected the card says so", hud.card_title.text == "Nothing selected")
	ui.show_reports()
	game.end_battle("The test ended the battle.")
	_check("the result is up and the panels away", ui.result_screen.visible and not hud.card.visible)


## A click on a dispatch goes to the troops it is about.
func _dispatches() -> void:
	var bodies: Array = game.counters.filter(func(c): return c.active and c.kind == "infantry" and game.commands(c) \
		and c.parent_counter == null and c.info.get("battalions", []).size() > 1)
	var u = bodies[bodies.size() - 1]
	# A report about one brigade, seen from far off.
	game._select(null)
	game._say("One brigade.", -1.0, "", game.dispatches.about_unit(u))
	var id: int = game.messages.size() - 1
	_check("the dispatch can be clicked", game.report_entries().back()["goes"])
	game.ui.show_reports()
	_check("the report book carries the link", game.ui.reports.text.contains("[url=%d]" % id))
	_check("its hint names the brigade", game.report_subject(id).contains(str(u.info["name"])))
	game._zoom(1000.0)
	game.look_at_point(Vector2(5.0, 5.0))
	game.ui.reports.meta_clicked.emit(str(id))
	for i in 10:
		game._process(0.1)
	_check("a click selects the brigade", game.selected == u and game.scope == 0)
	_check("the view is on it", Vector2(game.rig.position.x, game.rig.position.z).distance_to(u.center) < 1.0)
	_check("the view has come close enough to see it", game.cam.size <= game.dispatches.WIDEST + 0.01)
	# The brigade has since deployed: the click finds its battalions.
	game._select(u)
	game._toggle_breakdown()
	game._select(null)
	game.go_to_report(id)
	_check("a brigade that has deployed is still found", game.selected != null and game.selected.parent_counter == u and game.scope == 1)
	game._say("One battalion.", -1.0, "", game.dispatches.about_unit(u.sub_counters[0]))
	game._regroup(u)
	game._select(null)
	game.go_to_report(game.messages.size() - 1)
	_check("a battalion that has re-formed leads to its brigade", game.selected == u)
	# A report from a formation: all of it is selected and in view.
	var about: Dictionary = game.dispatches.about_units(bodies.filter(func(c): return c.path[0] == u.path[0]))
	game._select(null)
	game.dispatches.go_to(about)
	for i in 10:
		game._process(0.1)
	_check("a formation's report selects the formation", game.selected != null and game.scope > 0 and game._group_prefix() == about["prefix"])
	# An order is being written: the click must not put it away or change who it goes to.
	game._select(u)
	game._open_order_panel("Hold Lipa.")
	var to = game.pending_order["to"]
	game.dispatches.go_to(about)
	_check("a click leaves an order being written alone", game.order_panel.visible and game.selected == u and game.pending_order["to"] == to)
	game._close_order_panel()
	# Every real dispatch so far leads somewhere, bar the opening words and the estimates.
	var lost := 0
	for m in game.messages:
		if str(m["text"]).contains(" written ") or str(m["tag"]) == "combat" or str(m["text"]).begins_with("Order sent"):
			lost += 1 if m["about"].is_empty() or game.dispatches.units_of(m["about"]).is_empty() else 0
	_check("every report and order leads to its troops", lost == 0)
	var last := -INF
	var in_order := true
	for e in game.report_entries():
		in_order = in_order and e["at"] >= last
		last = e["at"]
	_check("the dispatches stand in the order they came in", in_order)
	game.dispatches.stop()


## The three trays and the state of the army, on dispatches made up for the purpose.
func _trays() -> void:
	var d = game.dispatches
	var kept: Array = game.messages.duplicate()
	var groups: Dictionary = game.direct_groups()
	var key := ""
	for k in groups:
		if not groups[k]["cmd"].is_empty() and key == "":
			key = k
	var g: Dictionary = groups[key]
	var about: Dictionary = d.about_unit(g["unit"]) if g["unit"] != null else d.about_formation(g["prefix"], str(g["side"]), g["units"][0].center)
	var facts := {"text": "x", "engaged": true, "loss": 0.2, "need": true, "gone": 1, "of": 5, "bodies": "brigades", "shaken": 0,
		"marching": false, "dry": true, "where": "Lipa", "foe": "20,000", "foe_near": "Sadowa", "who": "He"}
	game.messages.clear()
	game._send_report("He", game.seat_hq[game.player_side].center, "I request support.", 0.0, "", about, "state", facts)
	var t: Dictionary = d.trays()
	_check("a call for support needs him now", t["now"].size() == 1 and str(t["now"][0]["head"]).ends_with("asks for support"))
	var row: Dictionary = d.state()[0]
	_check("the state of the army puts it first", row["name"] == about["name"] and row["state"] == "Hard pressed" and row["asks"] == "Support and ammunition")
	_check("the summary names him", d.in_a_word(d.state()).begins_with(str(about["name"])))
	# The board shows a row for each, and a click on one goes there.
	game._on_key(KEY_I)
	_check("I opens the state of the army, a line for each formation", game.ui.board.visible and game.ui.board.list.get_child_count() == groups.size())
	_check("the unit's card makes room for it", not game.panels.card.visible)
	game.ui.board.pick(row)
	_check("a click on a line goes there and shuts it", not game.ui.board.visible and game.selected != null)
	_check("and the unit's card is back", game.panels.card.visible)
	# An older report that arrives late does not take its place; a newer one does.
	var calm := facts.duplicate()
	calm["need"] = false
	calm["engaged"] = false
	calm["foe"] = ""
	game.game_seconds -= 600.0
	game._send_report("He", game.seat_hq[game.player_side].center, "All is quiet.", 0.0, "", about, "state", calm)
	game.game_seconds += 600.0
	_check("an older account does not overtake a newer one", d.trays()["now"].size() == 1 and d.state()[0]["state"] == "Hard pressed")
	game._send_report("He", game.seat_hq[game.player_side].center, "All is quiet.", 0.0, "", about, "state", calm)
	t = d.trays()
	_check("a calmer report clears it", t["now"].is_empty() and t["know"].is_empty() and t["routine"].size() == 3)
	# Answered by an order, or put away by hand.
	game._send_report("He", game.seat_hq[game.player_side].center, "I request support.", 0.0, "", about, "state", facts)
	game._say("Order sent to him.", -1.0, "", about.merged({"kind": "sent", "answers": [about["chain"]]}, true))
	_check("an order to him answers it", d.trays()["now"].is_empty())
	game.game_seconds += 60.0
	game._send_report("He", game.seat_hq[game.player_side].center, "I request support.", 0.0, "", about, "state", facts)
	d.dismiss(d.trays()["now"][0])
	_check("Seen puts it with the routine", d.trays()["now"].is_empty())
	game.game_seconds -= 60.0
	# News of several units of one formation makes one line.
	var many: Dictionary = {}
	for k in groups:
		if groups[k]["unit"] == null and groups[k]["units"].size() > 1:
			many = groups[k]
	if not many.is_empty():
		game.messages.clear()
		for u in many["units"].slice(0, 2):
			game._say("He is hard pressed.", -1.0, "combat", d.about_unit(u).merged({"kind": "pressed"}))
			game._say("He cannot carry out his order.", -1.0, "combat", d.about_unit(u).merged({"kind": "cannot"}))
		t = d.trays()
		_check("two units in trouble make one line (%s)" % (t["know"][0]["head"] if t["know"].size() > 0 else "none"),
			t["now"].is_empty() and t["know"].size() == 1 and t["know"][0]["ids"].size() == 2)
		game.game_seconds += d.KNOW_SECONDS + 1.0
		_check("in time it is old news", d.trays()["know"].is_empty())
		game.game_seconds -= d.KNOW_SECONDS + 1.0
	game.ui.reports_order.pressed.emit()
	_check("all of them can be read by time", game.ui.reports.visible and not game.ui.trays_scroll.visible)
	game.ui.reports_order.pressed.emit()
	game.ui.trays.open = true
	game._update_hud()
	_check("the routine tray opens", game.ui.trays.body != null)
	game.ui.trays.open = false
	game.messages = kept
	game._update_hud()
