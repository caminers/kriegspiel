extends VBoxContainer
## The dispatches in three trays: what needs the player now, what is worth knowing, and routine,
## which stays shut until it is opened. What goes where is decided in dispatches.gd; this draws it.

const Look := preload("res://scripts/look.gd")
const ROUTINE_LINES := 40

var game = null
var open := false                   # the routine tray
var body: RichTextLabel             # what is in it
var _sig := ""


func _init(p_game) -> void:
	game = p_game
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 4)


## Lay the trays out again if anything in them has changed. True when it did.
func refresh() -> bool:
	var t: Dictionary = game.dispatches.trays()
	var sig := "%s|%d" % [str(open), t["routine"].size()]
	for tray in ["now", "know"]:
		for line in t[tray]:
			sig += "|%s%s%s" % [line["head"], line["time"], line["detail"]]
	if sig == _sig:
		return false
	_sig = sig
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_head("Needs you now", t["now"].size(), Look.BAD)
	for line in t["now"]:
		add_child(_row(line, true))
	_head("Worth knowing", t["know"].size(), Look.WARN)
	for line in t["know"]:
		add_child(_row(line, false))
	_routine(t["routine"])
	return true


func _head(text: String, n: int, colour: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tint := colour.lightened(0.3) if n > 0 else Look.FAINT.darkened(0.15)
	var title := Look.kicker(text)
	title.add_theme_color_override("font_color", tint)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	row.add_child(_text(str(n) if n > 0 else "nothing", 15, tint))
	add_child(row)
	return row


static func _text(s: String, px: int, colour: Color, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", colour)
	if bold:
		l.add_theme_font_override("font", Look.font(700))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _wrapped(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 120.0
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func _paper(colour: Color, strength: float) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(colour, strength)
	b.border_color = colour
	b.border_width_left = 4
	b.content_margin_left = 11
	b.content_margin_right = 6
	b.content_margin_top = 2
	b.content_margin_bottom = 3
	return b


func _row(line: Dictionary, urgent: bool) -> PanelContainer:
	var p := PanelContainer.new()
	var colour := Look.BAD if urgent else Look.WARN.darkened(0.25)
	var plain := _paper(colour, 0.13 if urgent else 0.0)
	var lit := _paper(colour, 0.26 if urgent else 0.12)
	p.add_theme_stylebox_override("panel", plain)
	var goes: bool = game.messages[line["goes"]]["about"].has("at")
	p.tooltip_text = "" if urgent else str(line["detail"])
	if goes:
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var hint: String = game.report_subject(line["goes"])
		p.tooltip_text = hint if p.tooltip_text == "" else p.tooltip_text + "\n" + hint
		p.mouse_entered.connect(func(): p.add_theme_stylebox_override("panel", lit))
		p.mouse_exited.connect(func(): p.add_theme_stylebox_override("panel", plain))
		p.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				p.accept_event()
				game.go_to_report(line["goes"]))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", -2)
	p.add_child(box)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(top)
	top.add_child(_wrapped(_text(str(line["head"]), 17 if urgent else 16, Look.INK, urgent)))
	var hour := _text(str(line["time"]), 16, Look.BRASS.lightened(0.3), true)
	hour.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(hour)
	if urgent or line.has("keep"):
		var done := Button.new()
		done.text = "Seen"
		done.focus_mode = Control.FOCUS_NONE
		done.add_theme_font_size_override("font_size", 13)
		done.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		done.tooltip_text = "Put it with the routine dispatches"
		done.pressed.connect(func():
			game.dispatches.dismiss(line)
			game._update_hud())
		top.add_child(done)
	if urgent and str(line["detail"]) != "":
		box.add_child(_wrapped(_text(str(line["detail"]), 15, Look.FAINT)))
	return p


func _routine(ids: Array) -> void:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = "%s routine %s, %s" % [game.num(ids.size()), "dispatch" if ids.size() == 1 else "dispatches", "open (click to shut)" if open else "shut (click to open)"]
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", Look.FAINT)
	b.pressed.connect(func():
		open = not open
		game._update_hud())
	add_child(b)
	if not open:
		body = null
		return
	body = RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.meta_underlined = false
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("normal_font_size", 15)
	body.add_theme_font_size_override("bold_font_size", 15)
	body.meta_clicked.connect(func(id): game.go_to_report(int(str(id))))
	var brass := Look.BRASS.lightened(0.3).to_html(false)
	var out := PackedStringArray()
	for id in ids.slice(0, ROUTINE_LINES):
		var m: Dictionary = game.messages[id]
		var text := str(m["text"]).replace("[", "[lb]")
		if m["about"].has("at"):
			text = "[url=%d]%s[/url]" % [id, text]
		out.append("[color=#%s][b]%s[/b][/color]  %s" % [brass, game._clock(m["visible_at"]), text])
	if ids.size() > ROUTINE_LINES:
		out.append("The %d before these are under \"All, by time\"." % (ids.size() - ROUTINE_LINES))
	body.text = "\n[font_size=5] [/font_size]\n".join(out)
	add_child(body)
