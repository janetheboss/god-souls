class_name Hazard
extends Node2D
## One dangerous thing a boss or an elite put into the room. Every kind warns before it hurts, says where it will hurt
## (hits(), which the fight and the test bot both ask), and goes when its maker dies.
## Common keys: warn (seconds shown before it hurts), dur (seconds it hurts), dmg, col, tick (seconds between hurts), effect ("chill", "root").
##   beam    n rays from here: a0, spin (rad/s), len, w; from: a node it stays on
##   ring    grows from r0 at v px/s, thick, gaps [[angle, half width], ...]
##   cage    closes from r0 to r1 around here (or `on` a node), one gap that turns: gap [angle, half width], turn
##   wall    a front len long moving along v, thick, gaps [[offset along it, half width], ...]
##   orbit   n orbs of size rr circling at r0 -> r1, spin, on a node or here; two: a second ring the other way
##   ball    a thing of radius r moving at v; bounce: how often inside box; home: how hard it turns after him; grow
##   circle  a round patch r; mark: it follows him until `lock` seconds before it falls
##   box     a rectangle `size` centred here
##   doom    everything in box but the safe circles [[pos, r, v], ...] ; near: safe near the maker instead
##   light   the dark hurts: only the moving circle (r, v, inside box) is safe
##   line    between a and b (points or nodes), w wide
##   still   hurts him while he moves
##   well    drags him here with pull; core r hurts
##   cone    a sector a0, arc, len; from
##   mine    r; bursts in n shots when its time is up or he comes near
##   leash   he is tied to this place: farther than r from it he is hurt and dragged back
##   Besides: circle with `hole` is a ring, safe within; circle and box with `go` creep on at that speed once they hurt; cone with `spin` sweeps; doom with
##   `behind` [from, [[pos, r], ...]] spares whoever has one of those stones between himself and `from`; `lob`: it is seen flying there from that spot.
##   fling   goes out along d for len and comes back, bent by curve; r

var kind: String
var h: Dictionary
var by: Enemy = null
var t: float = 0.0
var hero: Player
var _rest: float = 0.0
var _owned: bool = false
var _left: int = 0
var _seed: float = 0.0
var _from: Vector2 = Vector2.ZERO
var was: Vector2 = Vector2.ZERO
var _s: float = 0.0             ## t at the moment on the screen: all that is drawn goes by it
var _bodied: bool = false       ## Spells gives it a body: what is drawn here is only its mark on the floor

static func cast(parent: Node, at: Vector2, k: String, d: Dictionary, maker: Enemy = null) -> Hazard:
	var z := Hazard.new()
	z.kind = k
	z.h = d
	z.by = maker
	z.position = at
	z._from = at
	z._left = int(d.get("bounce", 0))
	z._seed = randf() * 10.0
	z.z_index = 1
	parent.add_child(z)
	z.add_to_group("hazard")
	if k in ["ball", "fling"] or d.has("from") or d.has("go") or d.get("mark", false): Stage.actor(z)
	else: z.was = at
	z._owned = maker != null
	if RiftNet.now != null: RiftNet.now.thrown(z)
	if Fx.solid(parent) != null:
		if d.has("lob"): HazardBody.lob(z, Fx.solid(parent))
		if d.has("behind"): HazardBody.stones(z, Fx.solid(parent))
	return z

func _ready() -> void:
	hero = Player.near(self)
	if kind in ["ball", "orbit", "fling", "mine"]:
		z_index = 5

func f(k: String, d: float = 0.0) -> float:
	return h.get(k, d) as float

func warn() -> float:
	return f("warn", 0.7)

func live() -> bool:
	return t >= warn() and t < warn() + f("dur", 0.25)

func col() -> Color:
	return h.get("col", Color(1.0, 0.4, 0.15)) as Color

static func _in_gap(a: float, gaps: Array, m: float) -> bool:
	for g in gaps:
		if absf(wrapf(a - (g[0] as float), -PI, PI)) < (g[1] as float) - m:
			return true
	return false

static func _spot(x: Variant) -> Vector2:
	return (x as Node2D).global_position if x is Node2D else x as Vector2

## Where it is centred now.
func mid() -> Vector2:
	var on: Variant = h.get("on")
	if on != null and is_instance_valid(on):
		return (on as Node2D).global_position
	return global_position

## Where a thing or a spot is on the screen.
static func _look(x: Variant) -> Vector2:
	if typeof(x) == TYPE_OBJECT and not is_instance_valid(x): return Vector2.ZERO      # who it was tied to is gone
	return Stage.where(x as Node2D) if x is Node2D else (x as Vector2 if x is Vector2 else Vector2.ZERO)

func _process(_d: float) -> void:
	if Stage.smooth: queue_redraw()

## Would it hurt someone at p, `s` seconds into its life? m: how much wider than he is to measure.
func hits(p: Vector2, s: float, m: float = 10.0) -> bool:
	var q := p - mid()
	var l := maxf(s - warn(), 0.0)
	var k := clampf(l / maxf(f("dur", 0.25), 0.01), 0.0, 1.0)
	if h.has("go"): q -= (h.go as Vector2) * clampf(s - maxf(t, warn()), 0.0, f("dur", 0.25))      # where it will have crept to by then
	match kind:
		"beam":
			for i in int(f("n", 1.0)):
				var r := q.rotated(-(f("a0") + f("spin") * l + TAU * i / int(f("n", 1.0))))
				if r.x > f("skip") and r.x < f("len", 900.0) and absf(r.y) < f("w", 30.0) * 0.5 + m:
					return true
		"ring":
			var rr := f("r0", 20.0) + f("v", 200.0) * l
			return absf(q.length() - rr) < f("thick", 26.0) * 0.5 + m and not _in_gap(q.angle(), h.get("gaps", []) as Array, m / maxf(rr, 40.0))
		"cage":
			var cr := lerpf(f("r0", 200.0), f("r1", 90.0), k)
			var g: Array = h.get("gap", [0.0, 0.5])
			return absf(q.length() - cr) < 12.0 + m and not _in_gap(q.angle(), [[(g[0] as float) + f("turn") * l, g[1]]], m / maxf(cr, 40.0))
		"wall":
			var v: Vector2 = h.v
			var c := q - v * l
			var along := c.dot(v.normalized().orthogonal())
			if absf(c.dot(v.normalized())) > f("thick", 34.0) * 0.5 + m or absf(along) > f("len", 1300.0) * 0.5:
				return false
			for g in h.get("gaps", []) as Array:
				if absf(along - (g[0] as float)) < (g[1] as float) - m:
					return false
			return true
		"orbit":
			for o in _orbs(s):
				if (o as Vector2).distance_to(q) < f("rr", 16.0) + m:
					return true
		"ball", "mine", "fling":
			return q.length() < f("r", 20.0) + m
		"circle":
			return q.length() < f("r", 80.0) + m * 0.3 and q.length() > f("hole") - m * 0.3
		"box":
			return Rect2(-(h.size as Vector2) * 0.5, h.size as Vector2).has_point(q)
		"doom":
			if h.has("near"):
				return by != null and is_instance_valid(by) and p.distance_to(by.global_position) > f("near") - m
			if h.has("behind"): return not shaded(p, m)
			for c in h.safe as Array:
				if p.distance_to(_drift(c as Array, s)) < (c[1] as float) - m:
					return false
			return true
		"light":
			return p.distance_to(_drift([global_position, h.r, h.v], s)) > f("r", 120.0) - m
		"line":
			if not _ends():
				return false
			var a := _spot(h.a)
			var b := _spot(h.b)
			return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < f("w", 14.0) * 0.5 + m
		"well":
			return q.length() < f("r", 46.0) + m
		"cone":
			return q.length() < f("len", 300.0) and absf(wrapf(q.angle() - f("a0") - f("spin") * l, -PI, PI)) < f("arc", 1.0) * 0.5 + 0.05
		"leash":
			return q.length() > f("r", 200.0) + m * 0.5 and q.length() < f("r", 200.0) + 700.0
	return false

## Has he one of the stones between himself and where it shines from?
func shaded(p: Vector2, m: float = 0.0) -> bool:
	var from: Vector2 = h.behind[0]
	for s: Array in h.behind[1]:
		var d := (s[0] as Vector2) - from
		var along := (p - from).dot(d.normalized())
		if along > d.length() and absf((p - from).dot(d.normalized().orthogonal())) < (s[1] as float) * along / d.length() - m: return true
	return false

func _ends() -> bool:
	for e in ["a", "b"]:
		if typeof(h[e]) == TYPE_OBJECT and not is_instance_valid(h[e]):
			return false
	return true

## A safe circle's centre at that moment: it wanders inside the box and turns back at its edges.
func _drift(c: Array, s: float) -> Vector2:
	var at := (c[0] as Vector2) + ((c[2] as Vector2) if c.size() > 2 else Vector2.ZERO) * s
	if h.has("box"):
		var b := (h.box as Rect2).grow(-90.0)
		at.x = b.position.x + pingpong(at.x - b.position.x, b.size.x)
		at.y = b.position.y + pingpong(at.y - b.position.y, b.size.y)
	return at

func _orbs(s: float) -> Array:
	var out: Array = []
	var l := maxf(s - warn(), 0.0)
	var k := clampf(l / maxf(f("dur", 5.0), 0.01), 0.0, 1.0)
	var n := int(f("n", 3.0))
	var r := lerpf(f("r0", 90.0), f("r1", f("r0", 90.0)), k) + f("sway") * sin(l * 2.0)
	for i in n:
		out.append(Vector2.from_angle(f("a0") + f("spin", 1.8) * l + TAU * i / n) * r)
	if h.get("two", false):
		for i in n:
			out.append(Vector2.from_angle(f("a0") - f("spin", 1.8) * 0.8 * l + TAU * (i + 0.5) / n) * r * 1.65)
	return out

## Will it hurt at p in the next moments? (the test bot's eyes)
func soon(p: Vector2, ahead: float = 0.55) -> bool:
	if kind == "still" or kind == "mine" and t < warn():
		return kind == "mine" and p.distance_to(global_position) < f("r", 20.0) + 60.0
	if h.has("go") and warn() - t < 1.3:
		for i in 7: if hits(p, maxf(t, warn()) + minf(f("dur", 0.25), 1.2) * i / 6.0, 24.0): return true
		return false
	if t < warn():
		return (warn() - t < 1.3 or kind == "doom") and hits(p, warn() + 0.02, 24.0)
	for s in [t, t + ahead * 0.5, t + ahead]:
		if s < warn() + f("dur", 0.25) and hits(p, s, 24.0):
			return true
	if kind == "fling":
		for a in [0.15, 0.3, 0.5]:
			if _flown(t + a).distance_to(p) < f("r", 20.0) + 26.0:
				return true
	if kind == "ball":
		for a in [0.2, 0.45]:
			if (global_position + (h.v as Vector2) * a).distance_to(p) < f("r", 20.0) + 26.0:
				return true
	return false

func _physics_process(delta: float) -> void:
	was = global_position
	if _owned and (not is_instance_valid(by) or by.health.is_dead()) or kind == "line" and not _ends():   # it goes with its maker, or with what it hangs from
		queue_free()
		return
	t += delta
	_rest = maxf(_rest - delta, 0.0)
	if Player.here.size() > 1 and (not is_instance_valid(hero) or hero.health.is_dead() or not h.get("mark", false) and not h.has("home")): hero = Player.near(self)      # what hunts one of them stays with him
	var from: Variant = h.get("from")
	if from != null and is_instance_valid(from):
		global_position = (from as Node2D).global_position + (h.get("off", Vector2.ZERO) as Vector2)
	if h.has("go") and live(): global_position += (h.go as Vector2) * delta
	match kind:
		"ball":
			if t >= warn():
				_roll(delta)
		"circle":
			if h.get("mark", false) and hero != null and t < warn() - f("lock", 0.45):
				global_position = global_position.move_toward(hero.global_position, f("chase", 900.0) * delta)
				if by is Boss:
					(by as Boss).last_mark = global_position
		"fling":
			global_position = _flown(t)
		"well":
			if live():
				for him in Player.here:
					if him.far: continue
					var to := global_position - him.global_position
					if not him.flying() and to.length() < f("reach", 700.0) and to.length() > 8.0:
						him.drag(to.normalized() * minf(f("pull", 90.0) * delta, to.length()))
		"mine":
			if t >= warn() and (t > warn() + f("dur", 3.0) - 0.05 or hero != null and hero.global_position.distance_to(global_position) < f("r", 20.0) + 34.0):
				_burst()
				return
	if live() and _rest <= 0.0:
		for him in Player.here:
			if not him.far and not him.health.is_dead(): _touch(him)
	if t >= warn() and not has_meta("went"):   # the moment it falls
		set_meta("went", true)
		var sp := Fx.solid(get_parent())
		if sp != null and not kind in ["still", "light"]:
			_bodied = true
			HazardBody.rise(self, sp)
		if kind in ["circle", "box", "cone", "doom"] or kind == "beam" and f("spin") == 0.0:
			Sfx.play("aoe_blast")
			Fx.shake(self, 5.0 if kind != "circle" else 3.0, 0.2)
			if get_parent() is Room and (get_parent() as Room).stage != null:
				(get_parent() as Room).stage.spark(global_position, Stage.calm(col(), 0.4), 420.0, 4.0, 0.45)
	if t >= warn() + f("dur", 0.25):
		queue_free()
	if not Stage.smooth: queue_redraw()

## Does it reach this hero now? Then he feels it.
func _touch(him: Player) -> void:
	var struck := him.velocity.length() > 60.0 and not him.flying() if kind == "still" else (hits(him.global_position, t) and kind != "mine")
	if struck and h.has("leads"):      # a door: he is on its other side
		_rest = 1.7
		if is_instance_valid(h.get("twin")): (h.twin as Hazard)._rest = 1.7
		him.sent(h.leads as Vector2, col())
	elif struck:
		_rest = f("tick", 0.45)
		if f("dmg", 12.0) > 0.0 and him.hurt(f("dmg", 12.0), mid()):
			if h.get("effect", "") != "":
				him.hinder(h.effect as String)
			if h.has("then"):
				(h.then as Callable).call()
			if kind == "leash" and not him.flying(): him.drag((mid() - him.global_position).limit_length(120.0))
		elif kind == "ball" and not him.flying() and not h.has("bounce"):
			queue_free()

## Where the thing thrown out and back is at that moment.
func _flown(at: float) -> Vector2:
	var s := clampf((at - warn()) / f("dur", 1.4), 0.0, 1.0)
	var d: Vector2 = h.d
	return _from + d * f("len", 480.0) * sin(PI * s) + d.orthogonal() * f("curve") * sin(TAU * s)

func _roll(delta: float) -> void:
	var v: Vector2 = h.v
	if h.has("home") and hero != null:
		v = v.lerp((hero.global_position - global_position).normalized() * v.length(), clampf(f("home") * delta, 0.0, 1.0)).normalized() * v.length()
	position += v * delta
	h.r = f("r", 20.0) + f("grow") * delta
	if h.has("box"):
		var b := h.box as Rect2
		var was := v
		if position.x < b.position.x + f("r") and v.x < 0.0 or position.x > b.end.x - f("r") and v.x > 0.0:
			v.x = -v.x
		if position.y < b.position.y + f("r") and v.y < 0.0 or position.y > b.end.y - f("r") and v.y > 0.0:
			v.y = -v.y
		if v != was:
			_left -= 1
			Fx.burst(get_parent(), global_position, col(), 10, f("r") * 1.6)
			if _left < 0:
				queue_free()
	h.v = v

func _burst() -> void:
	var n := int(f("n", 6.0))
	for i in n:
		var d := Vector2.from_angle(_seed + TAU * i / n)
		Projectile.spawn(get_parent(), global_position + d * 12.0, d * f("shot", 210.0), f("dmg", 10.0), col(), true)
	Fx.ring(get_parent(), global_position, f("r", 20.0) * 3.0, col(), 0.3)
	Fx.burst(get_parent(), global_position, col(), 14, 70.0)
	if h.has("then"):
		(h.then as Callable).call()
	queue_free()

# --- what he sees ----------------------------------------------------------------------------------------------------
func _glow(at: Vector2, r: float, c: Color, a: float) -> void:
	draw_texture_rect(WeaponArt.glow(), Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(c.r, c.g, c.b, a))

## A ball of whatever it is made of: hot heart, coloured body, light around.
func _orb(at: Vector2, r: float, c: Color) -> void:
	_glow(at, r * 2.8, c, 0.55)
	var tex := WeaponArt.fx("orb_%d" % (int(_s * 12.0) % 4))
	if tex != null:
		var z := r * 5.2
		draw_texture_rect(tex, Rect2(at - Vector2(z, z) * 0.5, Vector2(z, z)), false, c.lightened(0.15))
	draw_circle(at, r * 0.55, Color(1, 1, 1, 0.75))
	if h.get("skin", "") == "storm":
		for i in 3:
			_bolt(at, at + Vector2.from_angle(_s * 9.0 + i * 2.1) * r * 2.1, c, 2.0, 4)

## A crooked line of lightning, new every moment.
func _bolt(a: Vector2, b: Vector2, c: Color, w: float, parts: int = 0) -> void:
	var n := parts if parts > 0 else maxi(int(a.distance_to(b) / 26.0), 3)
	var side := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array([a])
	for i in range(1, n):
		pts.append(a.lerp(b, float(i) / n) + side * randf_range(-1.0, 1.0) * minf(a.distance_to(b) / n * 0.55, 16.0))
	pts.append(b)
	draw_polyline(pts, Color(c.r, c.g, c.b, 0.35), w * 4.0)
	draw_polyline(pts, c.lightened(0.35), w * 1.6)
	draw_polyline(pts, Color(1, 1, 1, 0.95), w * 0.7)

func _ray(a: Vector2, b: Vector2, w: float, c: Color, on: bool, k: float) -> void:
	var d := (b - a).normalized()
	var o := d.orthogonal()
	if on and _bodied:
		draw_line(a, b, Color(c.r, c.g, c.b, 0.22), w)
		return
	if not on:   # a lane that fills
		_lanes += 1
		if _burnt(_lanes, 2, a, d, a.distance_to(b), w, k, c): return
		var n := o * w * 0.5
		draw_colored_polygon(PackedVector2Array([a - n, a + n, b + n, b - n]), Color(c.r, c.g, c.b, 0.05 + 0.11 * k))
		draw_line(a, a.lerp(b, k), Color(c.r, c.g, c.b, 0.1 + 0.25 * k), w * (0.5 if w < 60.0 else 0.92) * k + 1.0)
		for s in [-1.0, 1.0]:
			draw_line(a + n * s, b + n * s, Color(c.r, c.g, c.b, 0.25 + 0.6 * k), 1.5)
		return
	if w > 60.0:   # a broad lane: rank on rank of blows falling along it
		var gone := 1.0 - clampf((_s - warn()) / maxf(f("dur", 0.25), 0.01), 0.0, 1.0)
		draw_line(a, b, Color(c.r, c.g, c.b, 0.3 * gone), w)
		for i in int(a.distance_to(b) / 34.0):
			var at := a + d * (i * 34.0 + 12.0)
			for j in int(w / 26.0):
				var q := at + o * ((j + 0.5) * 26.0 - w * 0.5) + d * 13.0 * (j % 2)
				draw_line(q + Vector2(0, -74.0 * gone), q, Color(1, 1, 1, 0.8 * gone), 2.0)
				draw_line(q + Vector2(0, -74.0 * gone), q, Color(c.r, c.g, c.b, 0.6 * gone), 6.0)
		return
	if h.get("skin", "") == "storm":
		_bolt(a, b, c, maxf(w * 0.16, 2.0))
		_bolt(a, b, c, maxf(w * 0.1, 1.5))
		return
	for i in 4:
		var ww := w * (1.5 - i * 0.36) * (1.0 + 0.08 * sin(_s * 40.0 + i))
		draw_line(a, b, Color(c.r, c.g, c.b, 0.2).lerp(Color(1, 1, 1, 0.95), i / 3.0) if i > 0 else Color(c.r, c.g, c.b, 0.25), ww)
	var len := a.distance_to(b)
	for i in int(len / 46.0):   # sparks and tongues along it
		var u := fposmod(i * 0.618 + _s * 1.3, 1.0)
		var at := a + d * len * u + o * sin(_s * 13.0 + i * 2.0) * w * 0.55
		_glow(at, w * 0.7, c, 0.4)

## The same danger, burnt into the floor (Spells.warn). at: from here. False without a stage.
func _burnt(which: int, shape: int, at: Vector2, d: Vector2, a: float, b: float, k: float, c: Color) -> bool:
	var sp := Fx.solid(get_parent())
	if sp != null: sp.warn(self, which, shape, _look(self) + at, d, a, b, k, Telegraph.hue(c))
	return sp != null

func _patch(r: float, c: Color, k: float) -> void:   # ground about to be struck
	if h.has("hole"):
		if _burnt(0, 3, Vector2.ZERO, Vector2.RIGHT, r, r - f("hole"), k * 0.82, c): return
		draw_arc(Vector2.ZERO, (r + f("hole")) * 0.5, 0.0, TAU, 48, Color(c.r, c.g, c.b, 0.12 + 0.2 * k), r - f("hole"))
		return
	if _burnt(0, 0, Vector2.ZERO, Vector2.RIGHT, r, 0.0, k, c): return
	draw_circle(Vector2.ZERO, r, Color(c.r, c.g, c.b, 0.12))
	draw_circle(Vector2.ZERO, r * k, Color(c.r, c.g, c.b, 0.26))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(c.r, c.g, c.b, 0.9), 2.5)

## The blow itself, standing up out of the floor: fire, lightning, ice, thorns, bone.
func _strike(r: float, c: Color, u: float) -> void:
	match h.get("skin", ""):
		"storm":
			_bolt(Vector2(randf_range(-30, 30), -620.0), Vector2.ZERO, c, 5.0 * (1.0 - u) + 1.0)
			_glow(Vector2.ZERO, r * 1.8, c, 0.8 * (1.0 - u))
		"ice", "thorn", "bone":
			var body: Color = {"ice": Color(0.72, 0.92, 1.0), "thorn": Color(0.24, 0.3, 0.12), "bone": Color(0.86, 0.8, 0.68)}[h.skin]
			var up := sin(clampf(u * 1.6, 0.0, 1.0) * PI * 0.5) * (1.0 if u < 0.75 else 1.0 - (u - 0.75) * 4.0)
			for i in 9:
				var a := i * 2.4 + _seed
				var at := Vector2(cos(a), sin(a) * 0.7) * r * (0.15 + 0.75 * fposmod(i * 0.382, 1.0))
				var tall := r * (0.75 + 0.5 * fposmod(i * 0.77, 1.0)) * up
				var lean := cos(a) * tall * 0.28
				draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 0.09, 0), at + Vector2(lean, -tall - 1.0), at + Vector2(r * 0.09, 0)]), body.darkened(0.15 * (i % 3)))
				draw_line(at + Vector2(-r * 0.03, 0), at + Vector2(lean, -tall), body.lightened(0.5), 1.5)
			_glow(Vector2.ZERO, r * 1.5, c, 0.45 * (1.0 - u))
		_:   # a plume: a column of fire that leaps up and falls
			var tall2 := r * 2.6 * sin(clampf(u * 1.25, 0.0, 1.0) * PI)
			for i in 12:
				var v := i / 11.0
				var w := r * (0.95 - 0.7 * v) * (1.0 + 0.15 * sin(_s * 30.0 + i))
				var at2 := Vector2(sin(_s * 17.0 + i * 1.3) * r * 0.12 * v, -tall2 * v)
				_glow(at2, w * 1.25, c.lerp(Color(1.0, 0.95, 0.7), 0.6 * (1.0 - v)), 0.5)
			draw_arc(Vector2.ZERO, r * (0.7 + 0.4 * u), 0.0, TAU, 40, Color(c.r, c.g, c.b, 1.0 - u), 4.0)

var _lanes: int = 0
func _draw() -> void:
	_lanes = 0
	_s = Stage.seen(t)
	var c := col()
	var w := warn()
	var k := clampf((_s - maxf(w - 1.15, 0.0)) / minf(w, 1.15), 0.0, 1.0) if w > 0.01 else 1.0   # what is far off is only hinted at
	if kind == "doom": k = clampf(_s / maxf(w, 0.01), 0.0, 1.0)   # this one he must run from at once
	var on := _s >= w
	var l := maxf(_s - w, 0.0)
	var u := clampf(l / maxf(f("dur", 0.25), 0.01), 0.0, 1.0)
	var o := _look(h.get("on", self)) - _look(self)
	match kind:
		"beam":
			for i in int(f("n", 1.0)):
				var d := Vector2.from_angle(f("a0") + f("spin") * l + TAU * i / int(f("n", 1.0)))
				_ray(d * f("skip"), d * f("len", 900.0), f("w", 30.0), c, on, k)
			if f("spin") != 0.0 and not on:   # which way it will turn
				var a := f("a0")
				draw_arc(Vector2.ZERO, 80.0, a, a + signf(f("spin")) * 0.9, 12, Color(1, 0.9, 0.5, 0.8), 3.0)
		"ring":
			if not on:
				draw_arc(Vector2.ZERO, f("r0", 20.0) + 14.0 * (1.0 - k), 0.0, TAU, 40, Color(c.r, c.g, c.b, k), 3.0)
				for g in h.get("gaps", []) as Array:
					draw_line(Vector2.from_angle(g[0]) * 30.0, Vector2.from_angle(g[0]) * 210.0, Color(0.5, 1.0, 0.6, 0.55 * k), 5.0)
			else:
				_hoop(f("r0", 20.0) + f("v", 200.0) * l, f("thick", 26.0), h.get("gaps", []) as Array, c, 1.0 - u * u)
		"cage":
			var g: Array = h.get("gap", [0.0, 0.5])
			var cr := lerpf(f("r0", 200.0), f("r1", 90.0), u)
			_hoop_at(o, cr, 16.0 if on else 4.0, [[(g[0] as float) + f("turn") * l, g[1]]], c, 1.0 if on else 0.35 + 0.5 * k)
		"wall":
			_front(c, on, k, l)
		"orbit":
			for p in _orbs(_s):
				if on and _bodied: _shade(o + (p as Vector2), f("rr", 16.0))
				elif on: _orb(o + (p as Vector2), f("rr", 16.0), c)
				else: draw_arc(o + (p as Vector2), f("rr", 16.0) * (2.0 - k), 0.0, TAU, 20, Color(c.r, c.g, c.b, k), 2.0)
		"ball":
			if on and _bodied:
				_shade(Vector2.ZERO, f("r", 20.0))
			elif on:
				if h.get("skin", "") in ["stone", "ice"]:
					_boulder(c)
				else:
					_orb(Vector2.ZERO, f("r", 20.0), c)
			else:
				_patch(f("r", 20.0) * 1.2, c, k)
				draw_line(Vector2.ZERO, (h.v as Vector2).normalized() * 130.0 * k, Color(c.r, c.g, c.b, 0.6), 4.0)
		"circle":
			if not on:
				_patch(f("r", 80.0), c, k)
				if h.get("mark", false):
					for i in 4:
						var d2 := Vector2.from_angle(_s * 2.0 + PI * 0.5 * i)
						draw_line(d2 * f("r", 80.0) * 0.8, d2 * f("r", 80.0) * 1.2, Color(1, 0.9, 0.5), 3.0)
			elif h.has("hole"):
				var fade := clampf((1.0 - u) * 4.0, 0.0, 1.0)
				draw_arc(Vector2.ZERO, (f("r") + f("hole")) * 0.5, 0.0, TAU, 64, Color(c.r, c.g, c.b, 0.2 * fade), f("r") - f("hole"))
				for e in ["r", "hole"]: draw_arc(Vector2.ZERO, f(e), 0.0, TAU, 64, Color(c.r, c.g, c.b, 0.8 * fade), 2.0)
			elif _bodied:
				draw_circle(Vector2.ZERO, f("r", 80.0), Color(c.r, c.g, c.b, 0.2 * (1.0 - u)))
				draw_arc(Vector2.ZERO, f("r", 80.0), 0.0, TAU, 40, Color(c.r, c.g, c.b, 0.8 * clampf((1.0 - u) * 4.0, 0.0, 1.0)), 2.0)
			elif l < 0.45 or f("dur", 0.25) <= 0.5:
				_strike(f("r", 80.0), c, clampf(l / 0.45, 0.0, 1.0))
			else:
				_pool(f("r", 80.0), c, clampf((f("dur", 0.25) - l) / 0.5, 0.0, 1.0))
		"box":
			var b := Rect2(-(h.size as Vector2) * 0.5, h.size as Vector2)
			if on and (f("dur", 0.25) > 1.0 or h.has("go")):   # it stays, or passes over: what it is made of stands in it (HazardBody)
				var fade := clampf((f("dur") - l) / 0.5, 0.0, 1.0) * clampf(l / 0.2, 0.0, 1.0)
				var sp0 := Fx.solid(get_parent())
				var tone: Color = {"ice": Color(0.35, 0.62, 0.9), "sand": Color(0.72, 0.52, 0.28), "water": Color(0.16, 0.42, 0.42), "shadow": Color(0.12, 0.13, 0.15), "arrows": Color(0.5, 0.3, 0.2), "stone": Color(0.42, 0.34, 0.28), "iron": Color(0.3, 0.27, 0.26)}.get(h.get("look", h.get("skin", "")), c)
				if sp0 != null: sp0.warn(self, 0, 2, _look(self) + Vector2(b.position.x, 0), Vector2.RIGHT, b.size.x, b.size.y, 1.0 if fade > 0.6 else fade * 0.6, tone)      # in the floor, under whoever stands there
				else: _zone(b, c, 0.75 * fade)
				if h.get("look", "") == "arrows":      # they fall aslant, and some stick
					for i in int(b.size.x * b.size.y / 900.0):
						var fall := fposmod(_s * 2.6 + i * 0.618, 1.0)
						var q := b.position + Vector2(fposmod(i * 0.754 + floorf(_s * 2.6 + i * 0.618) * 0.37, 1.0), fposmod(i * 0.569 + floorf(_s * 2.6 + i * 0.618) * 0.61, 1.0)) * b.size
						var far := Vector2(-58.0, -230.0) * (1.0 - fall)
						draw_line(q + far, q + far * 0.86 + Vector2(-5.0, -20.0), Color(0.16, 0.12, 0.09, fade), 2.5)
						draw_line(q + far + Vector2(-5.0, -20.0), q + far + Vector2(-7.5, -30.0), Color(0.72, 0.66, 0.56, fade), 3.5)
				return
			if h.has("go") and (h.go as Vector2).length() > 200.0:      # its whole way, and where it goes
				var go := (h.go as Vector2).normalized()
				var broad := b.size.y if absf(go.x) > 0.5 else b.size.x
				var far := (h.go as Vector2).length() * maxf(f("dur", 0.25) - l, 0.0)
				if not on: _burnt(1, 2, Vector2.ZERO, go, far, broad, k * 0.7, c)
				for i in int(far / 130.0):
					var m := go * (130.0 * (i + fposmod(_s * 1.4, 1.0)))
					draw_polyline(PackedVector2Array([m - go * 16.0 + go.orthogonal() * 22.0, m, m - go * 16.0 - go.orthogonal() * 22.0]), Color(1.0, 0.9, 0.6, 0.5 * k), 4.0, true)
			if not on and _burnt(0, 2, Vector2(b.position.x, 0), Vector2.RIGHT, b.size.x, b.size.y, k, c): return
			_zone(b, c, (0.12 + 0.45 * k) if not on else 0.95 * (1.0 - u))
			draw_rect(b, Color(c.r, c.g, c.b, 0.9 if not on else 1.0 - u), false, 3.0)
			if not on:
				for i in 5:
					var y := b.position.y + b.size.y * fposmod(i / 5.0 + _s * 0.35, 1.0)
					draw_line(Vector2(b.position.x, y), Vector2(b.end.x, y), Color(c.r, c.g, c.b, 0.25), 2.0)
		"doom":
			_doom(c, on, k, u)
		"light":
			var at := _drift([global_position, h.r, h.v], _s) - global_position
			_dark(at, f("r", 120.0), 0.72 * k, c)
		"line":
			if _ends():
				_ray(_look(h.a) - _look(self), _look(h.b) - _look(self), f("w", 14.0), c, on, k)
		"still":
			if hero != null:
				var p2 := _look(hero) - _look(self)
				var cc := Color(1, 0.25, 0.2) if on else Color(1, 0.85, 0.3)
				for i in 3:
					draw_arc(p2, 34.0 + i * 12.0 + 40.0 * (1.0 - k), 0.0, TAU, 40, Color(cc.r, cc.g, cc.b, 0.9 - i * 0.25), 3.0)
		"well":
			for i in 5:
				var kk := fposmod(1.0 - _s * 0.7 - i / 5.0, 1.0)
				draw_arc(Vector2.ZERO, f("reach", 300.0) * 0.6 * kk + 20.0, _s * 3.0 + i, _s * 3.0 + i + 4.6, 40, Color(c.r, c.g, c.b, (1.0 - kk) * (0.8 if on else 0.4 * k)), 3.0)
			if on and _bodied: return
			_glow(Vector2.ZERO, f("r", 46.0) * 2.4, c, 0.6 * k)
			draw_circle(Vector2.ZERO, f("r", 46.0) * k, Color(0.02, 0.0, 0.04, 0.95))
		"cone":
			if f("spin") != 0.0:      # which way it will sweep
				var a1 := f("a0") + f("spin") * l
				draw_arc(Vector2.ZERO, f("len", 300.0) * 0.55, a1, a1 + signf(f("spin")) * 0.9, 14, Color(1, 0.9, 0.5, 0.8 * k), 3.0)
			if not on and _burnt(0, 1, Vector2.ZERO, Vector2.from_angle(f("a0")), f("len", 300.0), f("arc", 1.0) * 0.5, k, c): return
			var pts := PackedVector2Array([Vector2.ZERO])
			for i in 15:
				pts.append(Vector2.from_angle(f("a0") + f("spin") * l - f("arc", 1.0) * 0.5 + f("arc", 1.0) * i / 14.0) * f("len", 300.0))
			draw_colored_polygon(pts, Color(c.r, c.g, c.b, 0.1 + 0.18 * k if not on else 0.3 * (1.0 - u)))
			if on and not _bodied:
				for i in 34:
					var hh := fposmod(i * 0.618 + l * 2.6, 1.0)
					var aa := f("a0") + (fposmod(i * 0.382, 1.0) - 0.5) * f("arc", 1.0)
					_glow(Vector2.from_angle(aa) * f("len", 300.0) * hh, 26.0 + 50.0 * hh, c.lerp(Color(1, 0.95, 0.7), 1.0 - hh), 0.5 * (1.0 - u * 0.6))
			elif not on:
				pts.append(Vector2.ZERO)
				draw_polyline(pts, Color(c.r, c.g, c.b, 0.85), 2.5)
		"leash":
			if not _burnt(0, 3, o, Vector2.RIGHT, f("r", 200.0), 12.0, k, c): draw_arc(o, f("r", 200.0), 0.0, TAU, 64, c, 4.0)
			if hero != null:      # the chain he hangs on, link by link
				var to := _look(hero) - _look(self) - o
				var links := maxi(int(to.length() / 15.0), 1)
				var sag := maxf(f("r", 200.0) - to.length(), 0.0) * 0.12
				for i in links:
					var at := o + to * ((i + 0.5) / links) + Vector2(0, sin(PI * (i + 0.5) / links) * sag - 10.0)
					draw_set_transform(at, to.angle(), Vector2(1.0, 0.62 if i % 2 == 0 else 0.25))
					draw_arc(Vector2.ZERO, 7.5, 0.0, TAU, 12, Color(0.1, 0.09, 0.09, k), 5.0)
					draw_arc(Vector2.ZERO, 7.5, 0.0, TAU, 12, Color(0.45, 0.42, 0.4, k), 2.4)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"mine":
			if on and _bodied:
				_shade(Vector2.ZERO, f("r", 20.0))
				return
			var pulse := 1.0 + 0.14 * sin(_s * (4.0 + 10.0 * u))
			_glow(Vector2.ZERO, f("r", 20.0) * 3.0, c, 0.4 + 0.3 * u)
			draw_circle(Vector2(0, -6), f("r", 20.0) * pulse, c.darkened(0.6))
			draw_circle(Vector2(0, -6), f("r", 20.0) * 0.68 * pulse, c.darkened(0.15))
			draw_circle(Vector2(-4, -12), f("r", 20.0) * 0.25, Color(1, 1, 1, 0.7))
		"fling":
			_blade(c, on)

## The dark under a thing that is not on the floor.
func _shade(at: Vector2, r: float) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## A band of light with openings.
func _hoop(r: float, thick: float, gaps: Array, c: Color, a: float) -> void:
	_hoop_at(Vector2.ZERO, r, thick, gaps, c, a)

func _hoop_at(o: Vector2, r: float, thick: float, gaps: Array, c: Color, a: float) -> void:
	var n := clampi(int(r / 6.0), 24, 96)
	for i in n:
		var a0 := TAU * i / n
		if _in_gap(a0 + PI / n, gaps, 0.0):
			continue
		var p := o + Vector2.from_angle(a0) * r
		var q := o + Vector2.from_angle(a0 + TAU / n * 1.05) * r
		if _bodied:   # its foot on the floor
			draw_line(p, q, Color(c.r, c.g, c.b, 0.4 * a), thick * 0.8)
			continue
		draw_line(p, q, Color(c.r, c.g, c.b, 0.35 * a), thick * 1.7)
		draw_line(p, q, Color(c.r, c.g, c.b, 0.9 * a), thick * 0.8)
		draw_line(p, q, Color(1, 1, 1, 0.8 * a), thick * 0.25)
		if h.get("skin", "") in ["ice", "bone", "thorn", "iron"] and i % 2 == 0:   # bars and spikes standing on it
			var up := Vector2(0, -thick * (2.4 if h.skin == "iron" else 1.6) - 6.0)
			var bc: Color = {"ice": Color(0.8, 0.95, 1.0), "bone": Color(0.88, 0.82, 0.7), "thorn": Color(0.3, 0.36, 0.14), "iron": Color(0.32, 0.31, 0.34)}[h.skin]
			draw_line(p, p + up, Color(bc.r, bc.g, bc.b, a), 5.0)
			draw_line(p + Vector2(-1.5, 0), p + up, Color(1, 1, 1, 0.35 * a), 1.5)
	for g in gaps:
		var at := o + Vector2.from_angle(g[0]) * r
		draw_circle(at, 5.0, Color(0.5, 1.0, 0.6, 0.8 * a))

func _front(c: Color, on: bool, k: float, l: float) -> void:
	var v: Vector2 = h.v
	var d := v.normalized()
	var o := d.orthogonal()
	var at := v * l
	var n := 48
	var half := f("len", 1300.0) * 0.5
	if not on:        # where it will break: a glow that runs ahead of it, and passages of green light where it will not
		var cuts: Array = (h.get("gaps", []) as Array).duplicate()
		cuts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var from := -half
		for g: Array in cuts + [[half, 0.0]]:
			var a0 := clampf((g[0] as float) - (g[1] as float), -half, half)
			var a1 := clampf((g[0] as float) + (g[1] as float), -half, half)
			_band(at + o * from, at + o * a0, d * 110.0 * k, c, 0.75 * k)
			if a1 > a0:
				var safe := Color(0.45, 1.0, 0.6)
				_band(o * a0, o * a1, d * 150.0 * k, safe, 0.5)
				for e in [a0, a1]: _band(o * (e as float) - o * 1.5, o * (e as float) + o * 1.5, d * 190.0 * k, safe.lightened(0.3), 0.95)
				for i in 3:
					var u := fposmod(_s * 0.8 + i / 3.0, 1.0)
					var m := o * (a0 + a1) * 0.5 + d * 150.0 * k * u
					draw_polyline(PackedVector2Array([m - d * 12.0 + o * 16.0, m, m - d * 12.0 - o * 16.0]), Color(0.75, 1.0, 0.8, 0.8 * sin(u * PI) * k), 3.0, true)
			from = a1
		return
	for i in n:
		var s := lerpf(-half, half, (i + 0.5) / n)
		if (h.get("gaps", []) as Array).any(func(g: Array) -> bool: return absf(s - (g[0] as float)) < (g[1] as float)): continue
		var p := at + o * s
		var hgt := f("thick", 34.0) * (1.5 if not h.get("skin", "") in ["thorn", "bone"] else 2.1) * (1.0 + 0.35 * sin(_s * 7.0 + i * 0.9))
		draw_line(p, p - d * f("thick", 34.0) * 1.4, Color(c.r, c.g, c.b, 0.14), half * 2.0 / n + 2.0)
		if _bodied: continue
		match h.get("skin", ""):
			"thorn", "bone":
				var bc := Color(0.3, 0.36, 0.14) if h.skin == "thorn" else Color(0.86, 0.8, 0.68)
				draw_colored_polygon(PackedVector2Array([p + Vector2(-9, 4), p + Vector2(sin(i * 3.0) * 8.0, -hgt), p + Vector2(9, 4)]), bc.darkened(0.12 * (i % 3)))
			_:   # water, fire: a standing crest
				draw_line(p, p + Vector2(0, -hgt), Color(c.r, c.g, c.b, 0.6), half * 2.0 / n + 2.0)
				draw_line(p + Vector2(0, -hgt), p + Vector2(0, -hgt - 7.0), Color(1, 1, 1, 0.75), half * 2.0 / n + 2.0)

## Light from the line a-b that dies away along `out`.
func _band(a: Vector2, b: Vector2, out: Vector2, c: Color, much: float) -> void:
	if a.distance_squared_to(b) < 1.0 or out.length_squared() < 1.0: return
	var near := Color(c.r, c.g, c.b, much)
	var far := Color(c.r, c.g, c.b, 0.0)
	draw_polygon(PackedVector2Array([a, b, b + out, a + out]), PackedColorArray([near, near, far, far]))

## Ground that will burn: its edge glows and the glow dies away inward.
func _zone(b: Rect2, c: Color, much: float) -> void:
	draw_rect(b, Color(c.r, c.g, c.b, much * 0.3))
	var w := minf(b.size.x, b.size.y) * 0.42
	var q := [b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]
	for i in 4: _band(q[i], q[(i + 1) % 4], ((q[(i + 1) % 4] as Vector2) - (q[i] as Vector2)).orthogonal().normalized() * -w, c, much)

func _boulder(c: Color) -> void:
	var r := f("r", 20.0)
	var body := Color(0.8, 0.9, 1.0) if h.skin == "ice" else Color(0.36, 0.3, 0.27)
	draw_set_transform(Vector2(0, r * 0.7), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, r * 1.05, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2(0, -r * 0.3), 0.0, Vector2.ONE)
	draw_circle(Vector2.ZERO, r, body.darkened(0.35))
	draw_circle(Vector2(-r * 0.14, -r * 0.16), r * 0.84, body)
	draw_circle(Vector2(-r * 0.3, -r * 0.34), r * 0.42, body.lightened(0.35))
	var roll := position.length() / maxf(r, 1.0)
	for i in 5:   # cracks that turn as it rolls
		var a := roll + i * 1.26
		draw_line(Vector2.from_angle(a) * r * 0.2, Vector2.from_angle(a + 0.3) * r * 0.86, Color(c.r, c.g, c.b, 0.9), 2.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _pool(r: float, c: Color, a: float) -> void:   # ground that stays bad
	for i in 5:
		var w := r * (1.0 - i * 0.17) * (1.0 + 0.03 * sin(_s * 3.0 + i))
		draw_circle(Vector2(sin(_s + i) * 3.0, cos(_s * 0.8 + i) * 2.0), w, Color(c.r, c.g, c.b, 0.13 * a))
	for i in 7:   # bubbles and licks of flame
		var u := fposmod(_s * 0.7 + i * 0.37, 1.0)
		var p := Vector2.from_angle(i * 2.4 + _seed) * r * (0.2 + 0.65 * fposmod(i * 0.618, 1.0))
		_glow(p + Vector2(0, -26.0 * u), r * 0.26 * (1.0 - u), c, 0.8 * a * (1.0 - u))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(c.r, c.g, c.b, 0.8 * a), 2.0)

func _doom(c: Color, on: bool, k: float, u: float) -> void:
	var b := h.box as Rect2
	b.position -= global_position
	if h.has("near"):
		if by == null or not is_instance_valid(by):
			return
		_dark(_look(by) - _look(self), f("near"), 0.0, c)
		_zone(b, c, 0.45 * k if not on else 0.95 * (1.0 - u))
		draw_arc(_look(by) - _look(self), f("near"), 0.0, TAU, 64, Color(0.5, 1.0, 0.6, 0.9), 4.0)
		return
	if h.has("behind"):      # all is lit but what lies behind a stone
		var from := (h.behind[0] as Vector2) - global_position
		_zone(b, c, 0.5 * k if not on else 0.95 * (1.0 - u))
		_glow(from, 190.0 + 120.0 * k, c, 0.5)
		for s: Array in h.behind[1]:
			var d := (s[0] as Vector2) - global_position - from
			var o := d.normalized().orthogonal() * (s[1] as float)
			var g := 620.0 / d.length() + 1.0
			draw_colored_polygon(PackedVector2Array([from + d + o, from + d - o, from + (d - o) * g, from + (d + o) * g]), Color(0.03, 0.1, 0.07, 0.6))
			for q in [o, -o]: draw_line(from + d + q, from + (d + q) * g, Color(0.5, 1.0, 0.6, 0.85), 3.0)
		return
	_zone(b, c, 0.5 * k if not on else 0.95 * (1.0 - u))
	for i in 26 if not on else 60:
		var p := b.position + Vector2(fposmod(i * 0.618 + _seed, 1.0) * b.size.x, fposmod(i * 0.382 + _s * 0.12, 1.0) * b.size.y)
		_glow(p, 26.0 + 50.0 * k + (80.0 if on else 0.0), c, 0.3 * k * (1.0 - u))
	for s in h.safe as Array:
		var at := _drift(s as Array, _s) - global_position
		draw_circle(at, s[1] as float, Color(0.05, 0.12, 0.08, 0.55))
		draw_arc(at, s[1] as float, 0.0, TAU, 48, Color(0.5, 1.0, 0.6, 0.95), 4.0)
		draw_arc(at, (s[1] as float) - 9.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - k), 48, Color(1, 1, 1, 0.7), 3.0)

## Night over the box, but for a circle of light.
func _dark(at: Vector2, r: float, a: float, c: Color) -> void:
	if a <= 0.0:
		return
	var b := h.box as Rect2
	b.position -= global_position
	var n := 48
	for i in n:
		var p := Vector2.from_angle(TAU * i / n)
		var q := Vector2.from_angle(TAU * (i + 1) / n)
		draw_colored_polygon(PackedVector2Array([at + p * r, at + q * r, at + q * 1700.0, at + p * 1700.0]), Color(0.01, 0.01, 0.03, a))
	draw_arc(at, r, 0.0, TAU, 64, Color(c.r, c.g, c.b, 0.9), 4.0)
	_glow(at, r * 1.2, c, 0.25)

func _blade(c: Color, on: bool) -> void:
	var r := f("r", 34.0)
	if not on:
		if not _burnt(0, 2, Vector2.ZERO, h.d as Vector2, f("len", 480.0), r * 1.6, clampf(_s / maxf(warn(), 0.01), 0.0, 1.0), c): draw_line(Vector2.ZERO, (h.d as Vector2) * f("len", 480.0), Color(c.r, c.g, c.b, 0.35), r)
		return
	if _bodied:
		_shade(Vector2.ZERO, r)
		return
	_glow(Vector2.ZERO, r * 2.0, c, 0.5)
	draw_set_transform(Vector2(0, -14), _s * 17.0, Vector2.ONE)
	if h.get("skin", "") == "key":
		draw_line(Vector2(-r, 0), Vector2(r, 0), Color(0.5, 0.44, 0.38), 9.0)
		draw_arc(Vector2(-r, 0), 13.0, 0.0, TAU, 20, Color(0.62, 0.54, 0.44), 7.0)
		for x in [r * 0.55, r * 0.9]:
			draw_line(Vector2(x, 0), Vector2(x, 17), Color(0.5, 0.44, 0.38), 7.0)
	else:   # a great axe head
		draw_line(Vector2(-r, 0), Vector2(r * 0.8, 0), Color(0.3, 0.2, 0.14), 8.0)
		for s in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(r * 0.3, 0), Vector2(r * 0.15, s * r * 0.95), Vector2(r * 1.05, s * r * 0.8), Vector2(r * 0.75, 0)]), Color(0.6, 0.62, 0.68))
			draw_line(Vector2(r * 0.15, s * r * 0.95), Vector2(r * 1.05, s * r * 0.8), Color(1, 1, 1, 0.9), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
