class_name Hub
extends Node2D
## The town between two runs. What builds the rifts builds it (Terrain), from a plan drawn by hand: in the middle the square with the Rift Gate and a fire; to the
## left the Smiths' Yard with everything about things: the Chest with the Wardrobe, the Altar of Powers, the Wager Table, the Ferryman, who explains them, and the Veteran, who shows the best builds; to
## the right the Masters' Yard with everything about spells: the Altar of Paths, the practice dummy, and the Keeper of Wagers, who explains those.

signal interacted(id: String)
signal dressed                ## he wears something else now, or is another class

const FIRE := Color(1.0, 0.48, 0.18)
const THEME := 10             ## the cobbles, walls and roofs are those of a dead city (FloorsData); here somebody lives
const PLAN: Array[String] = [
	"################################################",
	"################################################",
	"################################################",
	"###################..........###################",
	"###.............###..........###.............###",
	"###.............###..........###.............###",
	"###.............##............##.............###",
	"###.............##............##.............###",
	"###..........................................###",
	"###..........................................###",
	"###..........................................###",
	"###.............##............##.............###",
	"###.............##............##.............###",
	"###.............###..........###.............###",
	"#####.........#####..........#####.........#####",
	"################################################",
	"################################################",
	"################################################",
	"################################################",
	"################################################",
	"################################################"]
const START := Vector2(1440, 420)
## Where everything has its middle; all else is reckoned from here (Shrines, tests).
const AT: Dictionary = {"gate": Vector2(1440, 197), "fire": Vector2(1440, 660), "chest": Vector2(320, 440), "cube": Vector2(570, 420), "table": Vector2(820, 430), "ferryman": Vector2(850, 715), "veteran": Vector2(500, 700),
	"altar": Vector2(2256, 405), "paragon": Vector2(2500, 402), "keeper": Vector2(2030, 715), "dummy": Vector2(2560, 660)}
## What can be used: where he stands for it, what of the screen belongs to it (a click there means it), what it says, its colour.
const PLACES: Dictionary = {
	"gate": [Vector2(0, 60), Rect2(-120, -197, 240, 247), "The Rift Gate", Color(0.95, 0.2, 0.12)],
	"altar": [Vector2(0, 80), Rect2(-118, -232, 236, 300), "The Altar of Paths: class, spells, enhancements", Color(0.95, 0.24, 0.2)],
	"paragon": [Vector2(0, 78), Rect2(-88, -214, 176, 290), "The Paragon Stone: raw strength for shards", Color(1.0, 0.72, 0.28)],
	"cube": [Vector2(0, 72), Rect2(-108, -226, 216, 284), "The Altar of Powers: three powers for the run", Color(1.0, 0.55, 0.12)],
	"chest": [Vector2(0, 58), Rect2(-74, -94, 148, 130), "The Chest and the Wardrobe", Color(1.0, 0.72, 0.28)],
	"ferryman": [Vector2(76, 8), Rect2(-50, -130, 100, 150), "Ferryman: chest, sets, altar, wardrobe", Color(0.6, 0.66, 0.85)],
	"veteran": [Vector2(76, 8), Rect2(-50, -130, 100, 150), "Veteran of the Rifts: the best builds of every class", Color(0.8, 0.62, 0.4)],
	"keeper": [Vector2(-76, 8), Rect2(-50, -130, 100, 150), "Keeper of Wagers: spells and their sets", Color(0.85, 0.5, 0.7)],
	"table": [Vector2(0, 60), Rect2(-72, -92, 144, 130), "The Wager Table: another stat, or the unknown", Color(1.0, 0.35, 0.25)]}
## What he cannot walk through: the feet of all that stands there.
const SOLID: Dictionary = {"gate": [Rect2(-128, -32, 50, 74), Rect2(78, -32, 50, 74), Rect2(-216, 6, 56, 40), Rect2(160, 6, 56, 40)], "fire": [Rect2(-34, -22, 68, 44)], "cube": [Rect2(-88, -44, 176, 88)],
	"altar": [Rect2(-74, -58, 148, 116)], "paragon": [Rect2(-68, -50, 136, 98)], "chest": [Rect2(-58, -32, 116, 66)], "table": [Rect2(-54, -28, 108, 62)], "ferryman": [Rect2(-17, -14, 34, 24)], "veteran": [Rect2(-17, -14, 34, 24)], "keeper": [Rect2(-17, -14, 34, 24)]}
## What makes it a town: [painting, where its foot stands, how tall, whether it stands against a wall]. "column" is a street lamp, and burns.
const THINGS: Array = [
	["f13_column", Vector2(1166, 474), 150.0, false], ["f13_column", Vector2(1714, 474), 150.0, false], ["f13_column", Vector2(1168, 838), 150.0, false], ["f13_column", Vector2(1712, 838), 150.0, false],
	["f13_column", Vector2(938, 756), 150.0, false], ["f13_column", Vector2(1942, 756), 150.0, false],
	["f1_banner", Vector2(446, 249), 118.0, true], ["f1_banner", Vector2(694, 249), 118.0, true], ["f13_brazier_cold", Vector2(446, 272), 62.0, true], ["f13_brazier_cold", Vector2(694, 272), 62.0, true],
	["f13_pot", Vector2(222, 268), 88.0, true], ["f1_pot", Vector2(918, 264), 74.0, true], ["f13_pot", Vector2(214, 616), 88.0, false], ["f1_pot", Vector2(236, 806), 70.0, false],
	["f10_pot", Vector2(330, 832), 60.0, false], ["f13_pot", Vector2(690, 836), 84.0, false],
	["f0_banner", Vector2(2082, 249), 118.0, true], ["f0_banner", Vector2(2384, 249), 118.0, true], ["f16_pot", Vector2(1984, 262), 116.0, true], ["f16_candelabra", Vector2(2064, 264), 92.0, true],
	["f16_rune", Vector2(2136, 272), 66.0, true], ["f16_statue", Vector2(2590, 268), 108.0, true], ["f16_pot", Vector2(2646, 262), 116.0, true],
	["f16_candelabra", Vector2(2672, 560), 92.0, false], ["f16_rune", Vector2(2650, 826), 74.0, false], ["f16_rune", Vector2(1972, 540), 58.0, false], ["statue", Vector2(2310, 842), 104.0, false],
	["f16_candelabra", Vector2(2196, 836), 92.0, false], ["f16_candelabra", Vector2(2424, 836), 92.0, false]]
const SIGNS: Array = [[Vector2(1050, 424), "Smiths' Yard", "chest, powers, builds"], [Vector2(1830, 424), "Masters' Yard", "spells, Paragon, practice"]]

var player: Player
var map: RiftMap              ## where one can walk: the plan without what stands about in it (Mover)
var spots: Array = PLACES.keys().map(func(id: String) -> Dictionary:
	var q: Array = PLACES[id]
	return {"id": id, "pos": (AT[id] as Vector2) + (q[0] as Vector2), "box": Rect2((q[1] as Rect2).position + (AT[id] as Vector2), (q[1] as Rect2).size), "label": q[2], "color": q[3]}.merged({"round": Rect2((SOLID[id][0] as Rect2).position + (AT[id] as Vector2), (SOLID[id][0] as Rect2).size)} if id != "gate" else {}))      # through the gate one goes from before it, all else is used from every side
var near: Dictionary = {}
var sealed: Callable             ## may nothing about him be changed now? (OpenRift.sealed)
var save: Dictionary = {}     ## set by Game: the hub marks NPCs that have a new story beat
## Practice at the dummy: Tab is the next class; a readout shows the combo hit and its damage.
var dummy: TrainingDummy
var stage: Stage
var others: TownNet = null    ## who of his party is here too
var _readout: Label
var _over: Node2D             ## what is written over everybody's head
var _dmg_seen := 0.0
var _last_hit := 0.0
var _streak := 0.0
var _streak_t := 0.0

## The town is always the same, so its map and the shape of its walls are reckoned once, while the title is still up.
static var _laid: Array = []         ## [the plan, its floor, its walls, its rock]
static var _task: int = -1
static func ahead() -> void:
	if _laid.is_empty() and _task < 0: _task = WorkerThreadPool.add_task(func() -> void: _laid = _reckon(), false, "the town")
	WeaponArt.fetch(Terrain.pictures(FloorsData.get_floor(THEME)) + Spells.pictures(), false)      # and its pictures and models are read meanwhile, and those of the spells
	for id in Shrines.TALL: Cores.want("res://art/models/p_%s.glb" % id)
	Puppets.expect(["ferryman", "keeper", BODY.veteran])
	Puppets.soon(["w_sword", "w_shield", "w_hammer", "w_spear", "w_dagger"])      # what spells throw and let fall (Spells.weapon)

static func joined() -> void:
	if _task >= 0: Cores.join(_task)
	_task = -1

static func _reckon() -> Array:
	var fd := FloorsData.get_floor(THEME).duplicate(true)
	fd.merge({"accent": Color(1.0, 0.62, 0.28), "tint": Color(1.0, 0.92, 0.84), "ambient": 0.3, "sun": 0.55, "wet": 0.35, "much": 0.25, "strew": [["gravel", 12, 0.9], ["turf", 14, 0.75, 1]]}, true)
	var m := RiftMap.drawn(PLAN, "city", START)
	return [m, fd, m.wall_polygons(), Terrain.lay(m, fd)]

func _ready() -> void:
	joined()
	if _laid.is_empty(): _laid = _reckon()
	y_sort_enabled = true      # who stands nearer hides who stands behind
	var plan: RiftMap = _laid[0]
	map = plan.copy()
	var solid: Array = []
	for id in SOLID: for r: Rect2 in SOLID[id]: solid.append(Rect2(r.position + (AT[id] as Vector2), r.size))
	for piece in _laid[2]:
		var rock := StaticBody2D.new()
		rock.collision_layer = Room.WALL_LAYER
		rock.collision_mask = 0
		Room.wall_up(rock, _laid[2][piece] as Array)
		add_child(rock)
	for r: Rect2 in solid:
		var b := StaticBody2D.new()
		b.collision_layer = Room.WALL_LAYER   # dashes and leaps pass everything else
		b.collision_mask = 0
		var s := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = r.size
		s.shape = rs
		b.position = r.get_center()
		b.add_child(s)
		add_child(b)
	for r: Rect2 in solid + [Rect2((AT.dummy as Vector2) - Vector2(18, 18), Vector2(36, 36))]:
		for y in map.h: for x in map.w: if r.grow(13.0).intersection(map.world_rect(Rect2i(x, y, 1, 1))).get_area() > 0.15 * RiftMap.CELL * RiftMap.CELL: map.grid[y * map.w + x] = 0      # 13: he himself
	stage = Stage.make(plan, _laid[1] as Dictionary, _laid[3] as Terrain)
	add_child(stage)
	if DisplayServer.get_name() != "headless": stage.add_child(Shrines.new(self))
	for t in THINGS: _set_out(t[0] as String, t[1] as Vector2, t[2] as float, t[3] as bool)
	for l in [[(AT.gate as Vector2) + Vector2(0, -20), 250.0, Color(1.0, 0.2, 0.1), 0.4], [AT.fire, 260.0, FIRE, 0.42], [AT.cube, 230.0, FIRE, 0.26], [AT.altar, 240.0, Color(1.0, 0.24, 0.14), 0.3], [AT.table, 150.0, Color(1.0, 0.4, 0.25), 0.24]]:
		TexLayer.light(self, l[0] as Vector2, l[1] as float, l[2] as Color, l[3] as float).z_index = 5
	for id in ["ferryman", "keeper", "veteran"]: _npc(id)
	player = Player.new()
	player.position = START
	stage.shade(player, player.position, 13.0, 78.0)
	add_child(player)
	dummy = TrainingDummy.new()
	dummy.position = AT.dummy
	add_child(dummy)
	_readout = Label.new()
	_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_readout.position = (AT.dummy as Vector2) + Vector2(-200, 48)
	_readout.size = Vector2(400, 40)
	_readout.theme = UiTheme.get_theme()
	_readout.add_theme_font_size_override("font_size", 13)
	_readout.add_theme_color_override("font_outline_color", Color.BLACK)
	_readout.add_theme_constant_override("outline_size", 4)
	_readout.z_index = 40
	add_child(_readout)
	_over = Node2D.new()
	_over.z_index = 45
	_over.draw.connect(_draw_near)
	add_child(_over)
	player.reached.connect(func(t: Dictionary) -> void: _use(t.id as String))
	var cam := Camera2D.new()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(map.w * RiftMap.CELL)
	cam.limit_bottom = int(map.h * RiftMap.CELL) - 180      # there the roofs end, and with them the world
	cam.position = START
	add_child(cam)

## The way back into a rift that is still open, beside the gate; "": there is none.
const BACK := Vector2(1300, 380)
var _way: Node2D = null
func portal(label: String) -> void:
	spots = spots.filter(func(s: Dictionary) -> bool: return s.id != "back")
	if is_instance_valid(_way): _way.queue_free()
	_way = null
	if label == "": return
	spots.append({"id": "back", "pos": BACK + Vector2(0, 20), "box": Rect2(BACK - Vector2(60, 130), Vector2(120, 150)), "label": label, "color": Color(0.5, 0.7, 1.0)})
	_way = Node2D.new()
	_way.position = BACK
	add_child(_way)
	TexLayer.light(_way, Vector2.ZERO, 210.0, Color(0.5, 0.7, 1.0), 0.4, 0.2)
	if Fx.solid(self) != null: Auras.portal(_way, Spells.now, Color(0.5, 0.72, 1.0))

## (With others about the town goes on behind an open page: what he does there is not meant for the town.)
func _use(id: String) -> void: if not Pilot.deaf: interacted.emit(id)

## The place in the town under the cursor.
func thing_at(at: Vector2) -> Dictionary:
	for s in spots: if (s.box as Rect2).has_point(at): return s
	return {}

func _unhandled_input(ev: InputEvent) -> void:
	if not player.controls_enabled or Pilot.deaf:
		return
	if ev.is_action_pressed("next_class") and sealed.is_valid() and sealed.call(): return
	if ev.is_action_pressed("next_class"):
		set_class(ClassData.ORDER[(ClassData.ORDER.find(player.weapons.cls) + 1) % ClassData.ORDER.size()])

## The hero with everything he has chosen for this class on, so practice at the dummy shows the real thing.
func refresh_hero() -> void:
	var rs := RunState.new()
	rs.cls = save["class"]
	RunController.dress(player, save, rs)
	dressed.emit()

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
	_readout.visible = player.global_position.distance_to(dummy.global_position) < 460.0
	if not _readout.visible: return
	var w := player.weapons
	var n := (w.def.get("combo", [1.0]) as Array).size()
	var move := "spell" if w.anim_move != "" else ("dash attack" if w.anim_dash else "hit %d / %d" % [w.anim_step + 1, n])
	_readout.text = "PRACTICE  %s: %s   last %s   combo %s\n%s: next class   %s: spells" % [
		ClassData.get_def(w.cls).name, move, Fx.short(_last_hit), Fx.short(_streak), InputSetup.word("next_class"), " ".join(range(1, 5).map(func(i: int) -> String: return InputSetup.word("skill_%d" % i)))]

func _physics_process(_d: float) -> void:
	Outline.light(player.global_position + Vector2(0, -30))
	near = {}
	var bd := 96.0
	for s in spots:
		var d := Mover.gap(player.global_position, s)
		if d < bd:
			bd = d
			near = s
	if not near.is_empty() and (Input.is_action_just_pressed("interact") or InputSetup.pad and Input.is_action_just_pressed("dash")) and player.controls_enabled:      # nothing chases him here: A opens what he stands at
		_use(near.id as String)
	_over.queue_redraw()

# --- what stands about ---------------------------------------------------------------------------------------------
func _set_out(what: String, p: Vector2, h: float, back: bool) -> void:
	if DisplayServer.get_name() == "headless": return
	var tex := WeaponArt._load("res://art/props/real/%s.png" % what)
	var lamp := what.ends_with("_column")
	var burns := lamp or what.contains("candelabra") or what.contains("brazier")
	if back: Dressing.card(stage, tex, p, h, false, not burns)
	else:
		var n := Node2D.new()
		n.position = p
		n.draw.connect(func() -> void: Room.put_tex(n, tex, Vector2.ZERO, h, false))
		add_child(n)
		if not burns: stage.shade(null, p + Vector2(0, -6), minf(tex.get_width() * h / tex.get_height() * 0.31, 30.0), h * 0.92)
	if not burns: return
	stage.torch(p + Vector2(0, 8), h * 0.92, Color(1.0, 0.74, 0.44), 340.0 if lamp else 250.0, 1.7 if lamp else 1.1)
	if what.contains("brazier"): Dressing.flame(stage, p, h, Color(1.0, 0.62, 0.28), 0.62)
	if lamp:      # the light in its glass
		var l := TexLayer.light(self, p + Vector2(0, -h + 15.0), 34.0, Color(1.0, 0.78, 0.42), 1.0, 0.06)
		l.z_index = 6

const NPC_H := 146.0
const BODY: Dictionary = {"veteran": "dread_knight"}      ## whose model he shares
## One of those who live here, sorted by depth with everybody else. They turn to whoever comes; the lantern, the card stay in their hand.
func _npc(id: String) -> void:
	var n := Node2D.new()
	n.name = id
	n.position = AT[id]
	add_child(n)
	n.draw.connect(func() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		var lit := Color(1.18, 1.14, 1.08) if not near.is_empty() and near.id == id else Color.WHITE
		n.draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.28))
		for i in 3: n.draw_circle(Vector2.ZERO, 30.0 * (0.9 + i * 0.16), Color(0, 0, 0, 0.2))
		n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var to_him := player.global_position - n.position
		var body: String = BODY.get(id, id)
		if Puppets.has(body): Puppets.show_on(n, n, body, "Idle", t, to_him if to_him.length() < 170.0 else Vector2(signf(START.x - n.position.x) * 0.5, 1.0), NPC_H, Vector2.ZERO, t, lit)
		else:
			var tex := WeaponArt.npc(id if not BODY.has(id) else "keeper", 0)
			var h := NPC_H + sin(t * 2.0 + n.position.x) * 1.5
			n.draw_texture_rect(tex, Rect2(-tex.get_width() * h / tex.get_height() * 0.5, -h, tex.get_width() * h / tex.get_height(), h), false, lit)
		var f := UiTheme.display()
		n.draw_string_outline(f, Vector2(-120, 26), GuideUi.NAME[id], HORIZONTAL_ALIGNMENT_CENTER, 240, 15, 5, Color(0, 0, 0, 0.85))
		n.draw_string(f, Vector2(-120, 26), GuideUi.NAME[id], HORIZONTAL_ALIGNMENT_CENTER, 240, 15, UiTheme.GOLD)
		if StoryData.has_new(save, id): Telegraph.gold_mark(n, Vector2(0, -138 + sin(t * 3.0) * 4.0)))
	get_tree().process_frame.connect(n.queue_redraw)

## Who the others are, over their heads, and what each of them is busy with.
func _draw_friends() -> void:
	if others == null: return
	for f in others.friends.values():
		var p: Player = f.p
		var at := Stage.where(p) + Vector2(-150, -Player.HERO3_H - 26.0)
		var c := (ClassData.get_def(p.weapons.cls).color as Color).lerp(Color.WHITE, 0.6)
		for q in [[p.called, UiTheme.display(), 16, c, 0.0], [f.at, UiTheme.get_theme().default_font, 14, Color(0.85, 0.8, 0.72), 17.0]]:
			if q[0] == "": continue
			_over.draw_string_outline(q[1], at + Vector2(0, q[4]), q[0], HORIZONTAL_ALIGNMENT_CENTER, 300, q[2], 5, Color(0, 0, 0, 0.9))
			_over.draw_string(q[1], at + Vector2(0, q[4]), q[0], HORIZONTAL_ALIGNMENT_CENTER, 300, q[2], q[3])

## The two boards on the houses beside the square, that say which way is what.
func _draw() -> void:
	var f := UiTheme.display()
	for q in SIGNS:
		var r := Rect2((q[0] as Vector2) - Vector2(84, 25), Vector2(168, 50))
		draw_style_box(Hud._frame(0.14, 0.92), r)
		draw_string(f, r.position + Vector2(0, 23), q[1], HORIZONTAL_ALIGNMENT_CENTER, 168, 15, UiTheme.GOLD)
		draw_string(UiTheme.get_theme().default_font, r.position + Vector2(0, 39), q[2], HORIZONTAL_ALIGNMENT_CENTER, 168, 12, Color(0.82, 0.76, 0.66))

## What he stands at, over it or under it where there is no room.
func _draw_near() -> void:
	_draw_friends()
	if near.is_empty(): return
	var box: Rect2 = near.box
	var seen := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	var says := ("Click, or [%s]:  " % InputSetup.word("interact") if not InputSetup.pad else "") + (near.label as String)
	var wide := maxf(480.0, UiTheme.display().get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 56.0)
	var at := Vector2(clampf(box.get_center().x - wide * 0.5, seen.position.x + 12.0, seen.end.x - wide - 12.0), box.position.y - 52.0 if box.position.y - seen.position.y > 70.0 else maxf(box.end.y + 12.0, player.global_position.y + 30.0))
	_over.draw_style_box(Hud._frame(0.14, 0.85), Rect2(at, Vector2(wide, 44)))
	if InputSetup.pad: PadSign.draw(_over, "dash", at + Vector2(26, 22), 11.0)
	_over.draw_string(UiTheme.display(), at + Vector2(14 if InputSetup.pad else 0, 28), says, HORIZONTAL_ALIGNMENT_CENTER, wide, 15, Color(1, 0.95, 0.7))
