class_name Hud
extends CanvasLayer
## In-game HUD: life (left) and Power (right, which skills spend) as orbs of moving light, one in the claws of a gargoyle, one between the
## wings of a hooded angel; a carved bar between them (four abilities, attack, potion and dash with cooldown sweeps; weapon, floor and shards
## above), the boss bar across the top (the rift's bar until the boss wakes) and the map top right. Art: art/ui/frame (tools/ui_from_paint.py).

const ORB_R := 56.0
const HP_C := Vector2(118, 638)
const POW_C := Vector2(1162, 638)
const BAR_POS := Vector2(372, 624)
const BAR_SIZE := Vector2(536, 90)
const HOLD: Dictionary = {"holder_l": Vector2(0.4855, 0.667), "holder_r": Vector2(0.4955, 0.4755)}   ## where in each sculpture its orb is
const ORB := """
shader_type canvas_item;
uniform float fill = 1.0;
uniform float trail = 0.0;
uniform vec4 deep : source_color;
uniform vec4 lit : source_color;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); if (r > 1.0) discard;
	float z = sqrt(max(1.0 - r * r, 0.0)); vec2 q = p / (0.5 + 0.5 * z); float t = TIME;
	float n = texture(noise, q * 0.22 + vec2(t * 0.021, -t * 0.034)).r * 0.65 + texture(noise, q * 0.5 + vec2(-t * 0.03, -t * 0.06) + 0.4).r * 0.45;
	float level = 1.0 - 2.0 * fill + (sin(p.x * 5.0 + t * 2.2) * 0.022 + sin(p.x * 9.0 - t * 3.1) * 0.012) * step(0.002, fill) * step(fill, 0.995);
	float wet = smoothstep(-0.012, 0.012, p.y - level);
	vec3 c = mix(deep.rgb, lit.rgb, smoothstep(0.35, 0.8, n)) * (0.28 + 0.95 * z);
	c += lit.rgb * smoothstep(0.85, 0.1, length(p - vec2(0.0, 0.62))) * 0.55 * (0.4 + n);                          // light gathers at the bottom
	c += (lit.rgb + 0.25) * smoothstep(0.075, 0.0, p.y - level) * wet * 0.75 * step(fill, 0.995);               // and along its surface
	vec3 glass = vec3(0.022, 0.018, 0.024) + lit.rgb * 0.05 * pow(r, 4.0);
	glass += vec3(0.75, 0.6, 0.5) * 0.35 * step(1.0 - 2.0 * trail, p.y);                                           // what was just lost
	vec3 o = mix(glass, c, wet);
	o += vec3(1.0, 0.94, 0.88) * (smoothstep(0.36, 0.0, length((p - vec2(-0.34, -0.5)) * vec2(1.0, 1.7))) * 0.5 + smoothstep(0.12, 0.0, length(p - vec2(-0.42, -0.42))) * 0.4);
	o += lit.rgb * smoothstep(0.7, 0.95, r) * smoothstep(-0.2, 0.9, p.y) * 0.35; o *= 1.0 - smoothstep(0.84, 1.0, r) * 0.75;
	COLOR = vec4(o, smoothstep(1.0, 0.975, r));
}
"""

var player: Player
var rs: RunState
var save: Dictionary = {}
var run: RunController
var _canvas: Control
var _back: Control                 ## what the orbs lie in: sculptures and the bar
var _orbs: Array[ShaderMaterial] = []
var _t: float = 0.0
var _hp_trail: float = 1.0
var _boss_trail: float = 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_back = Control.new()
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_back.draw.connect(_draw_back)
	add_child(_back)
	var sh := Shader.new()
	sh.code = ORB
	for o in [[HP_C, Color(0.2, 0.0, 0.005), Color(0.95, 0.05, 0.03)], [POW_C, Color(0.0, 0.02, 0.2), Color(0.1, 0.35, 1.0)]]:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("deep", o[1])
		m.set_shader_parameter("lit", o[2])
		m.set_shader_parameter("noise", Spells.noise())
		var r := ColorRect.new()
		r.material = m
		r.size = Vector2.ONE * ORB_R * 2.0
		r.position = (o[0] as Vector2) - r.size * 0.5
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		_orbs.append(m)
	_canvas = Control.new()
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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

func _text(pos: Vector2, s: String, size: int, col: Color, center: bool = false, grand: bool = false) -> void:
	var f := UiTheme.display() if grand else UiTheme.get_theme().default_font
	var x := pos.x - (f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5 if center else 0.0)
	_canvas.draw_string_outline(f, Vector2(x, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, 0.9))
	_canvas.draw_string(f, Vector2(x, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _draw_back() -> void:
	for h in HOLD:
		var tex := _tex(h)
		if tex == null: continue
		var z := Vector2(256.0, 256.0 * tex.get_height() / tex.get_width())
		_back.draw_texture_rect(tex, Rect2((HP_C if h == "holder_l" else POW_C) - z * (HOLD[h] as Vector2), z), false)
	_back.draw_style_box(_frame(0.27), Rect2(BAR_POS, BAR_SIZE))

static var _frames: Dictionary = {}
## The carved frame, k: how thick; clear: what is behind it shows through.
static func _frame(k: float, clear: float = 1.0) -> FrameBox:
	var key := "%.2f %.2f" % [k, clear]
	if not _frames.has(key):
		var f := UiTheme.panel_box(0.0, true) as FrameBox
		f.k = k
		if clear < 1.0:
			f.fill = null
			f.under = Color(0.02, 0.015, 0.02, clear)
		_frames[key] = f
	return _frames[key]

## An orb of moving light filled to `ratio`; `trail` shows recent loss as a pale band.
func _orb(i: int, ratio: float, trail: float, label: String) -> void:
	var c := HP_C if i == 0 else POW_C
	_orbs[i].set_shader_parameter("fill", ratio)
	_orbs[i].set_shader_parameter("trail", trail)
	var ring := _tex("ring")
	if ring != null:
		var z := ring.get_size() * (ORB_R + 3.0) / 153.0
		_canvas.draw_texture_rect(ring, Rect2(c - z * 0.5, z), false)
	_text(c + Vector2(0, 6), label, 16, Color(1, 0.95, 0.88), true, true)

## A skill slot with its key, an icon (or glyph) and a dark sweep over the part still cooling down.
## The dark wedge of a cooldown. Never quite empty or whole: there its ends meet and it cannot be filled.
static func sweep(c: Vector2, r: float, cool: float) -> PackedVector2Array:
	var pts := PackedVector2Array([c])
	for i in 25:
		var a := -PI * 0.5 + TAU * clampf(cool, 0.005, 0.995) * i / 24.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts

## The weapon as it lies in its painting on the altar: the picture of a plain blow.
static var _blows: Dictionary = {}
static func _blow(id: String) -> Texture2D:
	if not _blows.has(id):
		var all := WeaponArt.scene(id)
		var a := AtlasTexture.new()
		a.atlas = all
		if all != null: a.region = Rect2(all.get_width() * 0.09, all.get_height() * 0.04, all.get_height() * 0.92, all.get_height() * 0.92)
		_blows[id] = a if all != null else WeaponArt.icon(id, 0)
	return _blows[id]

const SOCKET := 62.0
func _slot(p: Vector2, key: String, icon: Texture2D, glyph: String, cool: float, ready_glow: bool) -> void:
	var s := SOCKET
	var whole := Rect2(p, Vector2(s, s))
	_canvas.draw_rect(whole.grow(-7.0), Color(0.045, 0.035, 0.04))
	if icon != null:
		var isz := icon.get_size() * (s - 15.0) / maxf(icon.get_width(), icon.get_height())
		_canvas.draw_texture_rect(icon, Rect2(p + (Vector2(s, s) - isz) * 0.5, isz), false)
	elif glyph != "":
		_text(p + Vector2(s * 0.5, s * 0.5 + 9), glyph, 28, Color(0.85, 0.9, 1.0), true)
	if cool > 0.0:
		_canvas.draw_colored_polygon(sweep(p + Vector2(s, s) * 0.5, s * 0.5 - 7.0, cool), Color(0, 0, 0, 0.66))
	elif ready_glow:
		_canvas.draw_rect(whole.grow(-8.0), Color(1, 0.75, 0.35, 0.35 + 0.2 * sin(_t * 4.0)), false, 2.0)
	var rim := _tex("rim")
	if rim != null: _canvas.draw_texture_rect(rim, whole, false)
	var f := UiTheme.display()
	var w := maxf(f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8.0, 18.0)       # its key on a little plate over the lower rim
	var plate := Rect2(p.x + s * 0.5 - w * 0.5, p.y + s - 11.0, w, 14.0)
	_canvas.draw_rect(plate, Color(0.06, 0.04, 0.035))
	_canvas.draw_rect(plate, Color(0.62, 0.47, 0.24), false, 1.0)
	_canvas.draw_string(f, plate.position + Vector2((w - f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x) * 0.5, 11.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.9, 0.66))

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
const MAP := Rect2(1036, 20, 226, 108)
func _draw_rift(rm: Room) -> void:
	var c: Color = rm.fd.accent
	if rm.state == "hunt":
		var inner := Rect2(384, 34, 512, 15)
		_canvas.draw_style_box(_frame(0.13), inner.grow(7.0))
		var gold := Color(0.95, 0.62, 0.18) if not rm.full else Color(1.0, 0.8, 0.35).lerp(Color.WHITE, 0.25 + 0.25 * sin(_t * 5.0))
		_rift_shown = lerpf(_rift_shown, rm.progress, 0.12)
		UiTheme.bar(_canvas, inner, _rift_shown, gold)
		_text(Vector2(640, 21), rm.fd.name as String, 17, UiTheme.GOLD, true, true)
		_text(Vector2(640, 72), "The seal is broken: %s waits" % BossesData.get_def(rm.def.boss as String).name if rm.full else "%d%%" % int(rm.progress * 100.0), 16, Color(1.0, 0.55, 0.4) if rm.full else UiTheme.INK, true)
	# map
	_canvas.draw_style_box(_frame(0.2, 0.66), MAP.grow(9.0))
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
		_canvas.draw_style_box(_frame(0.14, 0.8), Rect2(424, 498, 432, 44))
		_text(Vector2(640, 526), "Click, or [G]:  " + (near.label as String), 17, Color(1, 0.95, 0.7), true)

var _rift_shown: float = 0.0
## Slaughter: the count, growing redder and larger, over the time left to keep it alive.
func _draw_streak() -> void:
	if run == null or run.streak < 5:
		return
	var n := run.streak
	var c := Color(0.85, 0.75, 0.6).lerp(Color(1.0, 0.12, 0.06), clampf(n / 40.0, 0.0, 1.0))
	var beat := maxf(run.streak_t / RunController.STREAK_S - 0.85, 0.0) * 60.0   # jumps with each kill
	_text(Vector2(1180, 300), str(n), 40 + mini(n / 4, 16) + int(beat), c, true, true)
	_text(Vector2(1180, 326), "SLAUGHTER" if n >= RunController.STREAK_MIN else "KILLS", 16, c, true, true)
	_canvas.draw_rect(Rect2(1120, 334, 120, 4), Color(0, 0, 0, 0.6))
	_canvas.draw_rect(Rect2(1120, 334, 120.0 * clampf(run.streak_t / RunController.STREAK_S, 0.0, 1.0), 4), c)


func _draw_hud() -> void:
	if player == null or not is_instance_valid(player):
		return
	var w := player.weapons
	var icon := _blow(w.weapon_id)
	var step := SOCKET + 5.0
	var x0 := 640.0 - 7 * step * 0.5 + 2.5
	var y0 := BAR_POS.y + 12.0
	var sk := player.skills
	for i in SkillsData.BAR:   # the four abilities: dark while cooling, blue-grey while Power is short
		var s := sk.def(i)
		var at := Vector2(x0 + i * step, y0)
		if s.is_empty():
			_slot(at, "QWER"[i], null, "", 0.0, false)
			continue
		var why := sk.missing(i)
		_slot(at, "QWER"[i], WeaponArt.skill_icon(s.id as String), "", (sk.cd.get(s.id, 0.0) as float) / maxf(sk.cooldown(i), 0.01), why == "")
		if player.legend.hour() != "" and s.has("el"):   # the mantle turns: each ability shows its element, the one of the hour is lit
			var ec: Color = SkillsData.EL_COL[s.el]
			_canvas.draw_circle(at + Vector2(52, 10), 6.0, Color(0, 0, 0, 0.8))
			_canvas.draw_circle(at + Vector2(52, 10), 4.5, ec)
			if s.el == player.legend.hour():
				_canvas.draw_rect(Rect2(at + Vector2(7, 7), Vector2(48, 48)), Color(ec.r, ec.g, ec.b, 0.75 + 0.25 * sin(_t * 8.0)), false, 3.0)
		if why == "power":
			_canvas.draw_rect(Rect2(at + Vector2(8, 8), Vector2(46, 46)), Color(0.05, 0.08, 0.25, 0.62))
	var mag := w.def.has("mag")
	_slot(Vector2(x0 + 4 * step, y0), "%d/%d" % [w.ammo, w.def.mag] if mag else "LMB", icon, "", w.reload_left / (w.def.reload as float) if mag and w.reload_left > 0.0 else 0.0, false)
	_slot(Vector2(x0 + 5 * step, y0), "D", _tex("potion"), "", player.potion_cd / player.potion_cooldown(), player.health.current < player.health.max_health * 0.5)
	var dash_cd := player.dash_cooldown()
	_slot(Vector2(x0 + 6 * step, y0), "SPACE", null, "»", player.dash_cooldown_left / dash_cd if player.dash_cooldown_left > 0.0 and dash_cd > 0.0 else 0.0, false)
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
	_orb(0, hr, _hp_trail, "%d / %d" % [ceili(player.health.current), ceili(player.health.max_health)])
	if player.health.ward >= 1.0:   # a ward: a golden rim that shrinks as it is spent, and what is left of it
		var wk := clampf(player.health.ward / player.health.max_health, 0.03, 1.0)
		_canvas.draw_arc(HP_C, ORB_R + 5.0, PI * 0.5 - PI * wk, PI * 0.5 + PI * wk, 48, Color(1.0, 0.82, 0.35, 0.9), 6.0)
		_text(HP_C + Vector2(0, 24), "+%d" % ceili(player.health.ward), 14, Color(1.0, 0.85, 0.45), true)
	_orb(1, w.power / WeaponController.POWER_MAX, 0.0, "%d" % int(w.power))
	if w.reload_left > 0.0 or mag and w.ammo == 0:
		_text(POW_C + Vector2(0, 26), "RELOADING" if w.reload_left > 0.0 else "[X] RELOAD", 12, Color(0.8, 0.88, 1.0), true, true)
	if w.frenzy > 0:   # claws: the berserker's hit streak
		_text(POW_C + Vector2(0, -132), "FRENZY %d" % w.frenzy, 14, Color(1.0, 0.3, 0.25).lerp(Color(1.0, 0.85, 0.3), float(w.frenzy) / float(w.def.frenzy.max)), true)
	if run != null and run.room != null and is_instance_valid(run.room):
		_draw_rift(run.room)
	# boss bar
	var b := _boss()
	if b != null:
		var inner := Rect2(332, 60, 616, 18)
		_canvas.draw_style_box(_frame(0.17), inner.grow(9.0))
		var br := clampf(b.health.current / maxf(b.health.max_health, 0.001), 0.0, 1.0)
		UiTheme.bar(_canvas, inner, _boss_trail, Color(0.75, 0.62, 0.5))
		var q := Rect2(inner.position, Vector2(inner.size.x * br, inner.size.y))
		_canvas.draw_polygon(PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]), PackedColorArray([Color(1.0, 0.16, 0.1), Color(1.0, 0.16, 0.1), Color(0.3, 0.0, 0.02), Color(0.3, 0.0, 0.02)]))
		_canvas.draw_line(q.position + Vector2(0, 3), Vector2(q.end.x, q.position.y + 3), Color(1, 0.8, 0.7, 0.4), 1.5)
		var skull := _tex("skull")       # over its middle the horned skull; under it his name, and a stone for each phase he is in
		if skull != null:
			var z := Vector2(102.0, 102.0 * skull.get_height() / skull.get_width())
			_canvas.draw_texture_rect(skull, Rect2(Vector2(640.0 - z.x * 0.5, 76.0 - z.y), z), false)
		_text(Vector2(640, 108), b.title, 20, UiTheme.GOLD, true, true)
		for i in b.phase + 1: _canvas.draw_texture_rect(UiTheme.gem(Color(0.95, 0.1, 0.07)), Rect2(640.0 - (b.phase + 1) * 9.0 + i * 18.0, 113, 16, 16), false)
		if b.kit != null:
			_text(Vector2(640, 146), AffixData.names(b.kit.powers), 15, Color(1.0, 0.75, 0.5), true)
