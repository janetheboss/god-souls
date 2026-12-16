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

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.1, 0.08, 0.1))
	for x in range(0, int(SIZE.x), 80):
		draw_line(Vector2(x, 0), Vector2(x, SIZE.y), Color(0.16, 0.08, 0.07), 1.0)
	for y in range(0, int(SIZE.y), 80):
		draw_line(Vector2(0, y), Vector2(SIZE.x, y), Color(0.16, 0.08, 0.07), 1.0)
	for s in spots:
		var p: Vector2 = (s as Dictionary).pos
		var c: Color = (s as Dictionary).color
		draw_circle(p, 26.0, Color(c.r, c.g, c.b, 0.35))
		draw_arc(p, 30.0, 0, TAU, 20, c, 3.0)
		draw_string(ThemeDB.fallback_font, p + Vector2(-60, 52), ((s as Dictionary).label as String).get_slice(" (", 0), HORIZONTAL_ALIGNMENT_LEFT, 140, 13, Color(1, 1, 1, 0.8))
	if not near.is_empty():
		draw_string(ThemeDB.fallback_font, Vector2(440, 690), "[E] " + (near.label as String), HORIZONTAL_ALIGNMENT_CENTER, 400, 20, Color(1, 0.9, 0.5))
