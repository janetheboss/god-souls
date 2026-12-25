class_name UiTheme
extends RefCounted
## Shared look of every menu: carved gold filigree over dark leather, enamelled plaques, sockets, gems (art/ui/frame, painted by
## tools/comfy/gen_ui.py and cut by tools/ui_from_paint.py), Cinzel's capitals for titles and buttons, a book face for what is read.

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

static func _art(name: String) -> Texture2D:
	return WeaponArt._load("res://art/ui/frame/%s.png" % name)

## The carved frame over dark leather. thin: for cards inside a screen. hue: what its gold leans to (an item's rarity).
static func panel_box(content: float = 26.0, thin: bool = false, hue: Color = Color.WHITE) -> StyleBox:
	var f := FrameBox.new()
	f.tex = _art("panel")
	f.cut = 128.0
	f.rim = 66.0
	f.k = 0.3 if thin else 0.5
	f.fill = _art("leather")
	f.under = Color(0.9, 0.86, 0.86) if f.fill != null else Color(0.055, 0.044, 0.045, 0.98)
	f.tint = hue
	for side in 4: f.set_content_margin(side, maxf(content, 66.0 * f.k + 4.0))
	return f

## A sunken socket for an item or a skill; hue: the rarity's colour on its rim.
static func slot_box(margin: float = 7.0, hue: Color = Color.WHITE) -> StyleBox:
	var s := StyleBoxTexture.new()
	s.texture = _art("slot")
	s.modulate_color = hue
	for side in 4: s.set_content_margin(side, margin)
	return s

static func plaque(tint: Color, glow: Color = Color(0, 0, 0, 0)) -> StyleBox:
	var p := PlaqueBox.new()
	p.tex = _art("plaque")
	p.small = _art("rim")
	p.tint = tint
	p.glow = glow
	p.set_content_margin(SIDE_LEFT, 48.0)
	p.set_content_margin(SIDE_RIGHT, 48.0)
	p.set_content_margin(SIDE_TOP, 9.0)
	p.set_content_margin(SIDE_BOTTOM, 9.0)
	return p

## A plain rectangular button in a thin gold frame, for rows of them and for text of two lines (theme_type_variation = "PlateButton").
static func plate(fill: Color, tint: Color) -> StyleBox:
	var f := FrameBox.new()
	f.tex = _art("panel")
	f.cut = 128.0
	f.rim = 66.0
	f.k = 0.115
	f.under = fill
	f.tint = tint
	f.set_content_margin(SIDE_LEFT, 14.0)
	f.set_content_margin(SIDE_RIGHT, 14.0)
	f.set_content_margin(SIDE_TOP, 9.0)
	f.set_content_margin(SIDE_BOTTOM, 9.0)
	return f

static var _display: Font
## The carved capitals of titles, buttons and names.
static func display() -> Font:
	if _display == null:
		var v := FontVariation.new()
		v.base_font = load("res://art/fonts/Cinzel.ttf")
		v.variation_opentype = {"wght": 700}
		_display = v
	return _display

static func get_theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Georgia", "Times New Roman", "serif"])
	t.default_font = serif
	t.default_font_size = 20
	t.set_stylebox("normal", "Button", plaque(Color(0.86, 0.82, 0.8)))
	t.set_stylebox("hover", "Button", plaque(Color(1.35, 1.2, 1.1), Color(1.0, 0.3, 0.1, 0.35)))
	t.set_stylebox("pressed", "Button", plaque(Color(1.0, 0.75, 0.6), Color(1.0, 0.5, 0.2, 0.5)))
	t.set_stylebox("disabled", "Button", plaque(Color(0.36, 0.36, 0.38)))
	t.set_stylebox("focus", "Button", plaque(Color(1.2, 1.1, 1.0, 0.0), Color(1.0, 0.65, 0.25, 0.42)))
	t.set_font("font", "Button", display())
	t.set_font_size("font_size", "Button", 17)
	t.set_color("font_color", "Button", Color(0.93, 0.82, 0.62))
	t.set_color("font_hover_color", "Button", Color(1.0, 0.95, 0.82))
	t.set_color("font_focus_color", "Button", Color(1.0, 0.92, 0.72))
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.47, 0.45))
	t.set_color("font_outline_color", "Button", Color(0.07, 0.01, 0.01, 0.9))
	t.set_constant("outline_size", "Button", 5)
	t.set_type_variation("PlateButton", "Button")
	t.set_stylebox("normal", "PlateButton", plate(Color(0.2, 0.03, 0.03), Color(0.95, 0.9, 0.85)))
	t.set_stylebox("hover", "PlateButton", plate(Color(0.42, 0.07, 0.04), Color(1.5, 1.35, 1.1)))
	t.set_stylebox("pressed", "PlateButton", plate(Color(0.55, 0.16, 0.05), Color(1.7, 1.4, 1.0)))
	t.set_stylebox("disabled", "PlateButton", plate(Color(0.07, 0.055, 0.06), Color(0.5, 0.5, 0.52)))
	t.set_stylebox("focus", "PlateButton", plate(Color(1.0, 0.6, 0.2, 0.12), Color(1.7, 1.4, 1.0)))
	t.set_stylebox("panel", "PanelContainer", panel_box())
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_stylebox("panel", "TooltipPanel", panel_box(16.0, true))
	t.set_color("font_color", "Label", INK)
	# a groove of iron with a gem that slides in it
	var groove := box(Color(0.03, 0.022, 0.024), Color(0.42, 0.32, 0.18), 1, 4, 3)
	groove.content_margin_top = 5.0
	groove.content_margin_bottom = 5.0
	var filled := box(Color(0.52, 0.06, 0.05), Color(0.8, 0.55, 0.25), 1, 4, 3)
	t.set_stylebox("slider", "HSlider", groove)
	t.set_stylebox("grabber_area", "HSlider", filled)
	t.set_stylebox("grabber_area_highlight", "HSlider", filled)
	for n in ["grabber", "grabber_highlight", "grabber_disabled"]: t.set_icon(n, "HSlider", gem(Color(0.95, 0.12, 0.08) if n != "grabber_highlight" else Color(1.0, 0.4, 0.2)))
	for bar in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", bar, box(Color(0.03, 0.022, 0.024, 0.9), Color(0.3, 0.23, 0.14), 1, 3, 3))
		t.set_stylebox("grabber", bar, box(Color(0.42, 0.31, 0.17), Color(0.7, 0.54, 0.3), 1, 3, 3))
		t.set_stylebox("grabber_highlight", bar, box(Color(0.6, 0.45, 0.25), GOLD, 1, 3, 3))
		t.set_stylebox("grabber_pressed", bar, box(Color(0.7, 0.5, 0.25), GOLD, 1, 3, 3))
	_theme = t
	return t

## A cut stone in a gold claw.
static var _gems: Dictionary = {}
static func gem(c: Color) -> Texture2D:
	if not _gems.has(c): _gems[c] = _cut_gem(c)
	return _gems[c]

static func _cut_gem(c: Color) -> Texture2D:
	var n := 26
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5)
			var d := absf(p.x) + absf(p.y)
			if d > 12.5: continue
			var lit := 0.55 - 0.035 * (p.x + p.y) + (0.35 if absf(p.x + p.y * 0.4) < 1.6 and p.y < 0.0 else 0.0)
			im.set_pixel(x, y, Color(0.85, 0.65, 0.32).darkened(0.25 + 0.03 * (p.x + p.y)) if d > 9.0 else Color(c.r * lit * 1.5, c.g * lit * 1.5, c.b * lit * 1.5))
	return ImageTexture.create_from_image(im)

## A bar in a groove of iron: how much of something there is (0-1).
static func bar(c: CanvasItem, r: Rect2, much: float, col: Color) -> void:
	c.draw_rect(r.grow(2.0), Color(0.55, 0.42, 0.22))
	c.draw_rect(r.grow(1.0), Color(0.03, 0.02, 0.022))
	var q := Rect2(r.position, Vector2(r.size.x * clampf(much, 0.0, 1.0), r.size.y))
	c.draw_polygon(PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]), PackedColorArray([col.lightened(0.25), col.lightened(0.25), col.darkened(0.55), col.darkened(0.55)]))
	c.draw_line(q.position + Vector2(0, 1.5), Vector2(q.end.x, q.position.y + 1.5), Color(1, 0.9, 0.8, 0.35), 1.0)

const MOLTEN := """
shader_type canvas_item;
uniform float h = 40.0;
varying float y;
void vertex() { y = VERTEX.y / h; }
void fragment() {      // pale gold above, a bright edge at the waist, ember red below; the dark outline stays dark
	float l = max(COLOR.r, max(COLOR.g, COLOR.b)); vec3 s = mix(vec3(1.18, 1.16, 1.05), vec3(1.0, 0.62, 0.34), smoothstep(0.42, 0.95, y)) + vec3(0.22, 0.2, 0.14) * smoothstep(0.07, 0.0, abs(y - 0.5));
	COLOR.rgb *= mix(vec3(1.0), s, smoothstep(0.35, 0.75, l));
}
"""
static var _molten: Shader

## A thin line of gold that fades to both sides of a red stone: under every title.
static func flourish(width: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(width, 14)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func() -> void:
		var m := c.size * 0.5
		for side in [-1.0, 1.0]:
			for l in [[0.0, 1.6, 1.0], [-3.0, 1.0, 0.55], [3.0, 1.0, 0.55]]:
				var from := m + Vector2(side * 14.0, l[0])
				var to := m + Vector2(side * m.x * (l[2] as float), l[0])
				c.draw_polyline_colors(PackedVector2Array([from, to]), PackedColorArray([Color(GOLD, 0.95), Color(GOLD, 0.0)]), l[1])
			c.draw_circle(m + Vector2(side * 18.0, 0), 2.2, GOLD)
		c.draw_texture_rect(gem(Color(0.95, 0.1, 0.07)), Rect2(m - Vector2(8, 8), Vector2(16, 16)), false))
	return c

static func title_label(text: String, size: int = 30) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", display())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", GOLD)
	l.add_theme_color_override("font_outline_color", Color(0.16, 0.03, 0.01))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_constant_override("outline_size", 7)
	if _molten == null:
		_molten = Shader.new()
		_molten.code = MOLTEN
	var m := ShaderMaterial.new()
	m.shader = _molten
	m.set_shader_parameter("h", size * 1.35)
	l.material = m
	return l
