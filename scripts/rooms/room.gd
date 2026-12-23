class_name Room
extends Node2D
## One dungeon room built at runtime from a def (RoomPlanner) + floor data. Reusable for all 25 rooms.

signal cleared
signal exit_entered
signal enemy_died(e: Enemy)

const SPAWN := Vector2(600, 590)
const EXIT := Vector2(600, 92)

var def: Dictionary = {}
var fd: Dictionary = {}
var player: Player
var type: String = "combat"
var state: String = "intro"      ## intro | fight | cleared
var exit_open: bool = false
var enemies: Array[Enemy] = []
var boss: Boss
var bounds: Rect2 = Rect2(Vector2.ZERO, FloorsData.ROOM_SIZE)
var obstacles: Array[Rect2] = []
var hazards: Array = []
var decor: Array = []
var decals: Array = []   # floor litter: {tex, pos, s}
var _t: float = 0.0
var _spawned: bool = false
var _strike_t: float = 4.0   ## countdown to the next periodic floor strike (vents / geysers / lightning ...)
var _exit_fired: bool = false
var _exit_light: TexLayer
var _plate: int = 0   ## which of the floor's painted ground plates, and whether it is mirrored
var _mirror: bool = false
var _hz_tick: float = 0.0
var _rng := RandomNumberGenerator.new()

func setup(room_def: Dictionary, p: Player) -> void:
	def = room_def
	player = p
	type = def.type as String
	fd = FloorsData.get_floor(def.floor as int)

func _ready() -> void:
	_rng.seed = def.get("seed", 1) as int
	_build_walls()
	for r in FloorsData.TEMPLATES[def.template] as Array:
		obstacles.append(r as Rect2)
		_add_block(r as Rect2)
	var hz: Dictionary = fd.hazard
	for r in FloorsData.HAZARD_LAYOUTS[def.hazard] as Array:
		hazards.append({"rect": r, "dps": hz.dps, "slow": hz.slow, "color": hz.color})
	_build_decor()
	var cam := Camera2D.new()
	cam.position = bounds.get_center()
	add_child(cam)
	var tint := CanvasModulate.new()
	tint.color = fd.tint as Color
	add_child(tint)
	_build_layers()
	_build_particles()
	if player.get_parent() != null:
		player.get_parent().remove_child(player)
	add_child(player)
	player.global_position = SPAWN
	player.velocity = Vector2.ZERO

func _add_block(r: Rect2) -> void:
	var b := StaticBody2D.new()
	var s := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = r.size
	s.shape = rs
	b.position = r.get_center()
	b.add_child(s)
	add_child(b)

func _build_layers() -> void:
	var fi: int = def.floor
	var dr := RandomNumberGenerator.new()
	dr.randomize()
	var tries := 0
	while decals.size() < 22 and tries < 200:
		tries += 1
		var pos := Vector2(dr.randf_range(60, 1140), dr.randf_range(90, 610))
		var ok := pos.distance_to(EXIT) > 110.0
		for o in obstacles:
			if (o as Rect2).grow(26.0).has_point(pos):
				ok = false
		for h in hazards:
			if ((h as Dictionary).rect as Rect2).grow(20.0).has_point(pos):
				ok = false
		var tx := WeaponArt.decal(fi, dr.randi() % 6)
		if ok and tx != null:
			decals.append({"tex": tx, "pos": pos, "s": dr.randf_range(0.7, 1.0), "flip": dr.randf() < 0.5})
	for h in hazards:
		var hr := (h as Dictionary).rect as Rect2
		TexLayer.pool(self, hr, WeaponArt.world("hazard_%d" % fi), (h as Dictionary).color as Color, Vector2(0.012, 0.006) if fi in [1, 4] else Vector2.ZERO)
		TexLayer.light(self, hr.get_center(), hr.size.x * 0.75, (h as Dictionary).color as Color, 0.22)
	for d in decor:   # fires light the floor around them
		if (d as Dictionary).kind in LIT:
			TexLayer.light(self, (d as Dictionary).pos as Vector2, 190.0, (fd.accent as Color), 0.42)
	_exit_light = TexLayer.light(self, EXIT, 170.0, fd.accent as Color, 0.0, 0.2)
	if type in ["reward", "event"]:
		TexLayer.light(self, bounds.get_center() + Vector2(0, -20), 230.0, fd.accent as Color, 0.5)
	var vg := TexLayer.new()
	vg.tex = WeaponArt.vignette()
	vg.rect = Rect2(-40, -30, 1280, 720)
	vg.tiled = false
	vg.z_index = 30
	add_child(vg)

func _build_walls() -> void:
	var t := 60.0
	var S := bounds.size
	for r in [Rect2(-t, -t, S.x + 2 * t, t), Rect2(-t, S.y, S.x + 2 * t, t), Rect2(-t, 0, t, S.y), Rect2(S.x, 0, t, S.y)]:
		_add_block(r as Rect2)
	for c in [Vector2(0, 0), Vector2(S.x, 0), Vector2(0, S.y), Vector2(S.x, S.y)]:   # cut corners over the abyss: two blocks approximate each triangle
		var fx := 1.0 if c.x == 0.0 else -1.0
		var fy := 1.0 if c.y == 0.0 else -1.0
		for sz in [Vector2(CORNER * 0.66, CORNER * 0.34), Vector2(CORNER * 0.34, CORNER * 0.66)]:
			_add_block(Rect2(c + Vector2(minf(0.0, fx * sz.x), minf(0.0, fy * sz.y)), sz))

## Hades-style chamber: an octagonal floor platform (cut corners) over a dark abyss.
const CORNER := 150.0

func _octagon() -> PackedVector2Array:
	var S := bounds.size
	return PackedVector2Array([Vector2(CORNER, 0), Vector2(S.x - CORNER, 0), Vector2(S.x, CORNER), Vector2(S.x, S.y - CORNER),
		Vector2(S.x - CORNER, S.y), Vector2(CORNER, S.y), Vector2(0, S.y - CORNER), Vector2(0, CORNER)])

func _build_decor() -> void:
	_plate = _rng.randi() % PLATES
	_mirror = _rng.randf() < 0.5
	var kinds: Array = fd.props
	for i in 40:
		if decor.size() >= 18:
			break
		var pos := Vector2.ZERO
		if _rng.randf() < 0.55:
			pos = Vector2(_rng.randf_range(CORNER, bounds.size.x - CORNER), _rng.randf_range(30, 62))
			if absf(pos.x - EXIT.x) < 110.0:
				continue
		else:
			pos = Vector2(_rng.randf_range(28, 52) if _rng.randf() < 0.5 else _rng.randf_range(1148, 1172), _rng.randf_range(CORNER + 20.0, bounds.size.y - CORNER - 10.0))
		if decor.any(func(o: Dictionary) -> bool: return (o.pos as Vector2).distance_to(pos) < 62.0):
			continue
		decor.append({"kind": kinds[_rng.randi() % kinds.size()], "pos": pos, "s": _rng.randf_range(0.85, 1.15), "flip": _rng.randf() < 0.5})
	decor.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return (x.pos as Vector2).y < (y.pos as Vector2).y)   # nearer ones in front

func _build_particles() -> void:
	var pt := CPUParticles2D.new()
	pt.amount = 36
	pt.lifetime = 5.0
	pt.preprocess = 5.0
	pt.position = bounds.get_center()
	pt.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	pt.emission_rect_extents = bounds.size / 2.0
	pt.direction = Vector2.UP
	pt.spread = 40.0
	pt.gravity = Vector2(0, fd.gravity as float)
	pt.initial_velocity_min = 8.0
	pt.initial_velocity_max = 24.0
	pt.scale_amount_min = 1.5
	pt.scale_amount_max = 3.5
	pt.color = (fd.particle as Color)
	pt.z_index = 25
	add_child(pt)

# --- enemies -------------------------------------------------------------------
func add_enemy(id: String, pos: Vector2) -> Enemy:
	var e := Enemy.new()
	e.setup(id, id == (fd.elite as String))
	e.position = pos.clamp(bounds.position + Vector2(40, 90), bounds.end - Vector2(40, 40))
	add_child(e)
	_track(e)
	Fx.ring(self, e.position, 40.0, e.def.color as Color, 0.4)
	return e

func _track(e: Enemy) -> void:
	enemies.append(e)
	e.died.connect(func(x: Enemy) -> void:
		enemies.erase(x)
		enemy_died.emit(x))

func _spawn_pos() -> Vector2:
	for i in 30:
		var p := Vector2(_rng.randf_range(100, 1100), _rng.randf_range(100, 380))
		var ok := p.distance_to(SPAWN) > 260.0
		for o in obstacles:
			if o.grow(30).has_point(p):
				ok = false
		if ok:
			return p
	return Vector2(600, 150)

func _spawn_all() -> void:
	_spawned = true
	if type == "boss":
		var b := Boss.new()
		b.setup(def.boss as String, false)
		b.arena = bounds
		b.position = Vector2(600, 190)
		b.spawn_cb = func(id: String, pos: Vector2) -> void: add_enemy(id, pos)
		add_child(b)
		boss = b
		_track(b)
		b.died.connect(func(_x: Enemy) -> void: _boss_down())
	else:
		for id in def.enemies as Array:
			add_enemy(id as String, _spawn_pos())

func _boss_down() -> void:
	for e in enemies.duplicate():
		if is_instance_valid(e):
			e.health.take_damage(1e9)

func kill_all() -> void:
	for e in enemies.duplicate():
		if is_instance_valid(e):
			e.health.take_damage(1e9)

# --- loop ----------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	_t += delta
	if state == "intro" and _t >= 0.8:
		if type in ["reward", "event"]:
			_finish()
		else:
			state = "fight"
			_spawn_all()
	elif state == "fight" and _spawned and enemies.is_empty():
		_finish()
	_hazards(delta)
	_strikes(delta)
	if exit_open and not _exit_fired and player.global_position.distance_to(EXIT) < 62.0:
		_exit_fired = true
		exit_entered.emit()
	queue_redraw()

## Periodic telegraphed floor strikes, themed per floor (FloorsData 'strike'). Only while a non-boss fight is live;
## `aim` is the share of strikes dropped on/near the player so standing still is punished.
func _strikes(delta: float) -> void:
	if state != "fight" or not _spawned or type == "boss" or enemies.is_empty() or not fd.has("strike"):
		return
	_strike_t -= delta
	if _strike_t > 0.0:
		return
	var st: Dictionary = fd.strike
	_strike_t = (st.interval as float) * randf_range(0.85, 1.15)
	for i in st.count as int:
		var pos := Vector2(randf_range(bounds.position.x + 80.0, bounds.end.x - 80.0), randf_range(bounds.position.y + 100.0, bounds.end.y - 60.0))
		if randf() < (st.aim as float):
			pos = player.global_position + Vector2(randf_range(-90.0, 90.0), randf_range(-90.0, 90.0))
		pos = pos.clamp(bounds.position + Vector2(40, 90), bounds.end - Vector2(40, 40))
		AoeZone.spawn(self, pos, st.radius as float, st.delay as float, st.dmg as float, (fd.hazard as Dictionary).color as Color).art = st.get("art", "")
	Sfx.play("hazard")

func _finish() -> void:
	if _exit_light != null:
		_exit_light.base_alpha = 0.75
	state = "cleared"
	cleared.emit()

func _hazards(delta: float) -> void:
	_hz_tick -= delta
	for h in hazards:
		var d: Dictionary = h
		if (d.rect as Rect2).has_point(player.global_position) and not player.is_dashing():
			player.slow = minf(player.slow, d.slow as float)
			if (d.dps as float) > 0.0 and _hz_tick <= 0.0:
				player.health.take_damage((d.dps as float) * 0.4, true)
				_hz_tick = 0.4
				Sfx.play("hazard")

# --- drawing -------------------------------------------------------------------
const PLATES := 2          ## painted ground plates per floor
const LIT: Array = ["brazier", "crystal"]
const WALL_H := 34.0       ## how far a wall block rises

## A textured strip from a to b (its outer edge) going d inward/down; u runs along it so the wall art never stretches.
func _strip(tex: Texture2D, a: Vector2, b: Vector2, d: Vector2, v0: float, v1: float, col: Color, px := 1024.0) -> void:
	var u := minf(a.distance_to(b) / px, 1.0)
	draw_polygon(PackedVector2Array([a, b, b + d, a + d]), PackedColorArray([col, col, col, col]),
		PackedVector2Array([Vector2(0, v0), Vector2(u, v0), Vector2(u, v1), Vector2(0, v1)]), tex)

## A raised stone block over its collision rect: soft shadow, front face, lit top.
func _draw_block(o: Rect2, wall: Texture2D) -> void:
	for i in 5:
		draw_rect(Rect2(o.position + Vector2(-2, 4), o.size + Vector2(8 + i * 4, i * 4)), Color(0, 0, 0, 0.13))
	var up := Vector2(0, -WALL_H)
	var bl := Vector2(o.position.x, o.end.y)
	_strip(wall, bl + up, o.end + up, -up, 0.42, 0.42 + WALL_H / 285.0, Color(0.72, 0.68, 0.68), 285.0)
	var top := Rect2(o.position + up, o.size)
	draw_texture_rect_region(wall, top, Rect2(Vector2(fmod(o.position.x * 3.0, 300.0), fmod(o.position.y * 3.0, 300.0)), o.size * minf(3.6, 724.0 / maxf(o.size.x, o.size.y))), Color(1.2, 1.16, 1.14))
	draw_line(top.position, Vector2(top.end.x, top.position.y), Color(1, 0.9, 0.8, 0.18), 2.0)
	draw_line(Vector2(top.position.x, top.end.y), top.end, Color(1, 0.88, 0.75, 0.3), 2.0)
	draw_line(bl, o.end, Color(0, 0, 0, 0.6), 3.0)

func _draw() -> void:
	var S := bounds.size
	var fi: int = def.floor
	var wall := WeaponArt.world("wall_%d" % fi)
	var oct := _octagon()
	# a stone platform over a painted abyss, with a cliff face below its lower edges and a carved rim
	draw_texture_rect(WeaponArt.world("abyss_%d" % fi), Rect2(-60, -50, S.x + 120, S.y + 110), false, Color(0.75, 0.75, 0.75))
	for i in [5, 4, 3]:
		_strip(wall, oct[i + 1] if i < 7 else oct[0], oct[i], Vector2(0, 40), 0.3, 0.42, Color(0.42, 0.4, 0.42))
	var uv := PackedVector2Array()
	for v in oct:
		uv.append(Vector2(1.0 - v.x / S.x if _mirror else v.x / S.x, v.y / S.y))
	draw_polygon(oct, PackedColorArray([Color.WHITE]), uv, WeaponArt.world("floor_%d_%d" % [fi, _plate]))
	for i in 10:   # soft inner shadow
		var sh := PackedVector2Array()
		for v in oct:
			sh.append(v.lerp(bounds.get_center(), float(i) * 0.008))
		sh.append(sh[0])
		draw_polyline(sh, Color(0, 0, 0, 0.16 - i * 0.014), 8.0)
	for i in 8:
		var a := oct[i]
		var b := oct[(i + 1) % 8]
		var inn := (b - a).orthogonal().normalized() * -13.0
		_strip(wall, a, b, inn, 0.1, 0.14, Color(1.0, 0.95, 0.92))
		draw_line(a + inn, b + inn, Color(0, 0, 0, 0.65), 2.0)
		draw_line(a, b, Color(1, 0.9, 0.8, 0.22), 2.0)
	for dc in decals:
		var dt: Texture2D = (dc as Dictionary).tex
		var dw := dt.get_width() * 0.25 * ((dc as Dictionary).s as float)
		var dh := dt.get_height() * 0.25 * ((dc as Dictionary).s as float)
		var dp: Vector2 = (dc as Dictionary).pos
		if (dc as Dictionary).flip:
			draw_texture_rect(dt, Rect2(dp.x - dw * 0.5, dp.y - dh * 0.5, -dw, dh), false, DECAL_TINT)
		else:
			draw_texture_rect(dt, Rect2(dp.x - dw * 0.5, dp.y - dh * 0.5, dw, dh), false, DECAL_TINT)
	for d in decor:
		_draw_prop((d as Dictionary).kind as String, (d as Dictionary).pos as Vector2, (d as Dictionary).s as float, (d as Dictionary).flip as bool)
	var blocks := obstacles.duplicate()
	blocks.sort_custom(func(x: Rect2, y: Rect2) -> bool: return x.end.y < y.end.y)
	for o in blocks:
		var r := o as Rect2
		if minf(r.size.x, r.size.y) >= 60.0:   # a square footprint is a pillar, the big one the floor's monument
			var big := r.size.x >= 100.0
			var kind := "statue" if big and WeaponArt.prop("statue", fi) != null else "column"
			_put(WeaponArt.prop(kind, fi), Vector2(r.get_center().x, r.end.y + 8.0), r.size.x * (2.0 if big else 2.6), false)
		else:
			_draw_block(r, wall)
	var rune := WeaponArt.fx("rune")
	var cen := bounds.get_center()
	if rune != null and type in ["reward", "event", "boss"]:
		var rw := (380.0 if type == "boss" else 150.0) * 140.0 / 124.0   # sprite ring spans 124 of its 140 units
		var ac: Color = (fd.accent as Color).lightened(0.35)
		draw_texture_rect(rune, Rect2(cen.x - rw * 0.5, cen.y + 20.0 - rw * 0.5, rw, rw), false, Color(ac.r, ac.g, ac.b, 0.6 + 0.12 * sin(_t * 2.0)))
	if type in ["reward", "event"]:
		_put(WeaponArt.prop("brazier", fi), Vector2(cen.x, cen.y + 12), 96.0, false)
	# exit gate: dark red while sealed, lit once open
	_put(WeaponArt.prop("gate", fi), EXIT + Vector2(0, 30), 150.0, false, Color(1.15, 1.08, 1.0) if exit_open else Color(0.62, 0.45, 0.45))
	var lbl := "%s - %s" % [fd.name, type.capitalize()]
	if fd.has("strike") and type != "boss":
		lbl += "  |  Hazard: %s" % (fd.strike as Dictionary).name
	draw_string_outline(ThemeDB.fallback_font, Vector2(24, 26), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.8))
	draw_string(ThemeDB.fallback_font, Vector2(24, 26), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.95, 0.8, 0.5, 0.75))

const DECAL_TINT := Color(0.8, 0.78, 0.76)
const PROP_H: Dictionary = {"column": 128.0, "brazier": 78.0, "statue": 118.0, "rune": 62.0, "banner": 122.0, "crystal": 66.0, "tree": 156.0, "pot": 62.0, "root": 84.0, "candelabra": 92.0}

## tex standing at p (its bottom centre), h tall, over a contact shadow.
func _put(tex: Texture2D, p: Vector2, h: float, flip: bool, tint: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var w := tex.get_width() * h / tex.get_height()
	draw_set_transform(p + Vector2(4, -4), 0.0, Vector2(1.0, 0.28))
	for i in 3:
		draw_circle(Vector2.ZERO, w * (0.42 + i * 0.07), Color(0, 0, 0, 0.2))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_texture_rect(tex, Rect2(p.x - w * 0.5, p.y - h, -w, h) if flip else Rect2(p.x - w * 0.5, p.y - h, w, h), false, tint)

func _draw_prop(kind: String, p: Vector2, s: float, flip: bool) -> void:
	_put(WeaponArt.prop(kind, def.floor as int), p + Vector2(0, 24), (PROP_H.get(kind, 70.0) as float) * s, flip)
