class_name AoeZone
extends Node2D
## Telegraphed hostile circle: grows a warning, then damages the player if still inside.

var radius: float = 70.0
var delay: float = 0.8
var damage: float = 15.0
var color: Color = Color(1, 0.3, 0.2)
var _t: float = 0.0
var _fired: bool = false

static func spawn(parent: Node, pos: Vector2, r: float, d: float, dmg: float, c: Color) -> AoeZone:
	var z := AoeZone.new()
	z.position = pos
	z.radius = r
	z.delay = d
	z.damage = dmg
	z.color = c
	z.z_index = 1
	parent.add_child(z)
	return z

func _process(delta: float) -> void:
	_t += delta
	if not _fired and _t >= delay:
		_fired = true
		var pl := get_tree().get_first_node_in_group("player") as Player
		if pl and pl.global_position.distance_to(global_position) <= radius:
			pl.hurt(damage, global_position)
		Sfx.play("aoe_blast")
		Fx.shake(self, 3.0, 0.15)
	if _t >= delay + 0.15:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var sz := radius * 2.0 * 70.0 / 54.0 / 1.0
	if _fired:
		var bt := WeaponArt.fx("blast_%d" % mini(int((_t - delay) / 0.15 * 4.0), 3))
		if bt == null:
			draw_circle(Vector2.ZERO, radius, Color(color.r, color.g, color.b, 0.7))
		else:
			var bs := radius * 2.0 * 70.0 / 58.0
			draw_texture_rect(bt, Rect2(-bs * 0.5, -bs * 0.5, bs, bs), false, Color(color.r, color.g, color.b, 0.95))
		return
	var k := _t / delay
	draw_circle(Vector2.ZERO, radius * k, Color(color.r, color.g, color.b, 0.28))
	var wt := WeaponArt.fx("warn")
	if wt == null:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(color.r, color.g, color.b, 0.9), 3.0)
	else:
		draw_set_transform(Vector2.ZERO, _t * 0.6, Vector2.ONE)
		draw_texture_rect(wt, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), false, Color(color.r, color.g, color.b, 0.55 + 0.4 * k))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
