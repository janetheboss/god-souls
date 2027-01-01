class_name Fx
extends Node2D
## Short-lived VFX/placeholder drawn in code. Production particles/sprites can replace these.

var kind: String = "ring"
var dur: float = 0.25
var t: float = 0.0
var color: Color = Color.WHITE
var radius: float = 50.0
var arc_deg: float = 100.0
var length: float = 100.0
var width: float = 10.0
var dir: Vector2 = Vector2.RIGHT
var txt: String = ""
var ghost_info: Dictionary = {}

const MOST := 130
static var _alive: int = 0

func _enter_tree() -> void:
	_alive += 1

func _exit_tree() -> void:
	_alive -= 1

static func _make(parent: Node, pos: Vector2, k: String, c: Color, d: float) -> Fx:
	if parent == null or not is_instance_valid(parent):
		return null
	if _alive > MOST and k in ["burst", "spray", "ring", "text"]:   # past this nobody can tell one more from one less
		return null
	var f := Fx.new()
	f.kind = k
	f.color = c
	f.dur = d
	f.position = pos
	f.z_index = 20
	parent.add_child(f)
	return f

static var _hand: float = 1.0       ## the next slash goes the other way

## The 3D magic, when the room has it (Spells) and there is somebody to see it.
static func solid(parent: Node) -> Spells:
	return Spells.now if Spells.ready() and parent != null and is_instance_valid(parent) and Spells.now.stage.get_parent() == parent else null

static func slash(parent: Node, pos: Vector2, d: Vector2, r: float, arc: float, c: Color, dur: float = 0.18) -> void:
	var sp := solid(parent)
	if sp:
		_hand = -_hand
		sp.slash(pos, d, r, arc, c, maxf(dur, 0.16), _hand, randf_range(-0.3, 0.3) if arc < 300.0 else randf_range(-0.08, 0.08))
		return
	var f := _make(parent, pos, "slash", c, dur)
	if f: f.dir = d; f.radius = r; f.arc_deg = arc

## Three parallel claw gashes across pos, raked along d (side flips the diagonal).
static func claw(parent: Node, pos: Vector2, d: Vector2, l: float, c: Color, side: float = 1.0, dur: float = 0.2) -> void:
	var sp := solid(parent)
	if sp:   # three blades side by side
		for i in 3:
			sp.slash(pos - d * l * 0.42, d, l * (0.66 + 0.17 * i), 95.0, Color(c.r, c.g, c.b, 0.12), maxf(dur, 0.15), side, 0.32 * side, 34.0 + i * 9.0)   # thin: gashes, not blades
		return
	var f := _make(parent, pos, "claw", c, dur)
	if f: f.dir = d.rotated(0.9 * side); f.length = l

static func ring(parent: Node, pos: Vector2, r: float, c: Color, dur: float = 0.35) -> void:
	var sp := solid(parent)
	if sp:
		sp.ring(pos, r, c, dur)
		_shine(parent, pos, c, r, dur)
		return
	var f := _make(parent, pos, "ring", c, dur)
	if f:
		f.radius = r
		_shine(parent, pos, c, r, dur)

static func beam(parent: Node, pos: Vector2, d: Vector2, l: float, w: float, c: Color, dur: float = 0.15) -> void:
	var sp := solid(parent)
	if sp:
		if d.y > 0.95 and l > 150.0:      # straight down the screen: it comes from the sky
			sp.bolt(pos + d * l + Vector2(randf_range(-70, 70), 0), 460.0, pos + d * l, 0.0, w * 1.5, c, maxf(dur, 0.24))
			sp.sparks(pos + d * l, 6.0, 8, 60.0, c)
		elif d.y < -0.9 and l < 150.0:    # straight up: out of the floor
			sp.spikes(pos, 16.0, 2, l, c.lerp(Color(0.8, 0.78, 0.7), 0.4), 0.12, 0.7)
		elif w >= 24.0 and w < 60.0:      # a thrust
			sp.thrust(pos, d, l, w, c, maxf(dur, 0.24))
		else:
			var up := 4.0 if w < 9.0 else 36.0        # lightning is told its height already, in where it starts
			sp.beam(pos, up, pos + d * l, up, w * (1.25 if w < 24.0 else 0.32), c, maxf(dur, 0.2), 22.0 if w < 9.0 else 0.0)
		return
	var f := _make(parent, pos, "beam", c, dur)
	if f: f.dir = d; f.length = l; f.width = w

static func burst(parent: Node, pos: Vector2, c: Color, n: int = 8, r: float = 40.0) -> void:
	var sp := solid(parent)
	if sp:
		var dull := c.s < 0.35 and c.v < 0.7       # the colour of dust: it is dust
		if dull:
			sp.smoke(pos, 6.0, n, r, Color(c.r, c.g, c.b, 0.4), 0.6)
			if r > 60.0: sp.rubble(pos, n, r)
		else:
			sp.sparks(pos, 26.0, n + 3, r * 1.3, c)
		_shine(parent, pos, c, r * 1.4, 0.3)
		return
	var f := _make(parent, pos, "burst", c, 0.35)
	if f:
		f.radius = r
		f.width = n
		_shine(parent, pos, c, r * 1.4, 0.3)

## What bursts lights the walls around it.
static func _shine(parent: Node, pos: Vector2, c: Color, r: float, sec: float) -> void:
	if r >= 55.0 and parent is Room and (parent as Room).stage != null:
		(parent as Room).stage.spark(pos, c, r * 2.2, clampf(r / 45.0, 1.2, 5.0), sec + 0.12)

## Camera shake (decays over dur). Safe to call anywhere; does nothing without a Camera2D.
static func shake(node: Node, amt: float, dur: float = 0.22) -> void:
	if Spells.theirs: return      # what others do does not shake his picture
	amt *= Looks.shake
	if amt <= 0.0 or node == null or not is_instance_valid(node) or not node.is_inside_tree():
		return
	var cam := node.get_viewport().get_camera_2d()
	if cam == null:
		return
	if cam.has_meta("shake_tw"):
		var old = cam.get_meta("shake_tw")
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	var tw := cam.create_tween()
	cam.set_meta("shake_tw", tw)
	var steps := maxi(int(dur / 0.03), 2)
	for i in steps:
		tw.tween_property(cam, "offset", Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * amt * (1.0 - float(i) / steps), 0.03)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.03)

## Dying sprite: white flash, then it crumples toward its feet and fades while rising.
static func ghost(parent: Node, pos: Vector2, info: Dictionary, d: float = 0.45) -> void:
	if info.is_empty():
		return
	var f := _make(parent, pos, "ghost", Color.WHITE, d)
	if f: f.ghost_info = info

## big: a critical hit's number, which slams in and hangs a moment.
static func popup(parent: Node, pos: Vector2, s: String, c: Color, big: bool = false) -> void:
	var sp := solid(parent)
	if sp:
		sp.word(pos, s, c, big)
		return
	var f := _make(parent, pos, "text", c, 0.9 if big else 0.7)
	if f: f.txt = s; f.width = 28.0 if big else 16.0

## What a foe suffers, as a number over its head: one for each foe. Blows that follow at once are added to it, so that it counts up and does not pile up.
## rank: 0 a tick or an echo, 1 a blow, 2 a critical one, 3 from behind or out of hiding.
static func hurt(parent: Node, t: Node2D, much: float, c: Color, rank: int = 1) -> void:
	if Spells.theirs: return      # nor do their numbers hide his
	var sp := solid(parent)
	if sp: sp.tally(t, much, c, rank)
	else: popup(parent, WeaponController.center_of(t), short(much), c, rank > 1)

## 4526, 10.4K, 104K, 1.04M: never more than four figures to read.
static func short(n: float) -> String:
	if n < 9999.5: return str(roundi(n))
	var i := 0
	while n >= 999.5 and i < 4:
		n /= 1000.0
		i += 1
	return String.num(n, 2 if n < 9.995 else (1 if n < 99.95 else 0)) + ["", "K", "M", "B", "T"][i]

## Blood thrown along d: n drops within `wide` radians of it, falling as they fly.
static func spray(parent: Node, pos: Vector2, d: Vector2, n: int, wide: float = 1.1) -> void:
	var sp := solid(parent)
	if sp:
		sp.blood(pos + Vector2(0, 20.0), 46.0, d.normalized(), n, wide)
		return
	var f := _make(parent, pos, "spray", Color(0.55, 0.03, 0.03), 0.45)
	if f: f.dir = d; f.width = n; f.arc_deg = wide; f.radius = randf() * 100.0

func _process(delta: float) -> void:
	t += delta
	if t >= dur:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var k := clampf(t / dur, 0.0, 1.0)
	var c := Color(color.r, color.g, color.b, (1.0 - k) * (0.5 if kind == "slash" else 1.0))
	var fr := mini(int(k * 4.0), 3)
	match kind:
		"slash":
			var tex := WeaponArt.fx(("slash_n_%d" if arc_deg <= 100.0 else "slash_w_%d") % fr)
			if tex == null:
				draw_arc(Vector2.ZERO, radius * (0.7 + 0.3 * k), dir.angle() - deg_to_rad(arc_deg) * 0.5, dir.angle() + deg_to_rad(arc_deg) * 0.5, 20, c, 6.0 * (1.0 - k) + 1.0)
				return
			var sc := radius * (0.8 + 0.25 * k) / 54.0          # world px per sprite unit (sprite crop = 140 units)
			var spins := 3 if arc_deg >= 300.0 else 1
			var sc_c := Color(color.r, color.g, color.b, (1.0 - k) * 0.95)
			for i in spins:
				draw_set_transform(Vector2.ZERO, dir.angle() + i * TAU / 3.0 + (k * PI if spins > 1 else 0.0), Vector2.ONE)
				draw_texture_rect(tex, Rect2(29.7 * sc - 70.0 * sc, -70.0 * sc, 140.0 * sc, 140.0 * sc), false, sc_c)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"claw":   # each gash opens fast along its line, white-hot at the head, then fades
			var grow := clampf(k / 0.35, 0.0, 1.0)
			var side := dir.orthogonal()
			for i in 3:
				var o := side * (float(i) - 1.0) * 11.0 - dir * length * 0.5
				var tip := o + dir * length * grow
				var w := 5.0 * (1.0 - k) + 1.0
				draw_colored_polygon(PackedVector2Array([o, o.lerp(tip, 0.5) + side * w, tip, o.lerp(tip, 0.5) - side * w]), Color(c.r, c.g, c.b, (1.0 - k) * 0.9))
				draw_line(o.lerp(tip, 0.2), tip, Color(1, 1, 1, (1.0 - k)), 1.5)
		"ring":
			var tex := WeaponArt.fx("ring_%d" % fr)
			if tex == null:
				draw_arc(Vector2.ZERO, radius * k, 0.0, TAU, 36, c, 5.0)
				return
			var sc := maxf(radius * k, 6.0) / 54.0
			draw_texture_rect(tex, Rect2(-70.0 * sc, -70.0 * sc, 140.0 * sc, 140.0 * sc), false, c)
		"beam":
			var tex := WeaponArt.fx("beam")
			if tex == null:
				draw_line(Vector2.ZERO, dir * length, c, width * (1.0 - k) + 1.0)
				return
			var th := maxf(width * (1.0 - k) + 1.0, 4.0) * 2.4
			draw_set_transform(Vector2.ZERO, dir.angle(), Vector2.ONE)
			draw_texture_rect(tex, Rect2(0.0, -th * 0.5, length, th), false, c)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"burst":
			var tex := WeaponArt.fx("shard_%d" % (0 if k < 0.5 else 1))
			for i in int(width):
				var a := TAU * i / width + 0.3
				var pos := Vector2.from_angle(a) * radius * (0.25 + k)
				if tex == null:
					draw_line(Vector2.from_angle(a) * radius * k * 0.5, Vector2.from_angle(a) * radius * (0.4 + k), c, 3.0 * (1.0 - k) + 1.0)
				else:
					draw_set_transform(pos, a, Vector2.ONE)
					draw_texture_rect(tex, Rect2(-12.0, -12.0, 24.0, 24.0), false, c)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"ghost":
			var gi := ghost_info
			var gt := gi.tex as Texture2D
			var gw: float = gi.w
			var gh: float = gi.h
			var wob := sin(t * 70.0) * 2.0 * (1.0 - k)
			var sxg := 1.0 + 0.5 * k
			var syg := maxf(1.0 - 0.85 * k * k, 0.05)
			var fl := 3.0 if k < 0.18 else 1.0
			draw_set_transform(Vector2(wob, gi.feet as float - 26.0 * k), 0.0, Vector2((gi.L as float) * sxg, syg))
			draw_texture_rect(gt, Rect2(-gw * 0.5, -gh, gw, gh), false, Color(fl, fl, fl, 1.0 - k * k))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"spray":
			for i in int(width):   # each drop's way comes from its number, so nothing is stored
				var h := fposmod(sin(radius + i * 12.9898) * 43758.5453, 1.0)
				var h2 := fposmod(sin(radius + i * 78.233) * 12543.123, 1.0)
				var v := dir.rotated((h - 0.5) * arc_deg) * (60.0 + 170.0 * h2)
				var at := v * t + Vector2(0, 330.0 * t * t)
				draw_line(at, at - (v + Vector2(0, 660.0 * t)) * 0.03, c, 1.5 + 3.0 * h)
		"text":
			var z := int(width * (1.0 + 0.7 * maxf(1.0 - k * 7.0, 0.0))) if width > 20.0 else int(width)
			var o := Vector2(-10 if width <= 20.0 else -18, -22.0 * k)
			draw_string_outline(UiTheme.display(), o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, z, 4, Color(0, 0, 0, c.a * 0.8))
			draw_string(UiTheme.display(), o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
