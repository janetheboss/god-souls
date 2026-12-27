class_name RunController
extends Node2D
## Owns one run: a rift of RiftData.FLOORS floors, each a random theme with a random boss. Loads the floors, drops items, answers
## what the hero uses (loot, shrine, portal), ends on death or when the last boss falls.

signal finished(victory: bool, summary: Dictionary)
signal picked(item: Dictionary)      ## it is in his inventory, and in the chest
signal room_loaded(room: Room)

var rs := RunState.new()
var player: Player
var room: Room
var screens: Screens = null       ## null => what falls is his at once, and the tree gives what it likes (tests / headless)
var auto_pick: bool = false
var veil: Callable                ## Game.behind
var rng := RandomNumberGenerator.new()
var over: bool = false
var streak: int = 0               ## Slaughter: kills with no pause between them
var streak_t: float = 0.0
var save_ref = null               ## the save this run was started from: items go into it the moment they are taken
var plan: Array = []              ## one def per floor: theme, boss, level, depth, seed
var dropped: int = 0              ## items this floor has dropped
var found: Array[Dictionary] = [] ## items taken this run
var bag: Array[Dictionary] = []   ## what he may wear in this run: what he came in, and what he found

## tier: how hard the dungeon burns (-1: as it fits him). from: a dungeon he left, at the start of the floor it says (kept).
func start(save: Dictionary, cls: String, seed_val: int = -1, level: int = 0, terms: Array = [], tier: int = -1, from: Dictionary = {}) -> void:
	if seed_val < 0:
		rng.randomize()
	else:
		rng.seed = seed_val
	rs = RunState.new()
	rs.cls = cls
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
	bag.assign(rs.items.values())
	player.reset_for_run()
	player.health.died.connect(_on_player_died)
	player.reached.connect(func(t: Dictionary) -> void:
		if room != null and not over and (screens == null or not screens.open):
			room.use(t))
	save_ref = save
	rs.deals = RiftData.known((save.get("deals", {}) as Dictionary).get(cls, {}) as Dictionary, RiftData.guess(rs.seen()))
	if level == 0:
		rs.tier = tier if tier >= 0 else TierData.fits(rs.deals, RunState.numbers(player.mods)[1])
		save.erase("down")      # there is one dungeon at a time
	if not from.is_empty():
		rs.tier = from.tier
		rs.floor_i = from.floor
		rs.kills = from.kills
		rs.falls = from.falls
		rs.keys = from.keys
		rs.paid = from.paid
		plan = (from.plan as Array).duplicate(true)
		for uid in from.found:
			if (save.items as Dictionary).has(uid): found.append(save.items[uid])
		for it in found: if not bag.any(func(o: Dictionary) -> bool: return is_same(o, it)): bag.append(it)
		player.boons.blessed = (from.blessed as Dictionary).duplicate()
		player.apply_mods()
		player.health.reset()
	load_room()

## What has happened since then and stays so, whether he leaves or not: his falls, the keystones, what he found, a Debtor who has paid. Is the guardian down, he goes
## on from the next floor.
func _note() -> void:
	if save_ref == null or rs.level > 0 or not save_ref.has("down") or over: return
	if room != null and room.state == "cleared" and not last_floor() and save_ref.down.floor == rs.floor_i:
		save_ref["down"] = kept()
		save_ref.down.floor = rs.floor_i + 1
		save_ref.down.paid = false
	save_ref.down.merge({"falls": rs.falls, "keys": rs.keys, "found": found.map(func(it: Dictionary) -> String: return it.get("uid", ""))}, true)
	if save_ref.down.floor == rs.floor_i: save_ref.down.paid = rs.paid
	_write()

## The dungeon as it is at the start of this floor, for the save: he may leave it, and go on from here.
func kept() -> Dictionary:
	return {"paid": rs.paid, "cls": rs.cls, "tier": rs.tier, "floor": rs.floor_i, "kills": rs.kills, "falls": rs.falls, "keys": rs.keys, "blessed": player.boons.blessed.duplicate(),
		"found": found.map(func(it: Dictionary) -> String: return it.get("uid", "")), "plan": plan.map(func(f: Dictionary) -> Dictionary: return {"theme": f.theme, "boss": f.boss, "level": 0, "depth": f.depth, "seed": f.seed})}

## The hero as his save has him: class, what is learned for it, armour, NPC gifts and the relics he chose for it.
static func dress(p: Player, save: Dictionary, state: RunState) -> void:
	var w := state.cls
	p.mods.clear()
	p.equip(w, GemData.of(save, w))
	p.mods.add_all(GemData.mods_for(GemData.of(save, w), w))
	p.mods.add_all(StoryData.gift_mods(save))   # NPC gifts last every run
	p.mods.add_all(ParagonData.mods(save))
	for sl in Chest.worn(save, w):
		var it := Chest.get_item(save, Chest.worn(save, w)[sl])
		if it.is_empty(): continue
		state.relics[sl] = it.id
		state.items[sl] = it
	state.cube = Cube.on(save, w).values()
	state.refresh(p)
	p.health.reset()

## Seven different places in a random order; who will come up there, nobody knows: any boss there is, none twice.
static func make_plan(r: RandomNumberGenerator, level: int) -> Array:
	var themes := FloorsData.ready_ones()
	var who := BossesData.ready_all()
	var out: Array = []
	for i in RiftData.FLOORS:
		var t: int = themes.pop_at(r.randi() % themes.size())
		var b: String = who.pop_at(r.randi() % who.size()) if not who.is_empty() else "gate_warden"
		out.append({"theme": t, "boss": b, "level": level, "depth": i, "seed": r.randi()})
	return out

## Debug and tests: the theme with its own boss, on this floor of the run. at_boss: he stands in the great hall, and the boss is there already.
func jump(theme: int, at_boss: bool = false, boss_id: String = "") -> void:
	var t := clampi(theme, 0, FloorsData.FLOORS.size() - 1)
	plan[rs.floor_i] = {"theme": t, "boss": boss_id if boss_id != "" else FloorsData.get_floor(t).boss, "level": rs.level, "depth": rs.floor_i, "seed": rng.randi()}
	load_room()
	if at_boss:
		room.packs.clear()
		room.kill_all()
		room.place_hero(room.arena_rect().position + Vector2(600, 560))
		room.full = true
		room.progress = 1.0
		room._boss_wakes()

func _exit_tree() -> void:
	sweep()      # he walks away from it: what lies there is his all the same
	WeaponArt.fetch([], false)      # nothing left half made on another core
	Room.joined()

func load_room() -> void:
	var called := player.skills.packed()      # whom he has called up comes along
	player.helpers.clear_all()
	player.skills.clear(true)
	if room != null and is_instance_valid(room):
		sweep()
		if player.get_parent() == room:
			room.remove_child(player)
		room.queue_free()
	dropped = 0
	room = Room.new()
	var fl: Dictionary = plan[rs.floor_i]
	fl["terms"] = rs.terms
	fl["tier"] = rs.tier
	room.deals = TierData.deals(rs.tier)
	if rs.level == 0 and save_ref != null:
		save_ref["down"] = kept()
		_write()
	room.setup(fl, player)
	room.shrine_used = _event
	add_child(room)
	room.cleared.connect(_on_cleared)
	room.exit_entered.connect(_leave)
	room.enemy_died.connect(_on_enemy_died)
	if room.debtor != null and rs.paid:      # he was here before, and has met him
		room.enemies.erase(room.debtor)
		room.debtor.free()
		room.debtor = null
	if room.debtor != null: room.debtor.spilled.connect(_spill)
	room_loaded.emit(room)
	player.skills.unpack(called)
	# the next floor's pictures, and all who live here and there, are made ready while he fights
	var met := {fl.boss: true, "carrion_rat": true}
	for pk in room.packs:
		for f in pk.foes: met[f.id] = true
	if rs.floor_i + 1 < plan.size():
		var to: Dictionary = plan[rs.floor_i + 1]
		var next := FloorsData.get_floor(to.theme as int)
		WeaponArt.fetch(Terrain.pictures(next) + Dressing.pictures(next), false)
		Room.ahead(to.theme as int, to.seed as int)
		for id in (next.enemies as Array) + (next.get("guests", []) as Array) + [to.boss]: met[id] = true
	for s in SkillsData.of(rs.cls):      # whom he may call, and what he may become
		for k in ["kind", "form"]: if s.has(k): met[s[k]] = true
	for p in player.legend.powers.values(): if p.has("ally"): met[p.ally[0] if p.ally[0] != "loom_mother" else "spider"] = true
	Puppets.expect(met.keys())

func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("interact") and Input.is_action_just_pressed("interact") and room != null and not over and player.controls_enabled and (screens == null or not screens.open):
		var t := room.near_thing()
		if not t.is_empty():
			room.use(t)

# --- rewards -------------------------------------------------------------------------------------------------------
## Only the enhanced rifts pay: the dungeon gives things and a keystone.
func _pay(n: float) -> void:
	if rs.level == 0: return
	rs.shards += roundi(n * RiftData.shard_mult(rs.level) * WagerData.pays(rs.terms) * (1.0 + player.mods.total("shards")))

## Slaughter: kill on kill. Every tenth gives Power at once; when it ends it pays shards for its length.
const STREAK_S := 3.0
const STREAK_MIN := 10
const STREAK_POWER := 25.0

func _process(delta: float) -> void:
	_tick_clock(delta)
	if _rise_t > 0.0:
		_rise_t -= delta
		if _rise_t <= 0.0: _rise()
	if streak > 0:
		streak_t -= delta
		if streak_t <= 0.0:
			end_streak()

func _tick_clock(delta: float) -> void:
	if rs.level == 0 or over or room == null or room.state == "cleared" or player.health.is_dead(): return
	var was := RiftData.TIME - rs.clock
	rs.clock += delta
	for q in [[60.0, "One minute left"], [0.0, "Time is up"]]:
		if was > (q[0] as float) and was - delta <= (q[0] as float):
			Fx.popup(room, player.global_position + Vector2(0, -130), q[1], Color(1.0, 0.45, 0.3), true)
			Sfx.play("boss_phase" if q[0] == 0.0 else "enemy_telegraph")

## What he dealt to this one in a second, the whole fight long: by it the gate knows where he belongs (TierData.fits, RiftData.fits).
func _measure(e: Enemy) -> void:
	if e.health == null or e.health.taken <= 0.0: return
	var k := "boss" if e is Boss else "elite"
	var much := e.health.taken / maxf(e.health.fought, 1.0)
	if e.health.fought < 3.0 and much < (rs.deals[k] as float): return      # it fell too soon to say how much he could: he plays far below his strength
	rs.deals[k] = maxf(lerpf(rs.deals[k] as float, much, 0.6), 200.0)
	rs.deals["of"] = RiftData.guess(rs.seen()).elite
	if save_ref != null and save_ref.has("deals"): save_ref.deals[rs.cls] = rs.deals.duplicate()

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
		Fx.popup(room, player.global_position + Vector2(0, -120), "Slaughter %d%s" % [streak, ": +%d shards" % (rs.shards - had) if rs.shards > had else ""], UiTheme.GOLD, true)
	streak = 0

func _on_enemy_died(e: Enemy) -> void:
	if e.banished: return
	if e is Boss or e.kind != "": _measure(e)
	rs.kills += 1
	if e is Boss or e.points > 0.0 or e.kind != "":   # not what a boss calls up: that could be farmed
		_streak_up()
	if e is Boss:
		_pay((e.def.reward as int) + ProgressionData.BOSS_SHARDS + 20 * rs.floor_i)
		if rs.level == 0 and rs.floor_i in TierData.KEY_FLOORS: _give_key(e.global_position)
		for i in mini(RiftData.BOSS_ITEMS, most_items() - dropped):
			_drop(e.global_position, i == 0)
		return
	if e is Debtor and not e.uncounted: return _settle(e)
	if e.points <= 0.0 and e.kind == "":
		return   # called up by a boss: worth nothing
	_pay(ProgressionData.ELITE_SHARDS if e.kind != "" else ProgressionData.SHARDS_PER_KILL + rs.floor_i)
	for i in 0 if rs.terms.has("dry") else 1 if e.kind == "leader" or rng.randf() < (RiftData.ELITE_ORB if e.kind != "" else RiftData.ORB_CHANCE) else 0:
		BloodOrb.spill(room, room._free(e.global_position + Vector2(i * 30.0, 0)))
	if dropped < most_items() - RiftData.BOSS_ITEMS and rng.randf() < (RiftData.DROPS[e.kind] as float) * (1.0 + TierData.more(rs.tier) / 3.0): _drop(e.global_position)

## The Debtor: something falls out of his sack each time he has lost a third of his life, and the rest where he falls. On top of what the floor has to give; shards only
## in an enhanced rift, as ever; in the dungeon now and then a keystone.
const OWES := 220.0
func _spill(at: Vector2) -> void:
	rs.paid = true
	_drop(at)
	dropped -= 1
	_pay(OWES * 0.2)

func _settle(e: Enemy) -> void:
	rs.paid = true
	for i in 2: _drop(e.global_position, i == 0)
	dropped -= 2
	_pay(OWES)
	if rs.level == 0 and rng.randf() < 0.34: _give_key(e.global_position)
	Fx.popup(room, e.global_position + Vector2(0, -120), "Paid in full", Color(1.0, 0.82, 0.35), true)
	Fx.burst(room, e.global_position, Color(1.0, 0.78, 0.25), 40, 170.0)

func most_items() -> int: return RiftData.MAX_ITEMS + TierData.more(rs.tier)

## A keystone, his at once, whatever becomes of him down here.
func _give_key(at: Vector2) -> void:
	rs.keys += 1
	if save_ref != null: save_ref.keystones = (save_ref.keystones as int) + 1
	_write()
	_note()
	Fx.popup(room, at + Vector2(0, -150), "A keystone", Color(0.45, 0.7, 1.0), true)
	Fx.ring(room, at, 150.0, Color(0.35, 0.6, 1.0), 0.6)

func _drop(from: Vector2, set_piece: bool = false) -> void:   # what he already has can drop again: its lines are new
	dropped += 1
	var called := RewardRoller.calling(rs.seen())
	var id := RewardRoller.roll(rs.cls, rs.seen(), rng, set_piece)
	var luck := rs.terms.size()      # each term accepted is another throw for every line, and better odds of something ancient
	var copy := ItemData.roll(rng, id, rs.level, luck, ItemData.rank_roll(rng, rs.level, luck + TierData.luck(rs.tier)))
	_fall(copy, from, called != "" and RelicsData.get_def(id).set == called or ItemData.luck_of(copy) >= 85 or ItemData.rank_of(copy) > 0)

## An item leaves whoever had it. Nobody there to look (tests, the bot): it is taken, and worn if that makes him better.
func _fall(copy: Dictionary, from: Vector2, special: bool) -> void:
	if screens == null or auto_pick:
		keep(copy)
		if rs.wants(copy.id as String, copy): wear(copy)
		return
	_lay(Loot.drop(room, copy.id as String, copy, from, room._free(from + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20.0, 80.0)), special))

## It lies there until he passes: then it is in his inventory, without a question. What he wears he decides there.
const PICK_R := 90.0
const SHOWN := 0.9       ## so long it lies there at least: he shall see what fell
func _lay(l: Loot) -> void:
	room.things.append({"pos": l.position, "id": l.id, "loot": l, "label": "%s  (%s)" % [ItemData.title(l.item), ItemData.sort_of(l.item)], "act": _pick_up.bind(l)})

func _pick_up(l: Loot) -> void:
	room.things = room.things.filter(func(t: Dictionary) -> bool: return not t.has("loot") or not is_same(t.loot, l))
	keep(l.item)
	Sfx.play("loot")
	var from := l.position      # into his bag, for all to see: sparks looked as if it were broken down
	var tw := l.create_tween()
	tw.tween_method(func(k: float) -> void: l.position = from.lerp(player.global_position, k * k), 0.0, 1.0, 0.28)
	tw.tween_callback(func() -> void:
		Fx.ring(l.get_parent(), player.global_position, 36.0, l._hue(), 0.25)
		l.queue_free())

func _physics_process(_delta: float) -> void:
	if room == null or over or player.health.is_dead() or Engine.get_physics_frames() % 4 != 0: return
	for t in room.things.duplicate():
		if t.has("loot") and is_instance_valid(t.loot) and (t.loot as Loot)._t > SHOWN and (t.pos as Vector2).distance_to(player.global_position) < PICK_R: _pick_up(t.loot as Loot)

## It is his: in the chest from this moment, whatever becomes of him, and at hand for the rest of the run.
func keep(copy: Dictionary) -> void:
	found.append(copy)
	bag.append(copy)
	if save_ref != null:
		copy["new"] = true
		Chest.put(save_ref, copy)
		_write()
		_note()
	picked.emit(copy)

## Puts on something he has with him. slot "" = the automatic choice (an empty slot, else the weaker of a pair).
func wear(copy: Dictionary, slot: String = "") -> bool:
	if not rs.equip(copy.id as String, player, slot, copy): return false
	remember()
	return true

## Nobody who has seen him is near: he may change what he can do.
func calm() -> bool:
	return room != null and not over and not room.state in ["rising", "sealed_in"] and not room.enemies.any(func(e: Enemy) -> bool:
		return is_instance_valid(e) and not e.asleep and not e.health.is_dead() and e.global_position.distance_to(player.global_position) < 900.0)

## Other spells or enhancements from now on, as the save has them. What was cooling down goes on; what is new on the bar must first cool down, or each change would be a cast for nothing.
func respell() -> void:
	var sk := player.skills
	var cd := sk.cd.duplicate()
	var had := sk.bar.duplicate()
	sk.setup(rs.cls, GemData.of(save_ref, rs.cls))
	sk.cd = cd
	for i in sk.bar.size(): if not had.has(sk.bar[i]): cd[sk.bar[i]] = maxf(cd.get(sk.bar[i], 0.0) as float, sk.cooldown(i))
	rs.refresh(player)

## What he wears now is what this class wears from now on, in the lobby and in the next run.
func remember() -> void:
	if save_ref == null: return
	var on := {}
	for sl in rs.items: if (rs.items[sl] as Dictionary).has("uid"): on[sl] = rs.items[sl].uid
	save_ref.worn[rs.cls] = on
	_write()

func _write() -> void:
	if save_ref != null: SaveService.save_data(save_ref)

## Everything that still lies on this floor.
func sweep() -> void:
	if room == null or not is_instance_valid(room): return
	for t in room.things.duplicate():
		if not t.has("loot") or not is_instance_valid(t.loot): continue
		room.things.erase(t)
		keep((t.loot as Loot).item)
		(t.loot as Loot).queue_free()

## A great item taken and worn (tests).
func take_item(id: String, copy: Variant, slot: String = "") -> void:
	var it := ItemData.of(copy, id)
	keep(it)
	wear(it, slot)

## The Burning Tree, once a floor: a thing, or a blessing for the whole run; which one, chance decides.
func _event(leave: Callable = Callable()) -> void:
	if screens == null or auto_pick:
		event_choice("blessing")
		return
	screens.event([{"id": "item", "label": "Take a thing: a legendary, or a piece of a set"},
		{"id": "blessing", "label": "Take a blessing: damage, speed, life or quicker spells"}], event_choice, leave)

func event_choice(id: String) -> void:
	match id:
		"item":
			_drop(player.global_position + Vector2(0, 110), rng.randf() < 0.5)
			dropped -= 1      # on top of what the floor has to give
		"blessing": player.boons.bless(Boons.BLESSINGS.keys()[rng.randi() % Boons.BLESSINGS.size()] as String)

# --- the way down --------------------------------------------------------------------------------------------------
func last_floor() -> bool:
	return rs.floor_i >= RiftData.FLOORS - 1

func _on_cleared() -> void:
	_note()
	if last_floor() and (screens == null or auto_pick):
		finish(true)

## Through the portal: the next floor is made while it is dark.
func _leave() -> void:
	if veil.is_valid() and not over and not last_floor(): veil.call(_advance)
	else: _advance()

func _advance() -> void:
	if over:
		return
	if last_floor():
		finish(true)
		return
	rs.floor_i += 1
	rs.paid = false
	player.health.heal(player.health.max_health * 0.3)
	load_room()

## He falls, and rises again: in the dungeon so many times (TierData.RISES), in an enhanced rift as often as he likes, but each time the clock runs on, further than the last.
const RISE_S := 1.7
const TOLL := 5.0
const TOLL_MOST := 30.0
var _rise_t: float = 0.0
func _on_player_died() -> void:
	if over:
		return
	rs.falls += 1
	end_streak()
	if save_ref != null: save_ref.stats.deaths = (save_ref.stats.deaths as int) + 1
	_note()
	if rs.level == 0 and rs.falls > TierData.RISES:
		get_tree().create_timer(1.0).timeout.connect(finish.bind(false))   # forgotten with the run, if he leaves it first
		return
	_rise_t = RISE_S
	if rs.level > 0:
		var toll := toll_of(rs.falls)
		rs.clock += toll
		Fx.popup(room, player.global_position + Vector2(0, -130), "You fell: %d seconds gone" % int(toll), Color(1.0, 0.45, 0.3), true)
	else:
		var left := TierData.RISES - rs.falls
		Fx.popup(room, player.global_position + Vector2(0, -130), "You fell. " + ("The next time is the last" if left == 0 else "You may rise %s more" % ("once" if left == 1 else "twice")), Color(1.0, 0.45, 0.3), true)

static func toll_of(fall: int) -> float: return minf(TOLL * fall, TOLL_MOST)

func _rise() -> void:
	if over or room == null or not player.health.is_dead(): return
	player.reset_for_run()
	player.health.reset()
	player.health.current = player.health.max_health * 0.7
	player.health.changed.emit(player.health.current, player.health.max_health)
	player.health.grace(3.0)
	player.weapons.power = maxf(player.weapons.power, 60.0)
	for e in room.enemies:      # who stood over him is thrown back
		if is_instance_valid(e) and not e is Boss and e.global_position.distance_to(player.global_position) < 300.0: e.knockback((e.global_position - player.global_position).normalized() * 700.0)
	Sfx.play("boon")
	Fx.ring(room, player.global_position, 300.0, Color(1.0, 0.82, 0.4), 0.7)
	Fx.burst(room, player.global_position, Color(1.0, 0.82, 0.4), 30, 150.0)
	if Fx.solid(room) != null: Spells.now.pillar(player.global_position, 70.0, Color(1.0, 0.8, 0.4), 0.9)

func finish(victory: bool) -> void:
	if over:
		return
	end_streak()
	sweep()
	if save_ref != null and rs.level == 0: save_ref.erase("down")      # (a rift leaves the dungeon alone that waits for him)
	_write()
	over = true
	finished.emit(victory, {"tier": rs.tier, "falls": rs.falls, "keys": rs.keys, "left": not victory and not player.health.is_dead(), "victory": victory, "floor": rs.floor_i, "level": rs.level, "terms": rs.terms, "kills": rs.kills, "shards": rs.shards, "class": rs.cls, "found": found,
		"time": rs.clock, "late": rs.level > 0 and rs.clock >= RiftData.TIME})
