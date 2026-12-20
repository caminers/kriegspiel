extends RefCounted
## The look of everything that is not the map: panels, buttons and text. One place for the
## colours and the typeface (EB Garamond, SIL Open Font Licence, assets/fonts/).

const FONT := "res://assets/fonts/EBGaramond.ttf"
const INK := Color(0.94, 0.91, 0.83)            # text: the colour of old paper
const FAINT := Color(0.72, 0.68, 0.58)
const PANEL := Color(0.115, 0.105, 0.09, 0.93)  # panels: dark stained wood
const FIELD := Color(0.07, 0.065, 0.055, 0.95)
const BRASS := Color(0.62, 0.50, 0.28)
const BUTTON := Color(0.21, 0.19, 0.15)
const GOOD := Color(0.55, 0.70, 0.45)           # steady, fresh, full
const WARN := Color(0.90, 0.68, 0.30)           # shaken, tired, low
const BAD := Color(0.86, 0.38, 0.30)            # broken, spent, out
const BAR := Color(0.085, 0.078, 0.068, 0.96)   # the strip along the top of the screen

static var _font: Font
static var _theme: Theme


static func font(weight: int = 500, spacing: int = 0) -> Font:
	if _font == null:
		if ResourceLoader.exists(FONT):
			_font = load(FONT)
		else:
			var f := FontFile.new()                 # not imported yet (run without opening the editor first)
			f.data = FileAccess.get_file_as_bytes(FONT)
			_font = f
	var v := FontVariation.new()
	v.base_font = _font
	v.variation_opentype = {"wght": weight}
	if spacing != 0:
		v.spacing_glyph = spacing
	return v


## A small heading over a panel or a group of controls: capitals, spaced out, in brass.
static func kicker(text: String) -> Label:
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_font_override("font", font(600, 2))
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", BRASS.lightened(0.25))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## The colour of a state word: "good", "warn", "bad", anything else plain.
static func tone(name: String) -> Color:
	match name:
		"good":
			return GOOD
		"warn":
			return WARN
		"bad":
			return BAD
	return FAINT


## A word in a small rounded box, tinted by its tone: the state of a formation at a glance.
static func chip(text: String, tone_name: String = "") -> PanelContainer:
	var c := tone(tone_name)
	var box := PanelContainer.new()
	var style := _box(Color(c.r, c.g, c.b, 0.16), Color(c.r, c.g, c.b, 0.55), 1, 2)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.set_corner_radius_all(9)
	box.add_theme_stylebox_override("panel", style)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", c.lightened(0.35))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
	return box


## The one button on a panel that carries its main action: filled with brass.
static func primary(b: Button) -> void:
	b.add_theme_stylebox_override("normal", _box(BRASS.darkened(0.35), BRASS.lightened(0.1), 1, 7))
	b.add_theme_stylebox_override("hover", _box(BRASS.darkened(0.2), BRASS.lightened(0.3), 1, 7))
	b.add_theme_stylebox_override("pressed", _box(BRASS.darkened(0.5), BRASS, 1, 7))
	b.add_theme_stylebox_override("disabled", _box(BUTTON.darkened(0.2), BUTTON.lightened(0.1), 1, 7))
	b.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))


## The strip along the top of the screen: flat, with a brass line under it.
static func bar_style() -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = BAR
	b.border_color = BRASS.darkened(0.2)
	b.border_width_bottom = 1
	b.content_margin_left = 12
	b.content_margin_right = 12
	b.content_margin_top = 5
	b.content_margin_bottom = 6
	b.shadow_color = Color(0, 0, 0, 0.4)
	b.shadow_size = 8
	return b


## A panel that nothing shows through: for a sheet laid over the others.
static func solid_style() -> StyleBoxFlat:
	var b := _box(Color(PANEL.r, PANEL.g, PANEL.b, 1.0), BRASS.darkened(0.1), 1, 4)
	b.shadow_color = Color(0, 0, 0, 0.6)
	b.shadow_size = 14
	return b


## A sunk field inside a panel, for text that is read rather than written.
static func inset_style() -> StyleBoxFlat:
	return _box(FIELD, BRASS.darkened(0.55), 1, 8)


static func _box(fill: Color, border: Color, width: int = 1, pad: int = 6) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = border
	b.set_border_width_all(width)
	b.set_corner_radius_all(3)
	b.set_content_margin_all(pad)
	return b


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 18
	var panel := _box(PANEL, BRASS.darkened(0.25), 1, 4)
	panel.shadow_color = Color(0, 0, 0, 0.45)
	panel.shadow_size = 6
	for kind in ["PanelContainer", "Panel", "PopupPanel"]:
		t.set_stylebox("panel", kind, panel)
	t.set_stylebox("panel", "PopupMenu", _box(PANEL, BRASS.darkened(0.25), 1, 6))
	t.set_stylebox("embedded_border", "Window", _box(PANEL, BRASS, 1, 10))
	t.set_stylebox("panel", "AcceptDialog", _box(PANEL, BRASS.darkened(0.25), 1, 10))
	for kind in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", kind, _box(BUTTON, BRASS.darkened(0.3)))
		t.set_stylebox("hover", kind, _box(BUTTON.lightened(0.12), BRASS))
		t.set_stylebox("pressed", kind, _box(BRASS.darkened(0.45), BRASS))
		t.set_stylebox("focus", kind, _box(Color(0, 0, 0, 0), BRASS.lightened(0.2)))
		t.set_stylebox("disabled", kind, _box(BUTTON.darkened(0.3), BUTTON))
		t.set_color("font_color", kind, INK)
		t.set_color("font_hover_color", kind, Color.WHITE)
		t.set_color("font_pressed_color", kind, Color.WHITE)
		t.set_color("font_focus_color", kind, INK)
		t.set_color("font_disabled_color", kind, FAINT.darkened(0.3))
	for kind in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", kind, _box(FIELD, BRASS.darkened(0.4)))
		t.set_stylebox("focus", kind, _box(FIELD, BRASS))
		t.set_color("font_color", kind, INK)
		t.set_color("caret_color", kind, INK)
		t.set_color("font_placeholder_color", kind, FAINT.darkened(0.2))
	for kind in ["Label", "CheckBox", "PopupMenu"]:
		t.set_color("font_color", kind, INK)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_stylebox("hover", "PopupMenu", _box(BRASS.darkened(0.45), BRASS.darkened(0.45), 0, 2))
	for kind in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("hover_pressed", kind, _box(BRASS.darkened(0.35), BRASS.lightened(0.2)))
	for kind in ["CheckBox", "CheckButton"]:
		t.set_color("font_hover_color", kind, Color.WHITE)
		t.set_color("font_pressed_color", kind, INK)
		t.set_color("font_hover_pressed_color", kind, Color.WHITE)
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			t.set_stylebox(state, kind, _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 3))
	# Thin scroll bars that sit quietly in the panel.
	var grabber := _box(BRASS.darkened(0.3), BRASS.darkened(0.3), 0, 0)
	grabber.set_corner_radius_all(3)
	var track := _box(Color(0, 0, 0, 0.25), Color(0, 0, 0, 0), 0, 0)
	track.content_margin_left = 3
	track.content_margin_right = 3
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	for kind in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", kind, track)
		t.set_stylebox("grabber", kind, grabber)
		t.set_stylebox("grabber_highlight", kind, _box(BRASS, BRASS, 0, 0))
		t.set_stylebox("grabber_pressed", kind, _box(BRASS.lightened(0.2), BRASS, 0, 0))
	t.set_stylebox("panel", "TooltipPanel", _box(Color(0.06, 0.055, 0.05, 0.97), BRASS.darkened(0.2), 1, 7))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", 16)
	var line := StyleBoxLine.new()
	line.color = BRASS.darkened(0.35)
	line.thickness = 1
	t.set_stylebox("separator", "HSeparator", line)
	var vline := StyleBoxLine.new()
	vline.color = BRASS.darkened(0.45)
	vline.thickness = 1
	vline.vertical = true
	t.set_stylebox("separator", "VSeparator", vline)
	t.set_color("font_separator_color", "PopupMenu", FAINT)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_font("bold_font", "RichTextLabel", font(700))
	t.set_color("title_color", "Window", INK)
	_theme = t
	return t


## Dress every panel and dialog standing on a layer.
static func apply(layer: Node) -> void:
	for child in layer.get_children():
		if child is Control or child is Window:
			child.theme = theme()
