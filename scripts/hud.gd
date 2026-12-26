extends RefCounted
## The panels round the map during a battle: the strip along the top (who you are, the clock,
## the speed of the day, the view), the order of battle on the left, the card of the selected
## formation at the bottom left, and the small map. Nothing here knows any rule: it shows what
## main.gd says the player knows, and its buttons do what the keys do.

const Look := preload("res://scripts/look.gd")

const BAR_HEIGHT := 46.0
const EDGE := 12.0
const OOB_WIDTH := 318.0
const CARD_WIDTH := 452.0
const MAP_WIDTH := 236.0
const ROW := 30.0
const RATE_NAMES := ["×1", "×10", "×60", "×300"]
const RATE_HINTS := ["One second a second: the true rate", "Ten minutes of the day in a minute",
	"An hour of the day in a minute", "Five hours of the day in a minute"]

var game = null
var layer: CanvasLayer
var shown := true                   # F2 puts the panels away for a clear view of the field

var bar: PanelContainer
var seat_label: Label
var clock_label: Label
var state_label: Label
var weather_label: Label
var run_button: Button
var rate_buttons: Array = []
var true_button: Button
var state_button: Button            # the state of the army (scripts/army_board.gd)
var view_menu: MenuButton
var game_menu: MenuButton

var oob_panel: PanelContainer
var oob_title: Label
var oob_scroll: ScrollContainer
var oob_list: OobList
var oob_fold: Button
var oob_open := {}                  # row key -> whether what is under it is listed

var card: PanelContainer
var card_title: Label
var card_mark: Label
var card_chain: Label
var card_commander: Label
var card_bar: StrengthBar
var card_strength: Label
var card_chips: HFlowContainer
var card_lines: Label
var card_detail: Label
var card_levels_title: Label
var card_levels: HFlowContainer
var card_to: Label
var card_alert: Label
var card_actions: HBoxContainer
var order_button: Button
var split_button: Button
var recall_button: Button
var centre_button: Button
var card_looks: HBoxContainer       # what the unit sees: the shade and the side view
var shade_button: Button
var cut_button: Button
var cut_panel: PanelContainer       # the side view (sight.gd)
var cut_view: CutView
var tag: PanelContainer             # the name at the pointer
var tag_name: Label
var tag_words: Label

var map_panel: PanelContainer
var minimap: Minimap
var _map_clock := 0.0


func _init(p_game) -> void:
	game = p_game
	layer = game.ui_layer
	_build_bar()
	_build_oob()
	_build_card()
	_build_minimap()
	_build_cut()
	_build_tag()
	refresh()


# ------------------------------------------------------------- the top bar ----

func _quiet(b: BaseButton, hint: String = "") -> void:
	b.focus_mode = Control.FOCUS_NONE               # the keys belong to the map, not to the last button pressed
	b.tooltip_text = hint


func _build_bar() -> void:
	bar = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", Look.bar_style())
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.custom_minimum_size = Vector2(0.0, BAR_HEIGHT)
	layer.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	bar.add_child(row)

	# Left: the battle and the seat.
	game_menu = MenuButton.new()
	game_menu.text = " Menu "
	game_menu.flat = false
	_quiet(game_menu, "Keys, ending the battle, starting again")
	var gm := game_menu.get_popup()
	gm.add_item("The keys (F1)", 0)
	gm.add_item("Put the panels away, or bring them back (F2)", 4)
	gm.add_separator()
	gm.add_item("End the battle and see the result (F10)", 1)
	gm.add_item("Start again from the opening screen", 2)
	gm.add_item("Quit", 3)
	gm.id_pressed.connect(_game_menu)
	row.add_child(game_menu)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -4)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(names)
	names.add_child(Look.kicker(str(game.scenario["title"])))
	seat_label = Label.new()
	seat_label.add_theme_font_size_override("font_size", 17)
	names.add_child(seat_label)

	var left_gap := Control.new()
	left_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(left_gap)

	# Middle: the clock and the speed of the day.
	var times := VBoxContainer.new()
	times.add_theme_constant_override("separation", -5)
	times.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(times)
	weather_label = Look.kicker("")
	weather_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	times.add_child(weather_label)
	state_label = Label.new()
	state_label.add_theme_font_size_override("font_size", 15)
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	times.add_child(state_label)
	clock_label = Label.new()
	clock_label.add_theme_font_override("font", Look.font(600))
	clock_label.add_theme_font_size_override("font_size", 32)
	clock_label.custom_minimum_size = Vector2(84.0, 0.0)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_label.tooltip_text = "The time of day, 3 July 1866"
	clock_label.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(clock_label)
	run_button = PlayButton.new()
	run_button.custom_minimum_size = Vector2(46.0, 32.0)
	run_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_quiet(run_button, "Run or stop the clock (Space)")
	run_button.pressed.connect(func(): game.toggle_pause())
	row.add_child(run_button)
	var rates := HBoxContainer.new()
	rates.add_theme_constant_override("separation", 2)
	rates.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(rates)
	for i in RATE_NAMES.size():
		var b := Button.new()
		b.text = RATE_NAMES[i]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(48.0, 0.0)
		_quiet(b, "%s ([ and ] step down and up)" % RATE_HINTS[i])
		b.pressed.connect(func(): game.set_rate(i))
		rates.add_child(b)
		rate_buttons.append(b)

	var right_gap := Control.new()
	right_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(right_gap)

	# Right: the state of the army, and how the field is shown.
	state_button = Button.new()
	state_button.text = " Summary "
	state_button.toggle_mode = true
	_quiet(state_button, "The state of your command, as last reported: one line for each formation (I)")
	state_button.pressed.connect(func(): game._on_key(KEY_I))
	row.add_child(state_button)
	view_menu = MenuButton.new()
	view_menu.text = " View "
	view_menu.flat = false
	_quiet(view_menu, "How the field is drawn")
	var vm := view_menu.get_popup()
	vm.hide_on_checkable_item_selection = false
	vm.hide_on_item_selection = false
	vm.add_check_item("The field in 3D (C); off is the flat-on map table", 0)
	vm.add_item("", 1)                              # ground style, named in refresh()
	vm.add_item("", 2)                              # relief
	vm.add_check_item("Close to, troops stand as figures (G)", 3)
	vm.add_check_item("The day's rain and thick air (K)", 4)
	vm.add_check_item("Gunfire and shells on the map (J)", 7)
	vm.add_check_item("Shade the ground the picked unit cannot see (Z)", 8)
	vm.add_check_item("Side view from the picked unit to the pointer (X)", 9)
	vm.add_check_item("How each fight is going, as last reported (N)", 10)
	vm.add_separator()
	vm.add_item("Turn the view left (Q)", 5)
	vm.add_item("Turn the view right (E)", 6)
	vm.id_pressed.connect(_view_menu)
	row.add_child(view_menu)
	true_button = Button.new()
	true_button.text = " True view "
	true_button.toggle_mode = true
	_quiet(true_button, "The umpire's book: everything on the field, with his notes (T).\nOff, you see only what your own side has seen and reported.")
	true_button.pressed.connect(func(): game._on_key(KEY_T))
	row.add_child(true_button)
	var keys := Button.new()
	keys.text = " Keys "
	_quiet(keys, "The list of keys (F1)")
	keys.pressed.connect(func(): game.ui.toggle_help())
	row.add_child(keys)


func _game_menu(id: int) -> void:
	match id:
		0:
			game.ui.toggle_help()
		1:
			game._on_key(KEY_F10)
		2:
			game.get_tree().reload_current_scene()
		3:
			game.get_tree().quit()
		4:
			toggle_all()


func _view_menu(id: int) -> void:
	match id:
		0:
			game._on_key(KEY_C)
		1:
			game._on_key(KEY_M)
		2:
			game._on_key(KEY_V)
		3:
			game._on_key(KEY_G)
		4:
			game._on_key(KEY_K)
		5:
			game._on_key(KEY_Q)
		6:
			game._on_key(KEY_E)
		7:
			game._on_key(KEY_J)
		8:
			game._on_key(KEY_Z)
		9:
			game._on_key(KEY_X)
		10:
			game._on_key(KEY_N)


## The play and pause mark, drawn, so that it does not depend on a typeface having the signs.
class PlayButton extends Button:
	var running := false

	func _draw() -> void:
		var c := Color(0.94, 0.91, 0.83)
		var mid := size * 0.5
		if running:                                 # two bars: press to stop
			draw_rect(Rect2(mid.x - 7.0, mid.y - 8.0, 5.0, 16.0), c)
			draw_rect(Rect2(mid.x + 2.0, mid.y - 8.0, 5.0, 16.0), c)
		else:                                       # a triangle: press to run
			draw_colored_polygon(PackedVector2Array([
				Vector2(mid.x - 6.0, mid.y - 9.0), Vector2(mid.x + 9.0, mid.y), Vector2(mid.x - 6.0, mid.y + 9.0)]), c)


# -------------------------------------------------------- order of battle ----

func _titled(panel: PanelContainer, title: String, pad: int = 10) -> VBoxContainer:
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, pad)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)
	if title != "":
		box.add_child(Look.kicker(title))
	return box


func _build_oob() -> void:
	oob_panel = PanelContainer.new()
	oob_panel.position = Vector2(EDGE, BAR_HEIGHT + EDGE + 6.0)
	layer.add_child(oob_panel)
	var box := _titled(oob_panel, "")
	var head := HBoxContainer.new()
	box.add_child(head)
	oob_title = Look.kicker("Your command")
	oob_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(oob_title)
	oob_fold = Button.new()
	oob_fold.text = "Hide"
	oob_fold.add_theme_font_size_override("font_size", 14)
	_quiet(oob_fold, "Fold the order of battle away, or open it")
	oob_fold.pressed.connect(func():
		oob_scroll.visible = not oob_scroll.visible
		oob_fold.text = "Hide" if oob_scroll.visible else "Show"
		oob_panel.reset_size())
	head.add_child(oob_fold)
	oob_scroll = ScrollContainer.new()
	oob_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	oob_scroll.custom_minimum_size = Vector2(OOB_WIDTH, 120.0)
	box.add_child(oob_scroll)
	oob_list = OobList.new()
	oob_list.hud = self
	oob_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oob_scroll.add_child(oob_list)


## The rows of the order of battle, drawn and clicked as one control.
class OobList extends Control:
	const Look := preload("res://scripts/look.gd")
	var hud = null
	var rows: Array = []
	var hover := -1

	func _ready() -> void:
		mouse_exited.connect(func():
			hover = -1
			queue_redraw())

	func set_rows(r: Array) -> void:
		rows = r
		custom_minimum_size = Vector2(0.0, rows.size() * ROW)
		queue_redraw()

	func _row_at(p: Vector2) -> int:
		var i := int(p.y / ROW)
		return i if i >= 0 and i < rows.size() else -1

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			var h := _row_at(event.position)
			if h != hover:
				hover = h
				queue_redraw()
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var i := _row_at(event.position)
			if i < 0:
				return
			var n: Dictionary = rows[i]
			var x0 := 6.0 + 14.0 * int(n["depth"])
			accept_event()
			if not n["kids"].is_empty() and event.position.x < x0 + 16.0:
				hud.oob_open[n["key"]] = not n["open"]
				hud.refresh()
				return
			hud.pick_row(n, event.double_click)

	func _get_tooltip(at: Vector2) -> String:
		var i := _row_at(at)
		if i < 0:
			return ""
		var n: Dictionary = rows[i]
		var t := str(n["label"])
		if str(n["sub"]) != "":
			t += ", " + str(n["sub"])
		t += "\n%s of %s men" % [hud.game.num(int(n["men"])), hud.game.num(int(n["start"]))]
		if n["unit"] == null:
			t += " in %d bodies" % int(n["units"])
		t += "\n" + hud.state_words(n)
		if n["waiting"]:
			t += "\nHe is waiting for your answer."
		t += "\nClick to select; double-click to go there."
		return t

	func _draw() -> void:
		var f := get_theme_default_font()
		var small := 14
		for i in rows.size():
			var n: Dictionary = rows[i]
			var y := i * ROW
			var depth := int(n["depth"])
			var x0 := 6.0 + 14.0 * depth
			if n["selected"]:
				draw_rect(Rect2(0.0, y + 1.0, size.x, ROW - 2.0), Color(Look.BRASS, 0.32))
				draw_rect(Rect2(0.0, y + 1.0, 3.0, ROW - 2.0), Look.BRASS.lightened(0.3))
			elif i == hover:
				draw_rect(Rect2(0.0, y + 1.0, size.x, ROW - 2.0), Color(1, 1, 1, 0.06))
			# The mark that opens and shuts a formation.
			if not n["kids"].is_empty():
				var c := Vector2(x0 + 5.0, y + ROW * 0.5)
				var tri := PackedVector2Array([c + Vector2(-4, -3), c + Vector2(4, -3), c + Vector2(0, 4)]) if n["open"] \
					else PackedVector2Array([c + Vector2(-3, -4), c + Vector2(4, 0), c + Vector2(-3, 4)])
				draw_colored_polygon(tri, Look.FAINT)
			# How it stands: a dot, green, amber or red.
			var tone: Color = Look.tone(hud.tone_of(n))
			draw_circle(Vector2(x0 + 20.0, y + ROW * 0.5), 4.0, tone)
			# Strength at the right: the number, and a bar of what is left.
			var men: String = hud.game.num(int(n["men"]))
			var mw: float = f.get_string_size(men, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
			var right: float = size.x - 6.0
			draw_string(f, Vector2(right - mw, y + 16.0), men, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Look.FAINT)
			var share := clampf(float(n["men"]) / maxf(1.0, float(n["start"])), 0.0, 1.0)
			draw_rect(Rect2(right - 46.0, y + 21.0, 46.0, 3.0), Color(0, 0, 0, 0.5))
			draw_rect(Rect2(right - 46.0, y + 21.0, 46.0 * share, 3.0), tone)
			# What it is doing: a red mark in action, an arrow on the march.
			var mark_x: float = right - 60.0
			if n["engaged"]:
				draw_line(Vector2(mark_x - 5, y + 9), Vector2(mark_x + 5, y + 19), Look.BAD, 2.0, true)
				draw_line(Vector2(mark_x + 5, y + 9), Vector2(mark_x - 5, y + 19), Look.BAD, 2.0, true)
			elif n["marching"]:
				draw_line(Vector2(mark_x - 6, y + 14), Vector2(mark_x + 3, y + 14), Look.FAINT, 2.0, true)
				draw_colored_polygon(PackedVector2Array([
					Vector2(mark_x + 2, y + 9.5), Vector2(mark_x + 7, y + 14), Vector2(mark_x + 2, y + 18.5)]), Look.FAINT)
			if n["waiting"]:
				draw_string(f, Vector2(mark_x - 22.0, y + 21.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Look.WARN)
			# The name, and its commander if there is room.
			var room: float = mark_x - 30.0 - (x0 + 30.0)
			var size_px := 17 if depth == 0 else 16
			var name_col: Color = Look.INK if depth < 2 or n["selected"] else Look.INK.darkened(0.12)
			var label := str(n["label"])
			var lw: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
			draw_string(f, Vector2(x0 + 30.0, y + 21.0), label, HORIZONTAL_ALIGNMENT_LEFT, room, size_px, name_col)
			var sub := str(n["sub"])
			if sub != "" and lw + 12.0 + f.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x <= room:
				draw_string(f, Vector2(x0 + 38.0 + lw, y + 21.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Look.FAINT)


func tone_of(n: Dictionary) -> String:
	if int(n["worst"]) >= 2 and int(n["broken"]) * 3 >= int(n["units"]):
		return "bad"
	if int(n["worst"]) >= 1:
		return "warn"
	return "good"


func state_words(n: Dictionary) -> String:
	var how := "Steady"
	if n["unit"] != null:
		how = ["Steady", "Shaken", "Retreating", "Routed"][int(n["worst"])]
	elif int(n["broken"]) > 0:
		how = "%d of its %d bodies broken" % [int(n["broken"]), int(n["units"])]
	elif int(n["worst"]) == 1:
		how = "Some of it shaken"
	var doing := "halted"
	if n["engaged"]:
		doing = "in action"
	elif n["marching"]:
		doing = "on the march"
	return "%s, %s." % [how, doing]


func pick_row(n: Dictionary, go_there: bool) -> void:
	if n["unit"] != null:
		game._close_order_panel()
		game._select(n["unit"])
		game.set_scope(0)
	else:
		game.select_formation(n["prefix"], n["side"])
	if go_there:
		game.look_at_point(game.group_centre())
	game._update_hud()


# ------------------------------------------------------ the selection card ----

func _build_card() -> void:
	card = PanelContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, int(EDGE))
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	layer.add_child(card)
	var box := _titled(card, "", 12)
	box.custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	box.add_theme_constant_override("separation", 5)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	card_mark = Label.new()
	card_mark.add_theme_font_override("font", Look.font(700, 1))
	card_mark.add_theme_font_size_override("font_size", 15)
	card_mark.add_theme_color_override("font_color", Look.BRASS.lightened(0.3))
	card_mark.tooltip_text = "Its size mark: X a brigade, XX a division, XXX a corps, XXXX an army"
	card_mark.mouse_filter = Control.MOUSE_FILTER_STOP
	head.add_child(card_mark)
	card_title = Label.new()
	card_title.add_theme_font_override("font", Look.font(600))
	card_title.add_theme_font_size_override("font_size", 23)
	card_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_title.custom_minimum_size = Vector2(CARD_WIDTH - 130.0, 0.0)
	card_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(card_title)
	centre_button = Button.new()
	centre_button.text = "Go to"
	centre_button.add_theme_font_size_override("font_size", 14)
	centre_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_quiet(centre_button, "Bring it to the middle of the view")
	centre_button.pressed.connect(func(): game.look_at_point(game.group_centre()))
	head.add_child(centre_button)
	card_chain = Label.new()
	card_chain.add_theme_font_size_override("font_size", 15)
	card_chain.add_theme_color_override("font_color", Look.FAINT)
	card_chain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_chain.custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	box.add_child(card_chain)
	card_commander = Label.new()
	card_commander.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_commander.custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	box.add_child(card_commander)
	card_bar = StrengthBar.new()
	card_bar.custom_minimum_size = Vector2(0.0, 7.0)
	box.add_child(card_bar)
	card_strength = Label.new()
	card_strength.add_theme_font_size_override("font_size", 16)
	box.add_child(card_strength)
	card_chips = HFlowContainer.new()
	card_chips.add_theme_constant_override("h_separation", 6)
	card_chips.add_theme_constant_override("v_separation", 4)
	box.add_child(card_chips)
	card_lines = Label.new()
	card_lines.add_theme_font_size_override("font_size", 16)
	card_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_lines.custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	box.add_child(card_lines)
	card_detail = Label.new()
	card_detail.add_theme_font_size_override("font_size", 14)
	card_detail.add_theme_color_override("font_color", Look.FAINT)
	card_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_detail.custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	box.add_child(card_detail)
	card_alert = Label.new()
	card_alert.add_theme_color_override("font_color", Look.WARN.lightened(0.2))
	card_alert.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_alert.custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	box.add_child(card_alert)
	card_levels_title = Look.kicker("The order goes to")
	card_levels_title.tooltip_text = "An order can go to a brigade, or to the division, corps or army it belongs to (Tab steps up)"
	card_levels_title.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_child(card_levels_title)
	card_levels = HFlowContainer.new()
	card_levels.add_theme_constant_override("h_separation", 4)
	card_levels.add_theme_constant_override("v_separation", 4)
	box.add_child(card_levels)
	card_to = Label.new()
	card_to.add_theme_font_size_override("font_size", 15)
	card_to.add_theme_color_override("font_color", Look.FAINT)
	card_to.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_to.custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	box.add_child(card_to)
	card_looks = HBoxContainer.new()
	card_looks.add_theme_constant_override("separation", 6)
	box.add_child(card_looks)
	shade_button = Button.new()
	shade_button.text = "What it sees (Z)"
	shade_button.toggle_mode = true
	shade_button.add_theme_font_size_override("font_size", 16)
	_quiet(shade_button, "Darken the ground it cannot see, and the enemy units it cannot see")
	shade_button.pressed.connect(func(): game._on_key(KEY_Z))
	card_looks.add_child(shade_button)
	cut_button = Button.new()
	cut_button.text = "Side view (X)"
	cut_button.toggle_mode = true
	cut_button.add_theme_font_size_override("font_size", 16)
	_quiet(cut_button, "A cut through the ground from it to wherever you point on the map,\nshowing what hides the one from the other")
	cut_button.pressed.connect(func(): game._on_key(KEY_X))
	card_looks.add_child(cut_button)
	card_actions = HBoxContainer.new()
	card_actions.add_theme_constant_override("separation", 6)
	box.add_child(card_actions)
	order_button = Button.new()
	order_button.text = "  Write an order (O)  "
	order_button.add_theme_font_size_override("font_size", 19)
	Look.primary(order_button)
	_quiet(order_button, "Write it an order in your own words. A courier carries it.\nRight-clicking the map begins an order to go there.")
	order_button.pressed.connect(func(): game._open_order_panel(""))
	card_actions.add_child(order_button)
	split_button = Button.new()
	_quiet(split_button, "Show a brigade as its battalions, or put it together again")
	split_button.pressed.connect(func(): game._on_key(KEY_B))
	card_actions.add_child(split_button)
	recall_button = Button.new()
	recall_button.text = "Recall the courier (R)"
	_quiet(recall_button, "Send a fast rider after the last courier still on the road")
	recall_button.pressed.connect(func(): game._on_key(KEY_R))
	card_actions.add_child(recall_button)


## What is left of a formation, as a bar.
class StrengthBar extends Control:
	const Look := preload("res://scripts/look.gd")
	var share := 1.0
	var colour := Color.WHITE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(0.0, 0.0, size.x * clampf(share, 0.0, 1.0), size.y), colour)
		draw_rect(Rect2(Vector2.ZERO, size), Look.BRASS.darkened(0.45), false, 1.0)


func _refresh_card() -> void:
	var v: Dictionary = game.selection_view()
	var none: bool = game.selected == null
	card_mark.visible = str(v["mark"]) != ""
	card_mark.text = str(v["mark"])
	centre_button.visible = not none
	card_looks.visible = not none and game.selected.kind != "hq"
	shade_button.button_pressed = game.sight.shade_on
	cut_button.button_pressed = game.sight.cut_on
	if none:
		card_title.text = "Nothing selected"
		card_chain.text = "Click a formation on the map, or a line of your command on the left."
		if game.battle_on and not game.battle_over:
			card_chain.text += " Then write it an order: it goes by courier, and its commander carries it out in his own way."
	else:
		card_title.text = str(v["title"])
		card_chain.text = str(v["chain"])
	card_chain.visible = card_chain.text != ""
	card_commander.visible = str(v["commander"]) != ""
	card_commander.text = "Commander: %s" % v["commander"]
	var has_men: bool = int(v["men"]) >= 0
	card_bar.visible = has_men
	card_strength.visible = has_men
	if has_men:
		card_bar.share = float(v["men"]) / maxf(1.0, float(v["men_start"]))
		card_bar.colour = Look.tone(str(v["chips"][0][1])) if not v["chips"].is_empty() else Look.GOOD
		card_bar.queue_redraw()
		card_strength.text = str(v["strength"])
	for c in card_chips.get_children():
		card_chips.remove_child(c)
		c.queue_free()
	for pair in v["chips"]:
		card_chips.add_child(Look.chip(str(pair[0]), str(pair[1])))
	card_chips.visible = not v["chips"].is_empty()
	card_lines.text = "\n".join(v["lines"])
	card_lines.visible = card_lines.text != ""
	card_detail.text = "\n".join(v["detail"])
	card_detail.visible = card_detail.text != ""
	card_alert.text = str(v["alert"])
	card_alert.visible = card_alert.text != ""
	for c in card_levels.get_children():
		card_levels.remove_child(c)
		c.queue_free()
	var levels: Array = v["levels"]
	var choice: bool = levels.size() > 1 or (levels.size() == 1 and int(levels[0]["scope"]) != game.scope)
	card_levels_title.visible = choice
	card_levels.visible = choice
	for lv in levels:
		var b := Button.new()
		b.text = " %s " % lv["label"]
		b.toggle_mode = true
		b.button_pressed = int(lv["scope"]) == game.scope
		b.add_theme_font_size_override("font_size", 16)
		b.theme = Look.theme()
		_quiet(b, "Address the order to %s" % lv["label"])
		var to := int(lv["scope"])
		b.pressed.connect(func(): game.set_scope(to))
		card_levels.add_child(b)
	card_to.text = str(v["to"])
	card_to.visible = card_to.text != ""
	order_button.visible = bool(v["can_order"])
	split_button.visible = str(v["can_split"]) != ""
	split_button.text = str(v["can_split"])
	var riding := false
	for cr in game.couriers:
		if not cr.has("chase") and not cr.has("copy_for") and not cr["order"].get("ai", false):
			riding = true
	recall_button.visible = riding and game.battle_on and not game.battle_over
	card_actions.visible = order_button.visible or split_button.visible or recall_button.visible
	card.reset_size()
	card.size = card.get_combined_minimum_size()


# ------------------------------------------------------------ the small map ----

func _build_minimap() -> void:
	map_panel = PanelContainer.new()
	layer.add_child(map_panel)
	var box := _titled(map_panel, "", 5)
	minimap = Minimap.new()
	minimap.game = game
	var tall: float = MAP_WIDTH * game.terrain.size.y / game.terrain.size.x
	minimap.custom_minimum_size = Vector2(MAP_WIDTH, tall)
	minimap.tooltip_text = "The whole field, north at the top. Click or drag to look there."
	box.add_child(minimap)
	map_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, int(EDGE))
	map_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	map_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN


## The whole field at a glance: the map sheet, every body the player knows of, and the part
## of the field on the screen.
class Minimap extends Control:
	const Look := preload("res://scripts/look.gd")
	var game = null

	func _to_map(p: Vector2) -> Vector2:
		return Vector2(p.x / game.terrain.size.x * size.x, p.y / game.terrain.size.y * size.y)

	func _gui_input(event: InputEvent) -> void:
		var go := false
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			go = true
		elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			go = true
		if go:
			accept_event()
			game.dispatches.stop()
			game.look_at_point(Vector2(event.position.x / size.x * game.terrain.size.x,
				event.position.y / size.y * game.terrain.size.y))
			queue_redraw()

	func _ready() -> void:
		clip_contents = true              # the outline of the view stops at the map's edge

	func _draw() -> void:
		if game.topo_tex != null:
			draw_texture_rect(game.topo_tex, Rect2(Vector2.ZERO, size), false, Color(0.82, 0.8, 0.74))
		else:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.45, 0.47, 0.36))
		var hiding: bool = game._hiding()
		for c in game.counters:
			if not c.active or (hiding and c.unseen):
				continue
			var at := _to_map(c.center)
			var r := 2.0 if c.kind != "hq" else 1.5
			draw_rect(Rect2(at - Vector2(r + 1.0, r + 1.0), Vector2(r + 1.0, r + 1.0) * 2.0), Color(0.05, 0.05, 0.05, 0.85))
			draw_rect(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), Look.BRASS.lightened(0.55) if c.in_group or c.selected else c.fill)
		# The ground on the screen.
		var corners: PackedVector2Array = game.view_corners()
		var pts := PackedVector2Array()
		for p in corners:
			pts.append(_to_map(p).clamp(Vector2(-40, -40), size + Vector2(40, 40)))
		pts.append(pts[0])
		draw_polyline(pts, Color(0, 0, 0, 0.7), 3.0, true)
		draw_polyline(pts, Color(1.0, 0.96, 0.8), 1.5, true)
		draw_rect(Rect2(Vector2.ZERO, size), Look.BRASS.darkened(0.3), false, 1.0)


# ------------------------------------------------------- what the ground does ----

func _build_cut() -> void:
	cut_panel = PanelContainer.new()
	layer.add_child(cut_panel)
	var box := _titled(cut_panel, "", 10)
	cut_view = CutView.new()
	cut_view.custom_minimum_size = Vector2(620.0, 190.0)
	cut_view.tooltip_text = "The ground from the picked unit (left) to where you point (right), heights drawn larger than life.\nGreen: woods. Red: villages."
	box.add_child(cut_view)
	cut_panel.position = Vector2(EDGE * 2.0 + OOB_WIDTH + 24.0, BAR_HEIGHT + EDGE + 8.0)
	cut_panel.visible = false


## The side view has changed (sight.gd). An empty cut puts it away.
func show_cut(cut: Dictionary) -> void:
	cut_view.cut = cut
	cut_panel.visible = not cut.is_empty() and bar.visible and not (game.ui != null and game.ui.board != null and game.ui.board.is_open())
	cut_view.queue_redraw()


## A cut through the ground: its line, the woods and villages on it, and the line of sight.
class CutView extends Control:
	const Look := preload("res://scripts/look.gd")
	const LEFT := 10.0
	const TOP := 58.0
	const FOOT := 26.0
	var cut := {}

	func _draw() -> void:
		if cut.is_empty():
			return
		var font := Look.font(600)
		var seen: bool = cut["seen"]
		draw_string(font, Vector2(LEFT, 20.0), cut["title"], HORIZONTAL_ALIGNMENT_LEFT, size.x - LEFT * 2.0, 19, Look.INK)
		draw_string(font, Vector2(LEFT, 42.0), cut["verdict"], HORIZONTAL_ALIGNMENT_LEFT, size.x - LEFT * 2.0, 17, Look.tone("good" if seen else "warn"))
		var pts: Array = cut["points"]
		var low: float = minf(cut["eye"], cut["mark"])
		var high: float = maxf(cut["eye"], cut["mark"])
		for p in pts:
			low = minf(low, p[1])
			high = maxf(high, p[1] + p[2])
		high = maxf(high, low + 20.0)               # nearly flat ground is drawn nearly flat
		var far: float = maxf(1.0, pts[-1][0])
		var foot := size.y - FOOT
		var at := func(along: float, metres: float) -> Vector2:
			return Vector2(lerpf(LEFT, size.x - LEFT, along / far), lerpf(foot - 8.0, TOP, (metres - low) / (high - low)))
		for i in pts.size() - 1:
			var a: Array = pts[i]
			var b: Array = pts[i + 1]
			var pa: Vector2 = at.call(a[0], a[1])
			var pb: Vector2 = at.call(b[0], b[1])
			_piece(pa, pb, Vector2(pb.x, foot), Vector2(pa.x, foot), Color(0.50, 0.42, 0.24))
			if a[2] > 0.0 and b[2] > 0.0:
				_piece(at.call(a[0], a[1] + a[2]), at.call(b[0], b[1] + b[2]), pb, pa,
					Color(0.18, 0.40, 0.17) if a[2] > 8.0 else Color(0.58, 0.24, 0.16))
		var eye: Vector2 = at.call(0.0, cut["eye"])
		var mark: Vector2 = at.call(far, cut["mark"])
		var stop: int = cut["stop"]
		var end := mark if seen else (eye if stop < 0 else eye.lerp(mark, float(pts[stop][0]) / far))
		if end != eye:
			draw_line(eye, end, Color(0.55, 0.90, 0.45), 2.5, true)
		if not seen:
			draw_dashed_line(end, mark, Color(0.95, 0.35, 0.20), 2.0, 7.0)
			if stop >= 0:
				draw_circle(end, 5.0, Color(0.95, 0.35, 0.20))
		draw_circle(eye, 5.0, Look.BRASS.lightened(0.5))
		draw_circle(mark, 5.0, Color.WHITE)
		var each := 1000.0 if far > 2500.0 else (500.0 if far > 1000.0 else 200.0)
		for i in int(far / each) + 1:
			var x: float = at.call(i * each, low).x
			draw_line(Vector2(x, foot), Vector2(x, foot + 4.0), Look.FAINT)
			var words := "%d m" % int(i * each) if each < 1000.0 else "%d km" % i
			draw_string(font, Vector2(clampf(x - 18.0, 0.0, size.x - 40.0), size.y - 4.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Look.FAINT)

	## A four-cornered piece as two triangles, leaving out the empty ones (which the engine refuses).
	func _piece(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
		for t in [[a, b, c], [a, c, d]]:
			if absf((t[1] - t[0]).cross(t[2] - t[0])) > 0.01:
				draw_primitive(PackedVector2Array(t), PackedColorArray([col, col, col]), PackedVector2Array())


func _build_tag() -> void:
	tag = PanelContainer.new()
	tag.add_theme_stylebox_override("panel", Look.solid_style())
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.z_index = 10
	layer.add_child(tag)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 8)
	tag.add_child(pad)
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", -2)
	pad.add_child(lines)
	tag_name = Label.new()
	tag_name.add_theme_font_override("font", Look.font(600))
	tag_name.add_theme_font_size_override("font_size", 17)
	lines.add_child(tag_name)
	tag_words = Label.new()
	tag_words.add_theme_font_size_override("font_size", 15)
	tag_words.add_theme_color_override("font_color", Look.FAINT)
	lines.add_child(tag_words)
	tag.visible = false


## The unit under the pointer: its name and its state in words. An enemy known only by sight has no name.
func show_tag(c, at: Vector2) -> void:
	tag.visible = c != null and bar.visible
	if not tag.visible:
		return
	tag_name.text = str(c.info["name"]) if game._known(c) else "Enemy %s" % {"infantry": "infantry", "cavalry": "cavalry",
		"artillery": "guns", "hq": "headquarters"}.get(c.kind, "troops")
	tag_words.text = game._state_words(c)
	tag_words.visible = tag_words.text != ""
	tag.reset_size()
	var room: Vector2 = game.get_viewport().get_visible_rect().size - tag.get_combined_minimum_size()
	tag.position = (at + Vector2(16.0, 14.0)).clamp(Vector2.ZERO, room)


# ------------------------------------------------------------------ upkeep ----

func toggle_all() -> void:
	shown = not shown
	refresh()


## Called every frame: the small map follows the camera and the troops.
func tick(delta: float) -> void:
	if tag.visible and game.get_viewport().gui_get_hovered_control() != null:
		tag.visible = false                         # the pointer has gone on to a panel
	_map_clock += delta
	if _map_clock >= 0.12 and map_panel.visible:
		_map_clock = 0.0
		minimap.queue_redraw()


## Bring every panel up to date with the game. Called whenever main.gd repaints its text.
func refresh() -> void:
	var covered: bool = game.ui != null and game.ui.blocking()
	var on: bool = shown and not covered
	bar.visible = not covered
	oob_panel.visible = on
	# The state of the army takes the room of the unit's card and of the side view while it is open.
	var board_open: bool = game.ui != null and game.ui.board != null and game.ui.board.is_open() and game.battle_on
	card.visible = on and not board_open
	map_panel.visible = on
	cut_panel.visible = not covered and not board_open and not cut_view.cut.is_empty()
	if game.ui != null and game.ui.reports_panel != null:
		game.ui.reports_panel.visible = on
		# The small map stands to the left of the dispatches.
		map_panel.offset_right = -(EDGE * 2.0 + game.ui.reports_panel.size.x)
		map_panel.offset_left = map_panel.offset_right - map_panel.size.x
	if covered:
		return
	var seat = game.seat_hq[game.player_side]
	seat_label.text = "%s, %s" % [seat.info["commander"], game.short_name(str(seat.info["hq_of"]).get_slice("|",
		str(seat.info["hq_of"]).get_slice_count("|") - 1))]
	if not game.battle_on:
		seat_label.text += "   (test table)"
	if game.umpire_mode:
		seat_label.text += "   UMPIRE MODE"
	clock_label.text = game._clock(game.game_seconds)
	weather_label.text = game.weather_word().to_upper() if game.weather_shown else "FAIR WEATHER SHOWN"
	var writing: bool = game.battle_on and game.pause_rule != "free" and game.order_panel != null and game.order_panel.visible
	var running: bool = not game.paused or writing
	if game.battle_over:
		state_label.text = "The battle is over"
		running = false
	elif writing:
		state_label.text = "The clock runs while you write"
	elif game.paused:
		state_label.text = "Clock stopped"
	else:
		state_label.text = "Clock running"
	state_label.add_theme_color_override("font_color", Look.INK if running else Look.WARN)
	run_button.running = running
	run_button.disabled = game.battle_over
	run_button.queue_redraw()
	for i in rate_buttons.size():
		rate_buttons[i].button_pressed = i == game.rate_index
	true_button.button_pressed = game.true_view
	state_button.visible = game.battle_on
	if game.ui != null:
		state_button.button_pressed = game.ui.board.is_open()
		game.ui.board.refresh(on)
	var vm := view_menu.get_popup()
	vm.set_item_checked(vm.get_item_index(0), game.perspective)
	vm.set_item_text(vm.get_item_index(1), "Ground: %s (M changes it)" % game.terrain.STYLE_NAMES[game.terrain.style])
	vm.set_item_text(vm.get_item_index(2), "Relief: heights ×%d (V changes it)" % int(game.terrain.exaggeration))
	vm.set_item_checked(vm.get_item_index(3), game.figures_wanted)
	vm.set_item_checked(vm.get_item_index(4), game.weather_shown)
	vm.set_item_checked(vm.get_item_index(7), game.fighting.shown)
	vm.set_item_checked(vm.get_item_index(8), game.sight.shade_on)
	vm.set_item_checked(vm.get_item_index(9), game.sight.cut_on)
	vm.set_item_checked(vm.get_item_index(10), game.balance.shown)
	if not on:
		return
	_refresh_card()
	# The order of battle takes the room between the top bar and the selection card.
	var rows: Array = game.formation_tree(oob_open)
	oob_list.set_rows(rows)
	oob_title.text = "YOUR COMMAND" if game.battle_on else "ORDER OF BATTLE"
	_fit_oob.call_deferred()


## The order of battle is as tall as its rows, or as the room above the selection card. Run
## once the card has been laid out again, so that its new height is known.
func _fit_oob() -> void:
	if not is_instance_valid(game) or not game.is_inside_tree():
		return                                      # the battle was put away before this ran
	var view: Vector2 = game.get_viewport().get_visible_rect().size
	var card_tall: float = maxf(card.size.y, card.get_combined_minimum_size().y) if card.visible else 0.0
	var room: float = view.y - oob_panel.position.y - card_tall - EDGE * 2.0 - 62.0
	oob_scroll.custom_minimum_size.y = clampf(oob_list.rows.size() * ROW, ROW * 2.0, maxf(ROW * 3.0, room))
	oob_panel.reset_size()
