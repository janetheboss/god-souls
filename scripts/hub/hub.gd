class_name Hub
extends Node2D
## Hub: run gate, weapon altar, wager tree, NPC placeholders and a practice dummy.

signal interacted(id: String)

const SIZE := Vector2(1280, 720)
var player: Player
var spots: Array = [
	{"id": "gate", "pos": Vector2(640, 225), "label": "Descend (start run)", "color": Color(0.9, 0.2, 0.15)},
	{"id": "weapons", "pos": Vector2(200, 360), "label": "Weapon Altar", "color": Color(0.9, 0.8, 0.4)},
	{"id": "tree", "pos": Vector2(1080, 360), "label": "Wager Tree (permanent upgrades)", "color": Color(0.5, 0.7, 1.0)},
	{"id": "ferryman", "pos": Vector2(400, 580), "label": "Talk: Ferryman", "color": Color(0.6, 0.6, 0.7)},
	{"id": "keeper", "pos": Vector2(880, 580), "label": "Talk: Keeper of Wagers", "color": Color(0.7, 0.5, 0.6)},
	{"id": "reliquary", "pos": Vector2(235, 585), "label": "Reliquary (keep one relic for every run)", "color": Color(0.35, 1.0, 0.45)},
]
var near: Dictionary = {}
var save: Dictionary = {}   ## set by Game: the hub marks NPCs that have a new story beat
## Practice at the dummy: 1-7 swap weapon, T toggles slow motion (to watch the attack frames); a readout shows the combo hit and its damage.
const SLOW := 0.25
var slow := false
var dummy: TrainingDummy
var _readout: Label
var _dmg_seen := 0.0
var _last_hit := 0.0
var _streak := 0.0
var _streak_t := 0.0

func _ready() -> void:
	for r in [Rect2(-60, -60, SIZE.x + 120, 60), Rect2(-60, SIZE.y, SIZE.x + 120, 60), Rect2(-60, 0, 60, SIZE.y), Rect2(SIZE.x, 0, 60, SIZE.y)]:
		var b := StaticBody2D.new()
		var s := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = (r as Rect2).size
		s.shape = rs
		b.position = (r as Rect2).get_center()
		b.add_child(s)
		add_child(b)
	player = Player.new()
	player.position = Vector2(640, 520)
	add_child(player)
	dummy = TrainingDummy.new()
	dummy.position = Vector2(640, 330)
	add_child(dummy)
	_readout = Label.new()
	_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_readout.position = Vector2(440, 440)
	_readout.size = Vector2(400, 40)
	_readout.add_theme_font_size_override("font_size", 13)
	_readout.add_theme_color_override("font_outline_color", Color.BLACK)
	_readout.add_theme_constant_override("outline_size", 4)
	_readout.z_index = 40
	add_child(_readout)
	var glow := WeaponArt.floor_tex("glow", 5)
	if glow != null:
		var g := TexLayer.new()
		g.tex = glow
		g.rect = Rect2(0, 150, SIZE.x, SIZE.y - 150)
		g.base_alpha = 0.3
		g.pulse = 0.25
		g.make_additive()
		add_child(g)
	var vg := TexLayer.new()
	vg.tex = WeaponArt.vignette()
	vg.rect = Rect2(Vector2.ZERO, SIZE)
	vg.tiled = false
	vg.z_index = 30
	add_child(vg)
	var cam := Camera2D.new()
	cam.position = SIZE / 2
	add_child(cam)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed or k.echo or not player.controls_enabled:
		return
	var i := int(k.physical_keycode) - KEY_1
	if i >= 0 and i < WeaponsData.ORDER.size():
		set_weapon(WeaponsData.ORDER[i])
	elif k.physical_keycode == KEY_T:
		slow = not slow
		Engine.time_scale = SLOW if slow else 1.0

## Practice: equip weapon id here and keep it as the selected weapon (as the altar does).
func set_weapon(id: String) -> void:
	save.selected_weapon = id
	SaveService.save_data(save)
	player.equip(id)
	_streak = 0.0

func _process(delta: float) -> void:
	if slow and Engine.time_scale == 1.0:   # hit-stop resets the clock to 1: keep slow motion on
		Engine.time_scale = SLOW
	var got := dummy.total_damage - _dmg_seen
	_dmg_seen = dummy.total_damage
	if got > 0.0:
		_last_hit = got
		_streak += got
		_streak_t = 1.5
	_streak_t = maxf(_streak_t - delta / maxf(Engine.time_scale, 0.01), 0.0)
	if _streak_t <= 0.0:
		_streak = 0.0
	var w := player.weapons
	var n := (w.def.get("combo", [1.0]) as Array).size()
	var move := "special" if w.anim_special else ("dash attack" if w.anim_dash else "hit %d / %d" % [w.anim_step + 1, n])
	_readout.text = "PRACTICE  %s: %s   last %.0f   combo %.0f\n1-7 weapon   T slow motion%s" % [
		w.def.get("name", ""), move, _last_hit, _streak, " (ON)" if slow else ""]

func _physics_process(_d: float) -> void:
	near = {}
	for s in spots:
		if player.global_position.distance_to((s as Dictionary).pos as Vector2) < 110.0:
			near = s
	if not near.is_empty() and Input.is_action_just_pressed("interact") and player.controls_enabled:
		interacted.emit(near.id as String)
	queue_redraw()

func _spr(name: String, bottom_center: Vector2, h: float, tint: Color = Color.WHITE) -> void:
	var tex := WeaponArt.prop(name)
	if tex == null:
		return
	var w := tex.get_width() * h / tex.get_height()
	draw_texture_rect(tex, Rect2(bottom_center.x - w * 0.5, bottom_center.y - h, w, h), false, tint)

## Raised round stone dais with a gold rim (stations and NPCs stand on these, like the House of Hades).
func _dais(p: Vector2, r: float) -> void:
	draw_set_transform(p + Vector2(0, 6), 0.0, Vector2(1.0, 0.34))
	draw_circle(Vector2(0, 14), r + 6.0, Color(0, 0, 0, 0.45))
	draw_circle(Vector2.ZERO, r, Color(0.16, 0.12, 0.12))
	draw_circle(Vector2.ZERO, r - 10.0, Color(0.22, 0.17, 0.16))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, UiTheme.GOLD, 3.0)
	draw_arc(Vector2.ZERO, r - 10.0, 0.0, TAU, 64, Color(0.6, 0.45, 0.2, 0.6), 1.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## NPC drawn from the generated pixel-art sprite (art/npcs); falls back to a block if missing.
func _npc(p: Vector2, id: String, name: String, t: float) -> void:
	var tex := WeaponArt.npc(id, 1 if (not near.is_empty() and near.id == id) else 0)
	draw_set_transform(p + Vector2(0, 26), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 26.0, Color(0, 0, 0, 0.5))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if tex == null:
		draw_rect(Rect2(p.x - 9, p.y - 14, 18, 26), Color(0.6, 0.6, 0.7))
	else:
		var h := tex.get_height() * 0.25 * 1.3 + sin(t * 2.0 + p.x) * 1.5
		var w := tex.get_width() * h / tex.get_height()
		var face := signf(player.global_position.x - p.x)
		draw_set_transform(p + Vector2(0, 26), 0.0, Vector2(face if face != 0.0 else 1.0, 1.0))
		draw_texture_rect(tex, Rect2(-w * 0.5, -h, w, h), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_string(ThemeDB.fallback_font, p + Vector2(-100, 50), name, HORIZONTAL_ALIGNMENT_CENTER, 200, 15, UiTheme.GOLD)

func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var wall := WeaponArt.floor_tex("wall", 5)
	var flo := WeaponArt.floor_tex("floor", 5)
	if wall != null and flo != null:
		draw_texture_rect(wall, Rect2(Vector2.ZERO, SIZE), true)
		draw_texture_rect(flo, Rect2(0, 150, SIZE.x, SIZE.y - 150), true)
		for i in 10:   # soft shadow where the back wall meets the floor
			draw_rect(Rect2(0, 150 + i * 3, SIZE.x, 3), Color(0, 0, 0, 0.32 - i * 0.03))
	else:
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.1, 0.06, 0.07))
	# Hades-style great hall: crimson runner to the gate, colonnade along both walls, warm pools of brazier light
	draw_rect(Rect2(570, 240, 140, SIZE.y - 240), Color(0.24, 0.03, 0.05))
	draw_rect(Rect2(582, 240, 116, SIZE.y - 240), Color(0.36, 0.05, 0.07))
	for x in [570.0, 706.0]:
		draw_rect(Rect2(x, 240, 4, SIZE.y - 240), UiTheme.GOLD)
	for y in range(280, int(SIZE.y), 56):   # woven diamond motif down the runner
		draw_colored_polygon(PackedVector2Array([Vector2(640, y - 12), Vector2(652, y), Vector2(640, y + 12), Vector2(628, y)]), Color(0.75, 0.55, 0.22, 0.55))
		draw_colored_polygon(PackedVector2Array([Vector2(640, y - 5), Vector2(645, y), Vector2(640, y + 5), Vector2(635, y)]), Color(0.36, 0.05, 0.07))
	for x in [520.0, 760.0]:
		draw_circle(Vector2(x, 190), 120.0, Color(1.0, 0.45, 0.15, 0.05))
	for p in [Vector2(200, 390), Vector2(1080, 400), Vector2(400, 606), Vector2(880, 606)]:   # raised daises under the stations
		_dais(p, 120.0 if p.y < 500 else 95.0)
	# back wall dressing: banners, braziers, candelabras by the gate; a colonnade down both side walls
	for x in [120.0, 400.0, 880.0, 1160.0]:
		_spr("banner", Vector2(x, 100), 90.0)
	for y in [230.0, 400.0, 570.0, 715.0]:
		_spr("column_ornate", Vector2(50, y), 150.0)
		_spr("column_ornate", Vector2(1230, y), 150.0)
	for x in [520.0, 760.0]:
		draw_circle(Vector2(x, 70), 40.0 * (0.85 + 0.15 * sin(t * 9.0 + x)), Color(1.0, 0.4, 0.1, 0.07))
		_spr("brazier", Vector2(x, 100), 70.0)
	for x in [540.0, 740.0]:
		_spr("candelabra", Vector2(x, 262), 64.0)
	for s in spots:
		var d := s as Dictionary
		var p: Vector2 = d.pos
		var c: Color = d.color
		var sid: String = d.id
		match sid:
			"gate":
				_spr("gate", p + Vector2(0, 30), 230.0)
			"weapons":
				_spr("brazier", p + Vector2(-60, 30), 110.0)
				_spr("statue", p + Vector2(50, 30), 170.0)
			"tree":
				_spr("tree", p + Vector2(0, 40), 280.0)
			"reliquary":   # a dais between candles; the kept relic floats over it
				_dais(p + Vector2(0, 20), 46.0)
				_spr("candelabra", p + Vector2(-58, 26), 56.0)
				_spr("candelabra", p + Vector2(58, 26), 56.0)
				var kept: String = save.get("start_relic", "")
				var bob := sin(t * 2.0) * 4.0
				var gc: Color = RelicsData.RARITY_COLOR.get(RelicsData.get_def(kept).get("rarity", ""), Color(0.35, 1.0, 0.45))
				for k in 4:
					draw_circle(p + Vector2(0, -30 + bob), 34.0 - k * 6.0, Color(gc.r, gc.g, gc.b, 0.05 + k * 0.04))
				var ic := WeaponArt.relic_icon(kept) if kept != "" else null
				if ic != null:
					draw_texture_rect(ic, Rect2(p + Vector2(-24, -54 + bob), Vector2(48, 48)), false)
				else:
					draw_rect(Rect2(p + Vector2(-16, -46 + bob), Vector2(32, 32)), Color(gc.r, gc.g, gc.b, 0.6), false, 2.0)
			"ferryman":
				_npc(p, "ferryman", "Ferryman", t)
			"keeper":
				_spr("chest", p + Vector2(50, 22), 40.0)
				_npc(p, "keeper", "Keeper of Wagers", t)
		if (sid == "ferryman" or sid == "keeper") and StoryData.has_new(save, sid):
			draw_string(ThemeDB.fallback_font, p + Vector2(-8, -100 + sin(t * 5.0) * 3.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 0.9, 0.3))
	if not near.is_empty():
		draw_rect(Rect2(440, 590, 400, 40), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(440, 590, 400, 40), UiTheme.GOLD, false, 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(440, 617), "[E]  " + (near.label as String), HORIZONTAL_ALIGNMENT_CENTER, 400, 18, Color(1, 0.95, 0.7))   # above the action bar
