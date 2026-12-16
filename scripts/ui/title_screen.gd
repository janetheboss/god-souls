class_name TitleScreen
extends Control
## Main menu: dark underworld backdrop (Floor 1 art), hero, flickering braziers, embers, gold title.

var _t: float = 0.0

func setup(has_save: bool, on_continue: Callable, on_new: Callable, on_settings: Callable, on_quit: Callable) -> void:
	theme = UiTheme.get_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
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
	em.scale_amount_min = 1.5
	em.scale_amount_max = 3.5
	em.color = Color(1.0, 0.45, 0.15)
	add_child(em)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _sprite(name: String, bottom_center: Vector2, h: float, tint: Color = Color.WHITE) -> void:
	var tex := WeaponArt.prop(name)
	if tex == null:
		return
	var w := tex.get_width() * h / tex.get_height()
	draw_texture_rect(tex, Rect2(bottom_center.x - w * 0.5, bottom_center.y - h, w, h), false, tint)

func _draw() -> void:
	var S := size
	var top := Color(0.03, 0.02, 0.04)
	var bot := Color(0.2, 0.06, 0.05)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(S.x, 0), S, Vector2(0, S.y)]), PackedColorArray([top, top, bot, bot]))
	var pulse := 0.5 + 0.5 * sin(_t * 1.6)
	draw_circle(Vector2(400, 430), 260.0 + 20.0 * pulse, Color(0.8, 0.2, 0.1, 0.05))
	draw_circle(Vector2(400, 430), 170.0, Color(0.9, 0.35, 0.1, 0.05))
	for x in [90.0, 1190.0]:
		_sprite("column_ornate", Vector2(x, 700), 520.0, Color(0.7, 0.6, 0.6))
	for x in [200.0, 640.0, 1080.0]:
		var flick := 0.8 + 0.2 * sin(_t * 9.0 + x)
		draw_circle(Vector2(x, 640), 60.0 * flick, Color(1.0, 0.4, 0.1, 0.07))
		_sprite("brazier", Vector2(x, 690), 110.0)
	var hero := WeaponArt.hero(15)
	if hero != null:   # supplied hero power-up frame, gentle breathing
		var h := 400.0 + sin(_t * 2.0) * 4.0
		var w := hero.get_width() * h / hero.get_height()
		draw_texture_rect(hero, Rect2(400 - w * 0.5, 680 - h, w, h), false)
