class_name UiTheme
extends RefCounted
## Shared look of every menu: carved gold filigree over dark leather, enamelled plaques, sockets, gems (art/ui/frame, painted by
## tools/comfy/gen_ui.py and cut by tools/ui_from_paint.py), Cinzel's capitals for titles and buttons, a book face for what is read.

const GOLD := Color(0.95, 0.78, 0.38)
const INK := Color(0.93, 0.88, 0.8)
## What the mouse or the pad is on lights up in red, whatever kind of button it is: its enamel above and below, its rim, the light round it.
const HOT := [Color(0.66, 0.115, 0.06), Color(0.29, 0.03, 0.025), Color(1.0, 0.45, 0.3), Color(1.0, 0.16, 0.08, 0.45)]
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

## The frame of a page or a question: carved corners, plain bars between them, dark leather within. thin: carved all round, for a small thing (the map).
static func panel_box(content: float = 26.0, thin: bool = false) -> StyleBox:
	var f := FrameBox.new()
	f.tex = _art("panel")
	f.cut = 128.0
	f.rim = 66.0
	f.k = 0.3 if thin else 0.36
	f.bars = not thin
	f.fill = _art("leather")
	f.under = Color(0.62, 0.58, 0.6) if f.fill != null else Color(0.055, 0.044, 0.045, 0.98)
	for side in 4: f.set_content_margin(side, maxf(content, 66.0 * f.k + 4.0))
	return f

## A calm dark field to read on. hue: of its line (an item's worth, a class); art: a painting behind it.
static func pane_box(margin: float = 12.0, hue: Color = Color(0.34, 0.26, 0.16), art: Texture2D = null) -> PaneBox:
	var p := PaneBox.new()
	p.line = hue
	p.art = art
	for side in 4: p.set_content_margin(side, margin)
	return p

## A thin socket for an item or a spell; hue: its worth, on the rim. chosen: gold studs at its corners and light within.
static func slot_box(margin: float = 4.0, hue: Color = Color(0.5, 0.42, 0.3), chosen: bool = false) -> SocketBox:
	var s := SocketBox.new()
	s.hue = hue
	s.wide = 2.0
	s.studs = chosen
	if chosen: s.glow = Color(1.0, 0.78, 0.35, 0.5)
	for side in 4: s.set_content_margin(side, margin)
	return s

## A quiet button's face, of dark iron. wide: of its rim; x, y: how far its words stay from it.
static func _face(hue: Color, top: Color, low: Color, glow: Color = Color(0, 0, 0, 0), wide: float = 1.5, x: float = 14.0, y: float = 7.0) -> PlaqueBox:
	var s := PlaqueBox.new()
	s.hue = hue
	s.top = top
	s.low = low
	s.glow = glow
	s.wide = wide
	s.cut = 6.0
	for side in [SIDE_LEFT, SIDE_RIGHT]: s.set_content_margin(side, x)
	for side in [SIDE_TOP, SIDE_BOTTOM]: s.set_content_margin(side, y)
	return s

## The great button's: a stone at each end. Red is only what the mouse or the pad is on (HOT).
static func plaque(top: Color, low: Color, hue: Color, glow: Color = Color(0, 0, 0, 0)) -> PlaqueBox:
	var p := _face(hue, top, low, glow, 2.0, 30.0, 8.0)
	p.cut = 10.0
	p.gems = true
	return p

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
	var thin := SystemFont.new()
	thin.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Georgia", "Times New Roman", "serif"])
	var serif := FontVariation.new()      # its strokes are fine as hair: light on dark and small, they need more body to be read
	serif.base_font = thin
	serif.variation_embolden = 0.45
	t.default_font = serif
	t.default_font_size = 20
	t.set_stylebox("normal", "Button", plaque(Color(0.25, 0.175, 0.135), Color(0.105, 0.072, 0.068), Color(0.8, 0.6, 0.31)))
	t.set_stylebox("hover", "Button", plaque((HOT[0] as Color).lightened(0.1), HOT[1], Color(1.0, 0.72, 0.42), HOT[3]))
	t.set_stylebox("pressed", "Button", plaque(Color(0.26, 0.03, 0.028), Color(0.42, 0.06, 0.04), Color(1.0, 0.8, 0.45), Color(1.0, 0.5, 0.2, 0.5)))
	t.set_stylebox("disabled", "Button", plaque(Color(0.12, 0.092, 0.088), Color(0.066, 0.052, 0.054), Color(0.3, 0.25, 0.2)))
	t.set_stylebox("focus", "Button", plaque(Color(HOT[0], 0.6), Color(HOT[1], 0.6), Color(1.0, 0.72, 0.42), HOT[3]))
	t.set_font("font", "Button", display())
	t.set_font_size("font_size", "Button", 18)
	t.set_color("font_color", "Button", Color(0.98, 0.88, 0.69))
	t.set_color("font_hover_color", "Button", Color(1.0, 0.95, 0.82))
	t.set_color("font_focus_color", "Button", Color(1.0, 0.92, 0.72))
	t.set_color("font_disabled_color", "Button", Color(0.58, 0.53, 0.48))
	t.set_color("font_outline_color", "Button", Color(0.07, 0.01, 0.01, 0.9))
	t.set_constant("outline_size", "Button", 5)
	# quiet buttons of dark iron. "PlateButton": what can be done beside that; "ChipButton": a filter, small, in the reading face;
	# "TabButton": another leaf of the same page
	for q in [["PlateButton", 1.5, 14.0, 7.0], ["ChipButton", 1.0, 9.0, 3.0], ["IconButton", 1.0, 2.0, 2.0]]:
		var v: String = q[0]
		t.set_type_variation(v, "Button")
		t.set_stylebox("normal", v, _face(Color(0.5, 0.39, 0.24), Color(0.2, 0.15, 0.125), Color(0.092, 0.068, 0.064), Color(0, 0, 0, 0), q[1], q[2], q[3]))
		t.set_stylebox("hover", v, _face(HOT[2], HOT[0], HOT[1], HOT[3], q[1], q[2], q[3]))
		t.set_stylebox("pressed", v, _face(Color(1.0, 0.8, 0.42), Color(0.44, 0.27, 0.09), Color(0.23, 0.125, 0.045), Color(1.0, 0.7, 0.3, 0.22), q[1], q[2], q[3]))
		t.set_stylebox("hover_pressed", v, _face(Color(1.0, 0.8, 0.42), HOT[0], HOT[1], HOT[3], q[1], q[2], q[3]))      # chosen: its rim stays gold
		t.set_stylebox("disabled", v, _face(Color(0.25, 0.21, 0.17), Color(0.088, 0.072, 0.07), Color(0.056, 0.046, 0.048), Color(0, 0, 0, 0), q[1], q[2], q[3]))
		t.set_stylebox("focus", v, _face(HOT[2], Color(HOT[0], 0.6), Color(HOT[1], 0.6), HOT[3], 2.0, q[2], q[3]))
		t.set_color("font_color", v, Color(0.93, 0.85, 0.71))
		for st in ["font_pressed_color", "font_hover_pressed_color"]: t.set_color(st, v, Color(1.0, 0.89, 0.58))
		t.set_color("font_disabled_color", v, Color(0.55, 0.51, 0.47))
	t.set_font_size("font_size", "PlateButton", 15)
	for v in ["ChipButton", "IconButton"]:
		t.set_font("font", v, serif)
		t.set_font_size("font_size", v, 14)
		t.set_constant("outline_size", v, 0)
	t.set_type_variation("TabButton", "Button")
	for q in [["normal", Color(0.36, 0.28, 0.18), Color(0.105, 0.078, 0.07), Color(0.05, 0.038, 0.038)], ["hover", HOT[2], HOT[0], HOT[1]],
			["pressed", Color(0.98, 0.77, 0.4), Color(0.44, 0.27, 0.09), Color(0.17, 0.095, 0.04)], ["hover_pressed", Color(0.98, 0.77, 0.4), HOT[0], HOT[1]],
			["disabled", Color(0.22, 0.18, 0.14), Color(0.06, 0.05, 0.05), Color(0.04, 0.034, 0.036)], ["focus", HOT[2], Color(HOT[0], 0.6), Color(HOT[1], 0.6)]]:
		var b := _face(q[1], q[2], q[3], Color(0, 0, 0, 0), 1.5, 17.0, 8.0)
		b.leaf = true
		b.cut = 9.0
		t.set_stylebox(q[0], "TabButton", b)
	t.set_font_size("font_size", "TabButton", 16)
	t.set_color("font_color", "TabButton", Color(0.76, 0.67, 0.54))
	for st in ["font_pressed_color", "font_hover_pressed_color"]: t.set_color(st, "TabButton", GOLD)
	t.set_stylebox("panel", "PanelContainer", panel_box())
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_stylebox("panel", "TooltipPanel", pane_box(12.0))
	# where one writes, and lists that open
	var sunk := _face(Color(0.3, 0.24, 0.16), Color(0.025, 0.02, 0.022), Color(0.045, 0.036, 0.038), Color(0, 0, 0, 0), 1.0, 10.0, 5.0)
	t.set_stylebox("normal", "LineEdit", sunk)
	t.set_stylebox("read_only", "LineEdit", sunk)
	t.set_stylebox("focus", "LineEdit", _face(Color(0.85, 0.66, 0.35), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(1.0, 0.7, 0.3, 0.18), 1.0, 10.0, 5.0))
	t.set_font_size("font_size", "LineEdit", 16)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(0.5, 0.46, 0.42))
	t.set_color("caret_color", "LineEdit", GOLD)
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]: t.set_stylebox(st, "OptionButton", t.get_stylebox(st, "PlateButton"))
	t.set_font("font", "OptionButton", serif)
	t.set_font_size("font_size", "OptionButton", 15)
	t.set_color("font_color", "OptionButton", Color(0.87, 0.79, 0.65))
	t.set_stylebox("panel", "PopupMenu", pane_box(8.0, Color(0.55, 0.43, 0.25)))
	t.set_stylebox("hover", "PopupMenu", box(Color(0.5, 0.075, 0.045), HOT[2], 1, 4, 2))
	t.set_font_size("font_size", "PopupMenu", 16)
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", Color(1.0, 0.89, 0.58))
	t.set_stylebox("separator", "HSeparator", box(Color(0.42, 0.33, 0.2, 0.5), Color(0, 0, 0, 0), 0, 0, 0))
	t.set_constant("separation", "HSeparator", 7)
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

## What a part of a page is called: the carved capitals, and a line of gold that runs out beside them.
static func head(text: String, size: int = 16) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", display())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", GOLD)
	h.add_child(l)
	var run := Control.new()
	run.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	run.mouse_filter = Control.MOUSE_FILTER_IGNORE
	run.draw.connect(func() -> void:
		var y := run.size.y * 0.5 + 1.0
		run.draw_polyline_colors(PackedVector2Array([Vector2(0, y), Vector2(run.size.x, y)]), PackedColorArray([Color(0.72, 0.56, 0.3, 0.85), Color(0.72, 0.56, 0.3, 0.0)]), 1.0)
		run.draw_colored_polygon(PackedVector2Array([Vector2(-1, y), Vector2(3, y - 4), Vector2(7, y), Vector2(3, y + 4)]), GOLD.darkened(0.15)))
	h.add_child(run)
	return h

const SMALLEST := 12
## Words in a field of a fixed size: the field never grows with them, they are written smaller until they fit.
static func fit(text: String, col: Color, size: int, field: Vector2, middle: bool = false, f: Font = null) -> Label:
	size = Looks.words(size)      # as large as he wants it, as long as it stays in its field
	var l := Label.new()
	l.clip_text = true
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = field
	l.text = text
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if middle else VERTICAL_ALIGNMENT_TOP
	l.add_theme_color_override("font_color", col)
	if f != null: l.add_theme_font_override("font", f)
	else: f = get_theme().default_font
	while size > SMALLEST and tall(text, f, size, field.x) > field.y: size -= 1
	l.add_theme_font_size_override("font_size", size)
	l.set_meta("fits", tall(text, f, size, field.x) <= field.y)
	l.size = field
	return l

## How high these words stand in that width, with the space a Label leaves between its lines.
static func tall(text: String, f: Font, size: int, width: float) -> float:
	var p := TextParagraph.new()
	p.width = width
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	p.add_string(text, f, size)
	return p.get_line_count() * (f.get_height(size) + 3.0) - 3.0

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
## What lies under the head of a page: dark red that fades to both sides, and a line of gold with a stone in its middle.
static func band(c: Control) -> void:
	var r := c.size
	var y := r.y + 2.0
	var red := Color(0.3, 0.03, 0.03, 0.62)
	for side: float in [0.0, 1.0]:
		var x := r.x * side
		var m := r.x * 0.5
		c.draw_polygon(PackedVector2Array([Vector2(m, 0), Vector2(x, 0), Vector2(x, y), Vector2(m, y)]), PackedColorArray([Color(red, 0.0), Color(red, 0.0), Color(0.12, 0.05, 0.04, 0.25), red]))
		c.draw_polyline_colors(PackedVector2Array([Vector2(m, y), Vector2(x, y)]), PackedColorArray([Color(GOLD, 0.95), Color(0.5, 0.38, 0.2, 0.55)]), 1.5)
	c.draw_texture_rect(gem(Color(0.95, 0.1, 0.07)), Rect2(Vector2(r.x * 0.5 - 7.0, y - 7.0), Vector2(14, 14)), false)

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
