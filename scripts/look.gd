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

static var _font: Font
static var _theme: Theme


static func font(weight: int = 500) -> Font:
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
	return v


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
