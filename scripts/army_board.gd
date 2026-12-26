extends PanelContainer
## The state of the army (I): one line for each formation directly under the player, worst first,
## as its commander last reported it, with the hour that report came in. What stands in it is
## worked out in dispatches.gd (state); a click on a line goes to those troops.

const Look := preload("res://scripts/look.gd")
const Hud := preload("res://scripts/hud.gd")
const Trays := preload("res://scripts/trays.gd")
const COLUMNS := [["Formation", 236.0], ["State", 138.0], ["Where", 136.0], ["Lost", 100.0],
	["Enemy before him", 196.0], ["Asks for, or news", 214.0], ["Last heard", 116.0]]

var game = null
var title: Label
var word: Label
var list: VBoxContainer
var scroll: ScrollContainer
var rows: Array = []
var _open := false
var _sig := ""


func _init(p_game) -> void:
	game = p_game
	visible = false
	add_theme_stylebox_override("panel", Look.solid_style())
	position = Vector2(Hud.EDGE, Hud.BAR_HEIGHT + Hud.EDGE + 6.0)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	margin.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	title = Look.kicker("The state of your command")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Trays._text("As last reported to you, worst first. Click a line to go there.", 15, Look.FAINT))
	var shut := Button.new()
	shut.text = "Close"
	shut.focus_mode = Control.FOCUS_NONE
	shut.tooltip_text = "Put it away (I or Esc)"
	shut.add_theme_font_size_override("font_size", 14)
	shut.pressed.connect(close)
	head.add_child(shut)
	word = Trays._text("", 20, Look.INK)
	word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	word.custom_minimum_size.x = 600.0
	box.add_child(word)
	var names := HBoxContainer.new()
	names.add_theme_constant_override("separation", 6)
	box.add_child(names)
	for c in COLUMNS:
		var l := Look.kicker(str(c[0]))
		l.add_theme_font_size_override("font_size", 11)
		names.add_child(_cell(l, c[1]))
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)


func is_open() -> bool:
	return _open


func toggle() -> void:
	if _open:
		close()
		return
	_open = true
	_sig = ""
	game._close_order_panel()                       # both want the same part of the screen
	game.panels.refresh()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	game.panels.refresh()                           # the unit's card comes back


## Called with the other panels; `on` is false while a screen covers the map.
func refresh(on: bool) -> void:
	visible = _open and on and game.battle_on
	if not visible:
		return
	rows = game.dispatches.state()
	var sig := str(rows.map(func(r): return [r["name"], r["state"], r["where"], r["loss"], r["foe"], r["asks"], r["news"], r["heard"]]))
	if sig == _sig:
		return
	_sig = sig
	word.text = game.dispatches.in_a_word(rows)
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	for r in rows:
		list.add_child(_row(r))
	_fit.call_deferred()


func _fit() -> void:
	if not is_instance_valid(game) or not is_inside_tree():
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	scroll.custom_minimum_size.y = minf(list.get_combined_minimum_size().y, view.y - position.y - 190.0)
	reset_size()
	position.x = maxf(Hud.EDGE, view.x - size.x - Hud.EDGE)


func _cell(c: Control, wide: float) -> Control:
	var box := MarginContainer.new()
	box.custom_minimum_size.x = wide
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if c is Label:
		c.clip_text = true
		c.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(c)
	return box


func _row(r: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	var plain := StyleBoxFlat.new()
	plain.bg_color = Color(1, 1, 1, 0.0)
	plain.border_color = Look.BRASS.darkened(0.55)
	plain.border_width_top = 1
	plain.content_margin_top = 3
	plain.content_margin_bottom = 3
	var lit := plain.duplicate()
	lit.bg_color = Color(Look.BRASS, 0.22)
	p.add_theme_stylebox_override("panel", plain)
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p.tooltip_text = "Go to %s" % r["name"]
	p.mouse_entered.connect(func(): p.add_theme_stylebox_override("panel", lit))
	p.mouse_exited.connect(func(): p.add_theme_stylebox_override("panel", plain))
	p.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			p.accept_event()
			pick(r))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(line)
	var who := HBoxContainer.new()
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who.add_child(Trays._text(str(r["name"]), 17, Look.INK, true))
	if r["who"] != "" and not str(r["who"]).contains(str(r["name"])) and str(r["name"]).length() < 20:
		var l := Trays._text(str(r["who"]), 15, Look.FAINT)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.add_child(l)
	line.add_child(_cell(who, COLUMNS[0][1]))
	var state := HBoxContainer.new()
	state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	state.add_child(Look.chip(str(r["state"]), str(r["tone"])))
	line.add_child(_cell(state, COLUMNS[1][1]))
	line.add_child(_cell(Trays._text(str(r["where"]), 16, Look.INK), COLUMNS[2][1]))
	var loss := LossBar.new()
	loss.share = float(r["loss"])
	loss.custom_minimum_size = Vector2(COLUMNS[3][1], 20.0)
	loss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(loss)
	line.add_child(_cell(Trays._text(str(r["foe"]), 16, Look.INK), COLUMNS[4][1]))
	var asks: String = r["asks"] if r["asks"] != "" else r["news"]
	line.add_child(_cell(Trays._text(asks, 16, Look.INK if r["asks"] != "" else Look.FAINT), COLUMNS[5][1]))
	line.add_child(_cell(Trays._text(str(r["heard"]), 16, Look.WARN if r["stale"] else Look.INK), COLUMNS[6][1]))
	return p


## A click on a line: the board gives way to the map, with those troops on it.
func pick(r: Dictionary) -> void:
	close()
	game.dispatches.go_to(r["about"])


## Men lost, as a bar that is full at two fifths, and the figure; a dash where he has not said.
class LossBar extends Control:
	const Look := preload("res://scripts/look.gd")
	var share := -1.0

	func _draw() -> void:
		var f := get_theme_default_font()
		if share < 0.0:
			draw_string(f, Vector2(0.0, 15.0), "–", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Look.FAINT)
			return
		var colour := Look.GOOD if share < 0.02 else (Look.WARN if share < 0.15 else Look.BAD)
		draw_rect(Rect2(0.0, 8.0, 56.0, 5.0), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(0.0, 8.0, 56.0 * clampf(share / 0.4, 0.02, 1.0), 5.0), colour)
		draw_string(f, Vector2(63.0, 15.0), "%d%%" % roundi(share * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Look.FAINT)
