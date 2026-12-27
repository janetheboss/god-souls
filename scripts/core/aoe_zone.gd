class_name AoeZone
extends Node2D
## Telegraphed hostile circle: grows a warning, then damages the player if still inside.

var radius: float = 70.0
var delay: float = 0.8
var damage: float = 15.0
var color: Color = Color(1, 0.3, 0.2)
var art: String = ""   ## a painted spell set (art/fx/spells/<art>_mark, <art>_blast_<0-3>); empty = the tinted rune and blast
var effect: String = ""   ## also "chill" (slowed) or "root" (held) whoever it catches
var linger: float = 0.0   ## seconds the ground stays harmful after the blast
var _again: float = 0.0
var _t: float = 0.0
var _fired: bool = false
var _bodied: bool = false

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
		var sp := Fx.solid(get_parent())
		if sp != null:
			_bodied = true
			HazardBody.strike(sp, global_position, radius, color, {"chill": "ice", "root": "thorn"}.get(effect, ""))
			if linger > 0.5: sp.patch(self, radius * 0.95, color, {"chill": "ice", "root": "rot"}.get(effect, "fire"), linger)
		var pl := get_tree().get_first_node_in_group("player") as Player
		if pl and pl.global_position.distance_to(global_position) <= radius:
			if pl.hurt(damage, global_position) and effect != "":
				pl.hinder(effect)
		for a in get_tree().get_nodes_in_group("ally"):
			if (a as Node2D).global_position.distance_to(global_position) <= radius:
				a.call("hurt", damage, global_position)
		Sfx.play("aoe_blast")
		Fx.shake(self, 3.0, 0.15)
	if _fired and linger > 0.0:
		_again += delta
		if _again >= 0.5:
			_again = 0.0
			var hero := get_tree().get_first_node_in_group("player") as Player
			if hero and hero.global_position.distance_to(global_position) <= radius:
				hero.hurt(damage * 0.6, global_position)
	if _t >= delay + 0.15 + linger:
		queue_free()
	queue_redraw()

func _draw() -> void:
	if _bodied:   # only the edge of what still burns
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(color.r, color.g, color.b, 0.7 * clampf((delay + 0.15 + linger - _t) / 0.3, 0.0, 1.0)), 2.0)
		return
	var sp := Fx.solid(get_parent())
	if sp != null and not _fired:
		sp.warn(self, 0, 0, global_position, Vector2.RIGHT, radius, 0.0, clampf(_t / maxf(delay, 0.01), 0.0, 1.0), Telegraph.hue(color))
		return
	if art != "" and _draw_art():
		return
	var sz := radius * 2.0 * 70.0 / 54.0 / 1.0
	if _fired and _t > delay + 0.15:   # harmful ground, fading as it dies
		var left := clampf((delay + 0.15 + linger - _t) / 0.6, 0.0, 1.0)
		for i in 4:
			draw_circle(Vector2.ZERO, radius * (1.0 - i * 0.2), Color(color.r, color.g, color.b, 0.13 * left))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(color.r, color.g, color.b, 0.75 * left), 2.0)
		return
	if _fired:
		var bt := WeaponArt.fx("blast_%d" % mini(int((_t - delay) / 0.15 * 4.0), 3))
		if bt == null:
			draw_circle(Vector2.ZERO, radius, Color(color.r, color.g, color.b, 0.7))
		else:
			var bs := radius * 2.0 * 70.0 / 50.0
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

## Painted set: the hit circle is 1/1.3 of each sprite's half width (tools/paint_spells.py MARK_R).
func _draw_art() -> bool:
	var sz := radius * 2.6
	var r := Rect2(-sz * 0.5, -sz * 0.5, sz, sz)
	if _fired:
		var bt := WeaponArt.fx("spells/%s_blast_%d" % [art, mini(int((_t - delay) / 0.15 * 4.0), 3)])
		if bt == null:
			return false
		draw_texture_rect(bt, r, false)
		return true
	var mt := WeaponArt.fx("spells/%s_mark" % art)
	if mt == null:
		return false
	var k := _t / delay
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.62))   # the fill lies on the floor like the painted ring
	draw_circle(Vector2.ZERO, radius * k, Color(color.r, color.g, color.b, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_texture_rect(mt, r, false, Color(1, 1, 1, 0.6 + 0.4 * k))
	return true
