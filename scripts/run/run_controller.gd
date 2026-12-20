class_name RunController
extends Node2D
## Owns one run: 5 floors x 5 rooms. Loads rooms, grants rewards, advances, ends on death/victory.

signal finished(victory: bool, summary: Dictionary)
signal room_loaded(room: Room)

var rs := RunState.new()
var player: Player
var room: Room
var screens: Screens = null       ## null => rewards auto-pick (tests / headless)
var auto_pick: bool = false
var rng := RandomNumberGenerator.new()
var over: bool = false

var save_ref = null   ## the save this run was started from (found relics go into it)

func start(save: Dictionary, weapon_id: String, seed_val: int = -1) -> void:
	if seed_val < 0:
		rng.randomize()
	else:
		rng.seed = seed_val
	rs = RunState.new()
	rs.weapon_id = weapon_id
	rs.seed = rng.randi()
	player = Player.new()
	add_child(player)
	player.equip(weapon_id)
	for id in (save.get("perm", {}) as Dictionary):
		var d: Dictionary = ProgressionData.PERM[id]
		player.mods.add(d.stat as String, (d.per as float) * ((save.perm as Dictionary)[id] as int))
	player.mods.add_all(TreeData.mods_for(((save.get("tree", {}) as Dictionary).get(weapon_id, []) as Array), weapon_id))
	var eq: Dictionary = (save.get("armor", {}) as Dictionary).get("equipped", {})
	player.mods.add_all(ArmorData.total_mods(eq))
	player.mods.add_all(StoryData.gift_mods(save))   # NPC gifts last every run
	player.set_gear(eq)
	player.apply_mods()
	player.reset_for_run()
	player.health.died.connect(_on_player_died)
	save_ref = save
	var kept: String = save.get("start_relic", "")
	if kept != "" and rs.can_take(kept):   # the Reliquary's relic (a weapon or set relic only with its weapon)
		rs.equip(kept, player)
	load_room()

func jump(floor_i: int, room_i: int) -> void:
	rs.floor_i = clampi(floor_i, 0, 4)
	rs.room_i = clampi(room_i, 0, 4)
	rs.plan = []
	load_room()

func load_room() -> void:
	if rs.plan.is_empty():
		rs.plan = RoomPlanner.plan(rs.floor_i, rs.seed)
	if room != null and is_instance_valid(room):
		if player.get_parent() == room:
			room.remove_child(player)
		room.queue_free()
	room = Room.new()
	room.setup(rs.plan[rs.room_i] as Dictionary, player)
	add_child(room)
	room.cleared.connect(_on_cleared)
	room.exit_entered.connect(_advance)
	room.enemy_died.connect(_on_enemy_died)
	room_loaded.emit(room)

func _on_enemy_died(e: Enemy) -> void:
	rs.kills += 1
	if e is Boss:
		rs.shards += (e.def.reward as int) + 0
	else:
		rs.shards += ProgressionData.SHARDS_PER_KILL + rs.floor_i

func _on_cleared() -> void:
	match room.type:
		"boss":
			rs.shards += ProgressionData.BOSS_SHARDS + 20 * rs.floor_i
			if rs.floor_i >= 4:
				finish(true)
				return
			_offer(RewardRoller.roll(rs.weapon_id, rs.relics, rng, 3, "epic"))
		"event":
			_event()
		"reward":
			player.health.heal(player.health.max_health * 0.25)
			_offer(RewardRoller.roll(rs.weapon_id, rs.relics, rng, 3, "rare"))
		"elite":
			_offer(RewardRoller.roll(rs.weapon_id, rs.relics, rng, 3, "rare"))
		_:
			_offer(RewardRoller.roll(rs.weapon_id, rs.relics, rng, 3))

func _offer(choices: Array[String]) -> void:
	if choices.is_empty():
		room.exit_open = true
	elif screens == null or auto_pick:
		pick_relic(choices[0])
	else:
		screens.reward(choices, rs, pick_relic)

## slot "" = the automatic choice (an empty slot, else the weaker of a pair).
func pick_relic(id: String, slot: String = "") -> void:
	rs.equip(id, player, slot)
	var found: Array = save_ref.get("relics_found", []) if save_ref != null else []
	if save_ref != null and not found.has(id):   # the Reliquary can enshrine any relic once found
		found.append(id)
		save_ref["relics_found"] = found
	room.exit_open = true

func _event() -> void:
	var opts := [{"id": "heal", "label": "Drink from the shrine: heal 40%"},
		{"id": "wager", "label": "Wager: lose 20% health, claim an Epic+ relic"},
		{"id": "shards", "label": "Take the offering: +25 shards"}]
	if screens == null or auto_pick:
		event_choice("heal")
	else:
		screens.event(opts, event_choice)

func event_choice(id: String) -> void:
	match id:
		"heal":
			player.health.heal(player.health.max_health * 0.4)
			room.exit_open = true
		"shards":
			rs.shards += 25
			room.exit_open = true
		"wager":
			player.health.take_damage(player.health.max_health * 0.2, true)
			if player.health.is_dead():
				return
			_offer(RewardRoller.roll(rs.weapon_id, rs.relics, rng, 3, "epic"))

func _advance() -> void:
	if over:
		return
	rs.room_i += 1
	if rs.room_i >= 5:
		rs.room_i = 0
		rs.floor_i += 1
		rs.plan = []
		if rs.floor_i >= 5:
			finish(true)
			return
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
	finished.emit(victory, {"victory": victory, "floor": rs.floor_i, "room": rs.room_i, "kills": rs.kills, "shards": rs.shards, "weapon": rs.weapon_id})
