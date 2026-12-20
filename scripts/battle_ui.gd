extends RefCounted
## The screens round the battle: the opening screen (choose a seat, the pause rule and the
## view), the report book, the list of keys, and the result at the end. main.gd holds the game;
## this only builds controls on its UI layer and calls begin_battle and end_battle.

const PAUSE_RULES := [
	["limited", "Limited pause: you may stop the clock to look, but it runs while you write an order"],
	["none", "No pause: the clock never stops"],
	["free", "Free pause: stop the clock whenever you like, and write orders while it is stopped"],
]

const HELP := """KEYS

Left-click: select a formation.   Tab: address its brigade, division, corps or army.
O or Enter: write an order in your own words. It travels by courier.
   While writing: click a place or a unit to put its name in; right-click marks a point.
Right-click the map: begin an order to go there.
   With your own headquarters selected: ride there yourself.
R: send a fast rider to recall the last courier.
B: show a brigade of yours as battalions, or put it together again.

Space: run or pause the clock.   [ ]: slower or faster.
T: the true view (everything the umpire knows, and his notes) on or off.
F10: end the battle now and see the result.

W A S D or right-drag: move over the map.   Wheel: zoom.   Q E: turn.   V: relief.
Middle-drag: turn and tilt the view.   Page Up, Page Down: tilt.
C: the 3D view, or the flat-on map table.   M: landscape, landscape with contours, or the map.
G: close to, show troops as figures or as counters.
K: the day's rain and thick air, or fair weather.
F1: close this list."""

var game = null
var layer: CanvasLayer
var start: Control
var seat_pick: OptionButton
var pause_pick: OptionButton
var fog_box: CheckBox
var staff_box: CheckBox
var enemy_pick: OptionButton
var briefing: Label
var seat_list: Array = []
var reports: RichTextLabel
var reports_title: Label
var help: PanelContainer
var result_screen: Control
var result_text: RichTextLabel
var confirm: ConfirmationDialog
var _reports_sig := ""


func _init(p_game) -> void:
	game = p_game
	layer = game.ui_layer
	_build_reports()
	_build_help()
	_build_start()
	_build_result()
	confirm = ConfirmationDialog.new()
	confirm.title = "End the battle"
	confirm.dialog_text = "End the battle now and see the result?"
	confirm.confirmed.connect(func(): game.end_battle("You ended the battle at %s." % game._clock(game.game_seconds)))
	layer.add_child(confirm)


## True while a screen is up that the map must not take clicks and keys through.
func blocking() -> bool:
	return start.visible or result_screen.visible


func _padded(panel: PanelContainer, pad: int = 12) -> VBoxContainer:
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, pad)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	return box


func _screen() -> Control:
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.045, 0.04, 0.62)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.visible = false
	layer.add_child(shade)
	return shade


func _centred(parent: Control, width: float) -> VBoxContainer:
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(centre)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0.0)
	centre.add_child(panel)
	return _padded(panel, 20)


# ------------------------------------------------------------ report book ----

func _build_reports() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	layer.add_child(panel)
	var box := _padded(panel, 8)
	reports_title = Label.new()
	reports_title.text = "Reports"
	box.add_child(reports_title)
	reports = RichTextLabel.new()
	reports.custom_minimum_size = Vector2(520.0, 205.0)
	reports.scroll_following = true
	reports.selection_enabled = false
	reports.focus_mode = Control.FOCUS_NONE
	reports.add_theme_font_size_override("normal_font_size", 16)
	box.add_child(reports)


func show_reports() -> void:
	var lines: PackedStringArray = game.report_lines()
	var sig := "%d|%s|%s" % [lines.size(), lines[lines.size() - 1] if lines.size() > 0 else "", str(game.true_view)]
	if sig == _reports_sig:
		return
	_reports_sig = sig
	reports_title.text = "Reports and umpire's notes" if game.true_view else "Reports (newest last)"
	reports.text = "\n\n".join(lines)


# ------------------------------------------------------------------- keys ----

func _build_help() -> void:
	help = PanelContainer.new()
	help.visible = false
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	help.grow_vertical = Control.GROW_DIRECTION_BOTH
	layer.add_child(help)
	var text := Label.new()
	text.text = HELP
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_padded(help, 18).add_child(text)


func toggle_help() -> void:
	help.visible = not help.visible


# --------------------------------------------------------- opening screen ----

func _build_start() -> void:
	start = _screen()
	var box := _centred(start, 760.0)
	var title := Label.new()
	title.text = str(game.scenario["title"])
	title.add_theme_font_size_override("font_size", 38)
	box.add_child(title)
	var ask := Label.new()
	ask.text = "Whose place will you take?"
	box.add_child(ask)
	seat_pick = OptionButton.new()
	seat_list = game.seats()
	for s in seat_list:
		seat_pick.add_item(str(s["label"]))
	seat_pick.item_selected.connect(func(_i): _brief())
	box.add_child(seat_pick)
	pause_pick = OptionButton.new()
	for rule in PAUSE_RULES:
		pause_pick.add_item(str(rule[1]))
	box.add_child(pause_pick)
	fog_box = CheckBox.new()
	fog_box.text = "Reported view: the enemy is shown only where your troops can see him (T shows everything)"
	fog_box.button_pressed = true
	box.add_child(fog_box)
	staff_box = CheckBox.new()
	staff_box.text = "Staffs: a commander given an order sets his own line, reserve and guns, and thinks again as reports reach him"
	staff_box.button_pressed = true
	box.add_child(staff_box)
	enemy_pick = OptionButton.new()
	enemy_pick.add_item("The enemy thinks for himself: his commanders decide from what is reported to them (new)")
	enemy_pick.add_item("The enemy follows the record: he does what he did on the day, whatever you do")
	box.add_child(enemy_pick)
	briefing = Label.new()
	briefing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	briefing.custom_minimum_size = Vector2(720.0, 230.0)
	box.add_child(briefing)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(row)
	var table := Button.new()
	table.text = "Test table (no battle: move counters freely)"
	table.pressed.connect(func(): start.visible = false)
	row.add_child(table)
	var begin := Button.new()
	begin.text = "   Begin the battle   "
	begin.add_theme_font_size_override("font_size", 22)
	begin.pressed.connect(_begin)
	row.add_child(begin)
	_brief()


func show_start() -> void:
	start.visible = true


func _brief() -> void:
	if seat_list.is_empty():
		return
	var s: Dictionary = seat_list[seat_pick.selected]
	var hq = s["hq"]
	var prussian: bool = str(hq.info["side"]) == "prussia"
	var text := "It is 8 o'clock on the morning of 3 July 1866, in Bohemia. "
	if prussian:
		text += "The First Army stands along the Bistritz facing the Austrian centre on the heights of Lipa and Chlum. " \
			+ "The Elbe Army is coming up on the right towards Nechanitz. The Second Army, under the Crown Prince, is a " \
			+ "march away to the north, and can come down on the Austrian right if it is brought on in time."
	else:
		text += "The North Army stands between the Bistritz and the Elbe, with the river and the fortress of Königgrätz " \
			+ "behind it: the centre on the heights of Lipa and Chlum, the Saxons on the left about Problus, II and IV " \
			+ "Corps on the right. The Prussian First Army is across the Bistritz to the west; their Elbe Army is " \
			+ "reported towards Nechanitz and their Second Army somewhere to the north."
	text += "\n\nYou are %s. " % hq.info["commander"]
	if s["top"]:
		text += "The whole army is yours, and nothing in it moves until you order it. "
	else:
		text += "You command your own formation only. Orders from above will reach you as the day goes on; the rest " \
			+ "of the army acts on its own orders. "
	text += "Formations of your own side that are not yours do what they did on the day. The enemy thinks for himself, " \
		+ "or follows the record, as you choose below.\n\n" \
		+ "You command by writing orders in your own words. A courier carries each one, and the commander who gets " \
		+ "it may obey, use his judgement, ask, delay or misread it, according to his character. " \
		+ "The battle ends at half past six in the evening, or when you press F10."
	briefing.text = text


func _begin() -> void:
	start.visible = false
	game.begin_battle({
		"hq": seat_list[seat_pick.selected]["hq"], "fog": fog_box.button_pressed, "staff": staff_box.button_pressed, "enemy": "thinks" if enemy_pick.selected == 0 else "record",
		"pause": PAUSE_RULES[pause_pick.selected][0]})


# ----------------------------------------------------------------- result ----

func _build_result() -> void:
	result_screen = _screen()
	var box := _centred(result_screen, 900.0)
	result_text = RichTextLabel.new()
	result_text.bbcode_enabled = true
	result_text.custom_minimum_size = Vector2(860.0, 640.0)
	result_text.focus_mode = Control.FOCUS_NONE
	box.add_child(result_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(row)
	var look := Button.new()
	look.text = "Look over the field (F10 comes back here)"
	look.pressed.connect(func(): result_screen.visible = false)
	row.add_child(look)
	var again := Button.new()
	again.text = "Play again"
	again.pressed.connect(func(): game.get_tree().reload_current_scene())
	row.add_child(again)
	var leave := Button.new()
	leave.text = "Quit"
	leave.pressed.connect(func(): game.get_tree().quit())
	row.add_child(leave)


func ask_end() -> void:
	confirm.popup_centered()


static func _plain(text: String) -> String:
	return text.replace("[", "[lb]")


func result_bbcode(r: Dictionary) -> String:
	var t := "[font_size=28]%s[/font_size]\n" % _plain(str(game.scenario["title"]))
	t += "%s  You were %s.\n\n" % [_plain(str(r["reason"])), _plain(str(r["seat"]))]
	t += "[font_size=20]%s[/font_size]\n\n" % _plain(str(r["verdict"]))
	t += "[table=7]"
	for head in ["", "Men", "Lost", "On the day", "Unwounded prisoners", "On the day", "Guns lost (on the day)"]:
		t += "[cell][b]%s  [/b][/cell]" % head
	for s in r["sides"]:
		var row: Dictionary = r["sides"][s]
		var past: Dictionary = r["past"].get(s, {})
		t += "[cell]%s  [/cell]" % _plain(str(game.scenario["sides"][s]["name"]))
		t += "[cell]%s  [/cell]" % game.num(int(row["start"]))
		t += "[cell]%s  [/cell]" % game.num(int(row["lost"]))
		t += "[cell]%s  [/cell]" % (game.num(int(past["total"])) if past.has("total") else "")
		t += "[cell]%s  [/cell]" % game.num(int(row["prisoners"]))
		t += "[cell]%s  [/cell]" % (game.num(int(past["prisoners"])) if past.has("prisoners") else "")
		t += "[cell]%d (%s)[/cell]" % [int(row["guns_lost"]), str(int(past["guns_lost"])) if past.has("guns_lost") else "?"]
	t += "[/table]\n\n"
	if not game.seat_all:
		t += "Your own command lost %s of %s men.\n\n" % [game.num(int(r["mine"]["lost"])), game.num(int(r["mine"]["start"]))]
	var held := {"prussia": PackedStringArray(), "austria": PackedStringArray(), "contested": PackedStringArray(),
		"empty": PackedStringArray()}
	for p in r["places"]:
		held[p["holder"]].append(str(p["name"]))
	t += "[b]The ground at the end[/b]\n"
	for pair in [["prussia", "Held by Prussian infantry"], ["austria", "Held by the Austrians and Saxons"],
			["contested", "Still fought over"], ["empty", "Held by nobody"]]:
		if held[pair[0]].size() > 0:
			t += "%s: %s.\n" % [pair[1], _plain(", ".join(held[pair[0]]))]
	t += "\n[b]Your orders, as the umpire saw them[/b]\n"
	t += "What you were not told at the time: couriers lost, how each order was understood, and what was done about it.\n\n"
	if r["orders"].is_empty():
		t += "You sent no orders.\n"
	for line in r["orders"]:
		t += _plain(str(line)) + "\n\n"
	return t


func show_result() -> void:
	result_text.text = result_bbcode(game.result())
	result_text.scroll_to_line(0)
	result_screen.visible = true
