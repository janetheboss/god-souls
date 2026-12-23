class_name Projectile
extends Node2D
## Simple moving hit-circle. hostile=true hurts the player (and is consumed only if the hit lands,
## so a dash with i-frames passes through); otherwise hits "damageable" nodes via on_hit(target, damage).

var vel: Vector2 = Vector2.ZERO
var damage: float = 10.0
var pierce: int = 0
var hostile: bool = false
var radius: float = 5.0
var life: float = 2.0
var color: Color = Color.WHITE
var on_hit: Callable = Callable()
var art: String = ""   ## a painted spell set (art/fx/spells/<art>_bolt_<0-3>, tools/paint_spells.py); empty = the tinted orb
var bounds: Rect2 = Rect2(-60, -60, 1320, 780)
var lift: float = 0.0   ## drawn this high at first (the barrel, the bowstring), sinking onto its true path in LIFT_TIME; hits ignore it
const LIFT_TIME := 0.25
var _hit_ids: Dictionary = {}

static func spawn(parent: Node, pos: Vector2, v: Vector2, dmg: float, c: Color, is_hostile: bool = false, prc: int = 0, cb: Callable = Callable()) -> Projectile:
	var p := Projectile.new()
	p.position = pos
	p.vel = v
	p.damage = dmg
	p.color = c
	p.hostile = is_hostile
	p.pierce = prc
	p.on_hit = cb
	p.z_index = 15
	parent.add_child(p)
	return p

func _physics_process(delta: float) -> void:
	position += vel * delta
	lift = move_toward(lift, 0.0, 48.0 / LIFT_TIME * delta)
	life -= delta
	if life <= 0.0 or not bounds.has_point(position):
		queue_free()
		return
	var room := get_parent() as Room
	if room != null and hostile:   # cover protects you from enemy shots; your own arrows and bullets fly over scenery
		for o in room.obstacles:
			if o.grow(-2.0).has_point(position):
				Fx.burst(room, position, color, 4, 18.0)
				queue_free()
				return
	if hostile:
		var pl := get_tree().get_first_node_in_group("player") as Player
		if pl and position.distance_to(pl.global_position) < radius + 13.0 and pl.hurt(damage, global_position):
			queue_free()
			return
		for a in get_tree().get_nodes_in_group("ally"):   # summons and pets can be shot too
			var al := a as Node2D
			if position.distance_to(al.global_position) < radius + 12.0 and bool(al.call("hurt", damage, global_position)):
				queue_free()
				return
	else:
		for n in get_tree().get_nodes_in_group("damageable"):
			var t := n as Node2D
			if WeaponController.gap(t, position) <= radius and not _hit_ids.has(t.get_instance_id()):
				_hit_ids[t.get_instance_id()] = true
				if on_hit.is_valid():
					on_hit.call(t, damage)
				if pierce <= 0:
					queue_free()
					return
				pierce -= 1
	queue_redraw()

func _draw() -> void:
	var frame := int(Time.get_ticks_msec() / 80.0) % 4
	var at := Vector2(0.0, -lift)
	var st := WeaponArt.fx("spells/%s_bolt_%d" % [art, frame]) if art != "" else null
	if st != null:   # painted in its own colours, flying along +x
		var ss := maxf(radius * 14.0, 48.0)
		draw_set_transform(at, vel.angle(), Vector2.ONE)
		draw_texture_rect(st, Rect2(-ss * 0.5, -ss * 0.5, ss, ss), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var tex := WeaponArt.fx("orb_%d" % frame)
	if tex == null:
		draw_circle(at, radius, color)
		draw_line(at, at - vel.normalized() * radius * 3.0, Color(color.r, color.g, color.b, 0.4), radius * 0.8)
		return
	var sz := maxf(radius * 14.0, 48.0)
	draw_set_transform(at, vel.angle(), Vector2.ONE)
	draw_texture_rect(tex, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), false, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
