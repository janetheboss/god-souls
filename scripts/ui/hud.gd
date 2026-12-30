class_name Hud
extends CanvasLayer
## In-game HUD: life (left) and Power (right, which skills spend) as orbs of moving light, one in the claws of a gargoyle, one between the
## wings of a hooded angel; a carved bar between them (four abilities, attack, potion and the class's dash with cooldown sweeps; weapon, floor and shards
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
var _fuel: Dictionary = {}
var _said: Array = []              ## [words, when]: news he should read, under the top of the screen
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
	_feed.clear()
	if run != null: run.picked.connect(func(it: Dictionary) -> void:
		var sid: String = RelicsData.get_def(it.id as String).set      # how much of its set he would have with it
		var many: int = run_ctrl.save_ref.items.values().filter(func(o: Dictionary) -> bool: return o.id == it.id).size() if run_ctrl.save_ref != null else 1
		_feed.append([it, _t, ("" if many < 2 else "  (you have %d)" % many) + ("" if sid == "" else "  %d/%d" % [mini(RelicsData.set_count(run_ctrl.rs.seen(), sid) + int(not run_ctrl.rs.relics.values().has(it.id)), RelicsData.set_size(sid)), RelicsData.set_size(sid)])]))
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
	if _t - _drawn < 0.045: return      # twenty times a second: all of it anew with every picture was the dearest thing on the screen
	_drawn = _t
	_canvas.queue_redraw()
var _drawn: float = -1.0

var _feed: Array = []       ## what he picked up lately: [the item, when, how much of its set]
const FEED_S := 5.0
## To the right over the orb: the newest lowest, each fading after a while.
func _draw_feed() -> void:
	while not _feed.is_empty() and _t - (_feed[0][1] as float) > FEED_S or _feed.size() > 8: _feed.pop_front()
	if not _feed.is_empty(): _text(Vector2(1185, 520.0 - 24.0 * _feed.size()), "In your bag", 14, Color(0.8, 0.74, 0.64), true)
	for i in _feed.size():
		var it: Dictionary = _feed[_feed.size() - 1 - i][0]
		var c := Color(ItemData.RANK_COLOR[ItemData.rank_of(it)] if ItemData.rank_of(it) > 0 else ItemData.color(it), clampf((FEED_S - _t + (_feed[_feed.size() - 1 - i][1] as float)) / 0.8, 0.0, 1.0))
		var says := (ItemData.RANKS[ItemData.rank_of(it)].name as String) + " " if ItemData.rank_of(it) > 0 else ""
		says += ItemData.title(it) + (_feed[_feed.size() - 1 - i][2] as String)
		var f := UiTheme.get_theme().default_font
		var at := Vector2(1236.0 - f.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, 520.0 - 24.0 * i)
		_canvas.draw_string_outline(f, at, says, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, 0.9 * c.a))
		_canvas.draw_string(f, at, says, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, c)
		var ic := WeaponArt.relic_icon(it.id as String)
		if ic != null: _canvas.draw_texture_rect(ic, Rect2(1241.0, at.y - 17.0, 23, 23), false, Color(1, 1, 1, c.a))

func say(words: String) -> void:
	_said.append([words, _t])
	if _said.size() > 4: _said.pop_front()

const SAID_S := 7.0
func _draw_said() -> void:
	while not _said.is_empty() and _t - (_said[0][1] as float) > SAID_S: _said.pop_front()
	for i in _said.size(): _text(Vector2(640, 176 + 24 * i), _said[i][0], 17, Color(1.0, 0.9, 0.68, clampf((SAID_S - _t + (_said[i][1] as float)) / 0.8, 0.0, 1.0)), true)

# --- drawing -------------------------------------------------------------------------------------------------------
func _tex(name: String) -> Texture2D:
	return WeaponArt._load("res://art/ui/frame/%s.png" % name)

func _text(pos: Vector2, s: String, size: int, col: Color, center: bool = false, grand: bool = false) -> void:
	var f := UiTheme.display() if grand else UiTheme.get_theme().default_font
	size = Looks.signs(size)
	var x := pos.x - (f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5 if center else 0.0)
	_canvas.draw_string_outline(f, Vector2(x, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, 0.9 * col.a))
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

## A slot with its key (an action, or any words), an icon (or glyph) and a dark sweep over the part still cooling down.
## The dark wedge of a cooldown. Never quite empty or whole: there its ends meet and it cannot be filled.
static func sweep(c: Vector2, r: float, cool: float) -> PackedVector2Array:
	var pts := PackedVector2Array([c])
	for i in 25:
		var a := -PI * 0.5 + TAU * clampf(cool, 0.005, 0.995) * i / 24.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts

## A stack he has, as a little picture: round it the time it still stays, on it how many.
func _stack(at: Vector2, c: Array) -> void:
	var col: Color = c[1]
	var r := Rect2(at - Vector2(22, 22), Vector2(44, 44))
	_canvas.draw_rect(r.grow(3.0), Color(0, 0, 0, 0.75))
	var icon := WeaponArt.tree_icon(c[4] as String) if (c[4] as String).begins_with("stat_") else WeaponArt.relic_icon(c[4] as String)
	if icon != null: _canvas.draw_texture_rect(icon, r, false, Color.WHITE if c[3] else Color(0.4, 0.38, 0.42))
	var long := (c[2] as float) * 4.0      # its four sides run out one after the other
	var p := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in 4:
		_canvas.draw_line(p[i], p[i + 1], col.darkened(0.7), 3.0)
		if long > i: _canvas.draw_line(p[i], (p[i] as Vector2).lerp(p[i + 1], minf(long - i, 1.0)), col, 3.0)
	_text(at + Vector2(0, 21), c[5] as String, 14 if (c[5] as String).length() > 3 else 20, Color.WHITE.lerp(col, 0.25), true, true)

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
	if rim != null: _canvas.draw_texture_rect(rim, whole.grow(4.0), false)
	if player.pilot.pad and InputSetup.button(key) != "":
		PadSign.draw(_canvas, key, p + Vector2(s * 0.5, s - 1.0), 11.0)
		return
	key = InputSetup.key_word(key)
	var f := UiTheme.display()
	var w := maxf(f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8.0, 18.0)       # its key on a little plate over the lower rim
	var plate := Rect2(p.x + s * 0.5 - w * 0.5, p.y + s - 8.0, w, 14.0)
	_canvas.draw_rect(plate, Color(0.06, 0.04, 0.035))
	_canvas.draw_rect(plate, Color(0.62, 0.47, 0.24), false, 1.0)
	_canvas.draw_string(f, plate.position + Vector2((w - f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x) * 0.5, 11.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.9, 0.66))

## The rift: its bar across the top while hunting, where to go once it is full, the map so far, and what E would do.
const MAP := Rect2(1036, 20, 226, 108)
func _draw_rift(rm: Room) -> void:
	var c: Color = rm.fd.accent
	if rm.state in ["hunt", "rising"]:
		var inner := Rect2(384, 34, 512, 15)
		_canvas.draw_style_box(_frame(0.13), inner.grow(7.0))
		var gold := Color(0.95, 0.62, 0.18) if not rm.full else Color(1.0, 0.8, 0.35).lerp(Color.WHITE, 0.25 + 0.25 * sin(_t * 5.0))
		_rift_shown = lerpf(_rift_shown, rm.progress, 0.12)
		UiTheme.bar(_canvas, inner, _rift_shown, gold)
		_text(Vector2(640, 21), rm.fd.name as String, 17, UiTheme.GOLD, true, true)
		_text(Vector2(640, 72), "%s is coming" % BossesData.get_def(rm.def.boss as String).name if rm.full else "%d%%" % int(rm.progress * 100.0), 16, Color(1.0, 0.55, 0.4) if rm.full else UiTheme.INK, true)
	if rs != null and rs.level > 0: _draw_clock(rm)
	if rs != null: _draw_tasks()
	# map
	_canvas.draw_style_box(_frame(0.2, 0.66), MAP.grow(9.0))
	var k := minf(MAP.size.x / rm.map.w, MAP.size.y / rm.map.rows)
	var o := MAP.position + (MAP.size - Vector2(rm.map.w, rm.map.rows) * k) * 0.5
	_canvas.draw_texture_rect_region(rm.fog_tex, Rect2(o, Vector2(rm.map.w, rm.map.rows) * k), Rect2(0, 0, rm.map.w, rm.map.rows))
	var dot := func(p: Vector2, r: float, col: Color) -> void: if p.y < rm.map.rows * RiftMap.CELL: _canvas.draw_circle(o + p / RiftMap.CELL * k, r, col)
	for e in rm.enemies:
		if is_instance_valid(e) and e.elite and not e.asleep:
			dot.call(e.global_position, 2.5, Color(1.0, 0.8, 0.3) if e.kind == "leader" else Color(0.45, 0.7, 1.0))
	for t in rm.things:
		if t.has("sign"):   # the Burning Tree is on the map from the start: a gold star that beats
			var m: Vector2 = o + (t.pos as Vector2) / RiftMap.CELL * k
			var big := 5.5 + 1.2 * sin(_t * 4.0)
			for q in 2:
				_canvas.draw_set_transform(m, PI * 0.25 * q, Vector2.ONE)
				_canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, -big), Vector2(big * 0.24, 0), Vector2(0, big), Vector2(-big * 0.24, 0)]), Auras.HOLY)
				_canvas.draw_colored_polygon(PackedVector2Array([Vector2(-big, 0), Vector2(0, -big * 0.24), Vector2(big, 0), Vector2(0, big * 0.24)]), Auras.HOLY)
			_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		elif rm.fog.get_pixelv(rm.map.cell_of(t.pos as Vector2)).a > 0.0:
			if t.has("way") or t.has("back"): dot.call(t.pos, 3.6 + 0.8 * sin(_t * 5.0), Color(0.6, 0.8, 1.0) if t.has("way") else Color(0.95, 0.78, 0.45))
			else: dot.call(t.pos, 2.5, Color(0.6, 1.0, 0.7))
	var goal := rm.portal
	if rm.state == "cleared": dot.call(goal, 4.0 + sin(_t * 5.0), Color(0.6, 0.8, 1.0))
	for h in rm.heroes:
		dot.call(h.global_position, 3.5, Color.BLACK)
		dot.call(h.global_position, 2.5, Color.WHITE if h == player else ClassData.get_def(h.weapons.cls).color as Color)
	if (rm.state == "cleared" or not rm.way.is_empty() and rm.empty()) and goal.distance_to(player.global_position) > 640.0:   # an arrow at the screen's edge
		var d := (goal - player.global_position).normalized()
		var p := Vector2(640, 350) + d * Vector2(300, 220)
		var sd := d.orthogonal()
		_canvas.draw_colored_polygon(PackedVector2Array([p + d * 20.0, p - d * 10.0 + sd * 13.0, p - d * 3.0, p - d * 10.0 - sd * 13.0]), Color(c.r, c.g, c.b, 0.65 + 0.3 * sin(_t * 5.0)))
	var near := rm.near_thing()
	if not near.is_empty():
		var sid: String = RelicsData.get_def(near.get("id", "") as String).get("set", "")
		var count := ""
		if sid != "":      # how much of its set he would have with it
			var with := rs.seen().duplicate()
			if not with.values().has(near.id): with["this"] = near.id
			count = "  %d/%d" % [mini(RelicsData.set_count(with, sid), RelicsData.set_size(sid)), RelicsData.set_size(sid)]
		var says := ("Click, or [%s]:  " % InputSetup.word("interact") if not player.pilot.pad else "") + (near.label as String) + count
		var wide := maxf(432.0, UiTheme.get_theme().default_font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 64.0)      # the plate is as wide as what it says
		_canvas.draw_style_box(_frame(0.14, 0.8), Rect2(640.0 - wide * 0.5, 498, wide, 44))
		_text(Vector2(640 + (18 if player.pilot.pad else 0), 526), says, 17, Color(1, 0.95, 0.7), true)
		if player.pilot.pad: PadSign.draw(_canvas, "interact", Vector2(662.0 - wide * 0.5, 520), 12.0)

## Under the map: his bet with the demon, and the curse he has woken: what for, how far, and how long still.
func _draw_tasks() -> void:
	var y := 196.0 if rs.level > 0 else 141.0
	var all := []
	if rs.bet.has("id"):
		var b := rs.bet
		var d: Dictionary = BetsData.BETS[b.id]
		all.append([d.name, "%d of %d" % [b.have, d.need] if d.has("need") else {"stand": "Do not fall", "thirst": "Do not drink"}.get(b.id, ""), (b.left as float) / (d.sec as float) if d.has("sec") else -1.0, b.left, UiTheme.GOLD])
	if not run.curse.is_empty(): all.append(["The cursed chest", "%d of %d" % [run.curse.have, run.curse.need], (run.curse.left as float) / RunController.CURSE_S, run.curse.left, Color(1.0, 0.4, 0.3)])
	for q in all:
		_canvas.draw_style_box(_frame(0.2, 0.66), Rect2(1027, y, 244, 52))
		_text(Vector2(1046, y + 20), q[0], 15, q[4])
		_text(Vector2(1046, y + 38), q[1], 14, UiTheme.INK)
		if q[2] >= 0.0:
			_text(Vector2(1238, y + 30), "%d" % ceili(maxf(q[3], 0.0)), 22, Color(1.0, 0.3, 0.2) if q[3] < 10.0 else UiTheme.INK, true, true)
			_canvas.draw_rect(Rect2(1040, y + 44, 218, 3), Color(0, 0, 0, 0.75))
			_canvas.draw_rect(Rect2(1040, y + 44, 218.0 * clampf(q[2], 0.0, 1.0), 3), q[4])
		y += 58.0

## A keystone rift's clock, under the map: what is left of its time; and on the line below it the time gone (the fill) against how full the bar is (the stone).
func _draw_clock(rm: Room) -> void:
	var left := RiftData.TIME - rs.clock
	var gone := clampf(rs.clock / RiftData.TIME, 0.0, 1.0)
	var done := 1.0 if rm.state == "cleared" else rm.progress * 0.85      # the guardian is the rest
	var c := UiTheme.GOLD if done >= gone else Color(1.0, 0.6, 0.3)
	if left <= 0.0: c = Color(0.75, 0.45, 0.4)
	elif left < 60.0: c = Color(1.0, 0.22, 0.15).lerp(Color.WHITE, 0.25 + 0.25 * sin(_t * 8.0))
	elif rm.state == "cleared": c = UiTheme.INK
	_canvas.draw_style_box(_frame(0.2, 0.66), Rect2(1027, 141, 244, 46))
	_text(Vector2(1149, 166), RiftData.says_time(left) if left > 0.0 else "Too late", 22, c, true, true)
	var line := Rect2(1044, 174, 210, 4)
	_canvas.draw_rect(line.grow(1.0), Color(0, 0, 0, 0.75))
	_canvas.draw_rect(Rect2(line.position, Vector2(line.size.x * gone, line.size.y)), c.darkened(0.25))
	if rs.goal > 0.0: _canvas.draw_rect(Rect2(line.position.x + line.size.x * rs.goal / RiftData.TIME - 1.0, line.position.y - 5.0, 2.0, 14.0), UiTheme.GOLD if rs.clock < rs.goal else Color(0.5, 0.42, 0.3))      # his best time here
	var at := Vector2(line.position.x + line.size.x * done, line.get_center().y)
	for q in [[7.0, Color.BLACK], [5.0, Color(0.55, 0.9, 1.0)]]: _canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -q[0]), at + Vector2(q[0] * 0.7, 0), at + Vector2(0, q[0]), at + Vector2(-q[0] * 0.7, 0)]), q[1])

## Who plays with him, down the left side: face, life, resource, the four spells, the dash and the potion, dark while they cool down.
func _draw_mates() -> void:
	var y := 20.0
	for p in Player.here:
		if p == player or p.skills == null: continue
		var c: Color = ClassData.get_def(p.weapons.cls).color
		var box := Rect2(18, y, 226, 72)
		_canvas.draw_style_box(_frame(0.14, 0.74), box.grow(5.0))
		var face := WeaponArt.face(p.weapons.cls)
		var fallen := p.health.is_dead()
		if face != null: _canvas.draw_texture_rect_region(face, Rect2(box.position + Vector2(3, 3), Vector2(54, 66)), Rect2(face.get_width() * 0.2, 0, face.get_width() * 0.6, face.get_width() * 0.733), Color(0.4, 0.3, 0.3) if fallen else Color.WHITE)
		_canvas.draw_rect(Rect2(box.position + Vector2(3, 3), Vector2(54, 66)), c, false, 1.5)
		var f := UiTheme.display()
		_canvas.draw_string(f, box.position + Vector2(64, 15), ("Fallen: " if fallen else "") + (p.called if p.called != "" else ClassData.get_def(p.weapons.cls).name as String).left(20), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.45, 0.35) if fallen else c.lerp(Color.WHITE, 0.25))
		UiTheme.bar(_canvas, Rect2(box.position + Vector2(64, 21), Vector2(156, 10)), clampf(p.health.current / maxf(p.health.max_health, 0.001), 0.0, 1.0), Color(0.85, 0.08, 0.06))
		UiTheme.bar(_canvas, Rect2(box.position + Vector2(64, 34), Vector2(156, 6)), p.weapons.power / WeaponController.POWER_MAX, p.weapons.fuel.col if p.weapons.fuel.name != "Power" else Color(0.2, 0.45, 1.0))
		for i in SkillsData.BAR + 2:
			var at := Rect2(box.position + Vector2(64 + i * 26.6, 45), Vector2(23, 23))
			var s := p.skills.def(i) if i <= SkillsData.BAR else {}
			var icon := WeaponArt.tree_icon("potion") if i > SkillsData.BAR else (WeaponArt.skill_icon(s.id as String) if not s.is_empty() else null)
			if icon != null: _canvas.draw_texture_rect(icon, at, false)
			var cool := p.potion_cd / p.potion_cooldown() if i > SkillsData.BAR else ((p.skills.cd.get(s.id, 0.0) as float) / maxf(p.skills.cooldown(i), 0.01) if not s.is_empty() and p.skills.charges(i) < 1 else 0.0)
			if cool > 0.0: _canvas.draw_rect(Rect2(at.position, Vector2(23, 23.0 * clampf(cool, 0.0, 1.0))), Color(0, 0, 0, 0.7))
			_canvas.draw_rect(at, Color(0.5, 0.4, 0.25), false, 1.0)
		y += 88.0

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
	var icon := WeaponArt.blow_icon(w.weapon_id if w.form == "" else "claws")
	var step := SOCKET + 8.0
	var x0 := 640.0 - 7 * step * 0.5 + 4.0
	var y0 := BAR_POS.y + 12.0
	var sk := player.skills
	for i in SkillsData.BAR + 1:   # the four abilities and, last of all, his dash: dark while cooling, blue-grey while Power is short
		var s := sk.def(i)
		var key := "skill_%d" % (i + 1) if i < SkillsData.BAR else "dash"
		var at := Vector2(x0 + (i if i < SkillsData.BAR else 6) * step, y0)
		if s.is_empty():
			_slot(at, key, null, "", 0.0, false)
			continue
		var why := sk.missing(i)
		_slot(at, key, WeaponArt.skill_icon(s.id as String), "", minf((sk.cd.get(s.id, 0.0) as float) / maxf(sk.cooldown(i), 0.01) - (sk.most(i) - 1), 1.0) if sk.charges(i) < 1 else 0.0, why == "")
		if sk._gratis.has(s.id): _canvas.draw_rect(Rect2(at + Vector2(6, 6), Vector2(50, 50)), Color(1.0, 0.95, 0.6, 0.7 + 0.3 * sin(_t * 12.0)), false, 3.0)      # ready, and for nothing
		if sk.most(i) > 1: _text(at + Vector2(48, 20), str(sk.charges(i)), 16, Color(1, 0.95, 0.75), true)
		if player.legend.hour() != "" and s.has("el"):   # the mantle turns: each ability shows its element, the one of the hour is lit
			var ec: Color = SkillsData.EL_COL[s.el]
			_canvas.draw_circle(at + Vector2(52, 10), 6.0, Color(0, 0, 0, 0.8))
			_canvas.draw_circle(at + Vector2(52, 10), 4.5, ec)
			if s.el == player.legend.hour():
				_canvas.draw_rect(Rect2(at + Vector2(7, 7), Vector2(48, 48)), Color(ec.r, ec.g, ec.b, 0.75 + 0.25 * sin(_t * 8.0)), false, 3.0)
		if why == "power":
			_canvas.draw_rect(Rect2(at + Vector2(8, 8), Vector2(46, 46)), Color(0.05, 0.08, 0.25, 0.62))
	var mag := w.def.has("mag")
	_slot(Vector2(x0 + 4 * step, y0), "%d/%d" % [w.ammo, w.def.mag] if mag else "attack", icon, "", w.reload_left / (w.def.reload as float) if mag and w.reload_left > 0.0 else 0.0, false)
	_slot(Vector2(x0 + 5 * step, y0), "potion", WeaponArt.tree_icon("potion"), "", player.potion_cd / player.potion_cooldown(), player.health.current < player.health.max_health * 0.5)
	var relic: String = rs.relics.get("weapon", "") if rs != null else ""
	var rc: Color = RelicsData.RARITY_COLOR[RelicsData.get_def(relic).rarity] if relic != "" else Color(0.85, 0.85, 0.9)
	var line2: String
	if rs != null:
		line2 = "%s  ·  Floor %d/%d%s" % ["Keystone rift %d" % rs.level if rs.level > 0 else "Rift, %s" % TierData.NAMES[rs.tier], rs.floor_i + 1, RiftData.FLOORS, "" if rs.falls == 0 else "  ·  Falls %d" % rs.falls]
		if not rs.terms.is_empty():
			line2 += "  ·  " + WagerData.names(rs.terms)
	else:
		line2 = "Shards %d" % (save.get("shards", 0) as int)
	_text(Vector2(640, BAR_POS.y - 6), "%s  ·  %s" % [("%s, %s" % [ClassData.get_def(w.cls).name, ClassData.FORMS[w.form].name]) if w.form != "" else ClassData.get_def(w.cls).name, line2], 14, rc, true)
	var cx := 0.0
	for c in player.legend.clocks():   # powers that keep time: a ring running down (or filling), lit while it is upon him
		var cc: Color = c[1]
		var cp := Vector2(BAR_POS.x + 20.0 + cx, BAR_POS.y - 62.0)
		if c.size() > 4:      # a stack: its picture, how many there are, and how long they stay
			_stack(cp + Vector2(8, -6), c)
			cx += 62.0
			continue
		_canvas.draw_circle(cp, 13.0, Color(0, 0, 0, 0.7))
		_canvas.draw_circle(cp, 7.0, cc if c[3] else cc.darkened(0.7))
		_canvas.draw_arc(cp, 11.0, -PI * 0.5, -PI * 0.5 + TAU * (c[2] as float), 28, cc if c[3] else cc.darkened(0.4), 3.0)
		_text(cp + Vector2(19, 5), c[0] as String, 14, cc.lightened(0.3) if c[3] else Color(0.6, 0.56, 0.6))
		cx += 150.0
	_draw_streak()
	_draw_feed()
	_draw_mates()
	_draw_said()
	# orbs
	var hr := clampf(player.health.current / maxf(player.health.max_health, 0.001), 0.0, 1.0)
	_orb(0, hr, _hp_trail, "%d / %d" % [ceili(player.health.current), ceili(player.health.max_health)])
	if player.health.ward >= 1.0:   # a ward: a golden rim that shrinks as it is spent, and what is left of it
		var wk := clampf(player.health.ward / player.health.max_health, 0.03, 1.0)
		_canvas.draw_arc(HP_C, ORB_R + 5.0, PI * 0.5 - PI * wk, PI * 0.5 + PI * wk, 48, Color(1.0, 0.82, 0.35, 0.9), 6.0)
		_text(HP_C + Vector2(0, 24), "+%d" % ceili(player.health.ward), 14, Color(1.0, 0.85, 0.45), true)
	_orb(1, w.power / WeaponController.POWER_MAX, 0.0, "%d" % int(w.power))
	if w.fuel != _fuel:      # another class, another fire in the orb
		_fuel = w.fuel
		if _fuel.name != "Power":
			_orbs[1].set_shader_parameter("deep", (_fuel.col as Color).darkened(0.82))
			_orbs[1].set_shader_parameter("lit", _fuel.col)
		else:
			_orbs[1].set_shader_parameter("deep", Color(0.0, 0.02, 0.2))
			_orbs[1].set_shader_parameter("lit", Color(0.1, 0.35, 1.0))
	_text(POW_C + Vector2(0, 24), _fuel.name as String, 12, (_fuel.col as Color).lightened(0.35), true)
	if w.reload_left > 0.0 or mag and w.ammo == 0:
		_text(POW_C + Vector2(0, 26), "RELOADING" if w.reload_left > 0.0 else "[%s] RELOAD" % InputSetup.word("reload"), 12, Color(0.8, 0.88, 1.0), true, true)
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
		if b.daze > 0.0:      # how near he is to staggering: a thread of gold under his life
			_canvas.draw_rect(Rect2(inner.position.x, inner.end.y + 3.0, inner.size.x * clampf(b.daze / b.firm_at, 0.0, 1.0), 4.0), UiTheme.GOLD)
		var skull := _tex("skull")       # over its middle the horned skull; under it his name, and a stone for each phase he is in
		if skull != null:
			var z := Vector2(102.0, 102.0 * skull.get_height() / skull.get_width())
			_canvas.draw_texture_rect(skull, Rect2(Vector2(640.0 - z.x * 0.5, 76.0 - z.y), z), false)
		_text(Vector2(640, 108), b.title, 20, UiTheme.GOLD, true, true)
		if b._age < 3.4:      # who it is that comes
			var seen := smoothstep(0.35, 0.8, b._age) * (1.0 - smoothstep(2.7, 3.4, b._age))
			var gold := UiTheme.GOLD
			_text(Vector2(640, 566 - 6.0 * b._age), b.title, 46, Color(gold.r, gold.g, gold.b, seen), true, true)
			var wide := 250.0 * smoothstep(0.35, 1.1, b._age)
			_canvas.draw_line(Vector2(640 - wide, 584 - 6.0 * b._age), Vector2(640 + wide, 584 - 6.0 * b._age), Color((b.def.color as Color).r, (b.def.color as Color).g, (b.def.color as Color).b, 0.8 * seen), 2.0)
		for i in b.phase + 1: _canvas.draw_texture_rect(UiTheme.gem(Color(0.95, 0.1, 0.07)), Rect2(640.0 - (b.phase + 1) * 9.0 + i * 18.0, 113, 16, 16), false)
		if b.kit != null:
			_text(Vector2(640, 146), AffixData.names(b.kit.powers), 15, Color(1.0, 0.75, 0.5), true)
