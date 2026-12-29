class_name Telegraph
extends RefCounted
## Attack indicators drawn on an Enemy/Boss while it winds up: the exact danger shape fills in as the hit nears,
## plus a "!" marker (enemies) or the attack's name (bosses). k = wind-up progress 0..1.

const RED := Color(1.0, 0.2, 0.14)
const LABELS: Dictionary = {"charge": "CHARGE", "radial": "BURST", "volley": "VOLLEY", "zones": "MARKED GROUND", "summon": "SUMMONING", "wave": "WAVE - FIND THE GAP"}

## Danger is red, whatever it is made of; a little of its own colour shows.
static func hue(c: Color) -> Color:
	return Color(1.0, 0.16, 0.07).lerp(Color(c.r, c.g, c.b), 0.22)

## The shape of a blow, burnt into the floor (Spells.warn). False without a stage: then it is drawn here.
static func _burnt(e: Enemy, shape: int, at: Vector2, d: Vector2, a: float, b: float, k: float, which: int = 0, loud: float = 1.0) -> bool:
	var sp := Fx.solid(e.get_parent())
	var c := hue(e.def.get("color", RED) as Color)
	if sp != null: sp.warn(e, which, shape, Stage.where(e) + at, d, a, b, k, Color(c.r, c.g, c.b, loud))
	return sp != null

static func _sector(c: CanvasItem, ang: float, half: float, r: float, fill: Color, edge: Color) -> void:
	var pts := PackedVector2Array([Vector2.ZERO])
	for i in 17:
		pts.append(Vector2.from_angle(ang - half + 2.0 * half * i / 16.0) * r)
	c.draw_colored_polygon(pts, fill)
	var outline := PackedVector2Array(pts)
	outline.append(Vector2.ZERO)
	c.draw_polyline(outline, edge, 2.0)

static func _lane(c: CanvasItem, dir: Vector2, length: float, width: float, k: float, col: Color) -> void:
	var n := dir.orthogonal() * width * 0.5
	var far := dir * length
	c.draw_colored_polygon(PackedVector2Array([-n, n, far + n, far - n]), Color(col.r, col.g, col.b, 0.10 + 0.08 * k))
	var f := far * k
	c.draw_colored_polygon(PackedVector2Array([-n, n, f + n, f - n]), Color(col.r, col.g, col.b, 0.22 + 0.25 * k))
	c.draw_polyline(PackedVector2Array([n, far + n, far - n, -n]), Color(col.r, col.g, col.b, 0.9), 2.0)
	for i in 3:   # chevrons marching along the lane
		var u := fposmod(k * 2.0 + i / 3.0, 1.0)
		var m := dir * length * u
		c.draw_polyline(PackedVector2Array([m - dir * 10.0 + n * 0.6, m, m - dir * 10.0 - n * 0.6]), Color(1, 0.8, 0.6, 0.6 * (1.0 - u)), 2.0)

static func _marker(c: CanvasItem, pos: Vector2, k: float, text: String = "!") -> void:
	var bob := sin(Time.get_ticks_msec() / 70.0) * 2.0 * k
	var p := pos + Vector2(0, bob)
	# a blood stone in a gold claw, burning brighter as the blow comes
	c.draw_texture_rect(WeaponArt.glow(), Rect2(p + Vector2(-34, -44), Vector2(68, 68)), false, Color(1.0, 0.22, 0.06, 0.25 + 0.5 * k))
	for q in [[21.0, Color(0.07, 0.03, 0.02)], [18.5, Color(0.86, 0.64, 0.28)], [15.0, Color(0.16, 0.02, 0.02)], [13.5, Color(0.62, 0.05, 0.03).lerp(Color(1.0, 0.3, 0.1), k)]]:
		var r: float = q[0]
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -10 - r), p + Vector2(r * 0.72, -10), p + Vector2(0, -10 + r), p + Vector2(-r * 0.72, -10)]), q[1] as Color)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -23), p + Vector2(4, -12), p + Vector2(-6, -11)]), Color(1.0, 0.75, 0.6, 0.35))
	var f := UiTheme.display()
	c.draw_string(f, p + Vector2(-f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x * 0.5, -3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1.0, 0.94, 0.75))

## Someone has something new to say: a golden sign over him.
static func gold_mark(c: CanvasItem, p: Vector2) -> void:
	c.draw_texture_rect(WeaponArt.glow(), Rect2(p + Vector2(-46, -52), Vector2(92, 92)), false, Color(1.0, 0.7, 0.25, 0.55))
	var f := UiTheme.display()
	var at := p + Vector2(-f.get_string_size("!", HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x * 0.5, 14)
	c.draw_string_outline(f, at, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, 12, Color(0.1, 0.05, 0.0))
	c.draw_string_outline(f, at, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, 5, Color(1.0, 0.74, 0.25))
	c.draw_string(f, at, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color(1.0, 0.92, 0.6))

static func draw(e: Enemy) -> void:
	if e.state != "tele" and not (e is Boss and e.state == "tele"):
		return
	var k := e.tele_k()
	if e is Boss:
		_draw_boss(e as Boss, k)
		return
	var beh := e.def.get("behavior", "") as String
	var dir := e.shown_dir()
	var edge := Color(RED.r, RED.g, RED.b, 0.55 + 0.4 * k)
	match beh:
		"melee":
			var rr := (e.def.range as float) + 14.0
			if _burnt(e, 1, Vector2.ZERO, dir, rr, 1.2, k): return
			_sector(e, dir.angle(), 1.2, rr, Color(RED.r, RED.g, RED.b, 0.08 + 0.05 * k), edge)
			_sector(e, dir.angle(), 1.2, rr * k, Color(RED.r, RED.g, RED.b, 0.28 + 0.3 * k), Color(0, 0, 0, 0))
		"charger":
			if _burnt(e, 2, Vector2.ZERO, dir, (e.def.speed as float) * 5.0 * 0.45 + e.hit_radius, e.hit_radius * 2.0 + 10.0, k): return
			_lane(e, dir, (e.def.speed as float) * 5.0 * 0.45 + e.hit_radius, e.hit_radius * 2.0 + 10.0, k, RED)
		"ranged":
			var w := 1.0 + 4.0 * k
			if Fx.solid(e.get_parent()) != null:
				var q := 0
				for a in e.fan():
					_burnt(e, 2, dir * e.hit_radius, dir.rotated(a), 430.0, 9.0, k, q, 0.6)
					q += 1
				return
			for a in e.fan():
				e.draw_line(dir * e.hit_radius, dir.rotated(a) * 640.0, Color(RED.r, RED.g, RED.b, 0.2 + 0.5 * k), w)
			e.draw_arc(dir * e.hit_radius * 1.4, 7.0 + 8.0 * (1.0 - k), 0.0, TAU, 16, Color(1, 0.8, 0.3, 0.9), 2.0)
		"blink":
			var rr := (e.def.reach as float) + 14.0
			if _burnt(e, 1, Vector2.ZERO, dir, rr, 1.2, k): return
			_sector(e, dir.angle(), 1.2, rr, Color(RED.r, RED.g, RED.b, 0.08 + 0.05 * k), edge)
			_sector(e, dir.angle(), 1.2, rr * k, Color(RED.r, RED.g, RED.b, 0.28 + 0.3 * k), Color(0, 0, 0, 0))
		"burst":
			var r := e.def.aoe as float
			if _burnt(e, 0, Vector2.ZERO, dir, r, 0.0, k): return
			e.draw_circle(Vector2.ZERO, r, Color(RED.r, RED.g, RED.b, 0.1 + 0.05 * k))
			e.draw_circle(Vector2.ZERO, r * k, Color(RED.r, RED.g, RED.b, 0.22 + 0.2 * k))
			e.draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, edge, 2.0)
		"beam":
			if _burnt(e, 2, dir * e.hit_radius, dir, 640.0, 15.0, k): return
			e.draw_line(dir * e.hit_radius, dir * 640.0, Color(RED.r, RED.g, RED.b, 0.2 + 0.4 * k), 1.0 + 3.0 * k)
		"call", "mend":
			var one := 0
			for x in e.errand:
				one += 1
				if x is Vector2 and _burnt(e, 0, (x as Vector2) - Stage.where(e), dir, 26.0, 0.0, k, one, 0.8): continue
				var at := e.to_local(x as Vector2 if x is Vector2 else (Stage.where(x as Node2D) if is_instance_valid(x) else e.global_position))
				e.draw_arc(at, 14.0 + 12.0 * (1.0 - k), 0.0, TAU, 18, Color(0.8, 0.5, 1.0, 0.5 + 0.5 * k) if x is Vector2 else Color(0.5, 1.0, 0.5, 0.5 + 0.5 * k), 2.5)
		"lobber":
			e.draw_arc(Vector2.ZERO, e.hit_radius * 1.3 + 8.0 * (1.0 - k), 0.0, TAU, 20, Color(RED.r, RED.g, RED.b, 0.5 + 0.4 * k), 2.0)

static func _draw_boss(b: Boss, k: float) -> void:
	var pat := b._pending
	if pat.is_empty():
		return
	var t := pat.t as String
	var col := Color(RED.r, RED.g, RED.b)
	var dir := b.shown_dir()
	match t:
		"blow":
			if _burnt(b, 1, Vector2.ZERO, dir, b.reach() + 14.0, pat.arc, k): return
			_sector(b, dir.angle(), pat.arc, b.reach() + 14.0, Color(col.r, col.g, col.b, 0.06 + 0.1 * k), Color(col.r, col.g, col.b, 0.5 + 0.4 * k))
		"slam":   # the landing circle fills in as the key comes down
			var lp := b.to_local(b.slam_point(pat, dir))
			var r := pat.radius as float
			if _burnt(b, 0, lp, dir, r, 0.0, k): return
			b.draw_circle(lp, r, Color(col.r, col.g, col.b, 0.08 + 0.12 * k))
			b.draw_circle(lp, r * k, Color(col.r, col.g, col.b, 0.18 + 0.15 * k))
			b.draw_arc(lp, r, 0.0, TAU, 36, Color(col.r, col.g, col.b, 0.6 + 0.4 * k), 3.0)
		"charge":
			if _burnt(b, 2, Vector2.ZERO, dir, Boss.CHARGE_SPEED * Boss.CHARGE_TIME + b.hit_radius, b.hit_radius * 2.0 + 14.0, k): return
			_lane(b, dir, Boss.CHARGE_SPEED * Boss.CHARGE_TIME + b.hit_radius, b.hit_radius * 2.0 + 14.0, k, col)
		"volley":
			var half := deg_to_rad(pat.spread as float) * 0.5 + 0.07
			if _burnt(b, 1, Vector2.ZERO, dir, 560.0, half, k): return
			_sector(b, dir.angle(), half, 560.0, Color(col.r, col.g, col.b, 0.06 + 0.1 * k), Color(col.r, col.g, col.b, 0.5 + 0.4 * k))
			_sector(b, dir.angle(), half, 560.0 * k, Color(col.r, col.g, col.b, 0.14 + 0.1 * k), Color(0, 0, 0, 0))
		"radial":
			var n: int = pat.n
			for i in n:
				var a := b._radial_off + TAU * i / n
				b.draw_line(Vector2.from_angle(a) * b.hit_radius, Vector2.from_angle(a) * (b.hit_radius + 90.0 + 110.0 * k), Color(col.r, col.g, col.b, 0.25 + 0.55 * k), 2.0 + 2.0 * k)
			b.draw_arc(Vector2.ZERO, b.hit_radius + 20.0 + 150.0 * k, 0.0, TAU, 40, Color(col.r, col.g, col.b, 0.5 * (1.0 - k) + 0.1), 3.0)
		"zones":
			var p := b.player_ref()
			if p != null and (pat.mode as String) != "random":
				var lp := b.to_local(Stage.where(p))
				var r := (pat.radius as float) * (1.0 + 0.5 * (1.0 - k))
				if _burnt(b, 0, lp, dir, r, 0.0, k): return
				b.draw_arc(lp, r, 0.0, TAU, 32, Color(1, 0.85, 0.3, 0.4 + 0.5 * k), 2.0)
				b.draw_line(lp + Vector2(-r - 8.0, 0), lp + Vector2(r + 8.0, 0), Color(1, 0.85, 0.3, 0.5), 1.5)
				b.draw_line(lp + Vector2(0, -r - 8.0), lp + Vector2(0, r + 8.0), Color(1, 0.85, 0.3, 0.5), 1.5)
			else:   # random ground strikes: the whole arena glows at its edge
				b.draw_rect(Rect2(b.to_local(b.arena.position) + Vector2(6, 6), b.arena.size - Vector2(12, 12)), Color(col.r, col.g, col.b, 0.25 + 0.4 * k), false, 3.0)
		"summon":
			var n2: int = pat.n
			for i in n2:
				var sp := Vector2.RIGHT.rotated(TAU * i / n2) * 80.0
				b.draw_arc(sp, 14.0 + 10.0 * (1.0 - k), 0.0, TAU, 16, Color(0.8, 0.5, 1.0, 0.5 + 0.5 * k), 2.0)
		"wave":
			var n3: int = pat.n
			var top := b.arena.position.y + 20.0
			for i in n3:
				var gap_i := b._wave_gap
				var open := i >= gap_i and i < gap_i + (pat.gap as int)
				var x := b.arena.position.x + b.arena.size.x * (float(i) + 0.5) / n3
				var lp2 := b.to_local(Vector2(x, top))
				var c2 := Color(0.4, 1.0, 0.5, 0.8) if open else Color(col.r, col.g, col.b, 0.35 + 0.5 * k)
				b.draw_line(lp2, lp2 + Vector2(0, 560.0 * (1.0 if open else k)), Color(c2.r, c2.g, c2.b, 0.25 + 0.2 * k), 3.0)
				b.draw_colored_polygon(PackedVector2Array([lp2 + Vector2(-8, 14), lp2 + Vector2(8, 14), lp2 + Vector2(0, 28)]), c2)

## Drawn after the sprite: "!" over a normal enemy's head, the attack's name over a boss.
static func overlay(e: Enemy) -> void:
	if e.state != "tele":
		return
	var top := -(float(e._sprite_info.get("top_h", e._sprite_info.get("h", e.hit_radius * 4.0))) - float(e._sprite_info.get("feet", e.hit_radius))) - 30.0   # top_h: a figure on a taller canvas
	if not (e is Boss):
		e.draw_set_transform(Vector2(0, top + 6.0), 0.0, Vector2.ONE * 0.66)
		_marker(e, Vector2.ZERO, e.tele_k())
		e.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var b := e as Boss
	if b._pending.is_empty():
		return
	var t := b._pending.t as String
	var k := b.tele_k()
	var label := str(b._pending.get("label", LABELS.get(t, BossMoves.MOVES[t][1] if BossMoves.MOVES.has(t) else "ATTACK")))
	var f := UiTheme.display()
	var sz := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	var lp3 := Vector2(-sz.x * 0.5, minf(top, -b.hit_radius * 3.0) - 10.0)
	b.draw_string_outline(f, lp3, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color(0, 0, 0, 0.9))
	b.draw_string(f, lp3, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.82 + 0.15 * sin(Time.get_ticks_msec() / 60.0), 0.3, 0.4 + 0.6 * k))
