extends SceneTree
## The round he goes, again and again: how hard a normal rift burns is his choice, one he leaves waits for him, who falls rises again, the guardian leaves a keystone,
## and with it he goes straight on into a keystone rift, where only the guardian pays.

var fails := 0
var g: Game
func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1
func frames(n: int) -> void: for i in n: await process_frame
func steps(n: int) -> void: for i in n: await physics_frame
func button(says: String) -> Button:
	for b in g.screens.find_children("*", "Button", true, false): if not b.is_queued_for_deletion() and b.text.begins_with(says): return b
	return null
## His floor, without anybody on it.
func quiet() -> void:
	g.run.auto_pick = true
	g.run.dropped = 99      # (who is cleared away here might leave something, and he would put it on)
	g.run.room.packs.clear()
	g.run.room.kill_all()
	g.run.room._strike_t = 9999.0

func _init() -> void:
	SaveService.path = "user://test_loop_%d.json" % OS.get_process_id()
	SaveService.reset()
	await process_frame
	# what a damaged save may hold of a dungeon he left
	for raw in [null, 5, {}, {"plan": []}, {"cls": "mage", "plan": [1, 2, 3, 4, 5, 6, 7]}, {"cls": "nobody", "plan": range(7).map(func(i): return {"theme": i, "boss": "gate_warden", "seed": 1})}]:
		if SaveService.validate({"version": 8, "down": raw}).has("down"): check(false, "no dungeon out of %s" % [raw])
	check(SaveService.validate({"version": 8, "tier": {"mage": 99, "knight": "x", "druid": 2, "nobody": 3}}).tier == {"mage": 9, "druid": 2} and SaveService.validate({"version": 8, "tier": 4}).tier == {} and SaveService.validate({}).tier == {}, "each class has its tier, one of ten, or none yet")
	var old := {"cls": "mage", "tier": 3, "floor": 5, "found": [], "plan": range(7).map(func(i): return {"theme": i, "boss": ["gate_warden", "god_king"][i % 2], "seed": i + 1})}
	var read: Dictionary = SaveService.validate({"version": 8, "down": old}).down
	check(read.floor == 4 and is_equal_approx(read.progress, 0.8) and read.plan.map(func(f): return f.theme) == [1, 2, 3, 4, 5] and read.plan.all(func(f): return f.boss == read.plan[0].boss), "a rift from when there were seven floors is cut to five around where he was, with one guardian")
	old["progress"] = NAN
	check(is_equal_approx(SaveService.validate({"version": 8, "down": old}).down.progress, 0.8), "and a bar that is no number is none")
	g = Game.new()
	root.add_child(g)
	await frames(3)
	g.go_hub()
	await frames(3)
	# the gate: as hard as he likes
	g._on_interact("gate")
	await frames(3)
	check(button("Open the rift") != null and button("Go on") == null, "nothing waits for him yet")
	for i in 4:
		button(">").pressed.emit()
		await frames(2)
	button("Open the rift").pressed.emit()
	await frames(3)
	var run := g.run
	check(run.rs.tier == 4 and g.save.tier == {"knight": 4} and is_equal_approx(run.room.deals.boss, TierData.asks(4)), "he goes down where he chose to (%s)" % TierData.NAMES[run.rs.tier])
	check(is_equal_approx(run.room.threat, RiftData.dmg_mult(0) * TierData.threat(4)) and is_equal_approx(run.room.hp_scale, RiftData.hp_mult(0) * TierData.horde(4)), "and everything there is as hard as that")
	# some floors down, with a blessing and a find
	quiet()
	run.player.boons.bless("might")
	run.keep(ItemData.of(3, "r_tyr"))
	for i in 3:
		run.room.progress = 0.2 * (i + 1)      # so much he has slain up there
		run._advance()
	await frames(3)
	quiet()
	run.player.health.take_damage(1e9)
	await steps(130)
	var plan := run.plan.duplicate(true)
	check(g.save.has("down") and g.save.down.floor == 3 and SaveService.load_data().get("down", {}).get("floor", 0) == 3, "it is written down at the start of each floor")
	check(g.save.down.falls == 1 and SaveService.load_data().down.falls == 1, "a fall is written down at once: leaving does not undo it")
	run.rs.paid = true
	run.room.progress = 0.8      # half a floor further, and he leaves
	g.screens.pause(g.screens.close, g.screens.close, g.leave_run, run, g.save)
	await frames(3)
	button("Back to the town").pressed.emit()
	await frames(4)
	check(g.hub != null and g.run == null and g.save.has("down") and g.save.stats.runs == 1, "he goes back to the town, and it waits")
	g.save = SaveService.load_data()      # and the game may be closed meanwhile
	g.go_hub()
	await frames(3)
	g.save["class"] = "druid"
	g._on_interact("gate")
	await frames(3)
	check(button("Go on: floor 4, Blaze, 60%") != null and button("Begin it anew") != null, "the gate knows where he was")
	button("Begin it anew").pressed.emit()
	await frames(3)
	check(g.run == null and button("Sure? The other is lost") != null, "beginning anew asks first")
	button(">").pressed.emit()
	await frames(3)
	check(button("Begin it anew") != null and button("Sure?") == null, "and the question is gone with whatever else he does")
	g.screens.close()
	# a rift in between leaves it alone
	g.save["class"] = "druid"
	g.save.keystones = 1
	g.start_run(1)
	await frames(2)
	g.run.auto_pick = true
	g.run.finish(true)
	await frames(3)
	check(g.save.has("down") and g.save.down.floor == 3, "a rift in between, and it still waits")
	g.save.keystones = 0
	g.screens.end_screen(true, {"level": 1, "floor": 3, "kills": 1, "shards": 0, "found": [], "time": 950.0, "late": true}, 0, g.screens.close, g.save, func(l, t, q, on) -> void: g.start_run(l, t, q, on))
	await frames(3)
	check(button("On in the normal rift: floor 4") != null, "and the way on leads there")
	button("On in the normal rift").pressed.emit()
	await frames(3)
	run = g.run
	check(run.rs.floor_i == 3 and is_equal_approx(run.room.progress, 0.6) and run.rs.tier == 4 and run.rs.falls == 1 and run.rs.cls == "knight" and run.player.boons.blessed == {"might": 1} and run.found.size() == 1 and run.found[0].id == "r_tyr"
		and range(5).all(func(i): return run.plan[i].theme == plan[i].theme and run.plan[i].boss == plan[i].boss and run.plan[i].seed == plan[i].seed), "and it is the same: floor, bar, places, guardian, blessing, finds, as who he was")
	# he falls, and rises
	quiet()
	var deaths: int = g.save.stats.deaths
	run.player.hurt(1e9, run.player.global_position)
	check(run.player.health.is_dead() and not run.over, "he falls")
	await steps(130)
	check(not run.player.health.is_dead() and run.player.health.current > run.player.health.max_health * 0.6 and run.rs.falls == 2 and g.save.stats.deaths == deaths + 1 and not run.over, "and rises again")
	run.player.hurt(1e9, run.player.global_position)
	check(not run.player.health.is_dead(), "nothing hurts him in his first moments")
	for i in 2:
		run.player.health._iframes = 0.0
		run.player.health.take_damage(1e9)
		await steps(130)
	check(run.rs.falls == 4 and not run.over and not run.player.health.is_dead(), "as often as he falls")
	# the guardian falls: everything is paid at once, and once
	run.player.health.god = true
	var had: int = g.save.keystones
	var rich: int = g.save.shards
	var won: int = g.save.stats.wins
	run.auto_pick = false      # he is asked, as in the game
	run.dropped = 0
	run.jump(run.plan[3].theme, true, "gate_warden")
	await steps(3)
	run.room.boss.health.take_damage(1e12)
	await steps(3)
	var disk := SaveService.load_data()
	var due := [had + TierData.keys(4), rich + roundi(RiftData.guardian_shards(0, 4)), won + 1]
	check(not run.over and [disk.keystones, disk.shards, disk.stats.wins] == due and not disk.has("down"), "the guardian dead, keystone, shards and victory are on disk, and nothing waits any more: who closes the game now has them, and meets him no second time")
	check(run.room.things.filter(func(t): return t.has("loot")).size() >= RiftData.guardian_items(0, 4), "his things lie there (%d of %d)" % [run.room.things.filter(func(t): return t.has("loot")).size(), RiftData.guardian_items(0, 4)])
	g.leave_run()
	await frames(4)
	check(run.over and g.screens._title == "Victory" and [g.save.keystones, g.save.shards, g.save.stats.wins] == due and run.found.size() >= RiftData.guardian_items(0, 4), "who leaves by the menu then has won all the same, everything once, and what lay there too")
	# straight on
	check(button("Keystone rift, level") != null and button("To the town") != null, "from its end a way leads straight into a rift")
	button("Keystone rift, level").pressed.emit()
	await frames(3)
	run = g.run
	check(run != null and run.rs.level >= 1 and g.hub == null and g.save.keystones == due[0] - 1, "through it, for one keystone (level %d)" % run.rs.level)
	# in a rift the clock pays for each fall, more each time
	quiet()
	check(range(1, 9).map(func(n): return RunController.toll_of(n)) == [5.0, 10.0, 15.0, 20.0, 25.0, 30.0, 30.0, 30.0], "five seconds, ten, up to thirty")
	var clock := run.rs.clock
	for i in 5:
		run.player.health._iframes = 0.0
		run.player.health.take_damage(1e9)
		await steps(130)
	check(not run.over and not run.player.health.is_dead() and run.rs.clock > clock + 74.0 and not g.save.has("down"), "he may fall as often as he likes, and pays with time (%.0f s for five)" % (run.rs.clock - clock))
	var shards: int = g.save.shards
	g.save.keystones = 1
	g.leave_run()
	await frames(4)
	check(g.hub != null and g.save.shards == shards and g.shared.open() and g.shared.sealed(), "who leaves a keystone rift before its guardian is dead has nothing of it, but it stays open")
	g._on_interact("chest")
	check(not g.screens.open, "and until it is over nothing about him can be changed")
	var stood := g.shared._spot.duplicate()
	g._on_interact("back")
	await frames(3)
	run = g.run
	check(run != null and run.player.global_position.distance_to(stood.at) < 60.0 and run.rs.clock >= clock + 74.0 and g.save.keystones == 1, "the portal leads back to the spot, on the same clock, for no other keystone")
	g.screens.pause(g.screens.close, g.screens.close, g.leave_run, run, g.save, g._ways())
	await frames(2)
	button("Abandon the rift").pressed.emit()
	await frames(2)
	check(not run.over, "abandoning it asks first")
	button("Abandon the rift").pressed.emit()
	await frames(4)
	check(run.over and g.shared.rift.is_empty() and g.screens._title == "Left" and button("Keystone rift, level %d" % run.rs.level) != null, "then it is gone, and he may try the next at once")
	# in time: the next level, on the same terms
	g.go_hub()
	await frames(2)
	g.save.keystones = 2
	g.save.rift_best = 6
	g.start_run(7, ["glass"])
	await frames(2)
	g.run.auto_pick = true
	g.run.rs.clock = RiftData.TIME - 100.0
	g.run.finish(true)
	await frames(3)
	check(button("Keystone rift, level 8") != null, "closed in time, the next level is one press away")
	button("Keystone rift, level 8").pressed.emit()
	await frames(3)
	check(g.run.rs.level == 8 and g.run.rs.terms == ["glass"], "on the same terms")
	await _only_him()
	await _past()
	await _strength()
	await _debtor()
	await _blind()
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

## A keystone rift: whoever falls, nothing falls out of them, the tree gives a blessing, no Debtor sleeps there; the guardian has it all.
func _only_him() -> void:
	var asleep := 0
	for i in 12:
		g.go_hub()
		g.save.keystones = 1
		g.save.rift_best = 30
		g.start_run(20)
		await frames(1)
		asleep += int(g.run.room.debtor != null)
	check(asleep == 0, "no Debtor in twelve of them")
	var run := g.run
	run.player.health.god = true
	run.room.packs.clear()
	for k in ["", "champion", "leader"]: for i in 60:
		var e := run.room.add_enemy("cursed_sentinel", run.player.global_position + Vector2(300, 0), k)
		e.points = 0.01
		e.health.take_damage(1e12)
	await steps(4)
	run._event()
	await frames(2)
	check(run.rs.kills == 180 and run.found.is_empty() and not run.room.things.any(func(t): return t.has("loot")) and run.rs.shards == 0 and not g.screens.open and run.player.boons.blessed.size() == 1, "180 slain, 120 of them elites: not one thing, not one shard, and the tree gives a blessing")
	var rich: int = g.save.shards
	run.room._strike_t = 9999.0
	run.jump(run.plan[0].theme, true, "gate_warden")
	await steps(3)
	run.room.boss.health.take_damage(1e12)
	await steps(4)
	check(run.room.things.filter(func(t): return t.has("loot")).size() == RiftData.guardian_items(20) and g.save.shards == rich + run.pays() and run.pays() > 5000 and g.save.rift_best == 30 and g.save.keystones == 1, "the guardian: %d things and %d shards" % [RiftData.guardian_items(20), run.pays()])
	g.leave_run()
	await frames(3)

## He runs past everybody on four floors: on the last one the bar can be filled all the same, but it costs him as many foes as it would have above.
func _past() -> void:
	g.go_hub()
	g.start_run(0, [], 0)
	await frames(2)
	var run := g.run
	run.auto_pick = true
	run.player.health.god = true
	for i in 4: run._advance()
	await frames(2)
	var rm := run.room
	check(run.rs.floor_i == 4 and rm.progress == 0.0 and rm.way.is_empty(), "past everybody, down to the last floor with an empty bar")
	run._advance()
	check(run.room == rm, "from there no way leads on")
	var waves := 1
	var seen := 0      # how many came into being before his eyes
	for i in 400:
		if rm.full: break
		var next := rm.packs.filter(func(pk): return not pk.spawned)
		if next.is_empty():
			rm.kill_all()
			await steps(34)
			if rm.packs.any(func(pk): return not pk.spawned):
				waves += 1
				for pk in rm.packs: seen += int(rm.map.pos_of(pk.cell).distance_to(run.player.global_position) < Room.SPAWN_PX * 0.98)
			continue
		rm.place_hero(rm.map.pos_of(next[0].cell))
		await steps(8)
		rm.kill_all()
		await steps(1)
	check(rm.full and rm.state == "rising" and waves >= 3 and waves <= 5 and seen == 0, "others come, out of his sight, until it is full: %d times as many as the floor holds (%d seen coming)" % [waves, seen])

## He sleeps, he runs and never strikes, he drops what he owes, and he is gone after a while.
func _debtor() -> void:
	var some := 0
	for i in 60:
		var dice := RandomNumberGenerator.new()
		dice.seed = i * 977 + 77
		some += int(dice.randf() < Debtor.CHANCE)
	check(some > 3 and some < 30, "on some floors, not on every one (%d of 60)" % some)
	for level in [0]:
		g.go_hub()
		await frames(2)
		g.save.keystones = 5
		g.save.rift_best = 6
		g.start_run(level, [], 1 if level == 0 else -1)
		await frames(2)
		quiet()
		var run := g.run
		var rm := run.room
		if rm.debtor != null and is_instance_valid(rm.debtor): rm.debtor.free()
		rm.enemies.clear()
		rm._build_debtor(true)
		for i in 60:      # of the three who carry a sack, the one with things in it
			if rm.debtor.who == "debtor": break
			rm.enemies.erase(rm.debtor)
			rm.debtor.free()
			rm.def["seed"] = i
			rm._build_debtor(true)
		var d := rm.debtor
		d.spilled.connect(run._spill)
		check(d != null and d.asleep and rm.enemies.has(d) and d.points == 0.0, "he sleeps somewhere, and is no part of the bar")
		run.player.health.god = true
		var sides := range(16).map(func(k: int) -> Vector2: return rm._free(d.global_position + Vector2.from_angle(k * TAU / 16.0) * 220.0)).filter(func(q: Vector2) -> bool: return q.distance_to(d.global_position) < 260.0 and rm.map.clear_line(q, d.global_position))
		run.player.global_position = sides[0]      # where no wall is between them
		await steps(4)
		var from := d.global_position
		check(not d.asleep, "whoever comes near wakes him")
		await steps(90)
		check(d.global_position.distance_to(from) > 130.0 and d.global_position.distance_to(run.player.global_position) > 260.0 and run.player.health.hit_taken == 0.0, "and he runs away, and strikes nobody (%.0f px)" % d.global_position.distance_to(from))
		var had := [run.found.size(), run.rs.shards, run.dropped]
		d.health.take_damage(d.health.max_health * 0.4, true)
		await steps(3)
		check(run.found.size() == had[0] + 1 and run.dropped == had[2], "a third of his life lost, and something falls out of the sack")
		d.health.take_damage(d.health.max_health * 0.3, true)
		d.health.take_damage(1e9, true)
		await steps(3)
		check(run.found.size() == had[0] + 4 and run.dropped == had[2] and run.rs.shards == had[1], "four things in all, on top of what the floor has to give")
		rm._build_debtor(true)
		var other := rm.debtor
		other.wake_up()
		other.left = 0.05
		await steps(8)
		check((not is_instance_valid(other) or other.health.is_dead()) and run.found.size() == had[0] + 4, "one who is not caught is gone, with everything")

## Shards for something unknown, for one place on the body.
func _blind() -> void:
	g.go_hub()
	await frames(2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var bad := []
	for cls in ClassData.ORDER:
		g.save["class"] = cls
		for kind in WagerData.BLIND:
			var pool := WagerData.blind_pool(cls, kind)
			if pool.size() < 5: bad.append("%s: %d for %s" % [cls, pool.size(), kind])
			g.save.shards = WagerData.blind_price(g.save, kind) - 1
			if WagerData.blind(g.save, kind, rng) != "": bad.append("without the shards")
			g.save.shards += 1
			var uid := WagerData.blind(g.save, kind, rng)
			var it := Chest.get_item(g.save, uid)
			if it.is_empty() or g.save.shards != 0 or not pool.has(it.id) or not RelicsData.class_of(it.id) in ["", cls]: bad.append("%s %s: %s" % [cls, kind, it])
			if ItemData.shards(it) * 3 > WagerData.blind_price(g.save, kind) and ItemData.rank_of(it) < 2: bad.append("%s pays for itself" % kind)
	check(bad.is_empty(), "for each class and each place something it can wear, never worth its price in shards %s" % [bad.slice(0, 4)])
	g.save.shards = 100000
	g._on_interact("table")
	await frames(3)
	button("The unknown").pressed.emit()
	await frames(3)
	var n: int = g.save.items.size()
	for i in 2:
		for b in g.screens._main.find_children("*", "Button", true, false): if b.get_meta("point", "") == "blind ring":
			b.pressed.emit()
			break
		await frames(3)
	check(g.save.items.size() == n + 2 and SaveService.load_data().items.size() == n + 2 and g.save.shards == 100000 - 2 * WagerData.blind_price(g.save, "ring"), "two presses at the table, two rings in the chest")
	g.screens._back.call()

## Far below his strength everything falls at once: that says nothing against him. And at the gate no thumb slips.
func _strength() -> void:
	g.go_hub()
	await frames(2)
	g.save["class"] = "mage"
	g.save.erase("down")
	var of: float = RiftData.guess(Chest.state(g.save, "mage").seen()).elite
	g.save.deals["mage"] = {"elite": 4e5, "boss": 4e5, "of": of}
	g.start_run(0, [], 0)
	await frames(2)
	quiet()
	for i in 6: g.run.room.add_enemy("cursed_sentinel", g.run.player.global_position + Vector2(300, 0), "leader").health.take_damage(1e9)
	await steps(3)
	check(g.save.deals.mage.elite == 4e5, "leaders of Candle fallen at one blow say nothing about him (%s)" % g.save.deals.mage)
	var slow := g.run.room.add_enemy("cursed_sentinel", g.run.player.global_position + Vector2(300, 0), "leader")
	slow.health.max_health = 1e6
	slow.health.current = 1e6
	for i in 40:
		slow.health.take_damage(2.5e4 + 1.0, true)
		await steps(8)
	check(g.save.deals.mage.elite < 4e5, "but a long fight counts, whatever comes of it (%.0f)" % g.save.deals.mage.elite)
	g.go_hub()
	await frames(2)
	g.save.erase("down")
	g.save.keystones = 1
	InputSetup.pad = true
	for q in [[">", 9], ["<", 0]]:
		g.screens.rift_gate(g.save, func(_a = 0, _b = [], _c = 0, _d = false) -> void: fails += 100, g.screens.close, -1, [], 5)
		await frames(3)
		button(q[0]).grab_focus()
		for i in 14:
			for down in [true, false]:
				var e := InputEventJoypadButton.new()
				e.button_index = JOY_BUTTON_A
				e.pressed = down
				Input.parse_input_event(e)
				await frames(2)
		var on := root.gui_get_focus_owner() as Button
		var ticked := g.screens._buttons().filter(func(b): return b.has_meta("term") and b.button_pressed)
		check(on != null and on.text == q[0] and ticked.is_empty() and g.screens.open and g.screens.find_children("*", "Label", true, false).any(func(l): return l.text == TierData.NAMES[q[1]]), "A pressed on and on at '%s': %s, and the thumb still stands there" % [q[0], TierData.NAMES[q[1]]])
	g.screens.close()
