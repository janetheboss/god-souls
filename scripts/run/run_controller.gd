class_name RunController
extends Node2D
## Owns one run: a rift of RiftData.FLOORS floors, each a random theme with a random boss. Loads the floors, drops items, answers
## what the hero uses (loot, shrine, portal), ends on death or when the last boss falls.

signal finished(victory: bool, summary: Dictionary)
signal room_loaded(room: Room)

var rs := RunState.new()
var player: Player
var room: Room
var screens: Screens = null       ## null => items are taken without asking (tests / headless)
var auto_pick: bool = false
var rng := RandomNumberGenerator.new()
var over: bool = false
var streak: int = 0               ## Slaughter: kills with no pause between them
var streak_t: float = 0.0
var save_ref = null               ## the save this run was started from: items go into it the moment they are taken
var plan: Array = []              ## one def per floor: theme, boss, level, depth, seed
var dropped: int = 0              ## items this floor has dropped
var found: Array[String] = []     ## items taken this run
var run_items: Array[String] = [] ## what he may wear in this run: the chosen three, and what he found

func start(save: Dictionary, weapon_id: String, seed_val: int = -1, level: int = 0, terms: Array = []) -> void:
	if seed_val < 0:
		rng.randomize()
	else:
		rng.seed = seed_val
	rs = RunState.new()
	rs.weapon_id = weapon_id
	rs.level = level
	rs.terms = WagerData.clean(terms) if level > 0 else []
	rs.seed = rng.randi()
	plan = make_plan(rng, level)
	player = Player.new()
	add_child(player)
	dress(player, save, rs)
	player.life_share = WagerData.times(rs.terms, "life")
	player.weapons.power_share = WagerData.times(rs.terms, "power")
	player.apply_mods()
	run_items.assign(rs.relics.values())
	player.reset_for_run()
	player.health.died.connect(_on_player_died)
	player.reached.connect(func(t: Dictionary) -> void:
		if room != null and not over and (screens == null or not screens.open):
			room.use(t))
	save_ref = save
	load_room()

## The hero as his save has him: weapon, gems, armour, NPC gifts and the items this weapon wears.
static func dress(p: Player, save: Dictionary, state: RunState) -> void:
	var w := state.weapon_id
	p.mods.clear()
	p.equip(w)
	p.mods.add_all(GemData.mods_for((save.get("gems", {}) as Dictionary).get(w, {}) as Dictionary, w))
	var eq: Dictionary = (save.get("armor", {}) as Dictionary).get("equipped", {})
	p.mods.add_all(ArmorData.total_mods(eq))
	p.mods.add_all(StoryData.gift_mods(save))   # NPC gifts last every run
	p.set_gear(eq)
	var worn: Dictionary = (save.get("worn", {}) as Dictionary).get(w, {})
	for sl in worn:
		state.relics[sl] = worn[sl]
		state.items[worn[sl]] = ItemData.of((save.get("items", {}) as Dictionary).get(worn[sl], 0))
	state.refresh(p)
	p.skills.setup(w, (save.get("gems", {}) as Dictionary).get(w, {}) as Dictionary)
	p.health.reset()

## Seven different places in a random order, each guarded by one who belongs there, nobody twice.
static func make_plan(r: RandomNumberGenerator, level: int) -> Array:
	var themes := FloorsData.ready_ones()
	var met: Array = []
	var out: Array = []
	for i in RiftData.FLOORS:
		var t: int = themes.pop_at(r.randi() % themes.size())
		var fresh := func(b: String) -> bool: return not met.has(b)
		var own := BossesData.ready_ones(t).filter(fresh)
		if own.is_empty():   # all who may guard it have been met: someone from elsewhere stands in
			for q in BossesData.HOME.size(): own += BossesData.ready_ones(q).filter(fresh)
		if own.is_empty(): own = ["gate_warden"]
		var b: String = own[r.randi() % own.size()]
		met.append(b)
		out.append({"theme": t, "boss": b, "level": level, "depth": i, "seed": r.randi()})
	return out

## Debug and tests: the theme with its own boss, on this floor of the run. at_boss: the bar is full and he stands in the arena.
func jump(theme: int, at_boss: bool = false, boss_id: String = "") -> void:
	var t := clampi(theme, 0, FloorsData.FLOORS.size() - 1)
	plan[rs.floor_i] = {"theme": t, "boss": boss_id if boss_id != "" else FloorsData.get_floor(t).boss, "level": rs.level, "depth": rs.floor_i, "seed": rng.randi()}
	load_room()
	if at_boss:
		room.packs.clear()
		room.kill_all()
		room.fill_bar()
		room.place_hero(room.arena_rect().position + Vector2(600, 560))

func _exit_tree() -> void:
	WeaponArt.fetch([], false)      # nothing left half made on another core

func load_room() -> void:
	player.skills.clear()
	if room != null and is_instance_valid(room):
		if player.get_parent() == room:
			room.remove_child(player)
		room.queue_free()
	dropped = 0
	room = Room.new()
	var fl: Dictionary = plan[rs.floor_i]
	fl["terms"] = rs.terms
	room.setup(fl, player)
	room.shrine_used = _event
	add_child(room)
	room.cleared.connect(_on_cleared)
	room.exit_entered.connect(_advance)
	room.enemy_died.connect(_on_enemy_died)
	room_loaded.emit(room)
	# the next floor's pictures, and all who live here and there, are made ready while he fights
	var met := {fl.boss: true}
	for pk in room.packs:
		for f in pk.foes: met[f.id] = true
	if rs.floor_i + 1 < plan.size():
		var to: Dictionary = plan[rs.floor_i + 1]
		var next := FloorsData.get_floor(to.theme as int)
		WeaponArt.fetch(Terrain.pictures(next), false)
		for id in (next.enemies as Array) + (next.get("guests", []) as Array) + [to.boss]: met[id] = true
	Puppets.expect(met.keys())

func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("interact") and room != null and not over and player.controls_enabled and (screens == null or not screens.open):
		var t := room.near_thing()
		if not t.is_empty():
			room.use(t)

# --- rewards -------------------------------------------------------------------------------------------------------
func _pay(n: float) -> void:
	rs.shards += roundi(n * RiftData.shard_mult(rs.level) * WagerData.pays(rs.terms))

## Slaughter: kill on kill. Every tenth gives Power at once; when it ends it pays shards for its length.
const STREAK_S := 3.0
const STREAK_MIN := 10
const STREAK_POWER := 25.0

func _process(delta: float) -> void:
	if streak > 0:
		streak_t -= delta
		if streak_t <= 0.0:
			end_streak()

func _streak_up() -> void:
	streak += 1
	streak_t = STREAK_S
	if streak % STREAK_MIN == 0:
		player.weapons.power = minf(player.weapons.power + STREAK_POWER, WeaponController.POWER_MAX)
		Sfx.play("slaughter")
		Fx.ring(room, player.global_position, 120.0, Color(0.9, 0.12, 0.08), 0.4)

func end_streak() -> void:
	if streak >= STREAK_MIN:
		var had := rs.shards
		_pay(streak * 0.5)
		Fx.popup(room, player.global_position + Vector2(0, -120), "Slaughter %d: +%d shards" % [streak, rs.shards - had], UiTheme.GOLD, true)
	streak = 0

func _on_enemy_died(e: Enemy) -> void:
	rs.kills += 1
	if e is Boss or e.points > 0.0 or e.kind != "":   # not what a boss calls up: that could be farmed
		_streak_up()
	if e is Boss:
		_pay((e.def.reward as int) + ProgressionData.BOSS_SHARDS + 20 * rs.floor_i)
		for i in mini(RiftData.BOSS_ITEMS, RiftData.MAX_ITEMS - dropped):
			_drop(e.global_position, i == 0)
		return
	if e.points <= 0.0 and e.kind == "":
		return   # called up by a boss: worth nothing
	_pay(ProgressionData.ELITE_SHARDS if e.kind != "" else ProgressionData.SHARDS_PER_KILL + rs.floor_i)
	for i in 0 if rs.terms.has("dry") else 1 if e.kind == "leader" or rng.randf() < (RiftData.ELITE_ORB if e.kind != "" else RiftData.ORB_CHANCE) else 0:
		BloodOrb.spill(room, room._free(e.global_position + Vector2(i * 30.0, 0)))
	var chance := 0.9 if e.kind == "leader" else (0.3 if e.kind == "champion" else 0.012)
	if dropped < RiftData.MAX_ITEMS - RiftData.BOSS_ITEMS and rng.randf() < chance:
		_drop(e.global_position)

func _drop(from: Vector2, set_piece: bool = false) -> void:   # what he already has can drop again: its lines are new
	dropped += 1
	var called := RewardRoller.calling(rs.relics)
	var id := RewardRoller.roll(rs.weapon_id, rs.relics, rng, set_piece)
	var copy := ItemData.roll(rng, id, rs.level, rs.terms.size())   # each term accepted is another throw for every line
	if screens == null or auto_pick:
		if rs.spoils(id): salvage(id)
		else: take_item(id, copy)
		return
	_lay(Loot.drop(room, id, copy, from, room._free(from + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20.0, 80.0)), called != "" and RelicsData.get_def(id).set == called or ItemData.luck_of(copy) >= 85))

func owned(id: String) -> Variant:
	return (save_ref.items as Dictionary).get(id) if save_ref != null else null

## A click looks at it; looking and walking on leaves it where it is.
func _lay(l: Loot) -> void:
	var d := RelicsData.get_def(l.id)
	room.things.append({"pos": l.position, "label": "%s  (%s)" % [d.name, "Legendary" if d.set == "" else RelicsData.SETS[d.set].name], "act": func() -> void:
		screens.loot(l.id, l.item, rs, owned(l.id), func(slot: String, own: bool) -> void:
			if own:   # his own copy is the better one: it goes on, and this one is broken down
				rs.equip(l.id, player, slot, owned(l.id))
				if not run_items.has(l.id): run_items.append(l.id)
				salvage(l.id)
			else:
				take_item(l.id, l.item, slot, true)
			l.queue_free(),
			func() -> void:
				salvage(l.id)
				l.queue_free(),
			func() -> void: _lay(l))})

func salvage(id: String) -> void:
	_pay(RelicsData.SALVAGE[RelicsData.get_def(id).rarity] as int)

## Worn at once for this run, and owned for good (the Reliquary chooses what the next run begins with). slot "" = the automatic
## choice (an empty slot, else the weaker of a pair). chosen: the player said so; otherwise only a better copy replaces his own.
func take_item(id: String, copy: Variant, slot: String = "", chosen: bool = false) -> void:
	var item := ItemData.of(copy)
	var had: Variant = owned(id)
	if not chosen and had != null and not ItemData.better(item, had):
		item = ItemData.of(had)
		if rs.relics.values().has(id):
			salvage(id)
			return
	if not rs.equip(id, player, slot, item):
		salvage(id)
		return
	found.append(id)
	if not run_items.has(id): run_items.append(id)
	if save_ref == null:
		return
	(save_ref.items as Dictionary)[id] = item
	SaveService.save_data(save_ref)

func _event(leave: Callable = Callable()) -> void:
	if screens == null or auto_pick:
		event_choice("heal")
		return
	screens.event([{"id": "heal", "label": "Drink from the shrine: heal 40%"},
		{"id": "wager", "label": "Wager: lose 20% health, a piece of a set falls"},
		{"id": "shards", "label": "Take the offering: +25 shards"}], event_choice, leave)

func event_choice(id: String) -> void:
	match id:
		"heal":
			player.health.heal(player.health.max_health * 0.4)
		"shards":
			_pay(25)
		"wager":
			player.health.take_damage(player.health.max_health * 0.2, true)
			if not player.health.is_dead() and dropped < RiftData.MAX_ITEMS:
				_drop(player.global_position, true)

# --- the way down --------------------------------------------------------------------------------------------------
func last_floor() -> bool:
	return rs.floor_i >= RiftData.FLOORS - 1

func _on_cleared() -> void:
	if last_floor() and (screens == null or auto_pick):
		finish(true)

func _advance() -> void:
	if over:
		return
	if last_floor():
		finish(true)
		return
	rs.floor_i += 1
	player.health.heal(player.health.max_health * 0.3)
	load_room()

func _on_player_died() -> void:
	if over:
		return
	get_tree().create_timer(1.0).timeout.connect(finish.bind(false))   # forgotten with the run, if he leaves it first

func finish(victory: bool) -> void:
	if over:
		return
	end_streak()
	over = true
	finished.emit(victory, {"victory": victory, "floor": rs.floor_i, "level": rs.level, "terms": rs.terms, "kills": rs.kills, "shards": rs.shards, "weapon": rs.weapon_id, "found": found})
