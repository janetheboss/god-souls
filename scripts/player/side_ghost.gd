class_name SideGhost
extends Node2D
## Strike of Seven Sides: what stays of the monk at each side they strike from, golden and see-through, in the pose of that blow, for a moment after they are gone.

const FADE := 0.34
var player: Player
var pose: Array = []         ## [clip, second of it, which way, how high above the floor]
var stays: float = 0.0       ## seconds until it fades
var _t: float = 0.0
var _set: bool = false       ## it holds its pose: it need not be posed again

static func leave(p: Player, at: Vector2, how: Array, sec: float) -> void:
	if Fx.solid(p.get_parent()) == null or not Puppets.has(p.look_body()): return
	var g := SideGhost.new()
	g.player = p
	g.pose = how
	g.stays = sec
	g.material = Outline.solid()
	p.get_parent().add_child(g)
	g.global_position = at

func _process(delta: float) -> void:
	_t += delta
	if _t > stays + FADE or not is_instance_valid(player): queue_free()
	else: queue_redraw()

func _draw() -> void:
	if not is_instance_valid(player): return
	var pp := Puppets.one(self)
	var id := player.look_body()
	var b := pp.body(self, id)
	if b.is_empty(): return
	var to: Vector2 = pose[2]
	if not _set:
		player.dress_body(pp, b)
		b.yaw = atan2(to.x, to.y / sin(Puppets.TILT))
		b["melt"] = 0.0
	b["wind"] = 0.6
	var gone := clampf((_t - stays) / FADE, 0.0, 1.0)
	Puppets.show_on(self, self, id, pose[0], pose[1], to, Player.HERO3_H * (Player.TALL.get(id, 1.0) as float), Vector2(0, 17.0 - (pose[3] as float)), _t, Color(1.9, 1.5, 0.8, 0.62 * (1.0 - gone)), 1, _set and _t > 0.12)
	_set = true
