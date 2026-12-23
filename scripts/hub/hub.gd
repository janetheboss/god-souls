class_name Hub
extends Node2D
## Hub: run gate, weapon altar, wager tree, NPC placeholders and a practice dummy.

signal interacted(id: String)

const SIZE := Vector2(1280, 720)
const FIRE := Color(1.0, 0.48, 0.18)
const INSIDE := Rect2(20, 225, 1240, 475)   ## where a skill may set him down
const WALL_Y := 215.0   ## where the back wall meets the floor
var player: Player
var spots: Array = [
	{"id": "gate", "pos": Vector2(640, 225), "label": "The Rift Gate", "color": Color(0.9, 0.2, 0.15)},
	{"id": "weapons", "pos": Vector2(200, 360), "label": "Weapon Altar", "color": Color(0.9, 0.8, 0.4)},
	{"id": "tree", "pos": Vector2(1080, 360), "label": "Gem Web (upgrade your gems)", "color": Color(0.5, 0.7, 1.0)},
	{"id": "ferryman", "pos": Vector2(400, 580), "label": "Talk: Ferryman", "color": Color(0.6, 0.6, 0.7)},
	{"id": "keeper", "pos": Vector2(880, 580), "label": "Talk: Keeper of Wagers", "color": Color(0.7, 0.5, 0.6)},
	{"id": "table", "pos": Vector2(1075, 585), "label": "The Wager Table (stake shards on an item)", "color": Color(1.0, 0.35, 0.25)},
	{"id": "reliquary", "pos": Vector2(235, 585), "label": "Reliquary (gear and abilities, [I])", "color": Color(0.35, 1.0, 0.45)},
]
var near: Dictionary = {}
var save: Dictionary = {}   ## set by Game: the hub marks NPCs that have a new story beat
## Practice at the dummy: Tab swaps weapon, T toggles slow motion (to watch the attack frames); a readout shows the combo hit and its damage.
const SLOW := 0.25
var slow := false
var dummy: TrainingDummy
var _readout: Label
var _dmg_seen := 0.0
var _last_hit := 0.0
var _streak := 0.0
var _streak_t := 0.0

func _ready() -> void:
	for r in [Rect2(-60, -60, SIZE.x + 120, WALL_Y + 50.0), Rect2(-60, SIZE.y, SIZE.x + 120, 60), Rect2(-60, 0, 60, SIZE.y), Rect2(SIZE.x, 0, 60, SIZE.y)]:
		var b := StaticBody2D.new()
		b.collision_layer = Room.WALL_LAYER   # dashes and leaps pass everything else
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
	_readout.position = Vector2(440, 574)   # between where he starts and the action bar
	_readout.size = Vector2(400, 40)
	_readout.add_theme_font_size_override("font_size", 13)
	_readout.add_theme_color_override("font_outline_color", Color.BLACK)
	_readout.add_theme_constant_override("outline_size", 4)
	_readout.z_index = 40
	add_child(_readout)
	for l in [[Vector2(640, 215), 250.0, Color(1.0, 0.25, 0.12), 0.5], [Vector2(510, 215), 210.0, FIRE, 0.45], [Vector2(770, 215), 210.0, FIRE, 0.45],
			[Vector2(140, 390), 210.0, FIRE, 0.45], [Vector2(1080, 370), 230.0, Color(1.0, 0.5, 0.2), 0.32], [Vector2(235, 575), 150.0, FIRE, 0.4], [Vector2(1075, 560), 150.0, Color(1.0, 0.3, 0.2), 0.4],
			[Vector2(400, 590), 170.0, Color(1.0, 0.6, 0.25), 0.35], [Vector2(880, 590), 170.0, FIRE, 0.35]]:
		TexLayer.light(self, l[0] as Vector2, l[1] as float, l[2] as Color, l[3] as float)
	var vg := TexLayer.new()
	vg.tex = WeaponArt.vignette()
	vg.rect = Rect2(Vector2.ZERO, SIZE)
	vg.tiled = false
	vg.z_index = 30
	add_child(vg)
	player.reached.connect(func(t: Dictionary) -> void: interacted.emit(t.id as String))
	var cam := Camera2D.new()
	cam.position = SIZE / 2
	add_child(cam)

## The place in the lobby under the cursor.
func thing_at(at: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var bd := 78.0
	for s in spots:
		var d := ((s as Dictionary).pos as Vector2 + Vector2(0, -20)).distance_to(at)
		if d < bd:
			bd = d
			best = s
	return best

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _unhandled_input(ev: InputEvent) -> void:
	if not player.controls_enabled:
		return
	if ev.is_action_pressed("next_weapon"):
		set_weapon(WeaponsData.ORDER[(WeaponsData.ORDER.find(player.weapons.weapon_id) + 1) % WeaponsData.ORDER.size()])
	var k := ev as InputEventKey
	if k != null and k.pressed and not k.echo and k.physical_keycode == KEY_T:
		slow = not slow
		Engine.time_scale = SLOW if slow else 1.0

## The hero with everything he owns for this weapon on, so practice at the dummy shows the real thing.
func refresh_hero() -> void:
	var rs := RunState.new()
	rs.weapon_id = save.selected_weapon
	RunController.dress(player, save, rs)

## Practice: equip weapon id here and keep it as the selected weapon (as the altar does).
func set_weapon(id: String) -> void:
	save.selected_weapon = id
	SaveService.save_data(save)
	refresh_hero()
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
	var move := "ability" if w.anim_move != "" else ("dash attack" if w.anim_dash else "hit %d / %d" % [w.anim_step + 1, n])
	_readout.text = "PRACTICE  %s: %s   last %.0f   combo %.0f\nTab weapon   Q W E R abilities   T slow motion%s" % [
		w.def.get("name", ""), move, _last_hit, _streak, " (ON)" if slow else ""]

func _physics_process(_d: float) -> void:
	near = {}
	for s in spots:
		if player.global_position.distance_to((s as Dictionary).pos as Vector2) < 110.0:
			near = s
	if not near.is_empty() and Input.is_action_just_pressed("interact") and player.controls_enabled:
		interacted.emit(near.id as String)
	queue_redraw()

func _spr(name: String, bottom_center: Vector2, h: float, tint: Color = Color.WHITE, shadow := true) -> void:
	var tex := WeaponArt.prop(name)
	if tex == null:
		return
	var w := tex.get_width() * h / tex.get_height()
	if shadow:
		_shadow(bottom_center - Vector2(0, 5), w * 0.46)
	draw_texture_rect(tex, Rect2(bottom_center.x - w * 0.5, bottom_center.y - h, w, h), false, tint)

func _shadow(p: Vector2, r: float) -> void:
	draw_set_transform(p, 0.0, Vector2(1.0, 0.28))
	for i in 3:
		draw_circle(Vector2.ZERO, r * (0.9 + i * 0.16), Color(0, 0, 0, 0.2))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Raised round stone dais (stations and NPCs stand on these), w wide, its top centred on p.
func _dais(p: Vector2, w: float) -> void:
	var tex := WeaponArt.prop("dais")
	var h := tex.get_height() * w / tex.get_width()
	_shadow(p + Vector2(0, h * 0.25), w * 0.5)
	draw_texture_rect(tex, Rect2(p.x - w * 0.5, p.y - h * 0.42, w, h), false, Color(0.85, 0.82, 0.8))

const NPC_H: Dictionary = {"ferryman": 146.0, "keeper": 146.0}

func _npc(p: Vector2, id: String, name: String, t: float) -> void:
	var tex := WeaponArt.npc(id, 0)
	_shadow(p + Vector2(0, 24), 30.0)
	var h := (NPC_H[id] as float) + sin(t * 2.0 + p.x) * 1.5
	var w := tex.get_width() * h / tex.get_height()
	var face := signf(player.global_position.x - p.x)
	draw_set_transform(p + Vector2(0, 26), 0.0, Vector2(face if face != 0.0 else 1.0, 1.0))
	var lit := Color(1.18, 1.14, 1.08) if (not near.is_empty() and near.id == id) else Color.WHITE
	draw_texture_rect(tex, Rect2(-w * 0.5, -h, w, h), false, lit)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_string_outline(ThemeDB.fallback_font, p + Vector2(-100, 52), name, HORIZONTAL_ALIGNMENT_CENTER, 200, 15, 5, Color(0, 0, 0, 0.85))
	draw_string(ThemeDB.fallback_font, p + Vector2(-100, 52), name, HORIZONTAL_ALIGNMENT_CENTER, 200, 15, UiTheme.GOLD)

func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	# great hall: painted back wall and flagstones, a crimson runner to the gate, a colonnade along both walls
	draw_texture_rect(WeaponArt.world("hub_wall"), Rect2(0, 0, SIZE.x, WALL_Y), false)
	draw_texture_rect(WeaponArt.world("floor_5_0"), Rect2(0, WALL_Y, SIZE.x, SIZE.y - WALL_Y), false)
	for i in 14:   # soft shadow where the back wall meets the floor
		draw_rect(Rect2(0, WALL_Y + i * 4, SIZE.x, 4), Color(0, 0, 0, 0.5 - i * 0.035))
	draw_rect(Rect2(563, 240, 154, SIZE.y - 240), Color(0, 0, 0, 0.3))
	draw_texture_rect(WeaponArt.world("runner"), Rect2(568, 240, 144, SIZE.y - 240), false, Color(0.85, 0.82, 0.8))
	for q in [Vector2(200, 390), Vector2(1080, 398)]:   # raised daises under the stations
		_dais(q, 250.0)
	for q in [Vector2(400, 606), Vector2(880, 606)]:
		_dais(q, 180.0)
	for y in [250.0, 415.0, 580.0, 735.0]:
		_spr("column_ornate", Vector2(42, y), 190.0)
		_spr("column_ornate", Vector2(1238, y), 190.0)
	for x in [500.0, 780.0]:
		_spr("brazier", Vector2(x, 245), 105.0)
	for s in spots:
		var d := s as Dictionary
		var p: Vector2 = d.pos
		var c: Color = d.color
		var sid: String = d.id
		match sid:
			"gate":
				_spr("gate", p + Vector2(0, 28), 236.0)
			"weapons":
				_spr("altar", p + Vector2(0, 42), 165.0)
			"tree":
				_spr("tree", p + Vector2(0, 42), 290.0)
			"table":
				_spr("wager_table", p + Vector2(0, 40), 104.0)
			"reliquary":   # a shrine; the weapon relic worn floats over it
				_spr("reliquary", p + Vector2(0, 40), 100.0)
				var kept: String = ((save.worn as Dictionary).get(save.selected_weapon, {}) as Dictionary).get("weapon", "")
				var bob := sin(t * 2.0) * 4.0
				var gc: Color = RelicsData.RARITY_COLOR.get(RelicsData.get_def(kept).get("rarity", ""), Color(0.35, 1.0, 0.45))
				for k in 4:
					draw_circle(p + Vector2(0, -30 + bob), 34.0 - k * 6.0, Color(gc.r, gc.g, gc.b, 0.05 + k * 0.04))
				var ic := WeaponArt.relic_icon(kept) if kept != "" else null
				if ic != null:
					draw_texture_rect(ic, Rect2(p + Vector2(-24, -54 + bob), Vector2(48, 48)), false)
			"ferryman":
				_npc(p, "ferryman", "Ferryman", t)
			"keeper":
				_spr("chest", p + Vector2(62, 30), 52.0)
				_npc(p, "keeper", "Keeper of Wagers", t)
		if (sid == "ferryman" or sid == "keeper") and StoryData.has_new(save, sid):
			draw_string(ThemeDB.fallback_font, p + Vector2(-8, -100 + sin(t * 5.0) * 3.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 0.9, 0.3))
	if not near.is_empty():
		draw_rect(Rect2(440, 528, 400, 40), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(440, 528, 400, 40), UiTheme.GOLD, false, 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(440, 555), "Click, or [G]:  " + (near.label as String), HORIZONTAL_ALIGNMENT_CENTER, 400, 18, Color(1, 0.95, 0.7))   # above the action bar
