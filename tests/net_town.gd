extends SceneTree
## Two whole games, each a program of its own, by the user's rules (docs/COOP_PLAN.md): from the town into a rift, out of it, back to the spot, the vote, the keystones.
## (tests/test_net.gd -- town starts both.) -- host|guest <port>
var who := "host"
var g: Game
var other := 0
var seen: Dictionary = {}
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1
func until(ok: Callable, sec: float = 10.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < sec * 1000.0:
		await physics_frame
		OS.delay_msec(4)
		if ok.call(): return true
	return false
func wait(sec: float) -> void: await until(func() -> bool: return false, sec)
func ask(what: String) -> Variant:
	seen.erase(what)
	g.party.say_all({"t": "ask", "k": what})
	await until(func() -> bool: return seen.has(what), 6.0)
	return seen.get(what)
func bid(what: String, with: Variant = null) -> void: g.party.say_all({"t": "do", "k": what, "a": with})

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	who = a[0]
	SaveService.path = "user://test_town_%s_%d.json" % [who, OS.get_process_id()]
	SaveService.reset()
	await process_frame
	g = Game.new()
	root.add_child(g)
	await process_frame
	g.save["class"] = "knight" if who == "host" else "mage"
	g.save.keystones = 2 if who == "host" else 1
	g.save.rift_best = 9 if who == "host" else 3
	g.go_hub()
	g.party.name_ = who
	g.party.heard.connect(_hear)
	g.party.begin(WireLink.listen(int(a[1])) if who == "host" else WireLink.dial("127.0.0.1", int(a[1])))
	await until(func() -> bool: return g.party.together(), 25.0)
	if not g.party.together():
		check(false, "%s found nobody" % who)
		return done()
	other = g.party.ids()[0]
	if who == "guest": await until(func() -> bool: return seen.has("bye") or not g.party.together(), 100.0)
	else:
		await _host()
		bid("bye")
		await wait(0.4)
	done()

func done() -> void:
	print("FAILURES: %d" % fails)
	g.party.leave()
	SaveService.reset()
	quit(1 if fails > 0 else 0)

func _hear(_from: int, m: Dictionary) -> void:
	match m.t:
		"ask": g.party.say_all({"t": "told", "k": m.k, "a": _tell(m.k as String)})
		"told": seen[m.k] = m.a
		"do":
			match m.k:
				"bye": seen["bye"] = true
				"begin": g.start_run(int(m.a))
				"leave": g.leave_run()
				"back": g._on_interact("back")
				"vote": g.shared.vote()
				"chest": g._on_interact("chest")
				"go": Room._put(g.run.player, m.a as Vector2)
				"god": g.run.player.health.god = true
				"walk": Room._put(g.hub.player, m.a as Vector2)
				"class": g.hub.set_class(m.a as String)
				"shut": g.screens.close()
				"home": g.go_hub()
				"curse": g.run.room.use(g.run.room.surprises._of.curse[0])
				"demon":
					g.save.shards = 5000
					g.run.take_bet("second")
				"tierless": g.save.shards = 100
				"cast":
					g.hub.player.weapons.power = 100.0
					g.hub.player.skills.cd.clear()
					var aim := Vector2(200, 0)
					if g.hub.player.skills.cast(0, aim): g.hub.player.acted.emit("cast", 0, aim)
				"keys": g.save.keystones = int(m.a)
				"trade": g.trade.answer(g.trade.asked[0], true) if not g.trade.asked.is_empty() else g.trade.ask(other)
				"lay": g.trade.lay(m.a as String)
				"agree": g.trade.agree(m.a as bool)

func _tell(k: String) -> Variant:
	var run := g.run
	match k:
		"where": return "rift" if run != null and not run.over else ("town" if g.hub != null else "end")
		"rift": return [run.rs.floor_i, run.room.progress, run.rs.clock, run.rs.level, run.player.global_position, g.shared.net.head, run.party.size()] if run != null else []
		"town": return [g.hub.others.friends.size(), g.hub.player.weapons.cls, g.screens._title if g.screens.open else "", g.hub.player.global_position, g.hub.others.friends.values().map(func(f): return [f.p.weapons.cls, f.p.global_position, f.at])] if g.hub != null else []
		"save": return [g.save.keystones, g.save.rift_best]
		"fair": return run.referee.why if run != null and run.referee != null else "none"
		"extra": return [run.curse.duplicate(), run.rs.bet.duplicate(), run.found.size(), g.save.shards, run.room.surprises.has("curse"), run.rs.used] if run != null else []
		"open": return [g.shared.open(), g.shared.sealed(), g.screens.open, g.hub != null and g.hub.spots.any(func(s): return s.id == "back")]
		"table": return [g.trade.on, g.trade.agreed, g.trade.they_agree, g.trade.mine.size(), g.trade.theirs.map(func(q): return q.id)]
		"chest": return g.save.items.keys().map(func(u): return [u, g.save.items[u].id])
		"disk": return SaveService.load_data().items.keys().map(func(u): return SaveService.load_data().items[u].id)
		"foes": return run.room.enemies.filter(func(e): return is_instance_valid(e) and not e.health.is_dead()).size()
	return null

## In the town: he looks at the other, and they trade.
func _trading() -> void:
	var ids := func(q: Variant) -> Array: return q.map(func(x): return x[1])
	var rng := RandomNumberGenerator.new()
	(load("res://tests/first_things.gd") as GDScript).give(g.save)
	var a := Chest.put(g.save, ItemData.roll(rng, "g_demon_head", 1, 2))
	var b := Chest.put(g.save, ItemData.roll(rng, "r_andvari", 1))
	var worn: String = Chest.worn(g.save, "knight").values()[0]
	for u in g.party.ids() + [g.party.me()]:
		g.screens.party_ui.look(u)
		await wait(0.1)
		check(g.screens.open and g.screens._title == "Hero", "his armour and spells can be looked at")
	g.screens.party_ui.party()
	await wait(0.1)
	check(g.screens.find_children("*", "Button", true, false).any(func(q): return q.get_meta("point", "") == "player %d" % other), "he stands on the page of the party")
	g.trade.ask(other)
	await wait(0.4)
	bid("trade")
	check(await until(func() -> bool: return g.trade.on) and (await ask("table"))[0], "asked and answered: both sit at the table")
	g.trade.lay(worn)
	check(g.trade.mine.is_empty(), "what he wears cannot be offered")
	var his: Array = await ask("chest")
	g.trade.lay(a)
	g.trade.lay(b)
	await wait(0.4)
	check((await ask("table"))[4] == ["g_demon_head", "r_andvari"], "what one lays down the other sees")
	bid("agree", true)
	await wait(0.4)
	check(g.trade.they_agree and not g.trade.agreed and g.save.items.has(a), "one agrees: nothing changes hands yet")
	g.trade.lay(b)
	await wait(0.4)
	var t: Array = await ask("table")
	check(not g.trade.they_agree and not t[1], "the offer changed: nobody has agreed any more")
	bid("agree", true)
	await wait(0.3)
	g.trade.agree(true)
	check(await until(func() -> bool: return not g.trade.on), "both agree: it is done")
	await wait(0.4)
	var now: Array = await ask("chest")
	check(not g.save.items.has(a) and g.save.items.has(b) and ids.call(now).count("g_demon_head") == ids.call(his).count("g_demon_head") + 1 and not ids.call(now).has("r_andvari"), "it has gone from one chest into the other, and nothing else")
	check((await ask("disk")).has("g_demon_head") and not SaveService.load_data().items.has(a), "and so it is written down, for both")
	g.trade.ask(other)
	await wait(0.3)
	bid("trade")
	await until(func() -> bool: return g.trade.on)
	g.trade.lay(b)
	g.trade.leave()
	await wait(0.4)
	check(g.save.items.has(b) and not (await ask("table"))[0], "who leaves the table keeps what is his")
	g.screens.close()

## A normal rift with a cursed chest: the guest opens it, both fight for it, both are paid. A bet is each one's own.
func _surprises() -> void:
	bid("tierless")
	var from := {}
	for sd in 400:
		if (func() -> bool:
			var dice := RandomNumberGenerator.new()
			dice.seed = sd + 177
			return dice.randf() < Surprises.CHEST).call():
			var rng := RandomNumberGenerator.new()
			rng.seed = sd
			from = {"cls": "knight", "tier": 1, "floor": 0, "kills": 0, "falls": 0, "keys": 0, "paid": false, "progress": 0.0, "blessed": {}, "found": [], "plan": RunController.make_plan(rng, 0)}
			from.plan[0].seed = sd
			break
	g.save["class"] = "knight"
	g.shared.begin(0, [], 1, from)
	check(await until(func() -> bool: return g.run != null and g.run.party.size() == 2), "a normal rift: both are in it")
	g.run.player.health.god = true
	bid("god")
	g.run.room.packs.clear()
	g.run.room.kill_all()
	await wait(0.6)
	var a: Array = await ask("extra")
	check(g.run.room.surprises.has("curse") and a[4], "both see the cursed chest")
	var shards: int = g.save.shards
	bid("curse")
	check(await until(func() -> bool: return not g.run.curse.is_empty() and g.run.room.enemies.size() >= 7), "the guest opens it: the head calls whoever guards it")
	await wait(0.6)
	a = await ask("extra")
	check(not a[4] and a[0].get("need") == 21 and not g.run.room.surprises.has("curse"), "it is open for both, and both see the count %s" % [a[0]])
	var t0 := Time.get_ticks_msec()
	while not g.run.curse.is_empty() and Time.get_ticks_msec() - t0 < 20000:
		for e in g.run.room.enemies.duplicate(): if is_instance_valid(e): e.health.take_damage(1e12)
		await wait(0.2)
	await wait(1.5)
	var b: Array = await ask("extra")
	check(g.save.shards == shards + BetsData.purse(1) and b[3] == a[3] + BetsData.purse(1) and b[0].is_empty(), "the curse is broken: both have the shards (%d, %d)" % [g.save.shards - shards, b[3] - a[3]])
	check(g.run.room.things.filter(func(t): return t.has("loot")).size() + g.run.found.size() >= 2, "and for each something has fallen")
	# a bet of the guest's: his Second comes for all, the bet is his
	bid("demon")
	check(await until(func() -> bool: return g.run.room.enemies.any(func(e): return is_instance_valid(e) and e.display_name == BetsData.SECOND)), "the guest bets: the Second stands there for both")
	b = await ask("extra")
	check(b[1].get("id") == "second" and g.run.rs.bet.is_empty(), "the bet is his alone")
	await wait(0.6)
	for e in g.run.room.enemies.duplicate(): if is_instance_valid(e): e.health.take_damage(1e15)
	for i in 12:
		await wait(0.5)
		b = await ask("extra")
		if b[1].is_empty(): break
	check(b[1].is_empty() and b[3] == 5000 - BetsData.stake(0, 1) + BetsData.prize("second", 0, 1), "and he is paid for it (%s)" % [b[3]])
	g.shared.vote()
	bid("vote")
	await until(func() -> bool: return g.run.over)
	await wait(0.3)
	g.go_hub()
	bid("home")
	await wait(0.5)

## The town is one for both: they see each other, and each has his own chest and altars.
func _town() -> void:
	var friend := func() -> Dictionary: return g.hub.others.friends.get(other, {})
	check(await until(func() -> bool: return not friend.call().is_empty()) and (await ask("town"))[0] == 1, "both are in one town, and each sees the other")
	var f: Dictionary = friend.call()
	var p: Player = f.p
	check(p.weapons.cls == "mage" and p.called == "guest" and p.far and not p.lead and g.hub.player.lead, "a mage, as he is; his name over his head")
	var other_items: Array = await ask("chest")
	# one has his chest open, the other goes on walking
	g._on_interact("chest")
	await wait(0.2)
	check(g.screens.open and not paused and Pilot.deaf, "a page open holds nobody up, and what is pressed is meant for it")
	var shown := g.screens._buttons().filter(func(b): return b.has_meta("item")).map(func(b): return b.get_meta("item"))
	check(shown.all(func(u): return g.save.items.has(u)) and g.save.items.keys() != other_items.map(func(q): return q[0]) or g.save.items.is_empty(), "his chest holds his own things")
	var to := Hub.START + Vector2(160, 120)
	bid("walk", to)
	check(await until(func() -> bool: return p.global_position.distance_to(to) < 12.0, 4.0), "he is seen where he goes, behind the open page")
	var said: Array = await ask("town")
	check(said[4][0][2] == "The Chest" and said[4][0][0] == "knight", "and the other reads what one is busy with %s" % [said[4]])
	g.hub.near = g.hub.spots.filter(func(s): return s.id == "gate")[0]
	g.hub._use("gate")
	check(g.screens._title == "The Chest", "nothing in the town opens behind it")
	g.screens.close()
	bid("chest")
	check(await until(func() -> bool: return friend.call().at == "The Chest", 4.0) and not g.screens.open, "he opens his: here nothing opens")
	bid("shut")
	bid("class", "monk")
	check(await until(func() -> bool: return p.weapons.cls == "monk", 4.0), "another class is seen at once")
	g.hub.set_class("druid")
	check(await until(func() -> bool: return seen.erase("x") or true) and await _as("druid"), "for both of them")
	g.hub.set_class("knight")
	bid("class", "mage")
	await until(func() -> bool: return p.weapons.cls == "mage", 4.0)
	var hurt := g.hub.dummy.total_damage
	bid("walk", (Hub.AT.dummy as Vector2) - Vector2(90, 0))
	await wait(0.4)
	bid("cast")
	check(await until(func() -> bool: return p.weapons.anim > 0.0, 4.0), "his spells are seen")
	await wait(1.0)
	check(g.hub.dummy.total_damage == hurt, "they count on his own dummy, not on this one")

func _as(cls: String) -> bool:
	for i in 12:
		if (await ask("town"))[4][0][0] == cls: return true
		await wait(0.2)
	return false

func _host() -> void:
	await _town()
	await _surprises()
	await _trading()
	bid("begin", 1)
	await wait(0.6)
	check(g.run == null and await ask("where") == "town", "who does not own the party opens no rift")
	# a keystone rift: both pay, both are in it at once
	g.start_run(4)
	check(await until(func() -> bool: return g.run != null and g.run.party.size() == 2), "the owner opens it: both are in it")
	var r: Array = await ask("rift")
	check(await ask("where") == "rift" and r[3] == 4 and r[6] == 2 and r[5] == g.party.me(), "there too, at the same level, and the owner's machine looks after the foes %s" % [r])
	check((await ask("save"))[0] == 0 and g.save.keystones == 1, "each has paid a keystone of his own")
	g.run.player.health.god = true
	bid("god")
	check(not g.run.wear(ItemData.of(0, "r_tyr")) and not g.run.calm(), "in a keystone rift nobody changes anything")
	# he leaves: the rift goes on; his portal leads back to the spot
	var rm := g.run.room
	var at := rm._free(rm.entry + Vector2(140, 0))
	bid("go", at)
	await wait(0.5)
	bid("leave")
	check(await until(func() -> bool: return g.run.party.size() == 1) and await ask("where") == "town", "he leaves: he is in the town, the rift goes on")
	var o: Array = await ask("open")
	check(o[0] and o[1] and o[3], "it stays open for him, a portal stands in the town, and he is still sealed")
	bid("chest")
	await wait(0.3)
	check(not (await ask("open"))[2], "in the town too nothing can be changed meanwhile")
	g.run.rs.clock = 123.0
	rm.progress = 0.4
	bid("back")
	check(await until(func() -> bool: return g.run.party.size() == 2), "he comes back")
	await wait(1.0)
	r = await ask("rift")
	check(r[4].distance_to(at) < 40.0 and r[2] > 120.0 and absf(r[1] - 0.4) < 0.05, "to the very spot; bar and clock are what they are now (%s, %.0f s, %.2f)" % [r[4], r[2], r[1]])
	# the owner leaves: the other looks after the foes, and nothing is lost
	g.run.room.place(g.run.player, rm.map.pos_of(rm.packs[0].cell) + Vector2(160, 0))
	bid("go", rm.map.pos_of(rm.packs[0].cell) + Vector2(190, 0))
	await until(func() -> bool: return rm.enemies.size() > 2 and rm.packs.all(func(q: Dictionary) -> bool: return not q.spawned or q.members.size() == q.foes.size()), 12.0)      # a horde comes one by one
	await wait(0.4)
	var many := rm.enemies.filter(func(e): return is_instance_valid(e) and not e.health.is_dead()).size()
	g.leave_run()
	await wait(1.0)
	r = await ask("rift")
	check(g.hub != null and r[5] == other and absi(int(await ask("foes")) - many) <= 4, "the owner leaves: the other's machine takes over, with all the foes (%d, %s)" % [many, await ask("foes")])
	g._on_interact("back")
	check(await until(func() -> bool: return g.run != null and g.run.party.size() == 2 and g.shared.net.head == other), "and he comes back into it as a guest")
	await wait(1.0)
	check(g.run.room.enemies.filter(func(e): return is_instance_valid(e) and e.mirror).size() == int(await ask("foes")), "sees the same foes")
	# both leave: it waits, clock and all
	var c0: float = (await ask("rift"))[2]
	bid("leave")
	await wait(0.6)
	g.leave_run()
	await wait(1.2)
	g._on_interact("back")
	bid("back")
	check(await until(func() -> bool: return g.run != null and g.run.party.size() == 2), "both leave, and both come back")
	check(g.run.rs.clock - c0 < 6.0 and absf(g.run.room.progress - 0.4) < 0.1 and g.run.room.enemies.size() > 0, "it has waited: clock %.1f, before %.1f; bar %.2f; %d foes" % [g.run.rs.clock, c0, g.run.room.progress, g.run.room.enemies.size()])
	check(g.run.referee.why == "" and await ask("fair") == "", "so far the rift counts, for both")
	g.run.referee.call_out("the workshop's menu was used")
	await wait(0.6)
	check(await ask("fair") == RunController.ANOTHER, "one of them has changed the game: it counts for neither")
	# closing it needs both
	g.shared.vote()
	await wait(0.6)
	check(g.run != null and not g.run.over and await ask("where") == "rift", "one vote closes nothing")
	bid("vote")
	check(await until(func() -> bool: return g.run.over), "both votes: it is abandoned")
	await wait(0.4)
	check(await ask("where") == "end" and g.shared.rift.is_empty() and not (await ask("open"))[0], "for both")
	# without a keystone
	g.go_hub()
	bid("home")
	check(await until(func() -> bool: return g.hub.others.friends.has(other)) and (await ask("town"))[0] == 1, "back in the town they see each other again")
	await wait(0.4)
	bid("keys", 0)
	bid("back")
	g.save.keystones = 1
	await wait(0.4)
	g.start_run(2)
	await wait(1.5)
	check(g.run != null and not g.run.over and g.run.party.size() == 1 and await ask("where") != "rift", "who has no keystone cannot go in; the owner can")
	g.shared.vote()
	await wait(0.3)
	check(g.run.over, "and he need not be asked to close it")
