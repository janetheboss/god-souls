class_name Hub
extends Node2D
## Hub: run gate, weapon altar, wager tree, NPC placeholders and a practice dummy.

signal interacted(id: String)

const SIZE := Vector2(1280, 720)
var player: Player
var spots: Array = [
	{"id": "gate", "pos": Vector2(640, 110), "label": "Descend (start run)", "color": Color(0.9, 0.2, 0.15)},
	{"id": "weapons", "pos": Vector2(200, 360), "label": "Weapon Altar", "color": Color(0.9, 0.8, 0.4)},
	{"id": "tree", "pos": Vector2(1080, 360), "label": "Wager Tree (permanent upgrades)", "color": Color(0.5, 0.7, 1.0)},
	{"id": "ferryman", "pos": Vector2(400, 580), "label": "Talk: Ferryman", "color": Color(0.6, 0.6, 0.7)},
	{"id": "keeper", "pos": Vector2(880, 580), "label": "Talk: Keeper of Wagers", "color": Color(0.7, 0.5, 0.6)},
]
var near: Dictionary = {}

func _ready() -> void:
	for r in [Rect2(-60, -60, SIZE.x + 120, 60), Rect2(-60, SIZE.y, SIZE.x + 120, 60), Rect2(-60, 0, 60, SIZE.y), Rect2(SIZE.x, 0, 60, SIZE.y)]:
		var b := StaticBody2D.new()
		var s := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = (r as Rect2).size
		s.shape = rs
		b.position = (r as Rect2).get_center()
		b.add_child(s)
		add_child(b)
	player = Player.new()
	player.position = Vector2(640, 520)
	add_child(player)
	var d := TrainingDummy.new()
	d.position = Vector2(640, 330)
	add_child(d)
	var cam := Camera2D.new()
	cam.position = SIZE / 2
	add_child(cam)

func _physics_process(_d: float) -> void:
	near = {}
	for s in spots:
		if player.global_position.distance_to((s as Dictionary).pos as Vector2) < 80.0:
			near = s
	if not near.is_empty() and Input.is_action_just_pressed("interact") and player.controls_enabled:
		interacted.emit(near.id as String)
	queue_redraw()

func _spr(name: String, bottom_center: Vector2, h: float, tint: Color = Color.WHITE) -> void:
	var tex := WeaponArt.prop(name)
	if tex == null:
		return
	var w := tex.get_width() * h / tex.get_height()
	draw_texture_rect(tex, Rect2(bottom_center.x - w * 0.5, bottom_center.y - h, w, h), false, tint)

## NPC placeholder: the supplied hero sprite recolored per character (no dedicated NPC art was supplied).
func _npc(p: Vector2, tint: Color, name: String, t: float, lantern: bool) -> void:
	var hero := WeaponArt.hero(0)
	if hero == null:
		draw_rect(Rect2(p.x - 9, p.y - 14, 18, 26), tint)
		return
	draw_set_transform(p + Vector2(0, 20), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 24.0, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var h := 84.0 + sin(t * 2.0 + p.x) * 1.5
	var w := hero.get_width() * h / hero.get_height()
	var face := signf(player.global_position.x - p.x)
	draw_set_transform(p + Vector2(0, 20), 0.0, Vector2(face if face != 0.0 else 1.0, 1.0))
	draw_texture_rect(hero, Rect2(-w * 0.5, -h, w, h), false, tint)
	if lantern:
		var f := 0.8 + 0.2 * sin(t * 8.0)
		draw_circle(Vector2(26, -26), 30.0 * f, Color(0.5, 0.8, 1.0, 0.18))
		draw_circle(Vector2(26, -26), 6.0, Color(0.7, 0.95, 1.0))
		draw_line(Vector2(26, -32), Vector2(26, -60), Color(0.5, 0.4, 0.3), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var f2 := ThemeDB.fallback_font
	draw_string(f2, p + Vector2(-60, 44), name, HORIZONTAL_ALIGNMENT_CENTER, 120, 15, UiTheme.GOLD)

func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(SIZE.x, 0), SIZE, Vector2(0, SIZE.y)]),
		PackedColorArray([Color(0.05, 0.03, 0.06), Color(0.05, 0.03, 0.06), Color(0.16, 0.06, 0.05), Color(0.16, 0.06, 0.05)]))
	for x in range(0, int(SIZE.x), 80):
		for y in range(0, int(SIZE.y), 80):
			if (x / 80 + y / 80) % 2 == 0:
				draw_rect(Rect2(x, y, 80, 80), Color(0.12, 0.08, 0.1))
	# back wall dressing: banners, columns, braziers
	for x in [120.0, 400.0, 880.0, 1160.0]:
		_spr("banner", Vector2(x, 100), 90.0)
	for x in [60.0, 1220.0]:
		_spr("column_ornate", Vector2(x, 200), 150.0)
		_spr("column_ornate", Vector2(x, 690), 150.0)
	for x in [520.0, 760.0]:
		draw_circle(Vector2(x, 70), 40.0 * (0.85 + 0.15 * sin(t * 9.0 + x)), Color(1.0, 0.4, 0.1, 0.07))
		_spr("brazier", Vector2(x, 100), 70.0)
	for s in spots:
		var d := s as Dictionary
		var p: Vector2 = d.pos
		var c: Color = d.color
		var pulse := 0.5 + 0.5 * sin(t * 2.0 + p.x)
		var sid: String = d.id
		if sid in ["gate", "weapons", "tree"]:
			_spr("rune", p + Vector2(0, 34), 56.0 + 6.0 * pulse, Color(1, 1, 1, 0.55 + 0.3 * pulse))
		match sid:
			"gate":
				_spr("gate", p + Vector2(0, 30), 150.0)
			"weapons":
				_spr("brazier", p + Vector2(-34, 30), 64.0)
				_spr("statue", p + Vector2(34, 30), 96.0)
			"tree":
				_spr("tree", p + Vector2(0, 40), 140.0)
			"ferryman":
				_npc(p, Color(0.6, 1.0, 1.9), "Ferryman", t, true)
			"keeper":
				_spr("chest", p + Vector2(50, 22), 40.0)
				_npc(p, Color(1.9, 0.9, 1.4), "Keeper of Wagers", t, false)
		if sid in ["gate", "weapons", "tree"]:
			draw_string(ThemeDB.fallback_font, p + Vector2(-90, 64), (d.label as String).get_slice(" (", 0), HORIZONTAL_ALIGNMENT_CENTER, 180, 16, UiTheme.GOLD)
		if near == d and (sid == "ferryman" or sid == "keeper"):
			draw_string(ThemeDB.fallback_font, p + Vector2(-8, -100 + sin(t * 5.0) * 3.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 0.9, 0.3))
	if not near.is_empty():
		draw_rect(Rect2(420, 655, 440, 40), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(420, 655, 440, 40), UiTheme.GOLD, false, 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(420, 683), "[E]  " + (near.label as String), HORIZONTAL_ALIGNMENT_CENTER, 440, 20, Color(1, 0.95, 0.7))
