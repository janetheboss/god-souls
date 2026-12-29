extends SceneTree
## One of two players in a shared rift, each a program of its own (tests/test_net.gd starts the second). -- host|guest <port>
## Both write what they see as lines "SAY key value"; the host does the checking.
var who := "host"
var g: Dictionary = {}
var party: Party
var run: RunController
var net: RiftNet
var seen: Dictionary = {}      ## what the other has said of himself
var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1
func steps(n: int) -> void: for i in n: await physics_frame
## Real seconds: both programs run on their own clocks.
func until(ok: Callable, sec: float = 12.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < sec * 1000.0:
		await physics_frame
		OS.delay_msec(4)
		if ok.call(): return true
	return false
func ask(what: String) -> Variant:      ## the other's own view of it
	seen.erase(what)
	party.say_all({"t": "ask", "k": what})
	await until(func() -> bool: return seen.has(what), 6.0)
	return seen.get(what)
func bid(what: String, with: Variant = null) -> void: party.say_all({"t": "do", "k": what, "a": with})

class Town extends Node:
	var save: Dictionary
	var hub: Variant = true

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	who = a[0]
	var port := int(a[1])
	SaveService.path = "user://test_net_%s_%d.json" % [who, OS.get_process_id()]
	SaveService.reset()
	await process_frame
	var save := SaveService.defaults()
	save["class"] = "knight" if who == "host" else "mage"
	party = Party.new()
	party.name_ = who
	party.set("game", null)
	party.save_of = func() -> Dictionary: return save
	root.add_child(party)
	party.heard.connect(_hear)
	party.begin(WireLink.listen(port) if who == "host" else WireLink.dial("127.0.0.1", port))
	check(await until(func() -> bool: return party.together(), 25.0), "%s: they have found each other" % who)
	if not party.together(): return done()
	var other: int = party.ids()[0]
	check(party.name_of(other) == ("guest" if who == "host" else "host") and party.them[other].card["class"] == ("mage" if who == "host" else "knight"), "%s: each knows the other's name and class" % who)
	# the same rift, on both machines
	run = RunController.new()
	root.add_child(run)
	run.auto_pick = true
	net = RiftNet.new(party, run)
	net.head = 1
	run.add_child(net)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	run.start(save, save["class"] as String, 5, 3, [], -1, {}, [], {"plan": RunController.make_plan(rng, 3), "tier": 0, "floor": 0})
	run.player.pilot = Pilot.new(true)
	net.mind(run.player)
	net.enter(other)
	run.player.health.god = true
	if who == "guest":
		await until(func() -> bool: return seen.has("bye") or not party.together(), 100.0)
		return done()
	await _host(other)
	bid("bye")
	await steps(20)
	done()

func done() -> void:
	print("FAILURES: %d" % fails)
	SaveService.reset()
	party.leave()
	quit(1 if fails > 0 else 0)

func alive() -> Array: return run.room.enemies.filter(func(e) -> bool: return is_instance_valid(e) and not e.health.is_dead())

func _hear(_from: int, m: Dictionary) -> void:
	match m.t:
		"ask": party.say_all({"t": "told", "k": m.k, "a": _tell(m.k as String)})
		"told": seen[m.k] = m.a
		"do": _do(m.k as String, m.a)

func _tell(k: String) -> Variant:
	var rm := run.room
	match k:
		"map": return [hash(rm.map.grid), rm.entry, hash(var_to_str(rm.packs.map(func(q): return [q.cell, q.foes.size()]))), rm.goal]
		"foes": return alive().map(func(e) -> Array: return [e.n, e.def_id, e.global_position, e.health.current / e.health.max_health, e.mirror, e.kit.powers if e.kit != null else []])
		"hero": return [run.player.global_position, run.player.health.current / run.player.health.max_health, run.player.stun_t]
		"heroes": return run.party.map(func(q): return [q.id, q.p.global_position, q.p.weapons.cls])
		"found": return run.found.size()
		"kills": return run.rs.kills
		"rift": return [run.rs.floor_i, rm.progress, run.rs.clock, rm.state, rm.boss != null, run.rs.won, net.head]
		"zones": return zones
	return null
var zones := 0

func _do(k: String, a: Variant) -> void:
	match k:
		"bye": seen["bye"] = true
		"go": Room._put(run.player, a as Vector2)
		"god": run.player.health.god = a
		"cast":
			run.player.weapons.power = 100.0
			run.player.skills.cd.clear()
			var at: Vector2 = a[1]
			if run.player.skills.cast(int(a[0]), at): run.player.acted.emit("cast", int(a[0]), at)
		"strike": for e in alive(): if e.n == a[0]: e.take_hit(float(a[1]), run.player.global_position)
		"stun": for e in alive(): if e.n == a: e.stun(3.0)
		"watch":
			zones = 0
			run.room.child_entered_tree.connect(func(n: Node) -> void: if n is Hazard or n is AoeZone or n is Projectile and n.hostile: zones += 1)
		"down": run._advance()
		"up": run._advance(false, run.rs.floor_i - 1)
		"quit": party.leave()

func _host(other: int) -> void:
	var rm := run.room
	var mine: Variant = _tell("map")
	check(await ask("map") == mine, "both stand on the same floor, with the same packs")
	run.dropped = 99
	rm.packs.clear()      # quiet: only who is called here
	rm.kill_all()
	await steps(5)
	var mid := rm.map.pos_of(rm.map.arena.get_center())
	rm.place(run.player, mid)
	bid("go", mid + Vector2(120, 0))
	check(await until(func() -> bool: return net.hero(other).global_position.distance_to(mid + Vector2(120, 0)) < 12.0), "where the other goes, he is seen here")
	var there: Array = await ask("heroes")
	check(there.any(func(q): return q[0] == 1 and q[1].distance_to(mid) < 12.0 and q[2] == "knight"), "and I there, as my class")
	# a foe
	var e := rm.add_enemy("cursed_sentinel", mid + Vector2(60, 90), "champion", ["molten", "frozen"])
	e.health.max_health = 1e6
	e.health.current = 1e6
	e.asleep = false
	await until(func() -> bool: return false, 0.6)
	var them: Array = await ask("foes")
	check(them.size() == 1 and them[0][0] == e.n and them[0][1] == "cursed_sentinel" and them[0][4] and them[0][5] == ["molten", "frozen"] and them[0][2].distance_to(e.global_position) < 90.0, "a foe stands there too, as a mirror, with its powers %s" % [them])
	var kb := e.health.current
	bid("strike", [e.n, 1000.0])
	check(await until(func() -> bool: return e.health.current < kb - 500.0), "his blow wounds it here")
	bid("stun", e.n)
	check(await until(func() -> bool: return e.stun_t > 0.0 or e._stun_rest > 0.0) or e.firm(), "and his spell stuns it")
	kb = e.health.current
	e.asleep = true
	bid("cast", [0, Vector2(-60, 90)])
	var mage := net.hero(other)
	check(await until(func() -> bool: return mage.weapons.anim_move != "" or mage.weapons.anim > 0.0, 5.0), "his spell is seen here")
	await until(func() -> bool: return false, 1.2)
	e.asleep = false
	# it strikes him
	bid("god", false)
	var life: Array = await ask("hero")
	e._strike(net.hero(other), 9.0, e.global_position)
	await until(func() -> bool: return false, 0.4)
	var after: Array = await ask("hero")
	check(after[1] < life[1], "what strikes him here wounds him there (%.2f to %.2f)" % [life[1], after[1]])
	bid("god", true)
	bid("watch")
	Hazard.cast(rm, mid + Vector2(300, 0), "circle", {"r": 60.0, "warn": 0.5, "dur": 0.4, "dmg": 5.0, "then": func() -> void: pass, "from": e, "col": Color.RED}, e)
	AoeZone.spawn(rm, mid, 60.0, 0.5, 5.0, Color.RED).art = ""
	Projectile.spawn(rm, mid + Vector2(-200, 0), Vector2(-200, 0), 5.0, Color.RED, true)
	await until(func() -> bool: return false, 0.5)
	check(int(await ask("zones")) >= 3, "what foes throw is thrown there too")
	# it dies: for both
	var k0: int = await ask("kills")
	var f0: int = await ask("found")
	var f1 := run.found.size()
	bid("strike", [e.n, 1e9])
	check(await until(func() -> bool: return not is_instance_valid(e)), "his blow kills it here")
	await until(func() -> bool: return false, 0.4)
	var left: Array = await ask("foes")
	var k1: int = await ask("kills")
	check(left.is_empty() and k1 == k0 + 1, "and it falls there (%s, %d to %d)" % [left, k0, k1])
	run._drop(mid)
	await until(func() -> bool: return false, 0.4)
	check(run.found.size() == f1 + 1 and int(await ask("found")) == f0 + 1, "something falls: for each of them something")
	# down, by his word
	bid("down")
	check(await until(func() -> bool: return run.rs.floor_i == 1), "he takes the way down: both go")
	await until(func() -> bool: return false, 0.8)
	rm = run.room
	check((await ask("map")).slice(0, 2) == _tell("map").slice(0, 2) and (await ask("rift"))[0] == 1 and net.hero(other) != null and net.hero(other).get_parent() == rm, "and stand on the same floor again")
	rm.packs[0].awake = true
	rm.place(run.player, rm.map.pos_of(rm.packs[0].cell) + Vector2(200, 0))
	bid("go", rm.map.pos_of(rm.packs[0].cell) + Vector2(230, 40))
	await until(func() -> bool: return false, 1.2)
	them = await ask("foes")
	check(them.size() > 0 and them.size() == alive().size(), "packs that come here come there (%d, %d)" % [them.size(), alive().size()])
	# up again by his word, and down by the head's: every floor as they left it, for both
	var ids := func(q: Array) -> Array:
		var out := q.map(func(f): return [f[1], snappedf(f[3], 0.05)])
		out.sort()
		return out
	var stood: Array = ids.call(_tell("foes"))
	bid("up")
	check(await until(func() -> bool: return run.rs.floor_i == 0), "he goes back up: both go")
	await until(func() -> bool: return false, 1.0)
	check((await ask("map")).slice(0, 2) == mine.slice(0, 2) and (await ask("rift"))[0] == 0 and (await ask("foes")).size() == alive().size(), "to the floor they have been on, as they left it (%d, %d)" % [(await ask("foes")).size(), alive().size()])
	run._advance()
	await until(func() -> bool: return false, 1.2)
	rm = run.room
	them = await ask("foes")
	var here: Array = ids.call(_tell("foes"))
	check((await ask("rift"))[0] == 1 and stood.all(func(f): return here.count(f) >= 1) and ids.call(them) == here, "and down again: the same foes for both (%d then, %d, %d now)" % [stood.size(), here.size(), them.size()])
	# two take two ways at once: all end up where the head is
	bid("up")
	run._advance()
	var both := false
	for i in 12:
		both = (await ask("rift"))[0] == run.rs.floor_i
		if both: break
		await until(func() -> bool: return false, 0.5)
	check(both, "each takes another way at once: both end on floor %d" % (run.rs.floor_i + 1))
	rm = run.room
	# the guardian
	run.dropped = 99
	rm.fill_bar()
	check(await until(func() -> bool: return rm.boss != null, 12.0), "the bar is full: the guardian climbs out")
	await until(func() -> bool: return false, 2.5)
	var r: Array = await ask("rift")
	check(r[3] == "sealed_in" and r[4] and (await ask("foes")).any(func(q): return q[0] == rm.boss.n), "there too %s" % [r])
	f0 = await ask("found")
	f1 = run.found.size()
	rm.boss.health.invulnerable = false
	rm.boss.health.take_damage(1e18)
	await until(func() -> bool: return false, 1.5)
	r = await ask("rift")
	check(run.rs.won and r[5] and run.found.size() - f1 == RiftData.guardian_items(3) and int(await ask("found")) - f0 == RiftData.guardian_items(3), "he falls: both have closed it, with things for each (%d, %s)" % [run.found.size() - f1, await ask("found")])
