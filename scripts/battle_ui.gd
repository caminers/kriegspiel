extends RefCounted
## The screens round the battle: the opening screen (choose a seat, the pause rule and the
## view), the report book, the list of keys, and the result at the end. main.gd holds the game;
## this only builds controls on its UI layer and calls begin_battle and end_battle.

const Look := preload("res://scripts/look.gd")
const Trays := preload("res://scripts/trays.gd")
const ArmyBoard := preload("res://scripts/army_board.gd")

const PAUSE_RULES := [
	["limited", "Limited pause: you may stop the clock to look, but it runs while you write an order"],
	["none", "No pause: the clock never stops"],
	["free", "Free pause: stop the clock whenever you like, and write orders while it is stopped"],
]

const PAUSE_SHORT := ["Limited pause", "No pause", "Free pause"]
const ENEMY_CHOICES := [
	["He thinks for himself", "His commanders decide from what is reported to them, and their orders ride by courier like yours."],
	["He follows the record", "He does what he did on the day, hour by hour, whatever you do."],
]
const HELP_TABLE := [
	["Command", [
		["Left-click", "Select a formation (or pick it in Your command, on the left)"],
		["Click a dispatch", "Go to the troops it is about"],
		["I", "The state of your command, as last reported: one line for each formation"],
		["Tab", "Address the order to its brigade, division, corps or army"],
		["O or Enter", "Write an order in your own words; a courier carries it"],
		["Right-click the map", "Begin an order to go there. With your own headquarters selected: ride there yourself"],
		["While writing", "Click a place or a unit to put its name in; right-click marks a point"],
		["R", "Send a fast rider to recall the last courier"],
		["B", "Show a brigade of yours as battalions, or put it together again"],
		["Esc", "Put the order away; let go of the selection"],
	]],
	["The clock", [
		["Space", "Run or stop the clock"],
		["[  ]", "Slower, faster"],
		["T", "The true view: everything the umpire knows, and his notes"],
		["F10", "End the battle now and see the result"],
	]],
	["The view", [
		["W A S D, right-drag", "Move over the field"],
		["Wheel", "Come closer or go further off"],
		["Q  E", "Turn the view"],
		["Middle-drag, Page Up, Page Down", "Turn and tilt"],
		["C", "The field in 3D, or the flat-on map table"],
		["M", "Landscape, landscape with contours, or the map"],
		["G", "Close to: troops as figures or as counters"],
		["J", "Gunfire and shell bursts on the map, on or off"],
		["Z", "Shade the ground and the enemy the picked unit cannot see"],
		["X", "Side view of the ground from the picked unit to the pointer"],
		["N", "The bars that show how each fight is going, on or off"],
		["K", "The day's rain and thick air, or fair weather"],
		["V", "How steeply the heights are drawn"],
		["F2", "Put the panels away for a clear view, or bring them back"],
		["F1", "This list"],
	]],
]

const HELP := """KEYS

Left-click: select a formation.   Click a dispatch: go to the troops it is about.   I: the state of your command.   Tab: address its brigade, division, corps or army.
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
J: gunfire and shell bursts on the map, on or off.
Z: shade what the picked unit cannot see.   X: side view of the ground to the pointer.
N: the bars that show how each fight is going, on or off.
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
var reports_panel: PanelContainer
var reports_fold: Button
var reports_order: Button           # the three trays, or everything by the hour it came in
var trays: Trays
var trays_scroll: ScrollContainer
var by_time := false
var folded := false
var writing := false
var board: ArmyBoard                # the state of the army (I)
var seat_buttons: Array = []
var side_buttons: Array = []
var seat_box: VBoxContainer
var pause_buttons: Array = []
var enemy_buttons: Array = []
var pause_hint: Label
var enemy_hint: Label
var shown_camp := "prussia"
var help: PanelContainer
var result_screen: Control
var result_text: RichTextLabel
var confirm: ConfirmationDialog
var _reports_sig := ""


func _init(p_game) -> void:
	game = p_game
	layer = game.ui_layer
	_build_reports()
	board = ArmyBoard.new(game)
	layer.add_child(board)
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
	panel.add_theme_stylebox_override("panel", Look.solid_style())
	panel.custom_minimum_size = Vector2(width, 0.0)
	centre.add_child(panel)
	return _padded(panel, 20)


# ------------------------------------------------------------ report book ----

func _build_reports() -> void:
	var panel := PanelContainer.new()
	reports_panel = panel
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	layer.add_child(panel)
	var box := _padded(panel, 10)
	box.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	box.add_child(head)
	reports_title = Look.kicker("Dispatches")
	reports_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(reports_title)
	reports_order = Button.new()
	reports_order.focus_mode = Control.FOCUS_NONE
	reports_order.add_theme_font_size_override("font_size", 14)
	reports_order.pressed.connect(func():
		by_time = not by_time
		game._update_hud())
	head.add_child(reports_order)
	reports_fold = Button.new()
	reports_fold.text = "Hide"
	reports_fold.focus_mode = Control.FOCUS_NONE
	reports_fold.add_theme_font_size_override("font_size", 14)
	reports_fold.tooltip_text = "Fold the dispatches away, or open them"
	reports_fold.pressed.connect(func():
		folded = not folded
		reports_fold.text = "Show" if folded else "Hide"
		game._update_hud())
	head.add_child(reports_fold)
	reports = RichTextLabel.new()
	reports.bbcode_enabled = true
	reports.custom_minimum_size = Vector2(470.0, 214.0)
	reports.scroll_following = true
	reports.selection_enabled = false
	reports.meta_underlined = false                 # a page of underlined text would be hard to read
	reports.meta_clicked.connect(func(id): game.go_to_report(int(str(id))))
	reports.meta_hover_started.connect(func(id): reports.tooltip_text = game.report_subject(int(str(id))))
	reports.meta_hover_ended.connect(func(_id): reports.tooltip_text = "")
	reports.focus_mode = Control.FOCUS_NONE
	reports.add_theme_font_size_override("normal_font_size", 16)
	reports.add_theme_font_size_override("bold_font_size", 16)
	reports.add_theme_constant_override("line_separation", 1)
	box.add_child(reports)
	trays_scroll = ScrollContainer.new()
	trays_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	trays_scroll.custom_minimum_size = Vector2(470.0, 96.0)
	box.add_child(trays_scroll)
	trays = Trays.new(game)
	var margin := MarginContainer.new()             # room for the scroll bar
	margin.add_theme_constant_override("margin_right", 8)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(trays)
	trays_scroll.add_child(margin)


## Which of the two is up: the trays, or the whole book by time. The umpire's notes stand in the
## book only, so the true view shows that, and so does the test table, where nobody is in command.
func _lay_reports() -> void:
	var sorted: bool = game.battle_on and not game.true_view and not by_time
	reports_order.visible = game.battle_on and not game.true_view
	reports_order.text = "All, by time" if sorted else "By urgency"
	reports_order.tooltip_text = "Every dispatch in the order it came in" if sorted else "What needs you first, then what is worth knowing"
	reports_title.text = "DISPATCHES" if sorted else (
		"DISPATCHES AND THE UMPIRE'S NOTES" if game.true_view else "DISPATCHES (NEWEST LAST)")
	reports.visible = not sorted and not folded
	trays_scroll.visible = sorted and not folded
	if sorted and trays.refresh():
		_fit_trays.call_deferred()
	reports_panel.reset_size.call_deferred()


## The trays are as tall as what is in them, up to half the screen (more with the routine open), or a strip while an order is
## being written. Run once the text has been laid out, so that its height is known.
func _fit_trays() -> void:
	if not is_instance_valid(game) or not game.is_inside_tree():
		return
	var view: Vector2 = game.get_viewport().get_visible_rect().size
	var most := 96.0 if writing else view.y * (0.62 if trays.open else 0.5)
	trays_scroll.custom_minimum_size.y = minf(trays.get_combined_minimum_size().y, most)
	reports_panel.reset_size()


func show_reports() -> void:
	_lay_reports()
	var entries: Array = game.report_entries()
	var sig := "%d|%d|%s|%s" % [entries.size(), entries[0]["id"] if entries.size() > 0 else -1, entries[entries.size() - 1]["text"] if entries.size() > 0 else "", str(game.true_view)]
	if sig == _reports_sig:
		return
	_reports_sig = sig
	var brass := Look.BRASS.lightened(0.3).to_html(false)
	var faint := Look.FAINT.darkened(0.1).to_html(false)
	var out := PackedStringArray()
	for e in entries:
		var text := _plain(str(e["text"]))
		if e["goes"]:
			text = "[url=%d]%s[/url]" % [e["id"], text]      # a click goes to the troops it is about
		if e["umpire"]:
			out.append("[color=#%s]Umpire: %s[/color]" % [faint, text])
		else:
			out.append("[color=#%s][b]%s[/b][/color]  %s" % [brass, e["time"], text])
	reports.text = "\n[font_size=6] [/font_size]\n".join(out)


## While an order is being written the dispatches give up some of their height to the form.
func make_room(making: bool) -> void:
	if making:
		board.close()
	if writing != making:
		writing = making
		_fit_trays.call_deferred()
	var tall := 96.0 if writing else 214.0
	if reports.custom_minimum_size.y != tall:
		reports.custom_minimum_size.y = tall
		reports_panel.reset_size.call_deferred()
		reports.scroll_to_line.call_deferred(maxi(0, reports.get_line_count() - 1))


# ------------------------------------------------------------------- keys ----

func _build_help() -> void:
	help = PanelContainer.new()
	help.visible = false
	help.add_theme_stylebox_override("panel", Look.solid_style())
	help.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	help.grow_vertical = Control.GROW_DIRECTION_BOTH
	layer.add_child(help)
	var box := _padded(help, 20)
	var title := Label.new()
	title.text = "The keys"
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	box.add_child(HSeparator.new())
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 34)
	box.add_child(columns)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	columns.add_child(left)
	columns.add_child(right)
	for i in HELP_TABLE.size():
		var into: VBoxContainer = left if i < 2 else right
		into.add_child(Look.kicker(str(HELP_TABLE[i][0])))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 3)
		into.add_child(grid)
		for pair in HELP_TABLE[i][1]:
			var key := Label.new()
			key.text = str(pair[0])
			key.add_theme_font_override("font", Look.font(700))
			key.add_theme_font_size_override("font_size", 16)
			key.add_theme_color_override("font_color", Look.BRASS.lightened(0.45))
			key.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			key.custom_minimum_size = Vector2(190.0, 0.0)
			grid.add_child(key)
			var what := Label.new()
			what.text = str(pair[1])
			what.add_theme_font_size_override("font_size", 16)
			what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			what.custom_minimum_size = Vector2(330.0, 0.0)
			grid.add_child(what)
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0.0, 10.0)
		into.add_child(gap)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(row)
	var shut := Button.new()
	shut.text = "  Close (F1)  "
	shut.focus_mode = Control.FOCUS_NONE
	shut.pressed.connect(toggle_help)
	row.add_child(shut)


func toggle_help() -> void:
	help.visible = not help.visible
	if help.visible:
		help.move_to_front()


# --------------------------------------------------------- opening screen ----

func _hint() -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Look.FAINT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A row of buttons of which one is down. Returns the buttons; `chosen(i)` runs on a press.
func _choice(into: Container, names: Array, chosen: Callable) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	into.add_child(row)
	var group := ButtonGroup.new()
	var out: Array = []
	for i in names.size():
		var b := Button.new()
		b.text = "  %s  " % names[i]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == 0
		b.pressed.connect(func(): chosen.call(i))
		row.add_child(b)
		out.append(b)
	return out


func _build_start() -> void:
	start = _screen()
	start.color = Color(0.04, 0.036, 0.03, 0.80)
	# The pickers of the earlier builds hold the choices (the tests set them); the buttons below drive them.
	seat_pick = OptionButton.new()
	seat_list = game.seats()
	for s in seat_list:
		seat_pick.add_item(str(s["label"]))
	pause_pick = OptionButton.new()
	for rule in PAUSE_RULES:
		pause_pick.add_item(str(rule[1]))
	enemy_pick = OptionButton.new()
	enemy_pick.add_item("The enemy thinks for himself")
	enemy_pick.add_item("The enemy follows the record")
	for held in [seat_pick, pause_pick, enemy_pick]:
		held.visible = false
		start.add_child(held)

	var box := _centred(start, 1240.0)
	box.add_theme_constant_override("separation", 10)
	box.add_child(Look.kicker("The Austro-Prussian War   ·   Bohemia   ·   3 July 1866"))
	var title := Label.new()
	title.text = "Königgrätz"
	title.add_theme_font_override("font", Look.font(500, 1))
	title.add_theme_font_size_override("font_size", 60)
	box.add_child(title)
	var under := Label.new()
	under.text = "The battle of Sadowa, fought as a Kriegsspiel: you command by written orders, and your generals carry them out in their own way."
	under.add_theme_color_override("font_color", Look.FAINT)
	box.add_child(under)
	box.add_child(HSeparator.new())

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	box.add_child(columns)

	# Left: whose place to take.
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(400.0, 0.0)
	left.add_theme_constant_override("separation", 8)
	columns.add_child(left)
	left.add_child(Look.kicker("Whose place will you take?"))
	side_buttons = _choice(left, ["Prussia", "Austria and Saxony"], func(i): _show_camp("prussia" if i == 0 else "austria"))
	for b in side_buttons:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 20)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(400.0, 452.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	seat_box = VBoxContainer.new()
	seat_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seat_box.add_theme_constant_override("separation", 3)
	scroll.add_child(seat_box)
	var seats_group := ButtonGroup.new()
	for i in seat_list.size():
		var s: Dictionary = seat_list[i]
		var b := Button.new()
		b.text = "%s\n%s" % [s["who"], s["what"]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_group = seats_group
		b.button_pressed = i == 0
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_constant_override("line_spacing", -3)
		b.set_meta("camp", s["camp"])
		b.pressed.connect(func():
			seat_pick.select(i)
			_brief())
		seat_box.add_child(b)
		seat_buttons.append(b)

	columns.add_child(VSeparator.new())

	# Right: the situation, and the rules of the day.
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	columns.add_child(right)
	right.add_child(Look.kicker("The situation at 8 o'clock"))
	briefing = Label.new()
	briefing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	briefing.custom_minimum_size = Vector2(740.0, 236.0)
	briefing.add_theme_constant_override("line_spacing", 1)
	right.add_child(briefing)
	right.add_child(HSeparator.new())
	right.add_child(Look.kicker("The enemy"))
	enemy_hint = _hint()
	enemy_buttons = _choice(right, [ENEMY_CHOICES[0][0], ENEMY_CHOICES[1][0]], func(i):
		enemy_pick.select(i)
		_brief())
	right.add_child(enemy_hint)
	right.add_child(Look.kicker("The clock"))
	pause_hint = _hint()
	pause_buttons = _choice(right, PAUSE_SHORT, func(i):
		pause_pick.select(i)
		_brief())
	right.add_child(pause_hint)
	right.add_child(Look.kicker("What you see, and who thinks"))
	fog_box = CheckBox.new()
	fog_box.text = "Reported view: the enemy is shown only where your troops can see him"
	fog_box.tooltip_text = "Off, or with T during the battle, everything on the field is shown, with the umpire's notes."
	fog_box.button_pressed = true
	right.add_child(fog_box)
	staff_box = CheckBox.new()
	staff_box.text = "Staffs: a commander given an order sets his own line, reserve and guns, and thinks again"
	staff_box.tooltip_text = "Off, a formation given an order moves as one body and does nothing you did not write."
	staff_box.button_pressed = true
	right.add_child(staff_box)

	box.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var table := Button.new()
	table.text = "  Test table  "
	table.tooltip_text = "No battle: both armies laid out, to be looked over and moved by hand (U)."
	table.pressed.connect(func():
		start.visible = false
		game._update_hud())
	row.add_child(table)
	var leave := Button.new()
	leave.text = "  Quit  "
	leave.pressed.connect(func(): game.get_tree().quit())
	row.add_child(leave)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var begin := Button.new()
	begin.text = "     Begin the battle     "
	begin.add_theme_font_size_override("font_size", 24)
	Look.primary(begin)
	begin.pressed.connect(_begin)
	row.add_child(begin)
	_show_camp("prussia")
	_brief()


## List the seats of one side.
func _show_camp(camp: String) -> void:
	shown_camp = camp
	var first := -1
	var held := false
	for i in seat_buttons.size():
		var mine: bool = str(seat_buttons[i].get_meta("camp")) == camp
		seat_buttons[i].visible = mine
		if mine and first < 0:
			first = i
		if mine and i == seat_pick.selected:
			held = true
	if not held and first >= 0:
		seat_pick.select(first)
	_brief()


func show_start() -> void:
	start.visible = true
	start.move_to_front()
	game._update_hud()


func _brief() -> void:
	if seat_list.is_empty() or briefing == null:
		return
	var s: Dictionary = seat_list[seat_pick.selected]
	# The buttons follow the choices, whoever made them.
	for i in seat_buttons.size():
		seat_buttons[i].set_pressed_no_signal(i == seat_pick.selected)
	if str(s["camp"]) != shown_camp:
		shown_camp = str(s["camp"])
		for b in seat_buttons:
			b.visible = str(b.get_meta("camp")) == shown_camp
	for i in side_buttons.size():
		side_buttons[i].set_pressed_no_signal((i == 0) == (shown_camp == "prussia"))
	for i in enemy_buttons.size():
		enemy_buttons[i].set_pressed_no_signal(i == enemy_pick.selected)
	for i in pause_buttons.size():
		pause_buttons[i].set_pressed_no_signal(i == pause_pick.selected)
	if enemy_hint != null:
		enemy_hint.text = str(ENEMY_CHOICES[enemy_pick.selected][1])
	if pause_hint != null:
		pause_hint.text = str(PAUSE_RULES[pause_pick.selected][1]).get_slice(": ", 1).capitalize().substr(0, 1) \
			+ str(PAUSE_RULES[pause_pick.selected][1]).get_slice(": ", 1).substr(1) + "."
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
	text += "\n\nYou command by writing orders in your own words. A courier carries each one, and the commander who gets " \
		+ "it may obey, use his judgement, ask, delay or misread it, according to his character. " \
		+ "The battle ends at half past six in the evening, or when you choose to end it."
	briefing.text = text


func _begin() -> void:
	start.visible = false
	game.begin_battle({
		"hq": seat_list[seat_pick.selected]["hq"], "fog": fog_box.button_pressed, "staff": staff_box.button_pressed, "enemy": "thinks" if enemy_pick.selected == 0 else "record",
		"pause": PAUSE_RULES[pause_pick.selected][0]})


# ----------------------------------------------------------------- result ----

func _build_result() -> void:
	result_screen = _screen()
	result_screen.color = Color(0.04, 0.036, 0.03, 0.74)
	var box := _centred(result_screen, 980.0)
	box.add_child(Look.kicker("The evening of 3 July 1866   ·   the umpire's account"))
	result_text = RichTextLabel.new()
	result_text.bbcode_enabled = true
	result_text.custom_minimum_size = Vector2(940.0, 640.0)
	result_text.focus_mode = Control.FOCUS_NONE
	box.add_child(result_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(row)
	var look := Button.new()
	look.text = "  Look over the field (F10 comes back here)  "
	look.pressed.connect(func():
		result_screen.visible = false
		game._update_hud())
	row.add_child(look)
	var again := Button.new()
	again.text = "  Play again  "
	Look.primary(again)
	again.pressed.connect(func(): game.get_tree().reload_current_scene())
	row.add_child(again)
	var leave := Button.new()
	leave.text = "  Quit  "
	leave.pressed.connect(func(): game.get_tree().quit())
	row.add_child(leave)


func ask_end() -> void:
	confirm.popup_centered()


static func _plain(text: String) -> String:
	return text.replace("[", "[lb]")


func result_bbcode(r: Dictionary) -> String:
	var brass := Look.BRASS.lightened(0.35).to_html(false)
	var faint := Look.FAINT.to_html(false)
	var t := "[font_size=34]%s[/font_size]\n" % _plain(str(game.scenario["title"]))
	t += "[color=#%s]%s  You were %s.[/color]\n\n" % [faint, _plain(str(r["reason"])), _plain(str(r["seat"]))]
	t += "[font_size=22][color=#%s]%s[/color][/font_size]\n\n" % [brass, _plain(str(r["verdict"]))]
	t += "[table=7]"
	for head in ["", "Men", "Lost", "On the day", "Unwounded prisoners", "On the day", "Guns lost (on the day)"]:
		t += "[cell padding=0,2,18,6][color=#%s]%s[/color][/cell]" % [faint, head]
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
	t += "[color=#%s][b]THE GROUND AT THE END[/b][/color]\n" % brass
	for pair in [["prussia", "Held by Prussian infantry"], ["austria", "Held by the Austrians and Saxons"],
			["contested", "Still fought over"], ["empty", "Held by nobody"]]:
		if held[pair[0]].size() > 0:
			t += "%s: %s.\n" % [pair[1], _plain(", ".join(held[pair[0]]))]
	t += "\n[color=#%s][b]YOUR ORDERS, AS THE UMPIRE SAW THEM[/b][/color]\n" % brass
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
	result_screen.move_to_front()
	game._update_hud()
