class_name TestRoom
extends Node2D
## Phase 1 sandbox: walled arena, player, dummies, camera, HUD.

const SIZE := Vector2(1200, 700)

var player: Player
var hud: Hud

func _ready() -> void:
	InputSetup.ensure()
	_build_walls()
	player = Player.new()
	player.position = SIZE / 2
	add_child(player)
	for p in [Vector2(300, 200), Vector2(900, 200), Vector2(900, 500)]:
		var d := TrainingDummy.new()
		d.position = p
		add_child(d)
	player.equip("sword")
	var cam := Camera2D.new()
	cam.position = SIZE / 2
	add_child(cam)
	hud = Hud.new()
	add_child(hud)
	hud.bind(player)
	hud.restart_requested.connect(func() -> void: get_tree().reload_current_scene())

func _build_walls() -> void:
	var t := 40.0
	for r in [Rect2(-t, -t, SIZE.x + 2 * t, t), Rect2(-t, SIZE.y, SIZE.x + 2 * t, t),
			Rect2(-t, 0, t, SIZE.y), Rect2(SIZE.x, 0, t, SIZE.y)]:
		var b := StaticBody2D.new()
		var s := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = r.size
		s.shape = rs
		b.position = r.get_center()
		b.add_child(s)
		add_child(b)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.12, 0.1, 0.12))
	for x in range(0, int(SIZE.x), 100):
		draw_line(Vector2(x, 0), Vector2(x, SIZE.y), Color(0.2, 0.08, 0.06), 1.0)
	for y in range(0, int(SIZE.y), 100):
		draw_line(Vector2(0, y), Vector2(SIZE.x, y), Color(0.2, 0.08, 0.06), 1.0)
