class_name Hub
extends Node2D
## Hub: the rift gate, the Altar of Paths (class, spells, enhancements), the Altar of Powers, the Chest with the Wardrobe, the Wager Table, two hosts and a practice dummy.

signal interacted(id: String)

const SIZE := Vector2(1280, 720)
const FIRE := Color(1.0, 0.48, 0.18)
const INSIDE := Rect2(20, 225, 1240, 475)   ## where a skill may set him down
const WALL_Y := 215.0   ## where the back wall meets the floor
var player: Player
var spots: Array = [
	{"id": "gate", "pos": Vector2(640, 225), "label": "The Rift Gate", "color": Color(0.9, 0.2, 0.15)},
	{"id": "altar", "pos": Vector2(1080, 360), "label": "The Altar of Paths: class, spells, enhancements", "color": Color(0.5, 0.7, 1.0)},
	{"id": "cube", "pos": Vector2(200, 360), "label": "The Altar of Powers: three legendary powers for the run", "color": Color(1.0, 0.55, 0.12)},
	{"id": "chest", "pos": Vector2(392, 330), "label": "The Chest and the Wardrobe", "color": Color(1.0, 0.76, 0.34)},
	{"id": "ferryman", "pos": Vector2(405, 500), "label": "Talk: Ferryman", "color": Color(0.6, 0.6, 0.7)},
	{"id": "keeper", "pos": Vector2(875, 500), "label": "Talk: Keeper of Wagers", "color": Color(0.7, 0.5, 0.6)},
	{"id": "table", "pos": Vector2(890, 330), "label": "The Wager Table (stake shards on an item)", "color": Color(1.0, 0.35, 0.25)},
]
var near: Dictionary = {}
var save: Dictionary = {}   ## set by Game: the hub marks NPCs that have a new story beat
## Practice at the dummy: Tab is the next class; a readout shows the combo hit and its damage.
var dummy: TrainingDummy
var stage: Stage             ## the hall itself, in 3D under it all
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
	stage = Stage.lobby(SIZE, WALL_Y, {"tint": Color(1.0, 0.86, 0.72), "accent": FIRE, "ambient": 0.2, "sun": 0.22})
	stage.lamp.light_energy = 1.5
	add_child(stage)
	stage.cloth(WeaponArt.world("runner"), Rect2(568, 240, 144, SIZE.y - 240))
	for q in [[Vector2(500, 236), 78.0], [Vector2(780, 236), 78.0], [Vector2(130, 330), 70.0], [Vector2(250, 330), 70.0], [Vector2(890, 350), 72.0]]:
		stage.torch(q[0] as Vector2, q[1] as float, Color(1.0, 0.6, 0.3), 280.0, 1.15)
	stage.torch(Vector2(1080, 350), 90.0, Color(1.0, 0.2, 0.12), 240.0, 1.2)
	for q in [[Vector2(200, 400), 34.0, 130.0], [Vector2(1080, 400), 30.0, 230.0], [Vector2(405, 520), 20.0, 110.0], [Vector2(875, 520), 20.0, 110.0], [Vector2(890, 355), 24.0, 60.0], [Vector2(392, 358), 40.0, 60.0], [Vector2(235, 612), 20.0, 80.0]]:
		stage.shade(null, q[0] as Vector2, q[1] as float, q[2] as float)
	for y in [250.0, 415.0, 580.0]:
		for x in [42.0, 1238.0]: stage.shade(null, Vector2(x, y), 30.0, 180.0)
	_furnish()
	player = Player.new()
	player.position = Vector2(640, 520)
	stage.shade(player, player.position, 13.0, 78.0)
	add_child(player)
	dummy = TrainingDummy.new()
	dummy.position = Vector2(640, 330)
	add_child(dummy)
	_readout = Label.new()
	_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_readout.position = Vector2(440, 556)   # between where he starts and the action bar
	_readout.size = Vector2(400, 40)
	_readout.theme = UiTheme.get_theme()
	_readout.add_theme_font_size_override("font_size", 13)
	_readout.add_theme_color_override("font_outline_color", Color.BLACK)
	_readout.add_theme_constant_override("outline_size", 4)
	_readout.z_index = 40
	add_child(_readout)
	for l in [[Vector2(640, 215), 250.0, Color(1.0, 0.25, 0.12), 0.5], [Vector2(510, 215), 210.0, FIRE, 0.45], [Vector2(770, 215), 210.0, FIRE, 0.45],
			[Vector2(140, 390), 210.0, FIRE, 0.45], [Vector2(1080, 370), 230.0, Color(1.0, 0.5, 0.2), 0.32], [Vector2(890, 320), 150.0, Color(1.0, 0.3, 0.2), 0.4],
			[Vector2(392, 320), 150.0, Color(1.0, 0.72, 0.3), 0.25], [Vector2(405, 510), 170.0, Color(1.0, 0.6, 0.25), 0.35], [Vector2(875, 510), 170.0, FIRE, 0.35]]:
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

func _unhandled_input(ev: InputEvent) -> void:
	if not player.controls_enabled:
		return
	if ev.is_action_pressed("next_class"):
		set_class(ClassData.ORDER[(ClassData.ORDER.find(player.weapons.cls) + 1) % ClassData.ORDER.size()])

## The hero with everything he has chosen for this class on, so practice at the dummy shows the real thing.
func refresh_hero() -> void:
	var rs := RunState.new()
	rs.cls = save["class"]
	RunController.dress(player, save, rs)

## Another class from now on (as the altar does it).
func set_class(id: String) -> void:
	save["class"] = id
	SaveService.save_data(save)
	refresh_hero()
	_streak = 0.0

func _process(delta: float) -> void:
	stage.lamp.position = Stage.at(Stage.where(player) + Vector2(0, 10), 105.0)
	var got := dummy.total_damage - _dmg_seen
	_dmg_seen = dummy.total_damage
	if got > 0.0:
		_last_hit = got
		_streak += got
		_streak_t = 1.5
	_streak_t = maxf(_streak_t - delta, 0.0)
	if _streak_t <= 0.0:
		_streak = 0.0
	var w := player.weapons
	var n := (w.def.get("combo", [1.0]) as Array).size()
	var move := "spell" if w.anim_move != "" else ("dash attack" if w.anim_dash else "hit %d / %d" % [w.anim_step + 1, n])
	_readout.text = "PRACTICE  %s: %s   last %.0f   combo %.0f\n%s: next class   %s: spells" % [
		ClassData.get_def(w.cls).name, move, _last_hit, _streak, InputSetup.word("next_class"), " ".join(range(1, 5).map(func(i: int) -> String: return InputSetup.word("skill_%d" % i)))]

func _physics_process(_d: float) -> void:
	Outline.light(player.global_position + Vector2(0, -30))
	near = {}
	for s in spots:
		if player.global_position.distance_to((s as Dictionary).pos as Vector2) < 110.0:
			near = s
	if not near.is_empty() and Input.is_action_just_pressed("interact") and player.controls_enabled:
		interacted.emit(near.id as String)
	queue_redraw()

## Everything that stands in the hall is a painting set upright in it: the fires light it and it throws its shadow.
func _furnish() -> void:
	if DisplayServer.get_name() == "headless": return
	var dais := WeaponArt.prop("dais")
	for q in [[Vector2(200, 390), 250.0], [Vector2(1080, 398), 250.0], [Vector2(405, 526), 180.0], [Vector2(875, 526), 180.0], [Vector2(890, 366), 150.0], [Vector2(392, 366), 170.0]]:   # raised daises under the stations
		var w: float = q[1]
		var h := dais.get_height() * w / dais.get_width()
		stage.add_child(Dressing._sheet((q[0] as Vector2) + Vector2(0, h * 0.08), Vector2(w, h), 0.6, Dressing.mat("flat", Dressing.FLAT, {"a": dais, "bright": 1.1})))
	for y in [250.0, 415.0, 580.0, 735.0]:
		for x in [42.0, 1238.0]: Dressing.card(stage, WeaponArt.prop("column_ornate"), Vector2(x, y), 190.0, x > 640.0)
	for x in [500.0, 780.0]:
		Dressing.card(stage, WeaponArt.prop("brazier_cold", 4), Vector2(x, 245), 78.0)
		if DisplayServer.get_name() != "headless": Dressing.flame(stage, Vector2(x, 245), 78.0, FIRE)
	for q in [["gate", Vector2(640, 250), 236.0], ["altar", Vector2(200, 402), 165.0], ["tree", Vector2(1080, 402), 290.0], ["wager_table", Vector2(890, 370), 104.0], ["great_chest", Vector2(388, 374), 128.0]]:
		Dressing.card(stage, WeaponArt.prop(q[0] as String), q[1] as Vector2, q[2] as float)

func _shadow(p: Vector2, r: float) -> void:
	draw_set_transform(p, 0.0, Vector2(1.0, 0.28))
	for i in 3:
		draw_circle(Vector2.ZERO, r * (0.9 + i * 0.16), Color(0, 0, 0, 0.2))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

const NPC_H: Dictionary = {"ferryman": 146.0, "keeper": 146.0}

func _npc(p: Vector2, id: String, name: String, t: float) -> void:
	_shadow(p + Vector2(0, 24), 30.0)
	if Puppets.has(id):   # he turns to whoever comes; his lantern, his card stay in his hand
		if not has_node(id):
			var n := Node.new()
			n.name = id
			add_child(n)
		var to_him := player.global_position - p
		var by := to_him.length() < 170.0
		Puppets.show_on(self, get_node(id), id, "Idle", t, to_him if by else Vector2(signf(640.0 - p.x) * 0.5, 1.0), NPC_H[id], p + Vector2(0, 26), t, Color(1.18, 1.14, 1.08) if (not near.is_empty() and near.id == id) else Color.WHITE)
		_npc_name(p, name)
		return
	var tex := WeaponArt.npc(id, 0)
	var h := (NPC_H[id] as float) + sin(t * 2.0 + p.x) * 1.5
	var w := tex.get_width() * h / tex.get_height()
	var face := signf(player.global_position.x - p.x)
	draw_set_transform(p + Vector2(0, 26), 0.0, Vector2(face if face != 0.0 else 1.0, 1.0))
	var lit := Color(1.18, 1.14, 1.08) if (not near.is_empty() and near.id == id) else Color.WHITE
	draw_texture_rect(tex, Rect2(-w * 0.5, -h, w, h), false, lit)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_npc_name(p, name)

func _npc_name(p: Vector2, name: String) -> void:
	draw_string_outline(UiTheme.display(), p + Vector2(-120, 50), name, HORIZONTAL_ALIGNMENT_CENTER, 240, 15, 5, Color(0, 0, 0, 0.85))
	draw_string(UiTheme.display(), p + Vector2(-120, 50), name, HORIZONTAL_ALIGNMENT_CENTER, 240, 15, UiTheme.GOLD)

func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for s in spots:
		var d := s as Dictionary
		var p: Vector2 = d.pos
		var c: Color = d.color
		var sid: String = d.id
		match sid:
			"cube":   # the weapon's power chosen floats over it
				var kept: String = Cube.on(save, save["class"] as String).get("weapon", "") if save.has("cube") else ""
				var bob := sin(t * 2.0) * 4.0
				var gc: Color = RelicsData.RARITY_COLOR.get(RelicsData.get_def(kept).get("rarity", ""), Color(1.0, 0.55, 0.12))
				for k in 4:
					draw_circle(p + Vector2(0, -128 + bob), 34.0 - k * 6.0, Color(gc.r, gc.g, gc.b, 0.05 + k * 0.04))
				var ic := WeaponArt.relic_icon(kept) if kept != "" else null
				if ic != null:
					draw_texture_rect(ic, Rect2(p + Vector2(-26, -154 + bob), Vector2(52, 52)), false)
			"ferryman":
				_npc(p, "ferryman", "Ferryman", t)
			"keeper":
				_npc(p, "keeper", "Keeper of Wagers", t)
		if (sid == "ferryman" or sid == "keeper") and StoryData.has_new(save, sid):
			Telegraph.gold_mark(self, p + Vector2(0, -112 + sin(t * 3.0) * 4.0))
	if not near.is_empty():
		draw_style_box(Hud._frame(0.14, 0.85), Rect2(400, 252, 480, 44))
		draw_string(UiTheme.display(), Vector2(400, 280), ("Click, or [G]:  " if not InputSetup.pad else InputSetup.word("interact") + ":  ") + (near.label as String), HORIZONTAL_ALIGNMENT_CENTER, 480, 15, Color(1, 0.95, 0.7))   # above the action bar
