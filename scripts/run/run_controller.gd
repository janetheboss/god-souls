class_name RunController
extends Node2D
## Owns one run: a rift of up to RiftData.FLOORS random places and one guardian, who comes when the bar is full, whichever floor that is on. Loads the floors, drops
## items, answers what the hero uses (loot, shrine, portals), ends when he steps out through the portal the guardian leaves.

signal won(summary: Dictionary)      ## the guardian is dead, once a run: what it pays is credited now, whatever comes after
signal finished(victory: bool, summary: Dictionary)
signal picked(item: Dictionary)      ## it is in his inventory, and in the chest
signal room_loaded(room: Room)

var rs := RunState.new()
var player: Player
var sealed: bool = false          ## a keystone rift: what he wears and what he can do stay as they are until it is over
var together: bool = false        ## others are in it, or may come: nothing of it is written into the save as a rift that waits
var party: Array[Dictionary] = []   ## all who are in it, he first: {"p": Player, "rs": what he wears (RunState), "id": who he is on the network}
var room: Room
var screens: Screens = null       ## null => what falls is his at once, and the tree gives what it likes (tests / headless)
var auto_pick: bool = false
var veil: Callable                ## Game.behind
var rng := RandomNumberGenerator.new()
var over: bool = false
var referee: Referee = null       ## watches a keystone rift
var streak: int = 0               ## Slaughter: kills with no pause between them
var streak_t: float = 0.0
var save_ref = null               ## the save this run was started from: items go into it the moment they are taken
var floors: Dictionary = {}       ## floor -> {"shot": how he left it (RiftNet.shot_of), "fog": what he has seen of it, "asked": has he been at its tree}: so it stands when he comes back
var plan: Array = []              ## one def per floor: theme, boss (the same on all), level, depth, seed
var dropped: int = 0              ## items this floor has dropped
var found: Array[Dictionary] = [] ## items taken this run
var bag: Array[Dictionary] = []   ## what he may wear in this run: what he came in, and what he found

## tier: how hard a normal rift burns (-1: as it fits him). from: a rift he left, at the start of the floor it says (kept).
## mates: the other players in it, [{"id": who he is on the network, "save": what of his save tells how his hero is dressed (Party.card)}].
## shared: a rift that is open already (Game.rift): {"plan", "tier", "floor", ...}.
func start(save: Dictionary, cls: String, seed_val: int = -1, level: int = 0, terms: Array = [], tier: int = -1, from: Dictionary = {}, mates: Array = [], shared: Dictionary = {}) -> void:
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
	player = _enter(save, rs)
	bag.assign(rs.items.values())
	party.assign([{"p": player, "rs": rs, "id": 0}])
	for m in mates:
		var his := RunState.new()
		his.cls = m.save["class"]
		his.level = level
		his.terms = rs.terms
		var p := _enter(m.save, his, false)
		p.pilot = Pilot.new(true)
		p.lead = false
		party.append({"p": p, "rs": his, "id": m.id})
	save_ref = save
	rs.deals = RiftData.known((save.get("deals", {}) as Dictionary).get(cls, {}) as Dictionary, RiftData.guess(rs.seen(), rs.dream()))
	if level == 0:
		rs.tier = tier if tier >= 0 else TierData.fits(rs.deals, RunState.numbers(player.mods)[1])
		if shared.is_empty(): save.erase("down")      # there is one at a time
	if not shared.is_empty():
		plan = (shared.plan as Array).duplicate(true)
		rs.progress = shared.get("progress", 0.0)
		rs.floor_i = clampi(int(shared.floor), 0, plan.size() - 1)
	together = not shared.is_empty() and not shared.get("alone", false)
	if not from.is_empty():
		rs.tier = from.tier
		rs.floor_i = from.floor
		rs.kills = from.kills
		rs.falls = from.falls
		rs.keys = from.keys
		rs.paid = from.paid
		rs.used = (from.get("used", {}) as Dictionary).duplicate(true)
		bet_back(from.get("bet", {}) as Dictionary)
		rs.progress = from.progress
		plan = (from.plan as Array).duplicate(true)
		for uid in from.found:
			if (save.items as Dictionary).has(uid): found.append(save.items[uid])
		for it in found: if not bag.any(func(o: Dictionary) -> bool: return is_same(o, it)): bag.append(it)
		player.boons.blessed = (from.blessed as Dictionary).duplicate()
		player.apply_mods()
		player.health.reset()
	if level > 0:
		referee = Referee.new(self)
		add_child(referee)
		referee.called.connect(_called_out)
	load_room()

## The rift goes on, and all he finds is his; but it counts for nothing beyond that. Whoever is in it with him is told, for it was their rift too.
func _called_out(why: String) -> void:
	Fx.popup(room, player.global_position + Vector2(0, -170), "This rift no longer counts", Color(1.0, 0.45, 0.3), true)
	if RiftNet.now != null and why != ANOTHER: RiftNet.now._all({"t": "unfair"})
const ANOTHER := "somebody in the party changed the game"

## One hero more in the rift, dressed as the save has his class.
func _enter(save: Dictionary, state: RunState, mine: bool = true) -> Player:
	var p := Player.new()
	p.lead = mine
	add_child(p)
	dress(p, save, state)
	p.life_share = WagerData.times(state.terms, "life")
	p.weapons.power_share = WagerData.times(state.terms, "power")
	p.apply_mods()
	p.reset_for_run()
	p.health.died.connect(_on_player_died.bind(p))
	if mine: p.drank.connect(func() -> void: if rs.bet.get("id", "") == "thirst": bet_end(false, "You drank"))
	p.reached.connect(func(t: Dictionary) -> void:
		if room != null and not over and (screens == null or not screens.open):
			room.use(t))
	return p

## Another player's hero comes in (RiftNet.enter); at: where he stands there.
func admit(id: int, card: Dictionary, at: Vector2) -> void:
	var his := RunState.new()
	his.cls = card["class"]
	his.level = rs.level
	his.terms = rs.terms
	var p := _enter(card, his, false)
	p.health.died.disconnect(_on_player_died)
	p.lead = false
	p.far = true
	p.pilot = Pilot.new(true)
	party.append({"p": p, "rs": his, "id": id})
	room.welcome(p, at)

func dismiss(id: int) -> void:
	for m in party.duplicate():
		if m.id != id or m.p == player: continue
		party.erase(m)
		var p: Player = m.p
		p.helpers.clear_all()
		p.skills.clear(true)
		room.farewell(p)
		p.queue_free()

## A word of the head's (RiftNet.word).
func on_word(what: String, with: Array) -> void:
	match what:
		"full": room.fill_bar(with)
		"drop": if dropped < 40: _drop(with[0] as Vector2, with[1] as bool)      # (more than any floor has to give: whoever says so has another game)
		"orb": BloodOrb.spill(room, with[0] as Vector2)
		"key": if rs.keys < 12: _give_key(with[0] as Vector2)
		"shards": _give_shards(clampi(int(with[0]), 0, BetsData.purse(rs.tier) * 2), with[1] as Vector2)
		"curse": curse = {"left": float(with[0]), "have": int(with[1]), "need": int(with[2])}
		"curse_on": spend("curse")
		"curse_over": _curse_over(with[0] as bool, with[1] as Vector2)

## All go together, whoever has taken the way.
func go_to(to: int) -> void:
	if over or rs.won or to == rs.floor_i or to < 0 or to >= plan.size(): return
	if veil.is_valid(): veil.call(_advance.bind(true, to))
	else: _advance(true, to)

## One of the others has fallen: it costs the clock its toll.
func fallen(toll: float) -> void:
	rs.falls += 1
	if rs.level > 0: rs.clock += toll

func hero_of(p: Player) -> int: return party.find_custom(func(m: Dictionary) -> bool: return m.p == p)

## What has happened since then and stays so, whether he leaves or not: his falls, the keystones, what he found, a Debtor who has paid.
func _note() -> void:
	if save_ref == null or together or rs.level > 0 or not save_ref.has("down") or over or rs.won: return
	save_ref.down.merge({"falls": rs.falls, "keys": rs.keys, "paid": rs.paid, "used": rs.used.duplicate(true), "bet": rs.bet.duplicate(), "found": found.map(func(it: Dictionary) -> String: return it.get("uid", ""))}, true)
	_write()

## The rift as it is at the start of this floor, for the save: he may leave it, and go on from here.
func kept() -> Dictionary:
	return {"paid": rs.paid, "used": rs.used.duplicate(true), "bet": rs.bet.duplicate(), "progress": rs.progress, "cls": rs.cls, "tier": rs.tier, "floor": rs.floor_i, "kills": rs.kills, "falls": rs.falls, "keys": rs.keys, "blessed": player.boons.blessed.duplicate(),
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

## Five different places in a random order, two or three of them open country and the rest mazes (the user's rule), and one guardian for all of them; who he is, nobody
## knows before he comes.
static func make_plan(r: RandomNumberGenerator, level: int) -> Array:
	var themes := FloorsData.ready_ones()
	var who := BossesData.ready_all()
	var b: String = who[r.randi() % who.size()] if not who.is_empty() else "gate_warden"
	var free: int = 2 + r.randi() % 2
	var out: Array = []
	for i in RiftData.FLOORS:
		var theme: int = themes.pop_at(r.randi() % themes.size())
		var wide: bool = r.randi() % (RiftData.FLOORS - i) < free      # so many of those that are left
		free -= int(wide)
		var own: String = FloorsData.get_floor(theme).layout
		var sd := r.randi()
		while (RiftMap.kind_for(own, sd) != own) != wide: sd = r.randi()
		out.append({"theme": theme, "boss": b, "level": level, "depth": i, "seed": sd})
	return out

## Debug and tests: the theme with its own boss, on this floor of the run. at_boss: he stands in the great hall, and the boss is there already.
func jump(theme: int, at_boss: bool = false, boss_id: String = "") -> void:
	var t := clampi(theme, 0, FloorsData.FLOORS.size() - 1)
	plan[rs.floor_i] = {"theme": t, "boss": boss_id if boss_id != "" else FloorsData.get_floor(t).boss, "level": rs.level, "depth": rs.floor_i, "seed": rng.randi()}
	load_room()
	if at_boss:
		room.packs.clear()
		room.kill_all()
		room.close_way()
		room.place_hero(room.arena_rect().position + Vector2(600, 560))
		room.full = true
		room.progress = 1.0
		room._boss_wakes()

func _exit_tree() -> void:
	sweep()      # he walks away from it: what lies there is his all the same
	WeaponArt.fetch([], false)      # nothing left half made on another core
	Room.joined()

func load_room() -> void:
	var called := []      # whom they have called up comes along
	for m in party:
		var p: Player = m.p
		called.append(p.skills.packed())
		p.helpers.clear_all()
		p.skills.clear(true)
	if room != null and is_instance_valid(room):
		sweep()
		for m in party: if (m.p as Player).get_parent() == room: room.remove_child(m.p as Player)
		room.queue_free()
	dropped = 0
	room = Room.new()
	var fl: Dictionary = plan[rs.floor_i]
	fl["terms"] = rs.terms
	fl["tier"] = rs.tier
	fl["progress"] = rs.progress
	room.deals = TierData.deals(rs.tier)
	curse = {}
	fl["used"] = (rs.used.get(rs.floor_i, []) as Array).duplicate()
	fl["demon"] = rs.floor_i == BetsData.floor_of(plan)
	if rs.level == 0 and save_ref != null and not together:
		save_ref["down"] = kept()
		_write()
	room.setup(fl, player, party.slice(1).map(func(m: Dictionary) -> Player: return m.p))
	room.shrine_used = _event
	room.demon_asked = _demon
	room.curse_asked = _curse_asked
	room.hoard_opened = _hoard
	room.seal_broken.connect(_guardian_comes)
	add_child(room)
	room.cleared.connect(_on_cleared)
	room.exit_entered.connect(_leave)
	room.back_entered.connect(func() -> void: _leave(rs.floor_i - 1))
	room.enemy_died.connect(_on_enemy_died)
	if room.debtor != null and rs.paid:      # he was here before, and has met him
		room.enemies.erase(room.debtor)
		room.debtor.free()
		room.debtor = null
	if room.debtor != null: room.debtor.spilled.connect(_spill)
	room_loaded.emit(room)
	if RiftNet.now != null: RiftNet.now.arrived()
	for i in party.size(): (party[i].p as Player).skills.unpack(called[i])
	# the next floor's pictures, and all who live here and there, are made ready while he fights
	var met := {fl.boss: true, "carrion_rat": true}
	for pk in room.packs:
		for f in pk.foes: met[f.id] = true
	Puppets.near = met.keys()
	if rs.floor_i + 1 < plan.size():
		var to: Dictionary = plan[rs.floor_i + 1]
		var next := FloorsData.get_floor(to.theme as int)
		WeaponArt.fetch(Terrain.pictures(next) + Dressing.pictures(next), false)
		Room.ahead(to.theme as int, to.seed as int, rs.level == 0)
		for id in (next.enemies as Array) + (next.get("guests", []) as Array) + [to.boss]: met[id] = true
	for m in party:
		for s in SkillsData.of((m.rs as RunState).cls):      # whom he may call, and what he may become
			for k in ["kind", "form"]: if s.has(k): met[s[k]] = true
		for p in (m.p as Player).legend.powers.values(): if p.has("ally"): met[p.ally[0] if p.ally[0] != "loom_mother" else "spider"] = true
	Puppets.expect(met.keys())

func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("interact") and Input.is_action_just_pressed("interact") and room != null and not over and player.controls_enabled and (screens == null or not screens.open):
		var t := room.near_thing()
		if not t.is_empty():
			room.use(t)

# --- rewards -------------------------------------------------------------------------------------------------------
## Slaughter: kill on kill. Every twenty-fifth gives Power at once.
const STREAK_S := 3.0
const STREAK_MIN := 25
const STREAK_POWER := 25.0

func _process(delta: float) -> void:
	_tick_clock(delta)
	_tick_bet(delta)
	_tick_curse(delta)
	for p in _rise_t.keys():
		_rise_t[p] -= delta
		if _rise_t[p] <= 0.0:
			_rise_t.erase(p)
			_rise(p)
	if streak > 0:
		streak_t -= delta
		if streak_t <= 0.0:
			end_streak()

func _tick_clock(delta: float) -> void:
	if not RiftNet.leads(): return      # the head counts it
	if rs.level == 0 or over or room == null or room.state == "cleared" or party.all(func(m: Dictionary) -> bool: return (m.p as Player).health.is_dead()): return
	var was := RiftData.TIME - rs.clock
	rs.clock += delta
	for q in [[60.0, "One minute left"], [0.0, "Time is up"]]:
		if was > (q[0] as float) and was - delta <= (q[0] as float):
			Fx.popup(room, player.global_position + Vector2(0, -130), q[1], Color(1.0, 0.45, 0.3), true)
			Sfx.play("boss_phase" if q[0] == 0.0 else "enemy_telegraph")

## What he dealt to this one in a second, the whole fight long: by it the gate knows where he belongs (TierData.fits).
func _measure(e: Enemy) -> void:
	if party.size() > 1 or e.health == null or e.health.taken <= 0.0: return
	var k := "boss" if e is Boss else "elite"
	var much := e.health.taken / maxf(e.health.fought, 1.0)
	if e.health.fought < 3.0 and much < (rs.deals[k] as float): return      # it fell too soon to say how much he could: he plays far below his strength
	rs.deals[k] = maxf(lerpf(rs.deals[k] as float, much, 0.6), 200.0)
	rs.deals["of"] = RiftData.guess(rs.seen(), rs.dream()).elite
	if save_ref != null and save_ref.has("deals"): save_ref.deals[rs.cls] = rs.deals.duplicate()

func _streak_up() -> void:
	streak += 1
	streak_t = STREAK_S
	if streak % STREAK_MIN == 0:
		for m in party: (m.p as Player).weapons.power = minf((m.p as Player).weapons.power + STREAK_POWER, WeaponController.POWER_MAX)
		Sfx.play("slaughter")
		Fx.ring(room, player.global_position, 120.0, Color(0.9, 0.12, 0.08), 0.4)

func end_streak() -> void:
	if streak >= STREAK_MIN:
		Fx.popup(room, player.global_position + Vector2(0, -120), "Slaughter %d" % streak, UiTheme.GOLD, true)
	streak = 0

func _on_enemy_died(e: Enemy) -> void:
	if e.banished: return
	if e is Boss or e.elite: _measure(e)
	rs.kills += 1
	_bet_kill(e)
	if e is Boss or e.points > 0.0 or e.kind != "":   # not what a boss calls up: that could be farmed
		_streak_up()
	if e is Boss and not RiftNet.leads(): return
	if e is Boss:
		for i in RiftData.guardian_items(rs.level, rs.tier): _drop(e.global_position, i % 3 == 0)
		return
	if e is Debtor and not e.uncounted and RiftNet.leads(): return _settle(e)
	if e.points <= 0.0 and e.kind == "":
		return   # called up by a boss: worth nothing
	if not RiftNet.leads(): return      # what falls, the head says
	for i in 0 if rs.terms.has("dry") else 1 if e.kind == "leader" or rng.randf() < (RiftData.ELITE_ORB if e.elite else RiftData.ORB_CHANCE) else 0:
		var at_ := room._free(e.global_position + Vector2(i * 30.0, 0))
		BloodOrb.spill(room, at_)
		if RiftNet.now != null: RiftNet.now.word("orb", [at_])
	if rs.level == 0 and dropped < most_items() and rng.randf() < (RiftData.DROPS[e.kind] as float) * (1.0 + TierData.more(rs.tier) / 3.0): _drop(e.global_position)

## The Debtor, in normal rifts only: something falls out of his sack each time he has lost a third of his life, and the rest where he falls, now and then a keystone with
## it. On top of what the floor has to give.
func _spill(at: Vector2) -> void:
	rs.paid = true
	if room.debtor != null and room.debtor.who == "cutter": return _shards_for_all(roundi(BetsData.purse(rs.tier) * 0.4), at)
	if room.debtor != null and room.debtor.who == "thief": return
	_drop(at)
	dropped -= 1

func _settle(e: Enemy) -> void:
	rs.paid = true
	match (e as Debtor).who:
		"cutter": _shards_for_all(BetsData.purse(rs.tier) * 2, e.global_position)
		"thief":
			_give_key(e.global_position)
			_drop(e.global_position)
			dropped -= 1
		_:
			for i in 2: _drop(e.global_position, i == 0)
			dropped -= 2
			if rng.randf() < 0.34: _give_key(e.global_position)
	Fx.popup(room, e.global_position + Vector2(0, -120), "Paid in full", Color(1.0, 0.82, 0.35), true)
	Fx.burst(room, e.global_position, Color(1.0, 0.78, 0.25), 40, 170.0)

# --- what else there is to find (Surprises) -----------------------------------------------------------------------------
## It is used, on this floor, for good.
func spend(what: String) -> void:
	if not rs.used.has(rs.floor_i): rs.used[rs.floor_i] = []
	if not (rs.used[rs.floor_i] as Array).has(what): (rs.used[rs.floor_i] as Array).append(what)
	if room != null and room.surprises != null: room.surprises.spend(what)
	_note()

## Shards are his at once, wherever the rift ends.
func _give_shards(n: int, at: Vector2) -> void:
	if save_ref != null: save_ref.shards = (save_ref.shards as int) + n
	_write()
	Fx.popup(room, at + Vector2(0, -120), "+%d shards" % n, UiTheme.GOLD, true)
	Fx.burst(room, at, UiTheme.GOLD, 26, 120.0)
	Sfx.play("loot")

func _shards_for_all(n: int, at: Vector2) -> void:
	if RiftNet.now != null and RiftNet.leads(): RiftNet.now.word("shards", [n, at])
	_give_shards(n, at)

## Something falls for him alone; it does not count among what the floor has to give. luck: as if so many terms more were accepted.
func _for_him(at: Vector2, set_piece: bool, luck: int = 0) -> void:
	_shares = false
	_drop(at, set_piece, luck)
	_shares = true
	dropped -= 1

func _hoard(at: Vector2) -> void:
	spend("hoard")
	for i in 2: _for_him(at, i == 0)
	_give_shards(BetsData.purse(rs.tier), at)

## Another player asks the head for something that is for all of them (RiftNet).
func asked_of_head(what: String, at: Vector2) -> void:
	match what:
		"curse": curse_begin()
		"second": _call_second(at)

# --- the demon's bet -----------------------------------------------------------------------------------------------------
func _demon() -> void:
	if screens == null or auto_pick: return room.surprises.again("demon")
	screens.bet(BetsData.offers(int(plan[0].seed)), rs, save_ref as Dictionary, take_bet, func() -> void: room.surprises.again("demon"))

## The stake lies on the table from now on.
func take_bet(id: String) -> void:
	if rs.bet.has("id") or not BetsData.BETS.has(id): return
	var much := BetsData.stake(rs.level, rs.tier)
	var flesh: bool = save_ref == null or (save_ref.shards as int) < much
	if not flesh: save_ref.shards = (save_ref.shards as int) - much
	var gone: bool = rs.bet.get("flesh_taken", false)
	rs.bet = {"id": id, "stake": 0 if flesh else much, "flesh": flesh, "left": BetsData.BETS[id].get("sec", 0.0), "have": 0}
	if gone: rs.bet["flesh_taken"] = true
	spend("demon")
	_write()
	Sfx.play("boss_phase")
	Fx.popup(room, player.global_position + Vector2(0, -130), "The bet stands", Color(1.0, 0.45, 0.3), true)
	if id == "coin": bet_end(rng.randf() < 0.5, "")
	if id == "second":
		if RiftNet.leads(): _call_second(player.global_position)
		else: RiftNet.now.party.say(RiftNet.now.head, {"t": "u", "n": rs.floor_i, "k": "second", "p": player.global_position})

func bet_end(good: bool, why: String) -> void:
	if not rs.bet.has("id"): return
	var b := rs.bet
	rs.bet = {"flesh_taken": true} if b.get("flesh_taken", false) else {}
	var over_him := player.global_position
	if good:
		_give_shards(BetsData.prize(b.id, rs.level, rs.tier), over_him + Vector2(0, -36))
		if BetsData.thing(b.id, rs.level): _for_him(over_him, rng.randf() < 0.5, BetsData.LUCK)
		Fx.popup(room, over_him + Vector2(0, -190), "You win the bet", UiTheme.GOLD, true)
	else:
		if b.flesh: _take_flesh()
		Fx.popup(room, over_him + Vector2(0, -160), ("%s: the demon wins" % why) if why != "" else "The demon wins", Color(1.0, 0.35, 0.25), true)
		Sfx.play("boss_phase")
	_write()
	_note()

func _take_flesh() -> void:
	if rs.bet.get("flesh_taken", false): return
	rs.bet["flesh_taken"] = true
	player.life_share *= BetsData.FLESH
	player.apply_mods()

## One he had when he left the rift. What had a clock he has lost by leaving.
func bet_back(b: Dictionary) -> void:
	rs.bet = {}
	if b.get("flesh_taken", false) or b.get("flesh", false) and BetsData.timed(b): _take_flesh()
	if b.has("id") and not BetsData.timed(b): rs.bet.merge(b, true)

func _tick_bet(delta: float) -> void:
	if over or not BetsData.timed(rs.bet): return
	rs.bet.left = (rs.bet.left as float) - delta
	if rs.bet.left <= 0.0: bet_end(false, "Too late")

func _bet_kill(e: Enemy) -> void:
	if not BetsData.timed(rs.bet): return
	if rs.bet.id == "crowns" and not e.elite or rs.bet.id == "second" and e.display_name != BetsData.SECOND: return
	rs.bet.have = (rs.bet.have as int) + 1
	if rs.bet.have >= (BetsData.BETS[rs.bet.id].need as int): bet_end(true, "")

## Nobody else is left to be slain, or soon will be: what had a clock is off, and the stake is his again.
func _guardian_comes() -> void:
	if BetsData.timed(rs.bet):
		if save_ref != null: save_ref.shards = (save_ref.shards as int) + (rs.bet.stake as int)
		rs.bet = {"flesh_taken": true} if rs.bet.get("flesh_taken", false) else {}
		_write()
		Fx.popup(room, player.global_position + Vector2(0, -160), "The guardian comes: the bet is off, your stake is yours", UiTheme.GOLD, true)
	if not curse.is_empty() and RiftNet.leads(): curse_end(true)

func _call_second(at: Vector2) -> void:
	var all := EnemiesData.ENEMIES.keys().filter(func(id: String) -> bool: return EnemiesData.ready(id) and EnemiesData.get_def(id).behavior != "burst")
	var id: String = all[rng.randi() % all.size()]
	var to := at
	for i in 12:
		var q := at + Vector2.from_angle(TAU * i / 12.0 + rng.randf()) * 260.0
		if not room.solid_at(q) and room.map.clear_line(at, q): to = q
	var e := room.add_enemy(id, to, "leader", AffixData.roll(rng, 4, id))
	e.display_name = BetsData.SECOND
	e.titled = true
	Fx.ring(room, to, 170.0, Color(1.0, 0.3, 0.15), 0.6)

# --- the cursed chest ------------------------------------------------------------------------------------------------------
const CURSE_S := 45.0
const CURSE_WAVES := 3
const CURSE_FOES := 7
var curse: Dictionary = {}      ## {"left", "have", "need"}: it runs; for the head also {"at", "foes", "wave", "t"}

func _curse_asked() -> void:
	if RiftNet.leads(): return curse_begin()
	room.surprises.again("curse")      # (gone when the head says so)
	RiftNet.now.party.say(RiftNet.now.head, {"t": "u", "n": rs.floor_i, "k": "curse"})

func curse_begin() -> void:
	if not curse.is_empty() or not room.surprises.has("curse") or room.full: return
	var at: Vector2 = room.surprises._of.curse[0].pos
	curse = {"left": CURSE_S, "have": 0, "need": CURSE_WAVES * CURSE_FOES, "at": at, "foes": [], "wave": 0, "t": 0.0, "say": 0.0}
	spend("curse")
	if RiftNet.now != null: RiftNet.now.word("curse_on")
	Sfx.play("boss_phase")
	Fx.shake(player, 8.0, 0.4)

func _tick_curse(delta: float) -> void:
	if curse.is_empty() or over: return
	curse.left = (curse.left as float) - delta
	if not RiftNet.leads(): return
	if not curse.has("foes"): return curse_end(true)      # whoever looked after them has gone
	curse.t = (curse.t as float) - delta
	var alive: Array = (curse.foes as Array).filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Enemy).health.is_dead())
	curse.have = (curse.foes as Array).size() - alive.size()
	if curse.have >= curse.need: return curse_end(true)
	if curse.left <= 0.0: return curse_end(false)
	if curse.wave < CURSE_WAVES and (curse.t <= 0.0 or alive.size() <= 1):
		curse.wave = (curse.wave as int) + 1
		curse.t = 11.0
		for i in CURSE_FOES:
			var e := room.add_enemy(room._common(1 if i == 0 else 0), (curse.at as Vector2) + Vector2.from_angle(TAU * i / CURSE_FOES + rng.randf()) * rng.randf_range(150.0, 250.0))
			Fx.ring(room, e.global_position, 60.0, Color(1.0, 0.2, 0.12), 0.4)
			(curse.foes as Array).append(e)
	curse.say = (curse.say as float) - delta
	if curse.say <= 0.0 and RiftNet.now != null:
		curse.say = 0.4
		RiftNet.now.word("curse", [curse.left, curse.have, curse.need])

func curse_end(good: bool) -> void:
	var at: Vector2 = curse.get("at", player.global_position)
	if RiftNet.now != null: RiftNet.now.word("curse_over", [good, at])
	_curse_over(good, at)
	if not good: return
	for i in 2: _drop(at, i == 0)
	dropped -= 2

func _curse_over(good: bool, at: Vector2) -> void:
	curse = {}
	if good: _give_shards(BetsData.purse(rs.tier), at)
	Fx.popup(room, at + Vector2(0, -170), "The curse is broken" if good else "Too late: the chest is empty", UiTheme.GOLD if good else Color(1.0, 0.35, 0.25), true)

func most_items() -> int: return RiftData.MAX_ITEMS + TierData.more(rs.tier)

## A keystone, his at once, whatever becomes of him down here.
func _give_key(at: Vector2) -> void:
	if RiftNet.now != null and not rs.won and RiftNet.leads(): RiftNet.now.word("key", [at])      # (the guardian's everybody has already)
	rs.keys += 1
	if save_ref != null: save_ref.keystones = (save_ref.keystones as int) + 1
	_write()
	_note()
	Fx.popup(room, at + Vector2(0, -150), "A keystone", Color(0.45, 0.7, 1.0), true)
	Fx.ring(room, at, 150.0, Color(0.35, 0.6, 1.0), 0.6)

var _shares: bool = true
func _drop(from: Vector2, set_piece: bool = false, more: int = 0) -> void:   # what he already has can drop again: its lines are new
	dropped += 1
	if RiftNet.now != null and RiftNet.leads() and _shares: RiftNet.now.word("drop", [from, set_piece])      # where something falls, it falls for each of them
	var luck := rs.terms.size() + more      # each term accepted is another throw for every line, and better odds of something ancient
	var called := RewardRoller.calling(rs.seen())
	var id := RewardRoller.roll(rs.cls, rs.seen(), rng, set_piece)
	var copy := ItemData.roll(rng, id, luck, ItemData.rank_roll(rng, rs.level, luck + TierData.luck(rs.tier)))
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
	if sealed and not rs.won: return false
	if not rs.equip(copy.id as String, player, slot, copy): return false
	remember()
	return true

## Nobody who has seen him is near: he may change what he can do.
func calm() -> bool:
	return not (sealed and not rs.won) and room != null and not over and not room.state in ["rising", "sealed_in"] and not room.enemies.any(func(e: Enemy) -> bool:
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

## The Burning Tree, once a floor: a thing, or a blessing for the whole run; which one, chance decides. In a keystone rift only the blessing.
func _event(leave: Callable = Callable()) -> void:
	if screens == null or auto_pick or rs.level > 0:
		event_choice("blessing")
		return
	screens.event([{"id": "item", "label": "Take a thing: a legendary, or a piece of a set"},
		{"id": "blessing", "label": "Take a blessing: damage, speed, life or quicker spells"}], event_choice, leave)

func event_choice(id: String) -> void:
	match id:
		"item":
			_shares = false      # the tree answers each by himself
			_drop(player.global_position + Vector2(0, 110), rng.randf() < 0.5)
			_shares = true
			dropped -= 1      # on top of what the floor has to give
		"blessing":
			var what: String = Boons.BLESSINGS.keys()[rng.randi() % Boons.BLESSINGS.size()]
			player.boons.bless(what)

# --- the way down --------------------------------------------------------------------------------------------------
func last_floor() -> bool:
	return rs.floor_i >= RiftData.FLOORS - 1

func _on_cleared() -> void:
	_win()
	if screens == null or auto_pick: finish(true)

## The guardian is dead. What the rift pays is his from this moment, once: he may leave as he likes, or close the game, and nobody fights him again.
func _win() -> void:
	if rs.won: return
	if referee != null and referee.why == "" and room.boss != null: referee.slain(room.boss)
	rs.won = true
	if rs.bet.has("id"): bet_end(true, "")
	rs.shards += pays()
	if rs.level == 0:
		if save_ref != null and not together: save_ref.erase("down")
		for i in TierData.keys(rs.tier): _give_key(room.boss.global_position if is_instance_valid(room.boss) else player.global_position)
	Fx.popup(room, player.global_position + Vector2(0, -190), "+%d shards" % rs.shards, UiTheme.GOLD, true)
	won.emit(_summary())

## The shards this guardian has.
func pays() -> int: return roundi(RiftData.guardian_shards(rs.level, rs.tier) * WagerData.pays(rs.terms) * (1.0 + player.mods.total("shards")))

## Through a portal: down to the next floor, which is made while it is dark, or out of a rift that is closed.
func _leave(to: int = -1) -> void:
	if veil.is_valid() and not over and not rs.won: veil.call(_advance.bind(false, to))
	else: _advance(false, to)

## to: which floor, -1: the next one. One he has been on is as he left it; the bar, the clock and his falls are the rift's.
func _advance(told: bool = false, to: int = -1) -> void:
	if over: return
	if rs.won: return finish(true)
	if to < 0: to = rs.floor_i + 1
	if room.full or to >= plan.size() or to == rs.floor_i: return
	if RiftNet.now != null and not told: RiftNet.now._all({"t": "d", "n": to})
	note_floor()
	var back := to < rs.floor_i
	rs.progress = room.progress
	rs.floor_i = to
	rs.paid = false
	var was: Dictionary = floors.get(to, {})
	if was.is_empty(): for m in party: (m.p as Player).health.heal((m.p as Player).health.max_health * 0.3)
	load_room()
	if back: room.place_hero(room._free(room.portal + Vector2(0, 125)))      # he comes out where the way down is
	if was.is_empty(): return
	recall(was)
	if RiftNet.leads():      # (without a net, in tests alone, it is a new floor)
		if RiftNet.now != null: RiftNet.now.stand_as((was.shot as Dictionary).merged({"progress": rs.progress, "clock": rs.clock, "falls": rs.falls}, true))

func note_floor() -> void: floors[rs.floor_i] = {"shot": RiftNet.shot_of(self), "fog": room.fog, "asked": room.asked}

## What of a floor is his own: what he has seen of it, and whether its tree has answered him.
func recall(was: Dictionary) -> void:
	room.fog.copy_from(was.fog as Image)
	if was.asked and room.quench.is_valid():
		room.asked = true
		room.quench.call()

## He falls, and rises again, as often as he likes. In a keystone rift the clock runs on each time, further than the last.
const RISE_S := 1.7
const TOLL := 5.0
const TOLL_MOST := 30.0
var _rise_t: Dictionary = {}      ## who has fallen: how long he still lies
func _on_player_died(him: Player = player) -> void:
	if over:
		return
	rs.falls += 1
	if rs.bet.get("id", "") == "stand" and him == player: bet_end(false, "You fell")
	end_streak()
	if save_ref != null: save_ref.stats.deaths = (save_ref.stats.deaths as int) + 1
	_note()
	_rise_t[him] = RISE_S
	var toll_ := toll_of(rs.falls)
	if not RiftNet.leads(): RiftNet.now.party.say(RiftNet.now.head, {"t": "fell", "toll": toll_})
	if rs.level > 0:
		var toll := toll_
		rs.clock += toll
		Fx.popup(room, him.global_position + Vector2(0, -130), "You fell: %d seconds gone" % int(toll), Color(1.0, 0.45, 0.3), true)
	else:
		Fx.popup(room, him.global_position + Vector2(0, -130), "You fell", Color(1.0, 0.45, 0.3), true)

static func toll_of(fall: int) -> float: return minf(TOLL * fall, TOLL_MOST)

func _rise(him: Player) -> void:
	if over or room == null or not him.health.is_dead(): return
	him.reset_for_run()
	him.health.reset()
	him.health.current = him.health.max_health * 0.7
	him.health.changed.emit(him.health.current, him.health.max_health)
	him.health.grace(3.0)
	him.weapons.power = maxf(him.weapons.power, 60.0)
	for e in room.enemies:      # who stood over him is thrown back
		if is_instance_valid(e) and not e is Boss and e.global_position.distance_to(him.global_position) < 300.0: e.knockback((e.global_position - him.global_position).normalized() * 700.0)
	Sfx.play("boon")
	Fx.ring(room, him.global_position, 300.0, Color(1.0, 0.82, 0.4), 0.7)
	Fx.burst(room, him.global_position, Color(1.0, 0.82, 0.4), 30, 150.0)
	if Fx.solid(room) != null: Spells.now.pillar(him.global_position, 70.0, Color(1.0, 0.8, 0.4), 0.9)

## victory: as if the guardian had fallen (tests). Is he dead already, the rift is won however he leaves it.
func finish(victory: bool) -> void:
	if over:
		return
	end_streak()
	if victory: _win()
	sweep()
	if save_ref != null and rs.level == 0 and not together: save_ref.erase("down")      # (a keystone rift leaves the one alone that waits for him)
	_write()
	over = true
	finished.emit(rs.won, _summary())

func _summary() -> Dictionary:
	return {"unfair": referee.why if referee != null else "", "tier": rs.tier, "falls": rs.falls, "keys": rs.keys, "left": not rs.won, "victory": rs.won, "floor": rs.floor_i, "level": rs.level, "terms": rs.terms, "kills": rs.kills, "shards": rs.shards, "class": rs.cls, "found": found,
		"time": rs.clock, "late": rs.level > 0 and rs.clock >= RiftData.TIME, "build": Ladder.build_of(rs.seen(), rs.dream()), "with": party.slice(1).map(func(m: Dictionary) -> String: return (m.rs as RunState).cls)}
