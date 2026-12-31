extends SceneTree
## The chest, the wardrobe and what is in them: five worths, ancient and primal, every find its own thing, nothing lost however a run ends, builds
## saved and worn again, old saves carried over whole.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_chest.gd -- <data | runs | screens>        (without one: all three)

var fails := 0
var rng := RandomNumberGenerator.new()

## Thrown for, and the first of the new ones taken.
func throw(rng: RandomNumberGenerator, id: String, it: Dictionary, p: Variant) -> void:
	WagerData.offer(rng, id, it, p)
	WagerData.take(it, 0)

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1

func _init() -> void:
	var part: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	SaveService.path = "user://test_chest_%s_save.json" % part
	SaveService.reset()
	rng.seed = 11
	await process_frame
	if part in ["", "data"]: for what in [_items, _drops, _wearing, _old_saves, _wardrobe, _search, _cube]: what.call()
	if part in ["", "runs"]: await _runs()
	if part in ["", "screens"]: await _screens()
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

# --- what an item is -----------------------------------------------------------------------------------------------
func _items() -> void:
	check(RelicsData.all().values().all(func(d): return d.rarity in ["legendary", "set"] and (d.set != "") == (d.rarity == "set")) and RelicsData.RARITY_NAME.keys() == ["legendary", "set"], "nothing but legendaries and pieces of sets (%d)" % RelicsData.all().size())
	var ok := true
	for id in ["r_tyr", "g_bell_head", "w_sword_gram"]:
		for k in 30:
			var it := ItemData.roll(rng, id)
			var stats := (it.lines as Array).map(func(l): return l[0])
			ok = ok and it.lines.size() == ItemData.LINES and stats.all(func(s): return stats.count(s) == 1 and s in ItemData.pool(id)) and ItemData.title(it) == RelicsData.get_def(id).name
	check(ok, "three stats are thrown on each of them, none twice")
	# the ranks: the same lines, stronger
	for q in ["r_tyr", "g_bell_head", "w_sword_gram"]:
		var a := {"id": q, "rank": 0, "lines": [["crit", 50, 0]], "sealed": false}
		var sums := range(3).map(func(k): return ItemData.total(q, a.merged({"rank": k}, true)))
		var good := true
		for st in sums[0]: if st in RiftData.SCALES: good = good and is_equal_approx(sums[1][st], sums[0][st] * 1.5) and is_equal_approx(sums[2][st], sums[0][st] * 2.2)
		check(good, "%s: ancient 1.5 times, primal 2.2 times as much of every stat" % RelicsData.get_def(q).name)
	var primal := ItemData.roll(rng, "r_tyr", 0, 2)
	check(primal.lines.size() == 5 and primal.lines.all(func(l): return l[1] == 100) and ItemData.roll(rng, "r_tyr", 0, 1).lines.size() == 4 and ItemData.luck_of(primal) == 100, "an ancient has four rolled stats, a primal five and all perfect")
	for sl in ItemData.POOL: if (ItemData.POOL[sl] as Array).size() < 7: check(false, "%s has too few stats to roll" % sl)
	throw(rng, "r_tyr", primal, 2)
	check(primal.lines[2][1] == 100, "a primal's stat rerolled is perfect again")
	var p2 := ItemData.roll(rng, "l_vidar", 0, 2)
	for k in 5: throw(rng, "l_vidar", p2, k)
	WagerData.last_bet(rng, "l_vidar", p2)
	check(p2.lines.size() in [4, 6] and p2.sealed, "five stats rerolled and the Last Bet made on a primal's boots")
	# how often
	for lv in [0, 1, 50, 150]:
		var n := [0, 0, 0]
		for k in 40000: n[ItemData.rank_roll(rng, lv)] += 1
		check(absf(n[1] / 40000.0 - ItemData.ancient_odds(lv)) < 0.01 and absf(n[2] / 40000.0 - ItemData.primal_odds(lv)) < 0.005, "rift %d: %.1f%% ancient, %.2f%% primal" % [lv, n[1] / 400.0, n[2] / 400.0])
	check(ItemData.shards(primal) > ItemData.shards(ItemData.roll(rng, "r_tyr")) * 15, "what is rarer is worth more shards")
	check(range(1, 150).all(func(lv): return ItemData.ancient_odds(lv + 1) > ItemData.ancient_odds(lv) and ItemData.primal_odds(lv + 1) > ItemData.primal_odds(lv)) and ItemData.ancient_odds(150, 3) + ItemData.primal_odds(150, 3) < 1.0, "every level more ancient and primal ones, up to %.0f%% and %.1f%%" % [ItemData.ancient_odds(150) * 100.0, ItemData.primal_odds(150) * 100.0])

func _drops() -> void:
	for c in ClassData.ORDER:
		var sorts := {}
		var kinds := {}
		var ok := true
		for k in 900:
			var d := RelicsData.get_def(RewardRoller.roll(c, {}, rng))
			ok = ok and RelicsData.class_of(d.id) in ["", c]
			sorts[d.rarity] = int(sorts.get(d.rarity, 0)) + 1
			kinds[(d.kind as String).trim_suffix("_l").trim_suffix("_r")] = true
		check(ok and kinds.size() == 9 and sorts.legendary > 100 and sorts.set > 100, "%s: only what he can wear falls, legendaries and pieces of sets, for every place %s" % [c, sorts])
	# a whole set worn: its pieces fall again, for a better copy
	var whole := {}
	for id in RewardRoller.missing("bell", {}).slice(0, 6):
		whole[RelicsData.slots_for(RelicsData.get_def(id).kind).filter(func(sl): return not whole.has(sl))[0]] = id
	var again := 0
	for k in 1500: if whole.values().has(RewardRoller.roll("knight", whole, rng)): again += 1
	check(again > 10, "with a whole set on, its pieces still fall (%d of 1500)" % again)
	var part := whole.duplicate()
	part.erase("pants")
	var need := RewardRoller.missing("bell", part)
	check(range(60).all(func(_k): return RewardRoller.roll("knight", part, rng, true) in need), "one short of it, a set piece is one of those he lacks")

# --- wearing -------------------------------------------------------------------------------------------------------
func _put(save: Dictionary, id: String, _lv: int = 0, rank: int = 0) -> String:
	return Chest.put(save, ItemData.roll(rng, id, 0, rank))

func _wearing() -> void:
	var s := SaveService.defaults()
	check(s.items.is_empty() and ClassData.ORDER.all(func(c): return Chest.worn(s, c).is_empty() and (GemData.of(s, c).own as Dictionary).is_empty() and Cube.on(s, c).is_empty()) and (s.cube.own as Dictionary).is_empty() and s.builds.is_empty() and s.shards == 0 and s.keystones == 0, "who begins has nothing: no thing, no power, no enhancement, no build, no shard")
	var a := _put(s, "r_gyges")
	var b := _put(s, "r_draupnir")
	check(a != b and Chest.wear(s, "monk", a, "ring_1") and Chest.wear(s, "monk", b, "ring_2") and not Chest.wear(s, "monk", a, "ring_2"), "two rings go on two fingers, one ring not on both")
	var t1 := _put(s, "r_andvari")
	var t2 := _put(s, "r_andvari", 20, 1)
	check(Chest.wear(s, "monk", t1, "ring_1") and not Chest.wear(s, "monk", t2, "ring_2") and Chest.wear(s, "monk", t2, "ring_1") and Chest.free_slot(s, "monk", t1) == "", "of a legendary one is worn, a better copy only in its place")
	var sword := _put(s, "w_sword_gram")
	check(not Chest.wear(s, "monk", sword, "weapon") and not Chest.wear(s, "monk", t1, "head") and not Chest.wear(s, "monk", "99999", "head") and Chest.wear(s, "knight", sword, "weapon"), "not another class's arms, not a ring on the head, not what is not there")
	var knife := Chest.put(s, ItemData.of(0, "w_daggers_skadi"))
	check(Chest.wear(s, "hunter", knife, "weapon") and not Chest.wear(s, "monk", knife, "weapon"), "the hunter's knives are his, though other knives are the monk's")
	check(Chest.wear(s, "knight", t2, "ring_2") and Chest.worn(s, "monk").ring_1 == t2, "one ring serves two classes")
	# every slot, every class, and what he is with it on
	for c in ClassData.ORDER:
		s.worn[c] = {}
		var arm: String = ClassData.get_def(c).arm
		var on := []
		for sl in RelicsData.SLOTS:
			var id: String = RelicsData.pool(c).filter(func(q): return RelicsData.get_def(q).set == "" and not q in on and RelicsData.slots_for(RelicsData.get_def(q).kind).has(sl) and RelicsData.get_def(q).weapon in ["", arm])[0]
			on.append(id)
			Chest.wear(s, c, _put(s, id, 30), sl)
		var p := Player.new()
		root.add_child(p)
		var rs := RunState.new()
		rs.cls = c
		RunController.dress(p, s, rs)
		check(rs.relics.size() == 12 and p.weapons.weapon_id == arm and p.mods.total("damage") + p.mods.total("skill_dmg") > 0.1 and p.legend.powers.size() >= 12, "%s: twelve legendaries on, their stats and their powers" % c)
		p.queue_free()
	# breaking down
	var held: String = Chest.worn(s, "knight").weapon
	var free := _put(s, "w_sword_gram", 5)
	var had: int = s.shards
	var got := Chest.break_down(s, [held, free, "no such"])
	check(got[0] == 1 and got[1] > 0 and s.shards == had + got[1] and s.items.has(held) and not s.items.has(free), "what is worn cannot be broken down, the rest gives shards")
	# what he has twice: the best copy stays, and what is worn stays even if it is a poor one
	var d := SaveService.defaults()
	var poor := _put(d, "g_bell_head", 10)
	var good := _put(d, "g_bell_head", 90, 2)
	var mid := _put(d, "g_bell_head", 60, 1)
	_put(d, "g_bell_torso", 10)
	Chest.wear(d, "knight", poor, "head")
	check(Chest.doubles(d) == [mid], "of three helms the best and the worn one stay, the third is a double %s" % [Chest.doubles(d)])
	Chest.take_off(d, "knight", "head")
	var two := Chest.doubles(d)
	check(two.size() == 2 and not two.has(good), "taken off, two of them are doubles, and never the best")
	Chest.break_down(d, two)
	check(d.items.values().filter(func(it): return it.id == "g_bell_head").size() == 1 and d.items.has(good) and Chest.doubles(d).is_empty(), "and then he has each thing once")

# --- saves ---------------------------------------------------------------------------------------------------------
func _old_saves() -> void:
	var six := {"version": 6, "shards": 70, "class": "monk", "items": {"r_tyr": {"level": 7, "lines": [["damage", 88, 0], ["crit", 40, 1]], "sealed": true}, "l_league": {"level": 3, "lines": [["max_health", 10, 0]], "sealed": false, "wagered": true}, "g_bell_head": 4, "junk": 1, "s_surt": {"level": 0, "lines": []}},
		"worn": {"monk": {"legs": "l_league"}, "knight": {"ring_1": "r_tyr", "head": "nothing"}, "mage": {"shoulders": "s_surt"}}, "gems": {}}
	SaveService.save_data(six)
	var a := SaveService.load_data()
	var ids := (a.items as Dictionary).values().map(func(it): return it.id)
	check(["r_tyr", "l_league", "g_bell_head", "s_surt"].all(func(i): return ids.count(i) == 1) and not ids.has("junk") and a.shards == 70, "the one of each from before is in the chest, once")
	var tyr: Dictionary = (a.items as Dictionary).values().filter(func(it): return it.id == "r_tyr")[0]
	check(not tyr.has("level") and tyr.lines == [["damage", 88, 0], ["crit", 40, 1]] and tyr.sealed and tyr.rank == 0 and a.items[tyr.uid] == tyr, "as it was: stats, seal; levels are no more")
	check(Chest.get_item(a, a.worn.monk.legs).id == "l_league" and Chest.get_item(a, a.worn.monk.legs).wagered and Chest.get_item(a, a.worn.knight.ring_1).id == "r_tyr" and a.worn.knight.size() == 1 and a.worn.mage.size() == 1 and a.worn.druid.is_empty(), "who wore what still wears it; who never chose has nothing")
	check(FileAccess.file_exists(SaveService.path + ".v6.bak"), "the old file is kept beside it")
	var b := SaveService.load_data()
	check(JSON.stringify(b) == JSON.stringify(a), "loaded again it is the same: nothing twice")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path + ".v6.bak"))
	# nonsense in a new save
	var bad := SaveService.validate({"version": 7, "next": -4, "items": {"3": {"id": "r_tyr", "level": 9999, "rank": 7, "lines": [["crit", 900, 5], ["nope", 1, 0]] + range(9).map(func(_i): return ["damage", 1, 0])}, "x": {"id": "r_tyr"}, "4": {"id": "gone"}, "5": 12, "6": {"id": "n_rare_ring", "rank": 2, "lines": [["crit", 5, 0]]}},
		"worn": {"knight": {"ring_1": "3", "ring_2": "3", "head": "6", "weapon": "77"}}, "builds": [{"name": "x".repeat(90), "class": "knight", "worn": {"ring_1": "3", "legs": "4"}, "bar": ["falling_star", "nope", "x", "y"], "pick": {"falling_star": 9, "iron_vow": 1}}, 5, {"class": "wizard"}]})
	check(bad.items.has("3") and bad.items["3"].rank == 2 and bad.items["3"].lines.size() == 6 and bad.items["6"].rank == 0 and RelicsData.get_def(bad.items["6"].id).kind == "head" and not bad.items.has("x") and bad.items.values().all(func(it): return it.id != "gone" and it.uid != "x"), "an item out of bounds is brought back, false ones go, a rare thing worn on the head is a legendary helm now")
	check(bad.worn.knight == {"ring_1": "3", "head": "6"} and bad.builds.size() == 1 and bad.builds[0].worn == {"ring_1": "3"} and bad.builds[0].name.length() == Chest.NAME_LEN and bad.builds[0].bar == ClassData.get_def("knight").bar and bad.builds[0].pick == {"iron_vow": 1}, "and so are what is worn and what is saved as a build")
	check(Chest.put(bad, ItemData.roll(rng, "r_tyr")) != "3", "a new item never takes another's place")
	# from before there were only legendaries and sets
	var low := {"version": 7, "next": 20, "shards": 100, "class": "monk", "items": {"1": {"id": "r_andvari", "level": 40, "rank": 1, "lines": [["crit", 50, 0]]}, "2": {"id": "n_epic_claws", "level": 30, "lines": []}, "3": {"id": "n_rare_head", "level": 12, "lines": []},
		"4": {"id": "n_common_ring", "level": 0, "lines": []}, "5": {"id": "n_epic_torso", "level": 50, "lines": []}, "6": {"id": "n_rare_legs", "level": 20, "lines": []}},
		"worn": {"monk": {"ring_1": "1", "weapon": "2", "head": "3"}, "knight": {"head": "3"}}, "builds": [{"name": "Old", "class": "monk", "worn": {"legs": "6", "weapon": "2"}, "bar": [], "pick": {}}]}
	var now := SaveService.validate(low)
	var kind_of := func(u: String) -> String: return RelicsData.get_def(now.items[u].id).kind
	check(now.items["1"].id == "r_andvari" and now.items["1"].rank == 1, "a legendary stays as it is")
	check(kind_of.call("2") == "weapon" and RelicsData.class_of(now.items["2"].id) == "monk" and kind_of.call("3") == "head" and kind_of.call("6") == "legs" and now.items.values().all(func(it): return not it.id.begins_with("n_")), "what was worn or part of a build is a legendary of its kind now (%s, %s, %s)" % [now.items["2"].id, now.items["3"].id, now.items["6"].id])
	check(now.worn.monk == {"ring_1": "1", "weapon": "2", "head": "3"} and now.worn.knight.head == "3" and now.builds[0].worn == {"legs": "6", "weapon": "2"}, "and it is worn where it was")
	check(not now.items.has("4") and not now.items.has("5") and now.shards == 100 + 2 + 8 * 4 and now.news == [3, 2, 34], "the rest are shards (%d) %s" % [now.shards, now.news])

func _wardrobe() -> void:
	var s := SaveService.defaults()
	s["class"] = "knight"
	GemData.of(s, "knight")
	s.shards = 1000
	GemData.buy(s, "knight", "falling_star", 1)
	var ring := _put(s, "r_andvari", 5, 1)
	Chest.wear(s, "knight", ring, "ring_1")
	check(Chest.save_build(s, "  Bells  ") and s.builds[0].name == "Bells" and s.builds[0]["class"] == "knight" and s.builds[0].worn == s.worn.knight and s.builds[0].bar == s.gems.knight.bar and s.builds[0].pick == {"falling_star": 1}, "a build: its name, its class, all he wears, his spells and enhancements")
	var was: Dictionary = (s.worn.knight as Dictionary).duplicate()
	Chest.take_off(s, "knight", "ring_1")
	GemData.lay(s, "knight", "shield_bash", 0)
	GemData.pick(s, "knight", "falling_star", 1)
	s["class"] = "druid"
	check(Chest.save_build(s, "") and s.builds[1].name == "Druid 2" and s.builds[1]["class"] == "druid", "without a name it is given one")
	var bells := {"class": "knight", "worn": {}, "cube": {"1": "r_proteus"}, "bar": ["righteous_blow", "iron_skin", "circling_bells", "falling_star"], "pick": {}}
	for id in RelicsData.pieces("bell").slice(0, 5): bells.worn[RelicsData.slots_for(RelicsData.get_def(id).kind)[0]] = _put(s, id, 5, 0)
	check(Chest.called(s, bells) == "Choir of the Falling Bell: Hammers of Light, Sword from Heaven", "one with a set is called by the set and the spells it strikes with (%s)" % Chest.called(s, bells))
	for u in bells.worn.values(): s.items.erase(u)
	Chest.wear_build(s, 0)
	check(s["class"] == "knight" and s.worn.knight == was and s.gems.knight.bar == s.builds[0].bar and s.gems.knight.pick == {"falling_star": 1}, "worn again: class, items, spells, enhancements")
	check(Chest.break_down(s, [ring])[0] == 0 and Chest.held_by(s, ring).size() == 2, "an item of a build is not broken down")
	Chest.take_off(s, "knight", "ring_1")
	check(s.builds[0].worn == was and Chest.break_down(s, [ring])[0] == 0, "taking it off changes no build")
	Chest.save_build(s, "Bells", 0)
	check(s.builds.size() == 2 and not s.builds[0].worn.has("ring_1") and Chest.break_down(s, [ring])[0] == 1, "saved over; now the ring may go")
	SaveService.save_data(s)
	check(JSON.stringify(SaveService.load_data().builds) == JSON.stringify(s.builds), "the wardrobe is on disk")
	for k in 60: Chest.save_build(s, "b%d" % k)
	check(s.builds.size() == Chest.BUILDS, "forty builds and no more")

func _cube() -> void:
	var s := SaveService.defaults()
	s.shards = Cube.COST * 4 + 10
	for c in ClassData.ORDER:
		var all := Cube.all_for(c)
		check(all.size() == {"knight": 93, "hunter": 81, "monk": 78, "mage": 76, "druid": 77}[c] and all.all(func(id): return RelicsData.get_def(id).rarity == "legendary") and Cube.SORTS.keys().all(func(p): return all.any(func(id): return Cube.sort_of(id) == p)), "%s: %d powers to unlock, all of legendaries, some of each sort" % [c, all.size()])
	check(not Cube.unlock(s, "knight", "g_bell_head") and not Cube.unlock(s, "knight", "nothing") and s.shards == Cube.COST * 4 + 10, "no set piece, nothing that is not there")
	check(Cube.unlock(s, "knight", "r_draupnir") and Cube.on(s, "knight") == {"1": "r_draupnir"} and s.shards == Cube.COST * 3 + 10 and not Cube.unlock(s, "knight", "r_draupnir"), "unlocked once, for shards, and chosen at once")
	check(Cube.unlock(s, "knight", "r_andvari") and Cube.on(s, "knight") == {"1": "r_draupnir", "2": "r_andvari"}, "a second jewel lies beside it")
	check(Cube.unlock(s, "knight", "w_hammer_sharur") and Cube.on(s, "knight").size() == 3 and Cube.unlock(s, "knight", "h_minos") and not Cube.on(s, "knight").values().has("h_minos") and not Cube.unlock(s, "knight", "m_pollux"), "three at a time: a fourth is unlocked and waits; without shards nothing more")
	check(not Cube.choose(s, "knight", "h_minos") and Cube.on(s, "knight").size() == 3, "nothing is pushed out for it")
	check(Cube.choose(s, "knight", "r_draupnir") and Cube.choose(s, "knight", "h_minos") and Cube.on(s, "knight") == {"1": "h_minos", "2": "r_andvari", "3": "w_hammer_sharur"}, "one is put back, and there is room")
	Cube.choose(s, "monk", "w_hammer_sharur")
	check(Cube.on(s, "monk").is_empty(), "a hammer's power is not for the monk")
	var p := Player.new()
	root.add_child(p)
	var rs := RunState.new()
	rs.cls = "knight"
	RunController.dress(p, s, rs)
	var stats: int = Chest.worn(s, "knight").size()
	check(["r_andvari", "w_hammer_sharur", "h_minos"].all(func(id): return p.legend.powers.has(id + "/0")) and rs.relics.size() == stats, "he goes down with the three powers, and wears no more than before")
	var worn := rs.equip("r_andvari", p)
	check(worn and p.legend.powers.keys().filter(func(k): return k.begins_with("r_andvari")).size() == 1, "worn as well, it works once")
	# the Ring of Proteus from the altar counts as a piece
	rs.cube = ["r_proteus"]
	for id in ["g_bell_head", "g_bell_torso", "g_bell_shoulders"]: rs.equip(id, p)
	check(RelicsData.set_count(rs.seen(), "bell") == 4 and p.legend.powers.keys().any(func(k): return k.begins_with("bell:1")) and not rs.relics.has("cube"), "Proteus at the altar: three pieces count as four")
	p.queue_free()
	Chest.save_build(s, "With powers")
	Cube.choose(s, "knight", "h_minos")
	Chest.wear_build(s, 0)
	check(Cube.on(s, "knight").size() == 3, "a build brings its powers along")
	SaveService.save_data(s)
	check(JSON.stringify(SaveService.load_data().cube) == JSON.stringify(s.cube), "and all of it is on disk")
	# transmuting
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var t := SaveService.defaults()
	t.items = {}
	t.worn = {}
	t.builds = []
	var put := func(id: String, rank: int = 0) -> String: return Chest.put(t, ItemData.roll(rng, id, 0, rank))
	var helm: String = put.call("g_bell_head")
	Chest.wear(t, "knight", helm, "head")
	t.shards = 0
	check(Cube.transmute(t, "reforge", helm, "knight", rng) == "" and t.items.size() == 1, "nothing without shards")
	t.shards = 1000000
	WagerData.offer(rng, "g_bell_head", t.items[helm], 0)
	WagerData.take(t.items[helm], 0)
	WagerData.last_bet(rng, "g_bell_head", t.items[helm])
	var was: String = str(t.items[helm].lines)
	var ranks := {}
	for i in 60:
		check(Cube.transmute(t, "reforge", helm, "knight", rng) == helm, "reforged") if i == 0 else Cube.transmute(t, "reforge", helm, "knight", rng)
		ranks[ItemData.rank_of(t.items[helm])] = true
	var anew: Dictionary = t.items[helm]
	check(str(anew.lines) != was and anew.id == "g_bell_head" and anew.uid == helm and not anew.sealed and not anew.has("wagered") and not anew.has("made") and Chest.worn(t, "knight").head == helm and ranks.size() >= 2 and t.shards == 1000000 - 60 * Cube.price("reforge", 1), "the same thing where he wears it, everything on it anew, now and then ancient (%s)" % [ranks.keys()])
	check(Cube.transmute(t, "another", helm, "knight", rng) == "" and Cube.transmute(t, "other", helm, "knight", rng) == "" and t.items.has(helm), "what is worn is never used up")
	var bad := []
	var got := {}
	for id in RelicsData.pool("druid").filter(func(q): return RelicsData.get_def(q).set == ""):
		var uid: String = put.call(id)
		var out := Cube.transmute(t, "other", uid, "druid", rng)
		var d := RelicsData.get_def(t.items.get(out, {}).get("id", ""))
		var bare := func(k: String) -> String: return k.trim_suffix("_l").trim_suffix("_r")
		if out == "" or t.items.has(uid) or d.id == id or d.set != "" or bare.call(d.kind) != bare.call(RelicsData.get_def(id).kind) or not RelicsData.class_of(d.id) in ["", "druid"]: bad.append("%s -> %s" % [id, d.get("id", "nothing")])
		got[d.get("id", "")] = true
	check(bad.is_empty() and got.size() > 40, "a legendary becomes another of its kind, for the class that stands there (%d different) %s" % [got.size(), bad.slice(0, 5)])
	check(Cube.transmute(t, "other", put.call("g_moon_head"), "druid", rng) == "" and Cube.transmute(t, "another", put.call("r_draupnir"), "druid", rng) == "", "and each recipe takes only what it says")
	t.items = {}
	t.worn = {}
	var piece: String = put.call("g_moon_head")
	var seen := {"g_moon_head": true}
	for i in 7:
		Chest.put(t, t.items[piece].duplicate(true))      # one like it stays in the chest: it has that piece now
		piece = Cube.transmute(t, "another", piece, "druid", rng)
		seen[t.items[piece].id] = true
	check(seen.size() == 8 and seen.keys().all(func(id): return RelicsData.get_def(id).set == "moon"), "a piece of a set becomes the pieces he lacks, one after the other (%d of 8)" % seen.size())
	# nobody lives on it: what comes out, broken down, is worth less than what went in
	var poor := []
	for lv in [0, 50, 100, 150]:
		for r in Cube.RECIPES:
			var x := {"id": {"reforge": "r_draupnir", "other": "r_draupnir", "another": "g_moon_head"}[r], "uid": "z", "rank": 0, "lines": [], "sealed": false}
			var one := func(rank: int) -> float: return ItemData.shards({"id": "r_draupnir", "rank": rank})
			var p2 := ItemData.primal_odds(lv)
			var p1 := ItemData.ancient_odds(lv)
			var out: float = p2 * one.call(2) + p1 * one.call(1) + (1.0 - p1 - p2) * one.call(0)
			if out >= Cube.price(r, lv) + ItemData.shards(x): poor.append("%s at %d: %.0f for %d" % [r, lv, out, Cube.price(r, lv) + ItemData.shards(x)])
	check(poor.is_empty(), "no recipe makes shards %s" % [poor])
	check(Cube.clean({"own": {"h_minos": 1, "g_bell_head": 1, "zzz": 1}, "on": {"knight": {"armor": "h_minos", "jewel": "h_minos", "weapon": "w_hammer_sharur"}, "wizard": {}}}) == {"own": {"h_minos": 1}, "on": {"knight": {"1": "h_minos"}}}, "a broken altar is mended")

func _search() -> void:
	var s := SaveService.defaults()
	s.items = {}
	var ids := {}
	for q in [["r_andvari", 3, 0], ["r_andvari", 9, 2], ["g_bell_head", 5, 1], ["r_tyr", 1, 0], ["w_bow_odysseus", 2, 0], ["w_bow_apollo", 8, 0]]: ids["%s %d" % [q[0], q[1]]] = _put(s, q[0], q[1], q[2])
	s.items[ids["r_tyr 1"]].lines = [["lifesteal", 50, 0]]
	var f := func(w: Dictionary) -> Array: return Chest.find(s, w).map(func(u): return ids.find_key(u))
	check(f.call({"text": "primal"}) == ["r_andvari 9"] and f.call({"ranks": [1, 2]}).size() == 2 and f.call({"text": "falling bell"}) == ["g_bell_head 5"], "search: a rank, a set's name")
	check(f.call({"text": "tyr ring"}) == ["r_tyr 1"] and f.call({"text": "BOW odysseus"}) == ["w_bow_odysseus 2"] and f.call({"text": "heal of damage"}).has("r_tyr 1"), "two words in any order, large or small, a stat")
	check(f.call({"kind": "ring"}).size() == 3 and f.call({"rarities": ["set"]}).size() == 1 and f.call({"cls": "knight"}).size() == 4 and f.call({"cls": "hunter"}).size() == 4, "by place, by worth, by class")
	check(f.call({"sort": 1})[0] == "r_andvari 9" and f.call({})[0] == "w_bow_apollo 8", "best first, newest first")
	for k in 1500: _put(s, ["r_andvari", "h_ajax", "w_sword_gram", "r_tyr", "g_bell_head"][k % 5], k % 150)
	var t0 := Time.get_ticks_msec()
	Chest.find(s, {"text": "crit", "sort": 1})
	var t1 := Time.get_ticks_msec()
	Chest.find(s, {"text": "critical", "sort": 1})
	var next := Time.get_ticks_msec() - t1
	print("      1500 items: first search %d ms, the next %d ms; a save of them %d ms" % [t1 - t0, next, _ms(func() -> void: SaveService.save_data(s))])
	check(next < 250, "a search through 1500 items keeps up with his typing")

func _ms(what: Callable) -> int:
	var t := Time.get_ticks_msec()
	what.call()
	return Time.get_ticks_msec() - t

# --- runs ----------------------------------------------------------------------------------------------------------
func _runs() -> void:
	for how in ["dies", "abandons", "wins"]:
		SaveService.reset()
		var g := Game.new()
		root.add_child(g)
		await process_frame
		g.go_hub()
		g.start_run()
		for i in 5: await process_frame
		var run := g.run
		var n0: int = g.save.items.size()
		var wore: Dictionary = (g.save.worn[g.save["class"]] as Dictionary).duplicate()
		run.player.health.god = true
		# one thing kept, one worn, three left on the floor
		run.keep(ItemData.roll(rng, "r_draupnir"))
		run.take_item("a_brisingamen", ItemData.roll(rng, "a_brisingamen"))
		run._fall(ItemData.roll(rng, "h_minos", 0, 1), run.player.global_position + Vector2(400, 0), true)
		for id in ["r_gyges", "r_solomon"]: run._fall(ItemData.roll(rng, id), run.player.global_position + Vector2(400, 0), false)
		check(g.save.items.size() == n0 + 2 and SaveService.load_data().items.size() == n0 + 2, "%s: what he takes is in the chest and on disk at once" % how)
		match how:
			"dies":
				run.player.health.god = false
				run.player.health.take_damage(1e6)
				await create_timer(0.3).timeout
				run.finish(false)
				check(g.screens.open and run.over, "he falls, and has enough of it")
			"abandons": g.go_hub()
			"wins":
				run._on_cleared()
				run._advance()
		for i in 6: await process_frame
		if how != "abandons": g.go_hub()
		for i in 3: await process_frame
		var disk := SaveService.load_data()
		var has := (disk.items as Dictionary).values().map(func(it): return it.id)
		check(disk.items.size() == n0 + 5 and ["r_draupnir", "a_brisingamen", "h_minos", "r_gyges", "r_solomon"].all(func(i): return has.has(i)), "%s: everything found is in the chest, what lay on the floor too (%d of %d)" % [how, disk.items.size() - n0, 5])
		var now: Dictionary = disk.worn[disk["class"]]
		check(now.size() == wore.size() + int(not wore.has("amulet")) and Chest.get_item(disk, now.amulet).id == "a_brisingamen" and g.hub.player.mods.total("max_health") >= 0.0, "%s: and he still wears what he wore" % how)
		g.queue_free()
		await process_frame
	# floors: what lies there waits for a click; the way down takes it along
	var g2 := Game.new()
	root.add_child(g2)
	await process_frame
	g2.go_hub()
	g2.start_run()
	for i in 5: await process_frame
	var r2 := g2.run
	r2.player.health.god = true
	r2.room.packs.clear()
	r2.room.kill_all()
	for i in 40: await physics_frame
	r2.sweep()
	var n2: int = g2.save.items.size()
	for q in ["r_gyges", "r_draupnir"]: r2._lay(Loot.drop(r2.room, q, ItemData.roll(rng, q), r2.player.global_position, r2.player.global_position + Vector2(400, 0)))
	for i in 90: await process_frame
	check(g2.save.items.size() == n2 and r2.room.things.filter(func(t): return t.has("loot")).size() == 2 and not g2.screens.open, "he passes: they wait for him")
	r2._advance()
	check(g2.save.items.size() == n2 + 2 and r2.room.things.filter(func(t): return t.has("loot")).is_empty(), "he goes down: it comes along")
	for k in 7:
		r2.dropped = 0
		r2.rng.seed = k + 1      # (thrown freely, one floor in a hundred gives nothing)
		var before := r2.found.size()
		for q in 100: r2._on_enemy_died(_foe(r2, ""))
		for q in 5: r2._on_enemy_died(_foe(r2, "champion"))
		for q in 2: r2._on_enemy_died(_foe(r2, "leader"))
		check(r2.dropped >= 1 and r2.dropped <= r2.most_items() and r2.found.size() == before, "a floor drops %d things" % r2.dropped)
	g2.queue_free()
	await process_frame

func _foe(run: RunController, kind: String) -> Enemy:
	var e := Enemy.new()
	e.kind = kind
	e.points = 1.0
	e.position = run.player.position
	e.queue_free.call_deferred()
	return e

# --- the screens ---------------------------------------------------------------------------------------------------
func _screens() -> void:
	SaveService.reset()
	var g := Game.new()
	root.add_child(g)
	await process_frame
	for k in 140: _put(g.save, ["r_tyr", "h_ajax", "w_hammer_sharur", "r_andvari", "g_bell_head", "w_bow_apollo"][k % 6], k)
	g.go_hub()
	g._on_interact("chest")
	await process_frame
	var ui := g.screens.chest_ui
	var bs := func(m: String) -> Array: return g.screens._buttons().filter(func(b): return b.has_meta(m))
	check(g.screens.open and bs.call("item").size() == ChestUi.COLS * ChestUi.ROWS and bs.call("class").size() == 5 and bs.call("tab").size() == 3, "the chest: a page full of items, five classes; chest, wardrobe and dismantling")
	var box: LineEdit = g.screens._box.find_children("*", "LineEdit", true, false)[0]
	box.text = "andvar"
	box.text_changed.emit("andvar")
	await process_frame
	check(is_instance_valid(box) and box.is_inside_tree() and bs.call("item").size() in [23, 24], "typing narrows it and the search field stays (%d)" % bs.call("item").size())
	bs.call("item")[0].pressed.emit()
	await process_frame
	check(Chest.worn(g.save, "knight").has("ring_1") and Chest.get_item(g.save, Chest.worn(g.save, "knight").get("ring_1", "")).get("id", "") in ["r_tyr", "r_andvari"], "a press wears it")
	# what a card promises is what happens; and looking changes nothing. The right button puts on and takes off at once, and takes nothing apart
	ui.want.text = ""
	ui.show()
	await process_frame
	var hero_ := g.hub.player
	var how_he_is := func() -> Array: return [str(hero_.mods._layers), hero_.weapons.weapon_id, hero_.health.max_health]
	var before_: Array = how_he_is.call()
	var told_ := 0
	var wrong_ := []
	for b in bs.call("item").slice(0, 40):
		var it := Chest.get_item(g.save, b.get_meta("item"))
		if ui.state().items.values().any(func(o): return is_same(o, it)): continue
		b.mouse_entered.emit()
		await process_frame
		var row: Array = g.screens._box.find_children("*", "HBoxContainer", true, false).filter(func(c): return c.has_meta("gains") and not c.is_queued_for_deletion())
		if row.size() != 1: wrong_.append("%s: %d rows" % [it.id, row.size()])
		told_ += 1
	check(told_ > 20 and wrong_.is_empty() and how_he_is.call() == before_, "every card says what wearing it changes (%d), and he is the same as before %s" % [told_, wrong_.slice(0, 4)])
	var right := func(b: Control) -> void:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_RIGHT
		e.pressed = true
		b.gui_input.emit(e)
	var bare: Array = bs.call("item").filter(func(b): return RelicsData.get_def(g.save.items[b.get_meta("item")].id).kind in ["head", "torso", "weapon"] and not g.save.worn.knight.values().has(b.get_meta("item")))
	var missed := []
	var count_: int = g.save.items.size()
	for b in bare.slice(0, 6).map(func(b): return b.get_meta("item")):
		var was_ := RunState.numbers(hero_.mods)
		var it := Chest.get_item(g.save, b)
		var says_ := ui.state().would(it)
		right.call(bs.call("item").filter(func(q): return q.get_meta("item") == b)[0])
		await process_frame
		var now_ := RunState.numbers(hero_.mods)
		if not g.save.worn.knight.values().has(b) or g.screens._title != "The Chest": missed.append("%s not worn at once" % it.id)
		for i in 3: if not is_equal_approx((now_[i] as float) / (was_[i] as float) - 1.0, says_[i]): missed.append("%s: %d says %.3f, is %.3f" % [it.id, i, says_[i], now_[i] / was_[i] - 1.0])
	check(bare.size() >= 3 and missed.is_empty() and g.save.items.size() == count_, "the right button puts it on at once, and it is as the card said %s" % [missed.slice(0, 4)])
	var on_: String = g.save.worn.knight.get("head", g.save.worn.knight.values()[0])
	right.call(bs.call("item").filter(func(q): return q.get_meta("item") == on_)[0])
	await process_frame
	check(not g.save.worn.knight.values().has(on_) and g.save.items.has(on_), "and takes it off again")
	var arrows: Array = bs.call("better")
	check(not arrows.is_empty() and arrows.all(func(b): return ui.state().wants(g.save.items[b.get_meta("item")].id, g.save.items[b.get_meta("item")])), "a green arrow where he would be better off (%d)" % arrows.size())
	ui.want.rarities = ["set"]
	ui.show()
	await process_frame
	check(bs.call("item").all(func(b): return RelicsData.get_def(g.save.items[b.get_meta("item")].id).rarity == "set"), "only pieces of sets")
	var many: int = g.save.items.values().filter(func(it): return it.id == "g_bell_head").size()
	var sh: int = g.save.shards
	ui.want.rarities = []
	ui.want.mine = false
	bs.call("tab")[2].pressed.emit()
	await process_frame
	var mark := func(what: String) -> Array: return bs.call("mark").filter(func(b): return b.get_meta("mark") == what)
	mark.call("set")[0].pressed.emit()
	await process_frame
	check(ui.marked.size() == many and not bs.call("goes").is_empty(), "all pieces of sets are marked, and crossed out (%d of %d)" % [ui.marked.size(), many])
	var one: Button = bs.call("goes")[0]
	var stays: String = one.get_meta("item")
	one.pressed.emit()
	await process_frame
	check(ui.marked.size() == many - 1 and not ui.marked.has(stays), "pressed again, one of them stays")
	var worn_uid: String = Chest.worn(g.save, "knight").values()[0]
	ui.press(Chest.get_item(g.save, worn_uid))
	await process_frame
	check(not ui.marked.has(worn_uid) and ui.said.contains("stays"), "what is worn cannot be marked: %s" % ui.said)
	for k in 2:
		bs.call("melt")[0].pressed.emit()
		await process_frame
		if k == 0: check(g.save.items.values().filter(func(it): return it.id == "g_bell_head").size() == many, "the first press only asks")
	check(g.save.items.values().filter(func(it): return it.id == "g_bell_head").size() == 1 and g.save.items.has(stays) and g.save.shards > sh and ui.marked.is_empty(), "the second dismantles what was marked, and nothing else")
	# the wager table: what this class wears and what lies in the chest, nothing that somebody else wears; and a fixed stat rerolled with a press
	var items: Dictionary = g.save.items
	g.save["class"] = "monk"
	g.save.worn["monk"] = {}
	g.save.worn["druid"] = {}
	var boots := Chest.put(g.save, ItemData.roll(rng, "g_storms_legs", 0, 1))
	var axe := Chest.put(g.save, ItemData.roll(rng, "w_axe_ukko"))
	var lying := Chest.put(g.save, ItemData.roll(rng, "w_claws_roc", 0, 2))
	var bow := Chest.put(g.save, ItemData.roll(rng, "w_bow_apollo", 0, 2))
	Chest.wear(g.save, "monk", boots, "legs")
	Chest.wear(g.save, "druid", axe, "weapon")
	g.save.shards = 100000
	g.hub.refresh_hero()
	var ran: float = g.hub.player.mods.total("dash_dist")
	g._on_interact("table")
	await process_frame
	var on_it := func(from: String) -> Array: return bs.call("from").filter(func(b): return b.get_meta("from") == from).map(func(b): return b.get_meta("item"))
	check(on_it.call("worn") == [boots] and on_it.call("chest").has(lying) and not on_it.call("chest").has(boots) and not on_it.call("chest").has(axe) and not on_it.call("chest").has(bow), "the table: what the monk wears, and what he could wear out of the chest")
	bs.call("class").filter(func(b): return b.get_meta("class") == "druid")[0].pressed.emit()
	await process_frame
	check(on_it.call("worn") == [axe] and not on_it.call("chest").has(boots), "the druid's face: what he wears")
	bs.call("class").filter(func(b): return b.get_meta("class") == "monk")[0].pressed.emit()
	await process_frame
	g.screens._buttons().filter(func(b): return b.text == "Only mine")[0].pressed.emit()
	await process_frame
	check(on_it.call("chest").has(bow) and not on_it.call("chest").has(axe), "and everything that lies in the chest, if he wants to see it")
	bs.call("from").filter(func(b): return b.get_meta("item") == boots)[0].pressed.emit()
	await process_frame
	var stat := func(p: Variant) -> Button: return bs.call("stat").filter(func(b): return is_same(b.get_meta("stat"), p))[0]
	check(bs.call("stat").size() == 2 + items[boots].lines.size() and bs.call("stat").all(func(b): return not b.disabled) and bs.call("pay").is_empty() and bs.call("take").is_empty(), "every stat of the boots can be replaced, the fixed ones too")
	var paid: int = g.save.shards
	var speed: float = ItemData.own("g_storms_legs", items[boots]).move_speed
	stat.call("dash_dist").pressed.emit()
	await process_frame
	check(bs.call("pay").size() == 1 and g.save.shards == paid, "a stat pressed is only chosen, and nothing is paid yet")
	bs.call("pay")[0].pressed.emit()
	await process_frame
	var kept_ := Chest.get_item(SaveService.load_data(), boots)
	check(g.save.shards == paid - WagerData.stake() and items[boots].offer.at == "dash_dist" and kept_.offer == items[boots].offer and not items[boots].has("made"), "paid: two others are thrown, on disk at once, and the boots are still what they were")
	check(bs.call("take").map(func(b): return b.get_meta("take")) == [-1, 0, 1] and bs.call("stat").all(func(b): return b.disabled) and bs.call("pay").is_empty() and not g.screens._buttons().any(func(b): return b.text.begins_with("The Last Bet")), "three to choose from, as it was first of all, and nothing else can be wagered until he has")
	bs.call("from").filter(func(b): return b.get_meta("item") == lying)[0].pressed.emit()
	await process_frame
	bs.call("from").filter(func(b): return b.get_meta("item") == boots)[0].pressed.emit()
	await process_frame
	check(bs.call("take").size() == 3 and g.save.shards == paid - WagerData.stake(), "he looks at something else and comes back: they still lie there")
	bs.call("take")[0].pressed.emit()
	await process_frame
	check(not items[boots].has("offer") and not items[boots].has("made") and not items[boots].has("wagered") and not Chest.get_item(SaveService.load_data(), boots).has("offer"), "kept as it was")
	stat.call("dash_dist").pressed.emit()
	await process_frame
	bs.call("pay")[0].pressed.emit()
	await process_frame
	var second: Array = items[boots].offer.new[1]
	bs.call("take")[2].pressed.emit()
	await process_frame
	kept_ = Chest.get_item(SaveService.load_data(), boots)
	check(items[boots].made.dash_dist == second and kept_.made == items[boots].made and g.save.shards == paid - 2 * WagerData.stake() and (second[0] == "move_speed" or ItemData.own("g_storms_legs", items[boots]).get("move_speed", 0.0) == speed), "the second of the new ones taken: %s, saved, move speed as it was" % ItemData.describe_own(items[boots])[1][0])
	while items[boots].made.dash_dist[0] == "dash_dist" or items[boots].lines.any(func(l): return l[0] == "dash_dist"): for p in WagerData.places("g_storms_legs", items[boots]): if WagerData.stat_at(items[boots], p) == "dash_dist": throw(rng, "g_storms_legs", items[boots], p)
	g.screens._back.call()
	await process_frame
	check(ran > 0.1 and g.hub.player.mods.total("dash_dist") < ran - 0.1, "and he has it on at once: his dash is no longer longer (%.2f, before %.2f)" % [g.hub.player.mods.total("dash_dist"), ran])
	g.save["class"] = "knight"
	# from the altar the same page, and back to its powers; at the end of a run only what that run brought home
	g.screens.cube(g.save, g.screens.close)
	await process_frame
	bs.call("tab").filter(func(b): return b.get_meta("tab") == "break")[0].pressed.emit()
	await process_frame
	var tabs_: Array = bs.call("tab").map(func(b): return b.get_meta("tab"))
	check(ui.tab == "break" and bs.call("mark").size() >= 4 and tabs_ == ["powers", "melt", "break"], "the Altar of Powers opens it too (%s, %d marks, %s)" % [ui.tab, bs.call("mark").size(), tabs_])
	bs.call("tab")[0].pressed.emit()
	await process_frame
	check(not bs.call("power").is_empty(), "and the way back leads to its powers")
	var home := [ItemData.roll(rng, "r_gyges"), ItemData.roll(rng, "r_tyr")]
	for it in home: Chest.put(g.save, it)
	g.screens.end_screen(true, {"level": 3, "floor": 6, "kills": 9, "shards": 5, "found": home, "time": 202.0, "class": "mage", "rank": {"place": 1, "was": 0.0}}, 5, g.screens.close, g.save, func(_l, _t, _q, _on) -> void: pass)
	for i in 3: await process_frame
	var low: Array = g.screens._foot.get_children()
	var page: Rect2 = (g.screens._foot.get_parent() as Control).get_global_rect().grow(1.0)
	check(low.size() == 3 and low.all(func(b: Control) -> bool: return page.encloses(b.get_global_rect())), "the buttons below a page all stay on it")
	g.screens.end_screen(true, {"level": 3, "floor": 6, "kills": 9, "shards": 5, "found": home}, 5, g.screens.close, g.save)
	await process_frame
	check(not g.screens._buttons().any(func(b): return (b.text as String).contains("Dismantle")), "nothing is taken apart at the end of a rift")
	g.screens.dismantle(g.save, func() -> void: g.screens.end_screen(true, {"level": 3, "floor": 6, "kills": 9, "shards": 5, "found": home}, 5, g.screens.close, g.save))
	await process_frame
	g.screens._buttons().filter(func(b): return b.get_meta("only", "") == "last")[0].pressed.emit()
	await process_frame
	check(bs.call("item").map(func(b): return b.get_meta("item")) == [home[1].uid, home[0].uid] and ui.only == "last", "after a run: only what it brought home")
	mark.call("shown")[0].pressed.emit()
	await process_frame
	check(ui.marked.size() == 2, "all of these are marked at once")
	for k in 2:
		bs.call("melt")[0].pressed.emit()
		await process_frame
	check(not g.save.items.has(home[0].uid) and not g.save.items.has(home[1].uid), "and gone")
	g.screens._buttons().filter(func(b): return b.text == "Back")[0].pressed.emit()
	await process_frame
	check(g.screens._buttons().any(func(b): return b.text == "To the town") and bs.call("item").is_empty(), "back at the end of the run, which no longer shows them")
	g.screens.sheet(g.save, g.hub.player, g.screens.close)
	await process_frame
	check(ui.tab == "chest", "the chest opens as the chest")
	bs.call("tab")[1].pressed.emit()
	await process_frame
	(g.screens._box.find_children("*", "LineEdit", true, false).filter(func(e): return e.has_meta("name"))[0] as LineEdit).text = "Bells"
	bs.call("save")[0].pressed.emit()
	await process_frame
	var cards := g.screens._box.find_children("*", "PanelContainer", true, false).filter(func(c): return c.has_meta("build"))
	check(g.save.builds.size() == 1 and cards.size() == 1 and cards[0].find_children("*", "", true, false).filter(func(c): return c.has_meta("piece")).size() == 12 and cards[0].find_children("*", "", true, false).filter(func(c): return c.has_meta("spell")).size() == 5, "the wardrobe: the build with its eleven places, four spells and the dash")
	bs.call("class").filter(func(b): return b.get_meta("class") == "monk")[0].pressed.emit()
	await process_frame
	check(g.save["class"] == "monk" and g.hub.player.weapons.cls == "monk", "another class at a press")
	bs.call("wear")[0].pressed.emit()
	await process_frame
	check(g.save["class"] == "knight" and g.hub.player.weapons.cls == "knight" and g.save.worn.knight == g.save.builds[0].worn, "and the build brings the knight back in all of it")
	g.screens.close()
	# the altar of powers
	g.save.shards = 900
	g.save["class"] = "knight"
	g._on_interact("cube")
	await process_frame
	var power := func(id: String) -> Button: return bs.call("power").filter(func(b): return b.get_meta("power") == id)[0]
	check(bs.call("power").size() == Cube.all_for("knight").size(), "the altar shows every power of the class")
	power.call("r_draupnir").pressed.emit()
	await process_frame
	check(g.save.shards == 500 and Cube.on(g.save, "knight").values() == ["r_draupnir"], "a press unlocks it")
	power.call("r_draupnir").pressed.emit()
	await process_frame
	check(Cube.on(g.save, "knight").is_empty(), "another puts it back")
	power.call("r_draupnir").pressed.emit()
	await process_frame
	g.screens._back.call()
	await process_frame
	check(g.hub.player.legend.powers.has("r_draupnir/0"), "and the hero in the lobby has it")
	# its second page: one press asks, the second does it, and it is on disk
	g.save.shards = 100000
	for u in g.save.items.keys(): if not Chest.kept(g.save).has(u): g.save.items.erase(u)
	var epic := Chest.put(g.save, ItemData.roll(rng, "h_ajax"))
	var his_helm := Chest.put(g.save, ItemData.roll(rng, "g_bell_head"))
	Chest.wear(g.save, "knight", his_helm, "head")
	g._on_interact("cube")
	await process_frame
	bs.call("tab").filter(func(b): return b.get_meta("tab") == "melt")[0].pressed.emit()
	await process_frame
	var lit := func() -> Array: return bs.call("from").map(func(b): return b.get_meta("item"))
	check(bs.call("recipe").size() == 3 and lit.call().has(his_helm) and lit.call().has(epic) and bs.call("melt").is_empty(), "three recipes; reforging takes everything, what he wears too, and nothing can be pressed yet")
	bs.call("recipe").filter(func(b): return b.get_meta("recipe") == "other")[0].pressed.emit()
	await process_frame
	check(lit.call().has(epic) and not lit.call().has(his_helm), "for another of its kind it takes a legendary, and not what he wears")
	bs.call("from").filter(func(b): return b.get_meta("item") == epic)[0].pressed.emit()
	await process_frame
	var many_: int = g.save.items.size()
	var rich: int = g.save.shards
	var price_ := Cube.price("other", WagerData.blind_level(g.save))
	check(bs.call("laid").size() == 1 and bs.call("laid")[0].get_meta("laid") == epic, "pressed, it lies on the altar")
	bs.call("melt")[0].pressed.emit()
	await process_frame
	check(g.save.items.has(epic) and g.save.shards == rich, "the first press asks")
	bs.call("melt")[0].pressed.emit()
	await process_frame
	var came: String = bs.call("laid")[0].get_meta("laid")
	var on_disk := SaveService.load_data()
	check(not g.save.items.has(epic) and g.save.items[came].id != "h_ajax" and RelicsData.get_def(g.save.items[came].id).kind == "head" and g.save.items.size() == many_ and g.save.shards == rich - price_ and on_disk.items.has(came) and not on_disk.items.has(epic) and on_disk.shards == g.save.shards, "the second does it: %s, paid and on disk" % RelicsData.get_def(g.save.items[came].id).name)
	bs.call("tab").filter(func(b): return b.get_meta("tab") == "break")[0].pressed.emit()
	await process_frame
	check(bs.call("tab").map(func(b): return b.get_meta("tab")) == ["powers", "melt", "break"], "three pages")
	bs.call("tab")[1].pressed.emit()
	await process_frame
	check(bs.call("recipe").size() == 3, "and from the third the way back to the second")
	g.screens._back.call()
	await process_frame
	# Esc in a run: the inventory
	g.start_run()
	for i in 4: await process_frame
	var run := g.run
	run.player.health.god = true
	for id in ["g_bell_head", "g_bell_torso"]: run.take_item(id, ItemData.roll(rng, id))
	Chest.put(g.save, ItemData.roll(rng, "g_bell_ring" if not RelicsData.get_def("g_bell_ring").is_empty() else RewardRoller.missing("bell", run.rs.relics)[0]))
	run.keep(ItemData.roll(rng, "r_andvari"))
	if run.rs.relics.has("ring_2"): run.rs.take_off("ring_2", run.player)
	g.screens.pause(g.screens.close, g.screens.close, g.go_hub, run, g.save)
	await process_frame
	var words := func() -> Array: return g.screens._box.find_children("*", "Label", true, false).filter(func(l): return not l.is_queued_for_deletion()).map(func(l): return l.text)
	check(bs.call("item").size() == run.bag.size() and words.call().has("Draupnir") and g.screens._buttons().filter(func(b): return b.text == "Back to the town").size() == 1 and bs.call("class").is_empty() and bs.call("break").is_empty(), "Esc in a run: what he has with him (%d), the altar's powers, the ways on; nothing to change them with" % run.bag.size())
	# the other half of that page: his spells, changed on the way, but not in the middle of a fight
	var sk := run.player.skills
	run.room.packs.clear()
	run.room.kill_all()
	sk.cd.clear()
	sk.cd[sk.bar[1]] = 7.5
	bs.call("tab").filter(func(b): return b.get_meta("tab") == "spells")[0].pressed.emit()
	await process_frame
	check(g.screens._title == "Your spells" and bs.call("spell").size() == 5 + SkillsData.of("knight").size() and bs.call("class").size() == 1, "his spells, in a run")
	bs.call("place_on")[2].pressed.emit()
	await process_frame
	var new_: String = SkillsData.of("knight").filter(func(q): return not q.id in sk.bar and q.cd > 0.0)[0].id
	var second_: String = sk.bar[1]
	bs.call("spell").filter(func(b): return b.get_meta("spell") == new_)[-1].pressed.emit()
	await process_frame
	bs.call("lay")[0].pressed.emit()
	await process_frame
	check(sk.bar[2] == new_ and g.save.gems.knight.bar[2] == new_ and is_equal_approx(sk.cd[new_], sk.cooldown(2)) and is_equal_approx(sk.cd[second_], 7.5) and run.player.legend.powers.size() > 0, "another spell in his hands at once: it must cool down first, and what was cooling down goes on")
	check(g.screens._buttons().filter(func(b): return b.text.begins_with("Unlock")).is_empty(), "nothing is learned down here")
	var near := run.room.add_enemy("cursed_sentinel", run.player.global_position + Vector2(200, 0))
	near.asleep = false
	g.screens.chest_ui.show()
	await process_frame
	bs.call("spell").filter(func(b): return not b.get_meta("spell") in sk.bar)[0].pressed.emit()
	await process_frame
	check(not run.calm() and bs.call("lay").is_empty() and g.screens._box.find_children("*", "Label", true, false).any(func(l): return l.text == "Not now: they are upon you."), "with a foe upon him nothing can be changed")
	run.room.kill_all()
	await process_frame
	bs.call("tab").filter(func(b): return b.get_meta("tab") == "chest")[0].pressed.emit()
	await process_frame
	check(bs.call("item").size() == run.bag.size() and g.screens._buttons().any(func(b): return b.text == "Back to the town"), "and back to his things, with the buttons of the pause")
	var helm: Button = bs.call("item").filter(func(b): return g.save.items[b.get_meta("item")].id == "g_bell_head")[0]
	helm.mouse_entered.emit()
	await process_frame
	var pieces: Array = g.screens._side.find_children("*", "Label", true, false).filter(func(l): return l.has_meta("piece") and not l.is_queued_for_deletion()).map(func(l): return l.get_meta("piece"))
	var said_: Array = words.call()
	check(pieces.size() == 8 and pieces.filter(func(q): return q[1]).size() == 2 and pieces.filter(func(q): return q[2]).size() == 1 and said_.any(func(w): return w.begins_with("Set ")) and said_.any(func(w): return w.contains("missing:")), "the item pointed at, to the right: its rarity, two pieces worn, one in the chest, three missing")
	var ring: Button = bs.call("item").filter(func(b): return g.save.items[b.get_meta("item")].id == "r_andvari")[0]
	ring.pressed.emit()
	await process_frame
	check(run.rs.relics.values().has("r_andvari") and Chest.worn(g.save, "knight").size() == run.rs.relics.size(), "and a press wears it (%s, saved %s)" % [run.rs.relics, Chest.worn(g.save, "knight")])
	var pv := g.screens.get_viewport().get_visible_rect().size
	var pc0 := g.screens._box.get_parent() as Control
	check(pc0.size.x * pc0.scale.x <= pv.x and pc0.size.y * pc0.scale.y <= pv.y and pc0.scale.x > 0.9, "the inventory fits the screen (%s at %.2f)" % [pc0.size, pc0.scale.x])
	g.go_hub()
	await process_frame
	g._on_interact("chest")
	var view := g.screens.get_viewport().get_visible_rect().size
	for t in ["chest", "builds"]:
		ui.tab = t
		ui.show()
		for i in 3: await process_frame
		var pc := g.screens._box.get_parent() as Control
		check(pc.size.x * pc.scale.x <= view.x and pc.size.y * pc.scale.y <= view.y and pc.scale.x > 0.93, "%s fits the screen (%s at %.2f)" % [t, pc.size, pc.scale.x])
	g.queue_free()
	await process_frame
