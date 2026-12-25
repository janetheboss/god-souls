class_name TitleScreen
extends Control
## Main menu: a painted hell gate (art/world/title.png), firelight, embers, gold title.

var _t: float = 0.0

func setup(has_save: bool, on_continue: Callable, on_new: Callable, on_settings: Callable, on_quit: Callable) -> void:
	theme = UiTheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # already in the tree: the plain preset keeps its zero size
	var title := UiTheme.title_label("DEMON'S WAGER", 76)
	title.position = Vector2(0, 40)
	title.size = Vector2(1280, 90)
	add_child(title)
	var sub := UiTheme.title_label("Every floor is a bet against the gods", 20)
	sub.add_theme_color_override("font_color", Color(0.8, 0.6, 0.55))
	sub.position = Vector2(0, 130)
	sub.size = Vector2(1280, 30)
	add_child(sub)
	var box := VBoxContainer.new()
	box.position = Vector2(830, 270)
	box.custom_minimum_size = Vector2(300, 0)
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	var items: Array = []
	if has_save:
		items.append(["Continue", on_continue])
	items.append(["New Game" + (" (erases save)" if has_save else ""), on_new])
	items.append(["Settings", on_settings])
	items.append(["Quit", on_quit])
	for it in items:
		var b := Button.new()
		b.text = (it as Array)[0] as String
		b.custom_minimum_size = Vector2(300, 52)
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect((it as Array)[1] as Callable)
		box.add_child(b)
	(box.get_child(0) as Button).grab_focus()
	var em := CPUParticles2D.new()
	em.amount = 60
	em.lifetime = 6.0
	em.preprocess = 6.0
	em.position = Vector2(640, 720)
	em.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	em.emission_rect_extents = Vector2(640, 10)
	em.direction = Vector2.UP
	em.spread = 25.0
	em.gravity = Vector2(0, -15)
	em.initial_velocity_min = 20.0
	em.initial_velocity_max = 60.0
	em.texture = Spells.soft()
	em.scale_amount_min = 0.06
	em.scale_amount_max = 0.2
	em.color = Color(1.0, 0.45, 0.15)
	add_child(em)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var tex := WeaponArt.world("title")
	var k := maxf(size.x / tex.get_width(), size.y / tex.get_height()) * (1.02 + 0.012 * sin(_t * 0.25))   # slow drift
	var sz := tex.get_size() * k
	draw_texture_rect(tex, Rect2((size - sz) * 0.5, sz), false)
	var g := WeaponArt.glow()
	var f := 0.16 + 0.05 * sin(_t * 1.6) + 0.02 * sin(_t * 9.0)
	draw_texture_rect(g, Rect2(size.x * 0.2, size.y * 0.1, size.x * 0.6, size.y * 0.9), false, Color(1.0, 0.35, 0.1, f))
	var dark := Color(0.02, 0.01, 0.02, 0.85)   # the menu side and the title band stay readable
	var none := Color(0.02, 0.01, 0.02, 0.0)
	draw_polygon(PackedVector2Array([Vector2(size.x * 0.52, 0), Vector2(size.x, 0), size, Vector2(size.x * 0.52, size.y)]), PackedColorArray([none, dark, dark, none]))
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, 190), Vector2(0, 190)]), PackedColorArray([dark, dark, none, none]))
