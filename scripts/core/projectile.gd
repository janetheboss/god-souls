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
var on_end: Callable = Callable()      ## told where it ended: on a foe, on rock, or at the end of its way
var art: String = ""   ## a painted spell set (art/fx/spells/<art>_bolt_<0-3>, tools/paint_spells.py); empty = the tinted orb
var lift: float = 0.0   ## drawn this high at first (the barrel, the bowstring), sinking onto its true path in LIFT_TIME; hits ignore it
const LIFT_TIME := 0.25
var wave: float = 0.0   ## a skill's travelling wall this wide, drawn as a crescent
var _hit_ids: Dictionary = {}
var look: String = ""     ## in 3D: arrow, bullet, spear, crest or orb ("" = by itself)
var _solid: bool = false
var was: Vector2 = Vector2.ZERO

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
	Stage.actor(p)
	return p

func _physics_process(delta: float) -> void:
	was = global_position
	if not _solid and Fx.solid(get_parent()):
		_solid = true
		var kind := look if look != "" else ("crest" if wave > 0.0 else "orb")
		Spells.now.shot(self, kind, vel.normalized(), color, wave if wave > 0.0 else radius, func(p: Node2D) -> float: return (p as Projectile).lift + (6.0 if kind == "crest" else 24.0) - (24.0 if (p as Projectile).lift > 0.0 else 0.0) + (24.0 * (1.0 - minf((p as Projectile).lift / 24.0, 1.0)) if (p as Projectile).lift > 0.0 else 0.0))
	position += vel * delta
	lift = move_toward(lift, 0.0, 48.0 / LIFT_TIME * delta)
	life -= delta
	var room := get_parent() as Room
	if life <= 0.0 or (room != null and not room.bounds.grow(60.0).has_point(position)):
		_end()
		return
	if room != null and room.stops_shot(position):   # rock stops every shot, yours and theirs
		Fx.burst(room, position, color, 4, 18.0)
		_end()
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
					_end()
					return
				pierce -= 1
	queue_redraw()

func _end() -> void:
	if on_end.is_valid(): on_end.call(global_position)
	queue_free()

func _draw() -> void:
	if _solid:
		return
	if wave > 0.0:
		var tx := WeaponArt.fx("slash_w_1")
		var z := wave * 1.5
		for i in 3:   # the wall and its wake
			draw_set_transform(-vel.normalized() * i * 26.0, vel.angle(), Vector2.ONE)
			draw_texture_rect(tx, Rect2(-z * 0.75, -z * 0.5, z, z), false, Color(color.r, color.g, color.b, 0.95 - i * 0.3))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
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
