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
var save_ref = null               ## the save this run was started from: items go into it the moment they are taken
var plan: Array = []              ## one def per floor: theme, boss, level, depth, seed
var dropped: int = 0              ## items this floor has dropped
var found: Array[String] = []     ## items taken this run

func start(save: Dictionary, weapon_id: String, seed_val: int = -1, level: int = 0) -> void:
	if seed_val < 0:
		rng.randomize()
	else:
		rng.seed = seed_val
	rs = RunState.new()
	rs.weapon_id = weapon_id
	rs.level = level
	rs.seed = rng.randi()
	plan = make_plan(rng, level)
	player = Player.new()
	add_child(player)
	dress(player, save, rs)
	player.reset_for_run()
	player.health.died.connect(_on_player_died)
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
		state.levels[worn[sl]] = int((save.get("items", {}) as Dictionary).get(worn[sl], 0))
	state.refresh(p)
	p.health.reset()

## Random themes, none twice, each with a random boss, none twice.
static func make_plan(r: RandomNumberGenerator, level: int) -> Array:
	var themes := range(FloorsData.FLOORS.size())
	var bosses := BossesData.BOSSES.keys()
	var out: Array = []
	for i in RiftData.FLOORS:
		if themes.is_empty(): themes = range(FloorsData.FLOORS.size())
		if bosses.is_empty(): bosses = BossesData.BOSSES.keys()
		out.append({"theme": themes.pop_at(r.randi() % themes.size()), "boss": bosses.pop_at(r.randi() % bosses.size()), "level": level, "depth": i, "seed": r.randi()})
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

func load_room() -> void:
	if room != null and is_instance_valid(room):
		if player.get_parent() == room:
			room.remove_child(player)
		room.queue_free()
	dropped = 0
	room = Room.new()
	room.setup(plan[rs.floor_i] as Dictionary, player)
	room.shrine_used = _event
	add_child(room)
	room.cleared.connect(_on_cleared)
	room.exit_entered.connect(_advance)
	room.enemy_died.connect(_on_enemy_died)
	room_loaded.emit(room)

func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("interact") and room != null and not over and player.controls_enabled and (screens == null or not screens.open):
		var t := room.near_thing()
		if not t.is_empty():
			room.use(t)

# --- rewards -------------------------------------------------------------------------------------------------------
func _pay(n: float) -> void:
	rs.shards += roundi(n * RiftData.shard_mult(rs.level))

func _on_enemy_died(e: Enemy) -> void:
	rs.kills += 1
	if e is Boss:
		_pay((e.def.reward as int) + ProgressionData.BOSS_SHARDS + 20 * rs.floor_i)
		for i in mini(RiftData.BOSS_ITEMS, RiftData.MAX_ITEMS - dropped):
			_drop(e.global_position, RiftData.boss_rarity(rs.level) if i == 0 else "common")
		return
	if e.points <= 0.0 and e.kind == "":
		return   # called up by a boss: worth nothing
	_pay(ProgressionData.ELITE_SHARDS if e.kind != "" else ProgressionData.SHARDS_PER_KILL + rs.floor_i)
	for i in 2 if e.kind == "leader" else (1 if e.kind != "" or rng.randf() < RiftData.ORB_CHANCE else 0):
		BloodOrb.spill(room, room._free(e.global_position + Vector2(i * 30.0, 0)))
	var chance := 0.9 if e.kind == "leader" else (0.3 if e.kind == "champion" else 0.012)
	if dropped < RiftData.MAX_ITEMS - RiftData.BOSS_ITEMS and rng.randf() < chance:
		_drop(e.global_position, "rare" if e.kind == "leader" else "common")

func _drop(from: Vector2, min_rarity: String) -> void:
	var best := {}   # what he wears at this level or better is not dropped again
	for sl in rs.relics:
		if int(rs.levels.get(rs.relics[sl], 0)) >= rs.level:
			best[sl] = rs.relics[sl]
	var pick := RewardRoller.roll(rs.weapon_id, best, rng, 1, min_rarity)
	if pick.is_empty():
		return
	dropped += 1
	var id := pick[0]
	if screens == null or auto_pick:
		take_item(id, rs.level)
		return
	_lay(Loot.drop(room, id, rs.level, from, room._free(from + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20.0, 80.0))))

## E looks at it; looking and walking on leaves it where it is.
func _lay(l: Loot) -> void:
	var d := RelicsData.get_def(l.id)
	room.things.append({"pos": l.position, "label": "%s  (%s)" % [d.name, (d.rarity as String).capitalize()], "act": func() -> void:
		screens.loot(l.id, l.level, rs, func(slot: String) -> void:
			take_item(l.id, l.level, slot)
			l.queue_free(),
			func() -> void:
				salvage(l.id)
				l.queue_free(),
			func() -> void: _lay(l))})

func salvage(id: String) -> void:
	_pay(RelicsData.SALVAGE[RelicsData.get_def(id).rarity] as int)

## Worn at once and owned for good. slot "" = the automatic choice (an empty slot, else the weaker of a pair).
func take_item(id: String, lvl: int, slot: String = "") -> void:
	if not rs.equip(id, player, slot, lvl):
		salvage(id)
		return
	found.append(id)
	if save_ref == null:
		return
	var items: Dictionary = save_ref.items
	items[id] = maxi(int(items.get(id, 0)), lvl)
	(save_ref.worn as Dictionary)[rs.weapon_id] = rs.relics.duplicate()
	SaveService.save_data(save_ref)

func _event() -> void:
	if screens == null or auto_pick:
		event_choice("heal")
		return
	screens.event([{"id": "heal", "label": "Drink from the shrine: heal 40%"},
		{"id": "wager", "label": "Wager: lose 20% health, an Epic or better item falls"},
		{"id": "shards", "label": "Take the offering: +25 shards"}], event_choice)

func event_choice(id: String) -> void:
	match id:
		"heal":
			player.health.heal(player.health.max_health * 0.4)
		"shards":
			_pay(25)
		"wager":
			player.health.take_damage(player.health.max_health * 0.2, true)
			if not player.health.is_dead() and dropped < RiftData.MAX_ITEMS:
				_drop(player.global_position, "epic")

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
	await get_tree().create_timer(1.0).timeout
	finish(false)

func finish(victory: bool) -> void:
	if over:
		return
	over = true
	finished.emit(victory, {"victory": victory, "floor": rs.floor_i, "level": rs.level, "kills": rs.kills, "shards": rs.shards, "weapon": rs.weapon_id, "found": found})
