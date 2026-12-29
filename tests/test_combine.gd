extends SceneTree
## A whole great set and a small one at once, in every combination a class can wear: eight pieces to a great set, each for another place, any six make it
## whole. Put on through the game's own rules; the powers of both must be at work.
## Run: godot --headless --path . -s tests/test_combine.gd

var fails := 0
var checks := 0
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL ", what)

## Where these pieces can all go beside what is there: {slot: id}, {} when they cannot.
func _place(ids: Array, on: Dictionary) -> Dictionary:
	if ids.is_empty(): return on
	for sl in RelicsData.slots_for(RelicsData.get_def(ids[0]).kind):
		if on.has(sl): continue
		var with := on.duplicate()
		with[sl] = ids[0]
		var all := _place(ids.slice(1), with)
		if not all.is_empty(): return all
	return {}

## A small set first, then as many of the great one as find room.
func _both(big: String, small: Array) -> Dictionary:
	var on := {}
	for s in small:
		on = _place(RelicsData.pieces(s), on)
		if on.is_empty(): return {}
	for id in RelicsData.pieces(big):
		var with := _place([id], on)
		if not with.is_empty() and RelicsData.set_count(with, big) <= 6 and RelicsData.set_count(on, big) < 6: on = with
	return on

## Five pieces of one great set, five of another and the ring: one is whole, not both; and six of one are whole beside five of another.
func _one_whole() -> void:
	var bad := []
	for on in [["eye", 5, "wildhunt", 5], ["wildhunt", 5, "eye", 5], ["phoenix", 5, "verdict", 5], ["phoenix", 4, "verdict", 6], ["demon", 5, "phoenix", 3]]:
		var worn := {"cube": RelicsData.JOKER}
		for id in RelicsData.pieces(on[0]).slice(0, on[1]) + RelicsData.pieces(on[2]).slice(0, on[3]): worn[id] = id
		var n := RelicsData.counts(worn)
		if [n[on[0]], n[on[2]]].count(6) != 1 or n[on[0]] + n[on[2]] != mini(on[1] + on[3] + 2, 11): bad.append([on, n])
	check(bad.is_empty(), "the ring makes one great set whole, never two %s" % [bad])

## Counting every set at once says the same as going through the whole outfit for each of them, and he is dressed the same, whatever he wears.
func _same_as_before() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ids: Array = RelicsData.all().keys()
	var wrong := {"count": 0, "dressed": 0, "worn": 0}
	var ties := 0
	for turn in 400:
		var mine: Array = [RelicsData.SETS.keys()[rng.randi() % RelicsData.SETS.size()], RelicsData.SETS.keys()[rng.randi() % RelicsData.SETS.size()]]
		var on := {}
		for sl in RelicsData.SLOTS:
			var fit := ids.filter(func(id: String) -> bool: return sl in RelicsData.slots_for(RelicsData.get_def(id).kind) and (rng.randf() < 0.1 or RelicsData.get_def(id).set in mine))
			if not fit.is_empty() and rng.randf() < 0.9: on[sl] = fit[rng.randi() % fit.size()]
		if turn % 3 == 0: on["cube"] = RelicsData.JOKER
		var best := ""
		var most := LookData.NEED - 1
		var by := {}
		var ring := on.values().has(RelicsData.JOKER)
		var real := func(sid: String) -> int: return on.values().filter(func(id: String) -> bool: return RelicsData.get_def(id).get("set", "") == sid).size()
		for sid in RelicsData.SETS:
			var n: int = real.call(sid)
			if ring and n > 0 and RelicsData.set_size(sid) > 2:      # the ring: one more of each great one, whole only the one he wears most of
				var more := RelicsData.SETS.keys().filter(func(o: String) -> bool: return RelicsData.set_size(o) > 2 and (real.call(o) > n or real.call(o) == n and RelicsData.SETS.keys().find(o) < RelicsData.SETS.keys().find(sid)))
				n = n + 1 if more.is_empty() else mini(n + 1, 5)
			by[sid] = mini(n, RelicsData.set_size(sid))
			wrong.count += int(RelicsData.set_count(on, sid) != by[sid])
		for sid in LookData.SETS:
			ties += int((by[sid] as int) == most and best != "")
			if (by[sid] as int) > most:
				most = by[sid]
				best = sid
		wrong.dressed += int(LookData.dressed(on) != best)
		for sl in ["head", "shoulders"]:
			var it: String = on.get(sl, "")
			if best != "":
				var own := ids.filter(func(id: String) -> bool: return RelicsData.get_def(id).set == best and RelicsData.get_def(id).kind == sl)
				it = own[0] if not own.is_empty() else LookData.PADS.get(best, "") if sl == "shoulders" else it
			wrong.worn += int(LookData.worn(on, sl) != it)
	check(wrong.values().all(func(n: int) -> bool: return n == 0), "counted and dressed as before: %s" % wrong)
	check(ties > 20, "sets of equal number were among them (%d)" % ties)

## The ring that lies at the altar is one piece more of the set he wears, and nothing else: five worn are six, all three steps of it at work; the ring is not
## on his finger, not in his chest and not in his bag, and both ring fingers stay free.
func _from_the_altar() -> void:
	var g := Game.new()
	root.add_child(g)
	await process_frame
	var bad := []
	for sid in RelicsData.SETS.keys().filter(func(q: String) -> bool: return RelicsData.set_size(q) == 6):
		var cls: String = RelicsData.SETS[sid].cls
		for ring in [true, false]:
			var save := SaveService.reset()
			g.save = save
			save["class"] = cls
			save.shards = Cube.COST
			save.items.clear()
			save.worn[cls] = {}
			for id in RelicsData.pieces(sid).slice(0, 5):
				var u := Chest.put(save, ItemData.of(20, id))
				Chest.wear(save, cls, u, Chest.free_slot(save, cls, u))
			if ring and not Cube.unlock(save, cls, RelicsData.JOKER): bad.append("%s: not unlocked" % sid)
			g.start_run()
			var run := g.run
			var his: Array = run.player.legend.powers.keys()
			var steps := range(3).map(func(i: int) -> bool: return his.any(func(k: String) -> bool: return k.begins_with("%s:%d" % [sid, i])))
			var ok: bool = run.rs.relics.size() == 5 and RelicsData.set_count(run.rs.seen(), sid) == (6 if ring else 5) and steps == [true, true, ring]
			ok = ok and not run.rs.relics.values().has(RelicsData.JOKER) and not run.bag.any(func(it: Dictionary) -> bool: return it.id == RelicsData.JOKER) and not save.items.values().any(func(it: Dictionary) -> bool: return it.id == RelicsData.JOKER)
			if not ok: bad.append("%s %s: %d worn, %d counted, steps %s" % [sid, "with" if ring else "without", run.rs.relics.size(), RelicsData.set_count(run.rs.seen(), sid), steps])
	check(bad.is_empty(), "five worn and the ring at the altar make every great set whole, five alone do not %s" % [bad.slice(0, 4)])
	g.queue_free()
	await process_frame

func _init() -> void:
	SaveService.path = "user://test_combine_%d.json" % OS.get_process_id()
	SaveService.reset()
	await process_frame
	var great := RelicsData.SETS.keys().filter(func(s: String) -> bool: return RelicsData.set_size(s) == 6)
	var little := RelicsData.SETS.keys().filter(func(s: String) -> bool: return RelicsData.set_size(s) == 2)
	for sid in great:
		var ids := RelicsData.pieces(sid)
		var places := {}
		for id in ids: places[RelicsData.get_def(id).kind] = true
		check(ids.size() == 8 and places.size() == 8, "%s: eight pieces, each for another place (%d, %d)" % [sid, ids.size(), places.size()])
		for id in ids: check(ResourceLoader.exists("res://art/icons/relics/%s.png" % id), "%s has its picture" % id)
		for a in 8:      # whichever two are left out
			for b in range(a + 1, 8):
				var six := {}
				for i in 8: if i != a and i != b: six[RelicsData.slots_for(RelicsData.get_def(ids[i]).kind)[0]] = ids[i]
				if RelicsData.set_count(six, sid) != 6: check(false, "%s is whole without %s and %s" % [sid, ids[a], ids[b]])
		var whole := {}
		for id in ids: whole[RelicsData.slots_for(RelicsData.get_def(id).kind)[0]] = id
		check(RelicsData.set_count(whole, sid) == 6, "%s: all eight count as six" % sid)
	check(not RelicsData.pieces("faces").any(func(id: String) -> bool: return RelicsData.get_def(id).kind == "legs"), "no boots among the old masters' pieces: those are the legendary that doubles them")
	check(not RelicsData.pieces("wildhunt").any(func(id: String) -> bool: return RelicsData.get_def(id).kind == "weapon"), "no weapon in the Wild Hunt: the bow goes with it")
	_same_as_before()
	_one_whole()
	await _from_the_altar()
	var rc := RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	var pairs := 0
	var twos := 0
	for cls in ClassData.ORDER:
		rc.start(SaveService.defaults(), cls, 7)
		await physics_frame
		var p := rc.player
		for big in great.filter(func(s: String) -> bool: return RelicsData.SETS[s].cls == cls):
			var small := little.filter(func(s: String) -> bool: return RelicsData.SETS[s].cls in ["", cls])
			for s in small:
				var on := _both(big, [s])
				rc.rs.relics.clear()
				rc.rs.items.clear()
				rc.rs.refresh(p)
				var said := true
				for sl in on: said = rc.rs.equip(on[sl], p, sl, ItemData.of(20, on[sl])) and said
				var his: Array = p.legend.powers.keys()
				check(said and RelicsData.set_count(rc.rs.relics, big) == 6 and RelicsData.set_count(rc.rs.relics, s) == 2, "%s: %s whole with %s (%s)" % [cls, big, s, rc.rs.relics])
				check([0, 1, 2].all(func(i: int) -> bool: return his.any(func(k: String) -> bool: return k.begins_with("%s:%d" % [big, i]))) and (his.any(func(k: String) -> bool: return k.begins_with(s + ":")) or RelicsData.SETS[s].two.keys().all(func(k: String) -> bool: return RelicsData.set_mods(rc.rs.relics).has(k)) and not LegendData.PAIRS.has(s)), "%s: %s and %s are both at work" % [cls, big, s])
				pairs += 1
			for i in small.size():      # and two small ones beside it, where there is room
				for j in range(i + 1, small.size()):
					var on := _both(big, [small[i], small[j]])
					twos += int(RelicsData.set_count(on, big) == 6 and RelicsData.set_count(on, small[i]) == 2 and RelicsData.set_count(on, small[j]) == 2)
	rc.queue_free()
	SaveService.reset()
	print("%d great and small together, %d more with two small ones" % [pairs, twos])
	print("%d checks\nFAILURES: %d" % [checks, fails])
	quit(1 if fails > 0 else 0)
