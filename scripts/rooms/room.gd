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
var cracks: Array = []
var _t: float = 0.0
var _spawned: bool = false
var _strike_t: float = 4.0   ## countdown to the next periodic floor strike (vents / geysers / lightning ...)
var _exit_fired: bool = false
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
	var glow := WeaponArt.floor_tex("glow", fi)
	if glow != null:   # emissive cracks/veins/caustics, additive and slowly pulsing
		var g := TexLayer.new()
		g.tex = glow
		g.rect = bounds
		g.base_alpha = 0.85
		g.pulse = 0.25
		g.make_additive()
		add_child(g)
	var hz := WeaponArt.floor_tex("hz", fi)
	for h in hazards:
		var l := TexLayer.new()
		l.tex = hz
		l.rect = (h as Dictionary).rect as Rect2
		l.scroll = Vector2(6.0, 3.0) if fi in [1, 4] else Vector2.ZERO
		l.pulse = 0.2 if fi in [0, 3] else 0.0
		l.base_alpha = 0.95
		add_child(l)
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
	var kinds: Array = fd.props
	for i in 12:
		var pos := Vector2.ZERO
		if _rng.randf() < 0.5:
			pos = Vector2(_rng.randf_range(40, 1160), _rng.randf_range(34, 70))
			if absf(pos.x - EXIT.x) < 90.0 or pos.x < CORNER or pos.x > bounds.size.x - CORNER:   # not over the cut corners
				continue
		else:
			pos = Vector2(40.0 if _rng.randf() < 0.5 else 1160.0, _rng.randf_range(CORNER + 20.0, bounds.size.y - CORNER - 10.0))
		decor.append({"kind": kinds[_rng.randi() % kinds.size()], "pos": pos, "s": _rng.randf_range(0.8, 1.2)})
	for i in 18:
		var a := Vector2(_rng.randf_range(60, 1140), _rng.randf_range(80, 600))
		cracks.append([a, a + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(30, 90)])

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
func _draw() -> void:
	var S := bounds.size
	var fi: int = def.floor
	var wall := WeaponArt.floor_tex("wall", fi)
	var flo := WeaponArt.floor_tex("floor", fi)
	if wall != null and flo != null:
		# Hades-style chamber: the floor is a platform over a dark abyss, with a stone cliff face below its lower edges and a lit rim
		draw_rect(Rect2(-400, -400, S.x + 800, S.y + 800), Color(0.015, 0.01, 0.02))
		var oct := _octagon()
		var cliff := PackedVector2Array()
		for i in [6, 5, 4, 3]:
			cliff.append(oct[i])
		for i in [3, 4, 5, 6]:
			cliff.append(oct[i] + Vector2(0, 26))
		draw_colored_polygon(cliff, (fd.wall as Color).darkened(0.55))
		draw_texture_rect(flo, bounds, true)
		for i in 4:   # the abyss swallows the four corners
			var c := Vector2(0.0 if i % 2 == 0 else S.x, 0.0 if i < 2 else S.y)
			var a := Vector2(CORNER * (1.0 if c.x == 0.0 else -1.0), 0)
			var b := Vector2(0, CORNER * (1.0 if c.y == 0.0 else -1.0))
			draw_colored_polygon(PackedVector2Array([c, c + a, c + b]), Color(0.015, 0.01, 0.02))
		for i in 8:   # soft inner shadow, then a lit stone rim along the edge
			var sh := PackedVector2Array()
			for v in oct:
				sh.append(v.lerp(bounds.get_center(), float(i) * 0.004))
			sh.append(sh[0])
			draw_polyline(sh, Color(0, 0, 0, 0.1), 3.0)
		var rim := oct.duplicate()
		rim.append(oct[0])
		draw_polyline(rim, (fd.wall as Color).lightened(0.35), 4.0)
	else:
		draw_rect(Rect2(-80, -80, S.x + 160, S.y + 160), (fd.wall as Color))
		draw_rect(bounds, fd.floor as Color)
	for dc in decals:
		var dt: Texture2D = (dc as Dictionary).tex
		var dw := dt.get_width() * 0.25 * ((dc as Dictionary).s as float)
		var dh := dt.get_height() * 0.25 * ((dc as Dictionary).s as float)
		var dp: Vector2 = (dc as Dictionary).pos
		if (dc as Dictionary).flip:
			draw_texture_rect(dt, Rect2(dp.x + dw * 0.5, dp.y - dh * 0.5, -dw, dh), false)
		else:
			draw_texture_rect(dt, Rect2(dp.x - dw * 0.5, dp.y - dh * 0.5, dw, dh), false)
	for h in hazards:
		var hc: Color = (h as Dictionary).color
		draw_rect((h as Dictionary).rect as Rect2, Color(hc.r, hc.g, hc.b, 0.9), false, 3.0)
	var ctex := WeaponArt.prop("column_ornate")
	var ctint := Color.WHITE.lerp(fd.accent as Color, 0.0 if def.floor == 0 else 0.45)
	for o in obstacles:
		if wall != null:
			draw_texture_rect(wall, o, true, Color(0.8, 0.8, 0.85))
		else:
			draw_rect(o, (fd.wall as Color).darkened(0.35))
		if ctex != null:   # dress the collision block with column art: one per ~64px along the long side
			var long_x := o.size.x >= o.size.y
			var n := maxi(int((o.size.x if long_x else o.size.y) / 64.0), 1)
			var ch := maxf(minf(o.size.x, o.size.y) * 2.2, 90.0)
			var cw := ctex.get_width() * ch / ctex.get_height()
			for i in n:
				var t := (float(i) + 0.5) / float(n)
				var c := o.position + (Vector2(o.size.x * t, o.size.y * 0.5) if long_x else Vector2(o.size.x * 0.5, o.size.y * t))
				draw_texture_rect(ctex, Rect2(c.x - cw * 0.5, c.y + 16.0 - ch, cw, ch), false, ctint)
	for d in decor:
		_draw_prop((d as Dictionary).kind as String, (d as Dictionary).pos as Vector2, (d as Dictionary).s as float)
	var rune := WeaponArt.fx("rune")
	var cen := bounds.get_center()
	if rune != null and type in ["reward", "event", "boss"]:
		var rw := (380.0 if type == "boss" else 150.0) * 140.0 / 124.0   # sprite ring spans 124 of its 140 units
		var ac: Color = (fd.accent as Color).lightened(0.35)
		draw_texture_rect(rune, Rect2(cen.x - rw * 0.5, cen.y + 20.0 - rw * 0.5, rw, rw), false, Color(ac.r, ac.g, ac.b, 0.6 + 0.12 * sin(_t * 2.0)))
	if type in ["reward", "event"]:
		var br := WeaponArt.prop("brazier")
		if br != null:
			draw_texture_rect(br, Rect2(cen.x - 22, cen.y - 70, 44, 80), false)
	# exit gate: dark red while sealed, glowing once open
	var gate := WeaponArt.prop("gate")
	var open_col := Color(1.2, 1.1, 1.0) if exit_open else Color(0.55, 0.3, 0.3)
	if gate != null:
		var gh := 124.0
		var gw := gate.get_width() * gh / gate.get_height()
		draw_texture_rect(gate, Rect2(EXIT.x - gw * 0.5, EXIT.y + 28.0 - gh, gw, gh), false, open_col)
	if exit_open:
		draw_circle(EXIT + Vector2(0, 6), 46.0 + 3.0 * sin(_t * 4.0), Color((fd.accent as Color).r, (fd.accent as Color).g, (fd.accent as Color).b, 0.28))
	var lbl := "%s - %s" % [fd.name, type.capitalize()]
	if fd.has("strike") and type != "boss":
		lbl += "  |  Hazard: %s" % (fd.strike as Dictionary).name
	draw_string_outline(ThemeDB.fallback_font, Vector2(60, 676), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.8))
	draw_string(ThemeDB.fallback_font, Vector2(60, 676), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.95, 0.8, 0.5, 0.75))

const PROP_ART: Dictionary = {"column": ["column", 74.0], "brazier": ["brazier", 58.0], "statue": ["statue", 76.0], "gate": ["gate", 84.0],
	"rune": ["rune", 36.0], "banner": ["banner", 84.0], "crystal": ["crystal", 40.0], "tree": ["tree", 96.0], "pot": ["urn", 40.0], "root": ["arch", 0.0]}

func _draw_prop(kind: String, p: Vector2, s: float) -> void:
	if PROP_ART.has(kind) and (PROP_ART[kind] as Array)[1] as float > 0.0:
		var tex := WeaponArt.prop((PROP_ART[kind] as Array)[0] as String)
		if tex != null:
			var hgt: float = ((PROP_ART[kind] as Array)[1] as float) * s
			var wid := tex.get_width() * hgt / tex.get_height()
			var tint := Color.WHITE.lerp(fd.accent as Color, 0.0 if def.floor == 0 else 0.45)   # floors 2-5 recolor the Floor 1 kit
			draw_texture_rect(tex, Rect2(p.x - wid * 0.5, p.y + 24.0 - hgt, wid, hgt), false, tint)
			return
	var ac: Color = fd.accent
	var base: Color = (fd.wall as Color).lightened(0.25)
	match kind:
		"column":
			draw_rect(Rect2(p.x - 12 * s, p.y - 26 * s, 24 * s, 52 * s), base)
			draw_rect(Rect2(p.x - 16 * s, p.y - 30 * s, 32 * s, 8 * s), base.lightened(0.15))
		"brazier":
			draw_rect(Rect2(p.x - 8 * s, p.y, 16 * s, 16 * s), base)
			draw_circle(p + Vector2(0, -6 * s), 9 * s, ac)
		"statue":
			draw_rect(Rect2(p.x - 10 * s, p.y - 8 * s, 20 * s, 30 * s), base)
			draw_circle(p + Vector2(0, -16 * s), 8 * s, base.lightened(0.1))
		"gate":
			draw_arc(p, 24 * s, PI, TAU, 12, base.lightened(0.2), 5.0)
			draw_line(p + Vector2(-24, 0) * s, p + Vector2(-24, 30) * s, base.lightened(0.2), 5.0)
			draw_line(p + Vector2(24, 0) * s, p + Vector2(24, 30) * s, base.lightened(0.2), 5.0)
		"rune":
			draw_arc(p, 18 * s, 0, TAU, 16, ac, 2.0)
			draw_line(p + Vector2(-8, 0) * s, p + Vector2(8, 0) * s, ac, 2.0)
		"banner":
			draw_rect(Rect2(p.x - 8 * s, p.y - 20 * s, 16 * s, 40 * s), ac.darkened(0.4))
		"crystal":
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -24) * s, p + Vector2(12, 8) * s, p + Vector2(-12, 8) * s]), ac)
		"tree":
			draw_rect(Rect2(p.x - 5 * s, p.y - 4 * s, 10 * s, 24 * s), Color(0.25, 0.17, 0.1))
			draw_circle(p + Vector2(0, -14) * s, 20 * s, (fd.floor_alt as Color).lightened(0.15))
		"root":
			draw_line(p, p + Vector2(30, 14) * s, Color(0.3, 0.2, 0.12), 5.0)
			draw_line(p, p + Vector2(-20, 20) * s, Color(0.3, 0.2, 0.12), 4.0)
		"pool":
			draw_circle(p, 20 * s, Color(ac.r, ac.g, ac.b, 0.4))
		"pot":
			draw_circle(p, 10 * s, base.darkened(0.1))
