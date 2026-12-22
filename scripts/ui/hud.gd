class_name Hud
extends CanvasLayer
## In-game HUD: a health orb (left) and a power orb (right: the special's charge, or ammo) in bronze frames, an action bar
## between them (attack, special and dash slots with cooldown sweeps; weapon, floor, room and shards), the boss bar across
## the top and the worn relics top right. Art: art/ui/frame (tools/paint_ui.py).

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
var _ups: Label
var _ups_panel: PanelContainer
var _t: float = 0.0
var _hp_trail: float = 1.0
var _boss_trail: float = 1.0
var _sp_full: float = 0.01      ## the special's cooldown when it was last used, for the power orb's fill

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_hud)
	add_child(_canvas)
	_ups_panel = PanelContainer.new()
	_ups_panel.position = Vector2(1040, 8)
	_ups_panel.custom_minimum_size = Vector2(232, 0)
	_ups_panel.theme = UiTheme.get_theme()
	_ups_panel.add_theme_stylebox_override("panel", UiTheme.panel_box(28.0))
	add_child(_ups_panel)
	_ups = Label.new()
	_ups.add_theme_font_size_override("font_size", 14)
	_ups_panel.add_child(_ups)
	_ups_panel.visible = false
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
	var cd: float = player.weapons._special_cd
	if cd > _sp_full or cd <= 0.0:
		_sp_full = maxf(cd, 0.01)
	if rs != null:
		var names: Array[String] = []
		for s in RelicsData.SLOTS:
			if rs.relics.has(s):
				names.append(RelicsData.get_def(rs.relics[s] as String).name as String)
		_ups.text = "Relics\n" + "\n".join(names)
		_ups_panel.visible = not names.is_empty()
	else:
		_ups_panel.visible = false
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
		var c := p + Vector2(s, s) * 0.5
		var pts := PackedVector2Array([c])
		for i in 25:
			var a := -PI * 0.5 + TAU * cool * i / 24.0
			pts.append(c + Vector2(cos(a), sin(a)) * (s * 0.5 - 4.0))
		_canvas.draw_colored_polygon(pts, Color(0, 0, 0, 0.62))
	elif ready_glow:
		_canvas.draw_rect(Rect2(p + Vector2(3, 3), Vector2(s - 6, s - 6)), Color(1, 0.75, 0.35, 0.35 + 0.2 * sin(_t * 4.0)), false, 2.0)
	_text(p + Vector2(5, s - 5), key, 11, Color(1, 0.92, 0.7))

## The worn set's meter above the action bar, and its ultimate ([F]) or summons ([C]).
func _draw_set_meter() -> void:
	var fx := player.set_fx
	if fx == null or fx.active().is_empty():
		return
	var at := BAR_POS + Vector2(40, -30)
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

func _draw_hud() -> void:
	if player == null or not is_instance_valid(player):
		return
	var w := player.weapons
	# action bar
	var bar := _tex("action_bar")
	if bar != null:
		_canvas.draw_texture_rect(bar, Rect2(BAR_POS, Vector2(bar.get_width(), bar.get_height()) * BAR_K), false)
	var icon := WeaponArt.icon(w.weapon_id, w.form_index)
	var x0 := BAR_POS.x + 40.0
	var y0 := BAR_POS.y + 9.0
	var sp_cd: float = w._special_cd
	_slot(Vector2(x0, y0), "LMB", icon, "", 0.0, false)
	_slot(Vector2(x0 + 58, y0), "RMB", icon, "", sp_cd / _sp_full if sp_cd > 0.0 else 0.0, true)
	var dash_cd := player.dash_cooldown()
	_slot(Vector2(x0 + 116, y0), "SPACE", null, "»", player.dash_cooldown_left / dash_cd if player.dash_cooldown_left > 0.0 and dash_cd > 0.0 else 0.0, false)
	var tx := x0 + 186.0
	var rar: String = ["common", "common", "rare", "rare", "epic", "epic", "legendary", "legendary"][clampi(w.form_index, 0, 7)]
	_text(Vector2(tx, y0 + 19), "%s  (%s)" % [w.form_name(), w.def.get("family", "")], 17, RelicsData.RARITY_COLOR[rar])
	var line2: String
	if rs != null:
		line2 = "Floor %d/5  ·  Room %d/5      Shards %d" % [rs.floor_i + 1, rs.room_i + 1, rs.shards]
	else:
		line2 = "Shards %d      [E] interact" % (save.get("shards", 0) as int)
	_text(Vector2(tx, y0 + 43), line2, 15, UiTheme.INK)
	_draw_set_meter()
	# orbs
	var hr := clampf(player.health.current / maxf(player.health.max_health, 0.001), 0.0, 1.0)
	_orb(HP_C, hr, _hp_trail, "orb_health", "%d / %d" % [ceili(player.health.current), ceili(player.health.max_health)])
	if w.def.has("mag"):
		_orb(POW_C, float(w.ammo) / float(w.def.mag), 0.0, "orb_power", "RELOAD" if w.reload_left > 0.0 else ("[R] RELOAD" if w.ammo == 0 else "%d / %d" % [w.ammo, w.def.mag]))
	else:
		_orb(POW_C, 1.0 - (sp_cd / _sp_full if sp_cd > 0.0 else 0.0), 0.0, "orb_power", "READY" if sp_cd <= 0.0 else "%.1f s" % sp_cd)
	_text(HP_C + Vector2(0, -68), "LIFE", 12, Color(0.95, 0.75, 0.6), true)
	_text(POW_C + Vector2(0, -68), "AMMO" if w.def.has("mag") else "POWER", 12, Color(0.7, 0.8, 1.0), true)
	if w.frenzy > 0:   # claws: the berserker's hit streak
		_text(POW_C + Vector2(0, -86), "FRENZY %d" % w.frenzy, 14, Color(1.0, 0.3, 0.25).lerp(Color(1.0, 0.85, 0.3), float(w.frenzy) / float(w.def.frenzy.max)), true)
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
