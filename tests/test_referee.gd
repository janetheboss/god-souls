extends SceneTree
## Cheats are caught, honest play is not: numbers changed in the memory (written past the game's own way), clocks that run wrong, a guardian who falls by no blow, a changed
## save while the game runs, a scoreboard with foreign lines.
var fails := 0
var g: Game
func check(ok: bool, what: String) -> void:
	if not ok: fails += 1
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
func frames(n: int) -> void:
	for i in n: await process_frame

## A keystone rift, nobody near.
func begin() -> void:
	if g.run != null: g.shared.done()
	g.go_hub()
	g.save.keystones = 5
	g.save.rift_best = 9
	SaveService.save_data(g.save)
	g.start_run(10)
	await frames(3)
	g.run.room.packs.clear()
	g.run.room.kill_all()
	g.run.room._strike_t = 1e9
	await frames(40)

func _init() -> void: _run.call_deferred()
func _run() -> void:
	SaveService.path = "user://test_referee_%d.sav" % OS.get_process_id()
	SaveService.reset()
	g = Game.new()
	root.add_child(g)
	await frames(2)
	# honest: blows, wounds, healing, a dash, spells, another class's shapes
	for cls in ClassData.ORDER:
		g.save["class"] = cls
		await begin()
		var p := g.run.player
		var e := g.run.room.add_enemy("cursed_sentinel", p.global_position + Vector2(90, 0))
		for i in 240:
			p.weapons.power = 100.0
			if i % 12 == 0: p.skills.cast(i / 12 % 5, Vector2(90, 0))
			if i % 30 == 0: p.hurt(6.0, p.global_position + Vector2(9, 0))
			if i % 50 == 0: p.drink()
			if i % 70 == 0: g.run.room.progress += 0.02
			p.weapons.press_primary(Vector2(90, 0))
			await process_frame
		check(g.run.referee.why == "", "%s fights honestly, and is left alone %s" % [cls, g.run.referee.why])
	# what a memory editor does: the number itself, and nothing else
	var hit := {
		"life": func(r: RunController) -> void: _poke(r.player.health, "current", 1.0),
		"most life": func(r: RunController) -> void: _poke(r.player.health, "max_health", 99999.0),
		"power": func(r: RunController) -> void: _poke(r.player.weapons, "power", 77.0),
		"clock": func(r: RunController) -> void: _poke(r.rs, "clock", -500.0),
		"bar": func(r: RunController) -> void: _poke(r.room, "progress", 0.99),
		"strength": func(r: RunController) -> void: r.player.mods.values["damage"] = 900.0,
		"lent strength": func(r: RunController) -> void: r.player.mods._lent["might"] = 900.0,
		"weapon": func(r: RunController) -> void: r.player.weapons.def["cooldown"] = 0.01,
		"spells": func(r: RunController) -> void: r.player.skills._made[r.player.skills.bar[0]]["mult"] = 5000.0,
		"speed": func(r: RunController) -> void: r.player.stats.move_speed = 3000.0,
		"god": func(r: RunController) -> void: r.player.health.god = true}
	for k in hit:
		await begin()
		check(g.run.referee.why == "", "%s: nothing yet" % k)
		hit[k].call(g.run)
		await frames(60)
		check(g.run.referee.why != "", "%s changed from outside: caught (%s)" % [k, g.run.referee.why])
	# the two clocks
	for q in [[1.0, false], [1.04, false], [1.5, true], [0.6, true]]:
		var r := Referee.new(null)
		var world := 1000.0
		for i in 60 * 70:
			world += 1.0 / 60.0
			if i % 900 == 0: world += 3000.0      # (the clock is set anew, or the game stood still)
			r.compare(q[0] / 60.0, world)
		check((r.why != "") == q[1], "the game %.2f times as fast as the world: %s" % [q[0], "caught" if q[1] else "nothing said"])
		r.free()
	# the guardian
	for fair in [true, false]:
		await begin()
		var n := Ladder.of(g.save).size()
		g.run.room.fill_bar()
		for i in 400:
			await process_frame
			if is_instance_valid(g.run.room.boss): break
		var b := g.run.room.boss
		g.run.rs.clock = 200.0 if fair else 100.0
		if fair:
			for i in 60:
				b.health._iframes = 0.0
				b.health.invulnerable = false
				b.health.take_damage(b.health.max_health / 50.0, true)
				await process_frame
				if b == null or not is_instance_valid(b) or b.health.is_dead(): break
		else:
			b.health.invulnerable = false
			_poke(b.health, "current", 0.5)
			b.health.take_damage(1.0, true)
		await frames(3)
		check(g.run.rs.won and (g.run.referee.why == "") == fair, "a guardian slain by %s: %s" % ["blows" if fair else "one number", g.run.referee.why])
		check(Ladder.of(g.save).size() == n + int(fair) and g.save.rift_best == (10 if fair else 9), "%s on the scoreboard, and %s level" % [["it is not", "no new"], ["it stands", "the next"]][int(fair)])
		if not fair:
			g.run.finish(false)
			await frames(2)
			check(g.screens._box.find_children("*", "Label", true, false).any(func(l): return l.text.contains("does not count")), "and he is told why")
			g.screens.close()
	# the scoreboard: foreign lines
	await begin()
	var line: Dictionary = Ladder.of(g.save)[0]
	var better := line.duplicate()
	better.time = 1.0
	var made := {"cls": "monk", "level": 150, "time": 60.0, "falls": 0, "build": "", "with": [], "day": "2026-12-30"}
	check(Ladder.clean_all([line]).size() == 1 and Ladder.clean_all([better]).is_empty() and Ladder.clean_all([made]).is_empty() and Ladder.clean_all([made.merged({"sig": line.sig})]).is_empty(), "its own line stands; one changed, one invented, one with another's signature do not")
	check(Ladder.clean_all([made], false).size() == 1, "(lines from before are signed once)")
	# the save while the game runs
	Books.on = true
	Books.watch(g.save)
	g.save.shards = 1000
	SaveService.save_data(g.save)
	await frames(200)
	check(g.save.shards == 1000, "what the game has written stands")
	var uid := Chest.put(g.save, ItemData.roll(RandomNumberGenerator.new(), "r_tyr", 0, 0))
	SaveService.save_data(g.save)
	g.save.shards = 999999
	g.save.rift_best = 150
	g.save.ladder.append(made)
	g.save.paragon["might"] = 5000
	g.save.items[uid].rank = 2
	g.save.items["777"] = {"id": "r_gyges", "uid": "777", "rank": 2, "lines": [], "sealed": false}
	await frames(400)
	check(g.save.shards == 1000 and g.save.rift_best == 9 or g.save.shards == 1000 and g.save.rift_best == 10, "shards and levels are as they were (%d, %d)" % [g.save.shards, g.save.rift_best])
	check(not g.save.ladder.has(made) and g.save.paragon.get("might", 0) != 5000, "scoreboard and Paragon too")
	check(g.save.items.has(uid) and g.save.items[uid].rank == 0 and not g.save.items.has("777"), "and every item")
	check(g.run.referee.why != "", "the rift he is in no longer counts")
	Books.on = false
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails else 0)

## Past the setter, as from outside: the number is another, its twin is not.
func _poke(o: Object, k: String, v: float) -> void:
	var twin: String = {"current": "_current2", "max_health": "_max2", "power": "_power2", "clock": "_clock2", "progress": "_progress2"}[k]
	var was: float = o.get(twin)
	o.set(k, v)
	o.set(twin, was)
