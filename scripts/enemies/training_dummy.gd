class_name TrainingDummy
extends StaticBody2D
## Stationary target; logs damage. Respawns on death so testing never stalls.

var health: Health
var total_damage: float = 0.0
var hit_radius: float = 18.0
var _flash: float = 0.0

func _ready() -> void:
	add_to_group("damageable")
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 18.0
	shape.shape = c
	add_child(shape)
	health = Health.new()
	health.max_health = 200.0
	add_child(health)
	health.damaged.connect(func(a: float) -> void: total_damage += a; _flash = 0.12)
	health.died.connect(func() -> void: health.reset())

func take_hit(amount: float, _from: Vector2) -> bool:
	return health.take_damage(amount)

func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, 18.0, Color.WHITE if _flash > 0.0 else Color(0.55, 0.45, 0.3))
	var w := 40.0
	draw_rect(Rect2(-w / 2, -32, w, 5), Color(0.2, 0, 0))
	draw_rect(Rect2(-w / 2, -32, w * health.current / health.max_health, 5), Color(0.8, 0.1, 0.1))
