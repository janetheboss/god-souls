extends SceneTree
## What a rift holds besides its packs: the demon's bets, a cursed chest, a hidden room, creatures with a sack. Each pays what it says, once, however he comes back.
var fails := 0
var rc: RunController
var save: Dictionary
func check(ok: bool, what: String) -> void:
	if not ok: fails += 1
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
func frames(n: int) -> void:
	for i in n: await physics_frame

func run(level: int = 0, sd: int = 7, from: Dictionary = {}) -> void:
	if rc != null: rc.queue_free()
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(save, "knight", sd, level, [], 2, from)
	calm()
	await frames(2)
func calm() -> void:
	rc.room.packs.clear()
	rc.room.kill_all()
	rc.room._strike_t = 1e9
	rc.player.health.god = true
func at_demon() -> void:
	rc.rs.floor_i = BetsData.floor_of(rc.plan)
	rc.load_room()
	calm()
	await frames(2)
func foe(kind: String = "") -> void:
	var e := rc.room.add_enemy("ash_thrall", rc.player.global_position + Vector2(80, 0), kind)
	e.health.take_damage(1e12)
	await frames(1)

func _init() -> void: _run.call_deferred()
func _run() -> void:
	SaveService.path = "user://test_surprises_%d.json" % OS.get_process_id()
	save = SaveService.defaults()
	save.shards = 5000
	# --- the hidden room: on a good part of the floors, out of every reach but the crack's
	var rooms := 0
	var bad := []
	for theme in FloorsData.ready_ones():
		for k in 6:
			var sd: int = k * 37 + 5
			var d := FloorsData.get_floor(theme)
			var m := RiftMap.generate(RiftMap.kind_for(d.layout, sd), sd)
			var was := m.grid.duplicate()
			m.hide_room(sd)
			if not m.secret.has_area(): continue
			rooms += 1
			for i in was.size():
				var c := Vector2i(i % m.w, i / m.w)
				if was[i] != m.grid[i] or i % m.w == 0 and m.secret.position.y * RiftMap.CELL - m.rows * RiftMap.CELL < 500.0: bad.append([theme, sd, "more than the room has changed"]); break
			var seen := m.flow_from(m.start, 1 << 30)
			if range(m.secret.size.x).any(func(x): return seen[m._i(m.secret.position + Vector2i(x, 1))] >= 0) or seen[m._i(m.crack)] < 13 or m.at(m.crack + Vector2i(0, -1)) == 1: bad.append([theme, sd, "reached on foot, or no crack"])
			if m.floor_near(m.world_rect(m.secret).position + Vector2(-30, 60), Vector2.ZERO) != Vector2.ZERO and m.secret.has_point(m.cell_of(m.floor_near(m.world_rect(m.secret).position + Vector2(-30, 60), Vector2.ZERO))): bad.append([theme, sd, "things roll into it"])
	check(rooms == FloorsData.ready_ones().size() * 6 and bad.is_empty(), "%d of %d maps can have a hidden room, and no way leads there %s" % [rooms, FloorsData.ready_ones().size() * 6, bad.slice(0, 3)])
	# --- the demon: once in a rift
	await run()
	var there := 0
	for f in RiftData.FLOORS:
		rc.rs.floor_i = f
		rc.load_room()
		calm()
		there += int(rc.room.surprises.has("demon"))
	check(there == 1 and BetsData.floor_of(rc.plan) < 3, "he sits on one floor of the rift, one of the first three")
	await at_demon()
	var him: Dictionary = rc.room.surprises._of.demon[0]
	var deaf := []
	for i in 12:
		rc.player.global_position = (him.round as Rect2).get_center() + Vector2.from_angle(TAU * i / 12.0) * Vector2(74, 92)
		if not is_same(rc.room.near_thing(), him): deaf.append(i)
	check(deaf.is_empty() and is_same(rc.room.thing_at((him.round as Rect2).position + Vector2(38, -60)), him), "he is spoken to from every side, and by a click on himself %s" % [deaf])
	for i in 4:      # and walked up to from there
		var q: Vector2 = (him.round as Rect2).get_center() + Vector2.from_angle(TAU * i / 4.0) * 230.0
		rc.player.global_position = q
		rc.player.mover.go(rc.player, him.pos, him)
		check(Mover.gap(rc.player.mover.goal, him) <= Mover.REACHED and rc.player.mover.goal.distance_to(q) < 210.0, "from side %d he goes to the side he comes from" % i)
		rc.player.mover.clear()
	var ids := BetsData.offers(int(rc.plan[0].seed))
	check(ids.size() == 3 and ids == BetsData.offers(int(rc.plan[0].seed)) and ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], "three bets, the same however often he is asked %s" % [ids])
	var stake := BetsData.stake(0, 2)
	# stand: lost by a fall, won with the guardian
	for good in [false, true]:
		await run()
		await at_demon()
		save.shards = 5000
		var had := rc.found.size()
		rc.take_bet("stand")
		check(save.shards == 5000 - stake and not rc.room.surprises.has("demon") and rc.rs.used[rc.rs.floor_i].has("demon"), "the stake is paid at once (%d), and he is gone" % stake)
		if good: rc._win()
		else: rc._on_player_died(rc.player)
		var now: int = save.shards
		check(rc.rs.bet.is_empty() and (now == 5000 - stake + BetsData.prize("stand", 0, 2) and rc.found.size() == had + 1 if good else now == 5000 - stake and rc.found.size() == had), "on his feet: %s (%d shards, %d things)" % ["won" if good else "lost", now, rc.found.size() - had])
	# thirst
	await run()
	await at_demon()
	rc.take_bet("thirst")
	rc.player.health.god = false
	rc.player.health.current = 10.0
	rc.player.potion_cd = 0.0
	rc.player.drink()
	check(rc.rs.bet.is_empty(), "a sip loses it")
	# those with a clock
	for q in [["harvest", "", BetsData.BETS.harvest.need], ["crowns", "champion", 4]]:
		await run()
		await at_demon()
		save.shards = 5000
		rc.take_bet(q[0])
		await foe()
		check(rc.rs.bet.have == (1 if q[0] == "harvest" else 0), "%s: a common foe %s" % [q[0], "counts" if q[0] == "harvest" else "does not count"])
		for i in int(q[2]) - int(rc.rs.bet.have): await foe(q[1])
		check(rc.rs.bet.is_empty() and save.shards == 5000 - stake + BetsData.prize(q[0], 0, 2), "%s: enough of them in time" % q[0])
	await run()
	await at_demon()
	save.shards = 5000
	rc.take_bet("harvest")
	rc._tick_bet(61.0)
	check(rc.rs.bet.is_empty() and save.shards == 5000 - stake, "too late: the stake is his")
	await run()
	await at_demon()
	rc.take_bet("second")
	var second: Array = rc.room.enemies.filter(func(e): return e.display_name == BetsData.SECOND)
	check(second.size() == 1 and second[0].kind == "leader" and second[0].kit.powers.size() == 4, "he calls his Second, with four powers")
	second[0].health.take_damage(1e15)
	await frames(2)
	check(rc.rs.bet.is_empty(), "who is slain in time")
	# the coin: about even
	var won := 0
	await run()
	await at_demon()
	for i in 200:
		save.shards = 5000
		rc.take_bet("coin")
		won += int(save.shards > 5000)
	check(won > 75 and won < 125 and save.shards in [5000 - stake, 5000 + stake], "the coin is fair (%d of 200)" % won)
	# the guardian comes: a clock stops, the stake comes back
	await run()
	await at_demon()
	save.shards = 5000
	rc.take_bet("harvest")
	rc.room.fill_bar()
	check(rc.rs.bet.is_empty() and save.shards == 5000 and rc.room.surprises._of.is_empty(), "the guardian comes: the stake is his again, and all else is gone")
	# too poor: flesh
	await run()
	await at_demon()
	save.shards = 0
	var life := rc.player.health.max_health
	rc.take_bet("harvest")
	check(save.shards == 0 and is_equal_approx(rc.player.health.max_health, life), "without shards he stakes his life, and keeps it as long as nothing is decided")
	rc._tick_bet(99.0)
	check(is_equal_approx(rc.player.health.max_health, life * BetsData.FLESH), "lost: a quarter of it is gone")
	var kept := rc.kept()
	await run(0, 7, SaveService._down(JSON.parse_string(JSON.stringify(kept))))
	check(is_equal_approx(rc.player.health.max_health, life * BetsData.FLESH), "and stays so when he comes back to the rift")
	# in a keystone rift: shards only
	save.shards = 50000
	await run(10)
	await at_demon()
	check(rc.room.surprises.has("demon") and not rc.room.surprises.has("curse") and not rc.room.surprises.has("hoard"), "a keystone rift: the demon, and nothing else")
	var things := rc.found.size()
	rc.take_bet("stand")
	rc._win()
	check(rc.found.size() == things and not BetsData.thing("stand", 10) and BetsData.prize("stand", 10, 0) == roundi(BetsData.stake(10, 0) * 3.5), "there he pays in shards")
	# --- the cursed chest, and the hoard, on floors that have them
	for what in ["curse", "hoard"]:
		var sd := -1
		for s in 60:
			await run(0, s)
			if rc.room.surprises.has(what): sd = s; break
		check(sd >= 0, "a floor with a %s" % what)
		if sd < 0: continue
		save.shards = 1000
		var had := rc.found.size()
		var purse := BetsData.purse(2)
		if what == "curse":
			rc.room.use(rc.room.surprises._of.curse[0])
			await frames(3)
			check(rc.curse.need == 21 and rc.room.enemies.size() == 7 and not rc.room.surprises.has("curse"), "the curse: seven come at once")
			for i in 3:
				for e in rc.room.enemies.duplicate(): if is_instance_valid(e): e.health.take_damage(1e12)
				await frames(3)
			check(rc.curse.is_empty() and rc.found.size() == had + 2 and save.shards == 1000 + purse, "three waves slain: two things and %d shards" % purse)
			await run(0, sd)
			rc.room.use(rc.room.surprises._of.curse[0])
			had = rc.found.size()
			await frames(2)
			rc._tick_curse(50.0)
			check(rc.curse.is_empty() and rc.found.size() == had, "too late: nothing")
		else:
			var out := rc.player.global_position
			rc.room.use(rc.room.surprises._of.hoard[0])
			await frames(2)
			var c := rc.room.map.cell_of(rc.player.global_position)
			check(rc.room.map.secret.has_point(c) and rc.player.global_position != out and rc.room.surprises.inside, "through the crack he stands in the hidden room")
			var chest: Dictionary = rc.room.things.filter(func(t): return t.label == "A forgotten hoard")[0]
			rc.room.use(chest)
			check(rc.found.size() == had + 2 and save.shards == 1000 + purse, "two things and %d shards" % purse)
			var back: Dictionary = rc.room.things.filter(func(t): return t.label.begins_with("Back"))[0]
			rc.room.use(back)
			await frames(2)
			check(not rc.room.map.secret.has_point(rc.room.map.cell_of(rc.player.global_position)) and rc.room.map.dist[rc.room.map._i(rc.room.map.cell_of(rc.player.global_position))] >= 0, "and out again")
		# not twice: down and up again, and from the save
		calm()
		rc._advance(false, 1)
		calm()
		rc._advance(false, 0)
		check(not rc.room.surprises.has(what), "%s: up again it is not there a second time" % what)
		var saved := SaveService._down(JSON.parse_string(JSON.stringify(save.down)))
		await run(0, sd, saved)
		check(not rc.room.surprises.has(what), "%s: nor when he comes back from the town or another day" % what)
	# whoever is in the hidden room when the guardian comes
	# --- three with a sack
	var dice := RandomNumberGenerator.new()
	var often := {}
	for i in 1000:
		var w := Debtor.which(dice)
		often[w] = often.get(w, 0) + 1
	check(often.size() == 3 and often.debtor > 430 and often.thief > 150, "three kinds of them %s" % [often])
	for w in Debtor.KINDS:
		await run()
		rc.room.debtor = null
		rc.rs.paid = false
		rc.room._build_debtor(true)
		var d := rc.room.debtor
		rc.room.enemies.erase(d)
		d.free()
		d = Debtor.new()
		d.dress(w)
		d.life = 500.0
		d.position = rc.player.global_position + Vector2(200, 0)
		rc.room.add_child(d)
		rc.room.debtor = d
		rc.room._track(d)
		d.spilled.connect(rc._spill)
		await frames(2)
		save.shards = 0
		var keys: int = save.keystones
		var n := rc.found.size()
		d.health.take_damage(1e9)
		await frames(3)
		var got := [save.shards > 0, save.keystones - keys, rc.found.size() - n]
		check(d.display_name == Debtor.KINDS[w].name if is_instance_valid(d) else true, "%s has his name" % w)
		check(got[0] and got[2] == 0 if w == "cutter" else got[1] == 1 and got[2] == 1 if w == "thief" else got[2] >= 2, "%s pays what he carries %s" % [w, got])
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails else 0)
