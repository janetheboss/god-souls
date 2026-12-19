class_name UiTheme
extends RefCounted
## Shared dark/gold gothic look for every menu, built in code (no font/UI assets supplied): square bevelled
## panels and a serif system font.

const GOLD := Color(0.95, 0.78, 0.38)
const INK := Color(0.93, 0.88, 0.8)
static var _theme: Theme = null

static func box(bg: Color, border: Color, bw: int = 2, margin: int = 10, radius: int = 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin * 0.6
	s.content_margin_bottom = margin * 0.6
	return s

static func get_theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Georgia", "Times New Roman", "serif"])
	t.default_font = serif
	t.default_font_size = 20
	t.set_stylebox("normal", "Button", box(Color(0.09, 0.06, 0.08, 0.95), Color(0.5, 0.36, 0.18)))
	t.set_stylebox("hover", "Button", box(Color(0.28, 0.08, 0.06, 0.98), GOLD))
	t.set_stylebox("pressed", "Button", box(Color(0.4, 0.1, 0.06), Color(1.0, 0.9, 0.5)))
	t.set_stylebox("disabled", "Button", box(Color(0.07, 0.06, 0.07, 0.8), Color(0.25, 0.22, 0.2)))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), GOLD, 2))
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.47, 0.45))
	t.set_stylebox("panel", "PanelContainer", box(Color(0.035, 0.028, 0.03, 0.97), Color(0.55, 0.4, 0.2), 3, 14, 0))
	t.set_color("font_color", "Label", INK)
	_theme = t
	return t

static func title_label(text: String, size: int = 30) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", GOLD)
	l.add_theme_color_override("font_outline_color", Color(0.25, 0.05, 0.02))
	l.add_theme_constant_override("outline_size", 6)
	return l
