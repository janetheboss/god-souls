class_name TrainingDummy
extends StaticBody2D
## Stationary target; logs damage. Respawns on death so testing never stalls.

var health: Health
var total_damage: float = 0.0
var hit_radius: float = 18.0
var body_c: Vector2 = Vector2(0, -10)
var body_rx: float = 18.0
var body_ry: float = 30.0
var _flash: float = 0.0
var _barred: bool = false
var _solid: bool = false
var struck: Vector2 = Vector2.ZERO   ## which way the last blow drove it (Auras.dummy rocks it)

func _ready() -> void:
	add_to_group("damageable")
	material = Outline.material()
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

func take_hit(amount: float, from: Vector2) -> bool:
	struck = (global_position - from).normalized()
	return health.take_damage(amount)

func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()

func _draw() -> void:
	var tex := WeaponArt.npc("dummy", 1 if _flash > 0.0 else 0)
	if tex != null:
		var h := tex.get_height() * 0.25 * 0.95
		var w := tex.get_width() * h / tex.get_height()
		body_c = Vector2(0, 24.0 - h * 0.5)
		body_rx = w * 0.42
		body_ry = h * 0.46
		draw_set_transform(Vector2(0, 24), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 24.0, Color(0, 0, 0, 0.45))
		draw_set_transform(Vector2(0, 24), 0.0, Vector2.ONE)
		if not _solid: draw_texture_rect(tex, Rect2(-w * 0.5, -h, w, h), false, Color(3, 3, 3) if _flash > 0.0 else Color.WHITE)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_circle(Vector2.ZERO, 18.0, Color.WHITE if _flash > 0.0 else Color(0.55, 0.45, 0.3))
	if Fx.solid(get_parent()) != null:
		if not _barred:
			_barred = true
			_solid = Auras.dummy(self, Spells.now)
			Auras.life_bar(self, health, Spells.now, 44.0, -100.0, false)
		return
	var bw := 40.0
	draw_rect(Rect2(-bw / 2, -100, bw, 5), Color(0.2, 0, 0))
	draw_rect(Rect2(-bw / 2, -100, bw * health.current / health.max_health, 5), Color(0.8, 0.1, 0.1))
