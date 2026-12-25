class_name Hud
extends CanvasLayer
## In-game HUD: a health orb (left) and a power orb (right: Power, which skills spend) in bronze frames, an action bar
## between them (four abilities, attack, potion and dash with cooldown sweeps; weapon, floor and shards above), the boss bar across
## the top (the rift's bar until the boss wakes) and the map top right. Art: art/ui/frame (tools/paint_ui.py).

const ORB_K := 0.66          ## orb frame scale (the frame is 220 px, liquid and glass 172 px)
const HP_C := Vector2(90, 634)
const POW_C := Vector2(1190, 634)
const BAR_K := 0.92
const BAR_POS := Vector2(355, 644)

var player: Player
var rs: RunState
var save: Dictionary = {}
var run: RunController
var _canvas: Control
var _t: float = 0.0
var _hp_trail: float = 1.0
var _boss_trail: float = 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_hud)
	add_child(_canvas)
	visible = false

func bind(p: Player, save_data: Dictionary, run_state: RunState = null, run_ctrl: RunController = null) -> void:
	player = p
	save = save_data
	rs = run_state
	run = run_ctrl
	visible = true

func _boss() -> Boss:
	var b: Boss = run.room.boss if run != null and run.room != null and is_instance_valid(run.room) else null
	return b if b != null and is_instance_valid(b) and not b.health.is_dead() else null

func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_t += delta
	var r := clampf(player.health.current / maxf(player.health.max_health, 0.001), 0.0, 1.0)
	_hp_trail = r if _hp_trail < r else maxf(r, _hp_trail - delta * 0.4)
	var b := _boss()
	if b != null:
		var br := clampf(b.health.current / maxf(b.health.max_health, 0.001), 0.0, 1.0)
		_boss_trail = br if _boss_trail < br else maxf(br, _boss_trail - delta * 0.4)
	_canvas.queue_redraw()

# --- drawing -------------------------------------------------------------------------------------------------------
func _tex(name: String) -> Texture2D:
	return WeaponArt._load("res://art/ui/frame/%s.png" % name)

func _text(pos: Vector2, s: String, size: int, col: Color, center: bool = false) -> void:
	var f := UiTheme.get_theme().default_font
	var x := pos.x - (f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5 if center else 0.0)
	_canvas.draw_string_outline(f, Vector2(x, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, 0.9))
	_canvas.draw_string(f, Vector2(x, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

## A glass orb filled to `ratio` with `liquid`; `trail` shows recent loss as a pale band.
func _orb(c: Vector2, ratio: float, trail: float, liquid: String, label: String) -> void:
	var r := 86.0 * ORB_K
	_canvas.draw_circle(c, r, Color(0.03, 0.02, 0.03, 0.92))
	if trail > ratio:
		_canvas.draw_rect(Rect2(c.x - r * 0.75, c.y + r - trail * 2.0 * r, r * 1.5, (trail - ratio) * 2.0 * r), Color(1, 0.85, 0.7, 0.18))
	var lq := _tex(liquid)
	if lq != null and ratio > 0.0:
		var top := (1.0 - ratio) * 172.0
		_canvas.draw_texture_rect_region(lq, Rect2(c.x - r, c.y - r + top * ORB_K, 2.0 * r, ratio * 2.0 * r), Rect2(0, top, 172, 172 - top))
		var dy := r - ratio * 2.0 * r
		if absf(dy) < r - 2.0:   # the liquid's surface, rippling
			var hw := sqrt(r * r - dy * dy)
			var pts := PackedVector2Array()
			for i in 13:
				pts.append(c + Vector2(-hw + hw * 2.0 * i / 12.0, dy + sin(_t * 3.0 + i * 0.9) * 1.6))
			_canvas.draw_polyline(pts, Color(1, 0.9, 0.8, 0.55), 1.5)
	var gl := _tex("orb_glass")
	if gl != null:
		_canvas.draw_texture_rect(gl, Rect2(c - Vector2(r, r), Vector2(2.0 * r, 2.0 * r)), false)
	var fr := _tex("orb_frame")
	if fr != null:
		_canvas.draw_texture_rect(fr, Rect2(c - Vector2(110, 110) * ORB_K, Vector2(220, 220) * ORB_K), false)
	_text(c + Vector2(0, 6), label, 15, Color(1, 0.95, 0.88), true)

## A skill slot with its key, an icon (or glyph) and a dark sweep over the part still cooling down.
## The dark wedge of a cooldown. Never quite empty or whole: there its ends meet and it cannot be filled.
static func sweep(c: Vector2, r: float, cool: float) -> PackedVector2Array:
	var pts := PackedVector2Array([c])
	for i in 25:
		var a := -PI * 0.5 + TAU * clampf(cool, 0.005, 0.995) * i / 24.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts

func _slot(p: Vector2, key: String, icon: Texture2D, glyph: String, cool: float, ready_glow: bool) -> void:
	var s := 52.0
	var st := _tex("slot")
	if st != null:
		_canvas.draw_texture_rect(st, Rect2(p, Vector2(s, s)), false)
	if icon != null:
		var isz := icon.get_size() * (s - 10.0) / maxf(icon.get_width(), icon.get_height())
		_canvas.draw_texture_rect(icon, Rect2(p + (Vector2(s, s) - isz) * 0.5, isz), false)
	elif glyph != "":
		_text(p + Vector2(s * 0.5, s * 0.5 + 9), glyph, 26, Color(0.85, 0.9, 1.0), true)
	if cool > 0.0:
		_canvas.draw_colored_polygon(sweep(p + Vector2(s, s) * 0.5, s * 0.5 - 4.0, cool), Color(0, 0, 0, 0.62))
	elif ready_glow:
		_canvas.draw_rect(Rect2(p + Vector2(3, 3), Vector2(s - 6, s - 6)), Color(1, 0.75, 0.35, 0.35 + 0.2 * sin(_t * 4.0)), false, 2.0)
	_text(p + Vector2(5, s - 5), key, 11, Color(1, 0.92, 0.7))

## The worn set's meter above the action bar, and its ultimate ([F]) or summons ([C]).
func _draw_set_meter() -> void:
	var fx := player.set_fx
	if fx == null or fx.active().is_empty():
		return
	var at := BAR_POS + Vector2(40, -40)
	var sid := fx.meter_set()
	var line := ""
	if sid != "":
		var md: Dictionary = SetMechanicsData.METERS[sid]
		var v: float = fx.meter.get(sid, 0.0) as float
		_canvas.draw_rect(Rect2(at, Vector2(300, 12)), Color(0.04, 0.03, 0.03, 0.9))
		_canvas.draw_rect(Rect2(at + Vector2(2, 2), Vector2(296 * v / SetMechanicsData.METER_CAP, 8)), md.color as Color)
		_canvas.draw_rect(Rect2(at, Vector2(300, 12)), Color(0.75, 0.6, 0.35), false, 1.5)
		line = "%s %d" % [md.name, int(v)]
	if fx.ult_set != "":
		line += "   %s  %.1f s" % [SetMechanicsData.ULTS[fx.ult_set].name, fx.ult_left]
	else:
		for s2 in fx.active():
			if fx.ult_ready(s2):
				line += "   [F] " + ("Dragon Breath" if s2 == "dragon" and fx.tier(s2) < 3 else SetMechanicsData.ULTS[s2].name as String)
				break
	if fx.tier("holy") >= 1:
		line += "   Impalement %d/5" % fx.impale + ("   Offerings %d/3" % fx.offerings if fx.tier("holy") >= 3 else "")
	for s3 in SetMechanicsData.SUMMONER:
		if fx.tier(s3) >= 1:
			line += "   [C] summon (%d)" % fx.allies.filter(func(a) -> bool: return is_instance_valid(a) and a.owner_set == s3).size()
	if fx.storm_left > 0.0:
		line += "   TEMPEST"
	_text(at + Vector2(310, 11), line, 14, Color(0.95, 0.9, 0.8))

## The rift: its bar across the top while hunting, where to go once it is full, the map so far, and what E would do.
const MAP := Rect2(1040, 14, 226, 104)
func _draw_rift(rm: Room) -> void:
	var c: Color = rm.fd.accent
	if rm.state == "hunt":
		var bb := _tex("boss_bar")
		var bw := 560.0
		var bp := Vector2((1280.0 - bw) * 0.5, 26)
		if bb != null:
			_canvas.draw_texture_rect(bb, Rect2(bp, Vector2(bw, 26)), false)
		var inner := Rect2(bp + Vector2(22, 5), Vector2(bw - 44, 16))
		var gold := Color(0.95, 0.62, 0.18) if not rm.full else Color(1.0, 0.8, 0.35).lerp(Color.WHITE, 0.25 + 0.25 * sin(_t * 5.0))
		_rift_shown = lerpf(_rift_shown, rm.progress, 0.12)
		_canvas.draw_rect(Rect2(inner.position, Vector2(inner.size.x * _rift_shown, inner.size.y)), gold)
		_canvas.draw_rect(Rect2(inner.position, Vector2(inner.size.x * _rift_shown, inner.size.y * 0.35)), Color(1, 1, 0.85, 0.3))
		_text(Vector2(640, 20), rm.fd.name as String, 18, UiTheme.GOLD, true)
		_text(Vector2(640, 72), "The seal is broken: %s waits" % BossesData.get_def(rm.def.boss as String).name if rm.full else "%d%%" % int(rm.progress * 100.0), 16, Color(1.0, 0.55, 0.4) if rm.full else UiTheme.INK, true)
	# map
	_canvas.draw_rect(MAP, Color(0.02, 0.02, 0.03, 0.62))
	_canvas.draw_rect(MAP, Color(0.6, 0.46, 0.25, 0.8), false, 1.5)
	var k := minf(MAP.size.x / rm.map.w, MAP.size.y / rm.map.h)
	var o := MAP.position + (MAP.size - Vector2(rm.map.w, rm.map.h) * k) * 0.5
	_canvas.draw_texture_rect(rm.fog_tex, Rect2(o, Vector2(rm.map.w, rm.map.h) * k), false)
	var dot := func(p: Vector2, r: float, col: Color) -> void: _canvas.draw_circle(o + p / RiftMap.CELL * k, r, col)
	for e in rm.enemies:
		if is_instance_valid(e) and e.kind != "" and not e.asleep:
			dot.call(e.global_position, 2.5, Color(1.0, 0.8, 0.3) if e.kind == "leader" else Color(0.45, 0.7, 1.0))
	for t in rm.things:
		if t.has("sign"):   # the wager shrine is on the map from the start: a gold star that beats
			var m: Vector2 = o + (t.pos as Vector2) / RiftMap.CELL * k
			var big := 5.5 + 1.2 * sin(_t * 4.0)
			for q in 2:
				_canvas.draw_set_transform(m, PI * 0.25 * q, Vector2.ONE)
				_canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, -big), Vector2(big * 0.24, 0), Vector2(0, big), Vector2(-big * 0.24, 0)]), Auras.HOLY)
				_canvas.draw_colored_polygon(PackedVector2Array([Vector2(-big, 0), Vector2(0, -big * 0.24), Vector2(big, 0), Vector2(0, big * 0.24)]), Auras.HOLY)
			_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		elif rm.fog.get_pixelv(rm.map.cell_of(t.pos as Vector2)).a > 0.0:
			dot.call(t.pos, 2.5, Color(0.6, 1.0, 0.7))
	var goal := rm.portal
	if rm.full:
		dot.call(goal, 4.0 + sin(_t * 5.0), Color(1.0, 0.3, 0.2) if rm.state != "cleared" else Color(0.6, 0.8, 1.0))
	dot.call(player.global_position, 3.5, Color.BLACK)
	dot.call(player.global_position, 2.5, Color.WHITE)
	if rm.full and rm.state != "sealed_in" and goal.distance_to(player.global_position) > 640.0:   # an arrow at the screen's edge
		var d := (goal - player.global_position).normalized()
		var p := Vector2(640, 350) + d * Vector2(300, 220)
		var sd := d.orthogonal()
		_canvas.draw_colored_polygon(PackedVector2Array([p + d * 20.0, p - d * 10.0 + sd * 13.0, p - d * 3.0, p - d * 10.0 - sd * 13.0]), Color(c.r, c.g, c.b, 0.65 + 0.3 * sin(_t * 5.0)))
	var near := rm.near_thing()
	if not near.is_empty():
		_canvas.draw_rect(Rect2(440, 556, 400, 38), Color(0, 0, 0, 0.72))
		_canvas.draw_rect(Rect2(440, 556, 400, 38), UiTheme.GOLD, false, 1.5)
		_text(Vector2(640, 581), "Click, or [G]:  " + (near.label as String), 17, Color(1, 0.95, 0.7), true)

var _rift_shown: float = 0.0
## Slaughter: the count, growing redder and larger, over the time left to keep it alive.
func _draw_streak() -> void:
	if run == null or run.streak < 5:
		return
	var n := run.streak
	var c := Color(0.85, 0.75, 0.6).lerp(Color(1.0, 0.12, 0.06), clampf(n / 40.0, 0.0, 1.0))
	var beat := maxf(run.streak_t / RunController.STREAK_S - 0.85, 0.0) * 60.0   # jumps with each kill
	_text(Vector2(1180, 300), str(n), 40 + mini(n / 4, 16) + int(beat), c, true)
	_text(Vector2(1180, 326), "SLAUGHTER" if n >= RunController.STREAK_MIN else "KILLS", 16, c, true)
	_canvas.draw_rect(Rect2(1120, 334, 120, 4), Color(0, 0, 0, 0.6))
	_canvas.draw_rect(Rect2(1120, 334, 120.0 * clampf(run.streak_t / RunController.STREAK_S, 0.0, 1.0), 4), c)


func _draw_hud() -> void:
	if player == null or not is_instance_valid(player):
		return
	var w := player.weapons
	# action bar
	var bar := _tex("action_bar")
	if bar != null:
		_canvas.draw_texture_rect(bar, Rect2(BAR_POS, Vector2(bar.get_width(), bar.get_height()) * BAR_K), false)
	var icon := WeaponArt.icon(w.weapon_id, w.form_index)
	var x0 := 640.0 - 7 * 58.0 * 0.5 + 3.0
	var y0 := BAR_POS.y + 9.0
	var sk := player.skills
	for i in SkillsData.BAR:   # the four abilities: dark while cooling, blue-grey while Power is short
		var s := sk.def(i)
		var at := Vector2(x0 + i * 58, y0)
		if s.is_empty():
			_slot(at, "QWER"[i], null, "", 0.0, false)
			continue
		var why := sk.missing(i)
		_slot(at, "QWER"[i], WeaponArt.skill_icon(s.id as String), "", (sk.cd.get(s.id, 0.0) as float) / maxf(sk.cooldown(i), 0.01), why == "")
		if player.legend.hour() != "" and s.has("el"):   # the mantle turns: each ability shows its element, the one of the hour is lit
			var ec: Color = SkillsData.EL_COL[s.el]
			_canvas.draw_circle(at + Vector2(44, 8), 5.5, Color(0, 0, 0, 0.8))
			_canvas.draw_circle(at + Vector2(44, 8), 4.0, ec)
			if s.el == player.legend.hour():
				_canvas.draw_rect(Rect2(at + Vector2(1, 1), Vector2(50, 50)), Color(ec.r, ec.g, ec.b, 0.75 + 0.25 * sin(_t * 8.0)), false, 3.0)
		if why == "power":
			_canvas.draw_rect(Rect2(at + Vector2(4, 4), Vector2(44, 44)), Color(0.05, 0.08, 0.25, 0.62))
	var mag := w.def.has("mag")
	_slot(Vector2(x0 + 232, y0), "%d/%d" % [w.ammo, w.def.mag] if mag else "LMB", icon, "", w.reload_left / (w.def.reload as float) if mag and w.reload_left > 0.0 else 0.0, false)
	_slot(Vector2(x0 + 290, y0), "D", _tex("potion"), "", player.potion_cd / player.potion_cooldown(), player.health.current < player.health.max_health * 0.5)
	var dash_cd := player.dash_cooldown()
	_slot(Vector2(x0 + 348, y0), "SPACE", null, "»", player.dash_cooldown_left / dash_cd if player.dash_cooldown_left > 0.0 and dash_cd > 0.0 else 0.0, false)
	var relic: String = rs.relics.get("weapon", "") if rs != null else ""
	var rc: Color = RelicsData.RARITY_COLOR[RelicsData.get_def(relic).rarity] if relic != "" else Color(0.85, 0.85, 0.9)
	var line2: String
	if rs != null:
		line2 = "%s  ·  Floor %d/%d  ·  Shards %d" % ["Rift %d" % rs.level if rs.level > 0 else "Dungeon", rs.floor_i + 1, RiftData.FLOORS, rs.shards]
		if not rs.terms.is_empty():
			line2 += "  ·  " + WagerData.names(rs.terms)
	else:
		line2 = "Shards %d" % (save.get("shards", 0) as int)
	_text(Vector2(640, BAR_POS.y - 6), "%s  ·  %s" % [w.form_name(), line2], 14, rc, true)
	_draw_set_meter()
	var cx := 0
	for c in player.legend.clocks():   # powers that keep time: a ring running down (or filling), lit while it is upon him
		var cc: Color = c[1]
		var cp := Vector2(BAR_POS.x + 20.0 + cx * 150.0, BAR_POS.y - 62.0)
		_canvas.draw_circle(cp, 13.0, Color(0, 0, 0, 0.7))
		_canvas.draw_circle(cp, 7.0, cc if c[3] else cc.darkened(0.7))
		_canvas.draw_arc(cp, 11.0, -PI * 0.5, -PI * 0.5 + TAU * (c[2] as float), 28, cc if c[3] else cc.darkened(0.4), 3.0)
		_text(cp + Vector2(19, 5), c[0] as String, 14, cc.lightened(0.3) if c[3] else Color(0.6, 0.56, 0.6))
		cx += 1
	_draw_streak()
	# orbs
	var hr := clampf(player.health.current / maxf(player.health.max_health, 0.001), 0.0, 1.0)
	_orb(HP_C, hr, _hp_trail, "orb_health", "%d / %d" % [ceili(player.health.current), ceili(player.health.max_health)])
	if player.health.ward >= 1.0:   # a ward: a golden rim that shrinks as it is spent, and what is left of it
		var wk := clampf(player.health.ward / player.health.max_health, 0.03, 1.0)
		_canvas.draw_arc(HP_C, 62.0, PI * 0.5 - PI * wk, PI * 0.5 + PI * wk, 48, Color(1.0, 0.82, 0.35, 0.9), 6.0)
		_text(HP_C + Vector2(0, 24), "+%d" % ceili(player.health.ward), 14, Color(1.0, 0.85, 0.45), true)
	_orb(POW_C, w.power / WeaponController.POWER_MAX, 0.0, "orb_power", "%d" % int(w.power))
	_text(HP_C + Vector2(0, -68), "LIFE", 12, Color(0.95, 0.75, 0.6), true)
	_text(POW_C + Vector2(0, -68), "RELOADING" if w.reload_left > 0.0 else ("[X] RELOAD" if mag and w.ammo == 0 else "POWER"), 12, Color(0.7, 0.8, 1.0), true)
	if w.frenzy > 0:   # claws: the berserker's hit streak
		_text(POW_C + Vector2(0, -86), "FRENZY %d" % w.frenzy, 14, Color(1.0, 0.3, 0.25).lerp(Color(1.0, 0.85, 0.3), float(w.frenzy) / float(w.def.frenzy.max)), true)
	if run != null and run.room != null and is_instance_valid(run.room):
		_draw_rift(run.room)
	# boss bar
	var b := _boss()
	if b != null:
		var bb := _tex("boss_bar")
		var bw := 684.0
		var bp := Vector2((1280.0 - bw) * 0.5, 30)
		if bb != null:
			_canvas.draw_texture_rect(bb, Rect2(bp, Vector2(bw, 30)), false)
		var inner := Rect2(bp + Vector2(27, 5), Vector2(bw - 54, 20))
		var br := clampf(b.health.current / maxf(b.health.max_health, 0.001), 0.0, 1.0)
		_canvas.draw_rect(Rect2(inner.position, Vector2(inner.size.x * _boss_trail, inner.size.y)), Color(0.95, 0.85, 0.7, 0.45))
		_canvas.draw_rect(Rect2(inner.position, Vector2(inner.size.x * br, inner.size.y)), Color(0.62, 0.06, 0.1))
		_canvas.draw_rect(Rect2(inner.position, Vector2(inner.size.x * br, inner.size.y * 0.35)), Color(1, 0.5, 0.45, 0.25))
		_text(Vector2(640, 24), "%s  —  Phase %d" % [b.title, b.phase + 1], 20, UiTheme.GOLD, true)
		if b.kit != null:
			_text(Vector2(640, 78), AffixData.names(b.kit.powers), 15, Color(1.0, 0.75, 0.5), true)
