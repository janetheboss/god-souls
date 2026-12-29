class_name BloodOrb
extends Node2D
## Life spilled by a slain foe: flies to the hero when he comes near and heals him.

const HEAL := 0.14        ## of his full health
const NEAR := 120.0
var room: Room
var _t: float = 0.0
var _v: float = 0.0

static func spill(rm: Room, at: Vector2) -> void:
	var o := BloodOrb.new()
	o.room = rm
	o.position = at
	o.z_index = 2
	rm.add_child(o)
	if Fx.solid(rm) != null: Auras.orb(o, Spells.now)

func _physics_process(delta: float) -> void:
	_t += delta
	var p := Player.near(self)
	var to := p.global_position - global_position
	if _t > 0.35 and not p.health.is_dead() and p.health.current < p.health.max_health and (_v > 0.0 or to.length() < NEAR):
		_v += 900.0 * delta
		position += to.normalized() * minf(_v * delta, to.length())
		if to.length() < 18.0:
			p.health.heal(p.health.max_health * HEAL)
			p.orb_taken.emit()
			Fx.ring(room, p.global_position, 40.0, Color(0.9, 0.12, 0.15), 0.3)
			queue_free()
			return
	if _t > 40.0:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var r := 8.0 + sin(_t * 4.0)
	draw_set_transform(Vector2(0, 12), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if Fx.solid(room) != null: return   # Auras has the rest
	draw_circle(Vector2.ZERO, r * 2.0, Color(0.9, 0.05, 0.1, 0.16))
	draw_circle(Vector2.ZERO, r, Color(0.55, 0.02, 0.06))
	draw_circle(Vector2(-r * 0.2, -r * 0.2), r * 0.62, Color(0.85, 0.08, 0.12))
	draw_circle(Vector2(-r * 0.35, -r * 0.4), r * 0.22, Color(1, 0.8, 0.78, 0.9))
