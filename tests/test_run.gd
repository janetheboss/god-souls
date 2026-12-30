extends SceneTree
## Integration: godot --headless --path . --script res://tests/test_run.gd

var fails := 0
func check(ok: bool, name: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)
	if not ok: fails += 1

func frames(n: int) -> void:
	for i in n: await physics_frame

func _init() -> void:
	SaveService.path = "user://test_save2.json"
	SaveService.reset()
	# ---- data
	for f in FloorsData.FLOORS.size():
		var fd := FloorsData.get_floor(f)
		check((fd.enemies as Array).size() >= 3 and EnemiesData.ENEMIES.has(fd.elite) and BossesData.BOSSES.has(fd.boss) and RiftMap.SIZE.has(fd.layout) and (fd.props as Array).size() >= 6, "theme %d data complete" % (f + 1))
		check(WeaponArt.world("ground_%d_a" % fd.art) != null and WeaponArt.world("ground_%d_b" % fd.art) != null and WeaponArt.world("face_%d" % fd.art) != null and WeaponArt.world("roof_%d" % fd.art) != null and WeaponArt.world("hazard_%d" % fd.art) != null, "theme %d has its ground, its walls and its pools" % (f + 1))
		check((fd.props as Array).all(func(k): return WeaponArt.prop(k, fd.art) != null) and range(6).all(func(n): return WeaponArt.decal(fd.art, n) != null), "theme %d has its props and litter" % (f + 1))
	# ---- full game flow
	var game := Game.new()
	root.add_child(game)
	await process_frame
	var ts := game.screens.find_children("*", "TitleScreen", true, false)
	check(ts.size() == 1 and (ts[0] as Control).size.x >= 1280.0, "the title painting fills the screen")
	game.go_hub()
	await frames(3)
	check(game.hub != null and game.hub.player != null, "hub loads with player")
	var key := InputEventKey.new()   # practice at the dummy: Tab goes on to the third class
	key.pressed = true
	key.physical_keycode = KEY_TAB
	game.hub._unhandled_input(key)
	game.hub._unhandled_input(key)
	check(game.hub.player.weapons.cls == ClassData.ORDER[2] and game.save["class"] == ClassData.ORDER[2], "hub practice: Tab swaps the class")
	game.hub.player.global_position = game.hub.dummy.global_position + Vector2(-90, 0)
	game.hub.dummy.take_hit(12.0, Vector2.ZERO)
	game.hub._process(0.016)
	check(game.hub._readout.text.contains("last 12"), "hub practice: the readout shows the last hit")
	game.save.shards = 100
	game.save.gems["druid"] = GemData.filled("druid", 0.5)
	game.save["class"] = "druid"
	(load("res://tests/first_things.gd") as GDScript).give(game.save)
	game.start_run()
	await frames(2)
	var run := game.run
	run.auto_pick = true
	check(run.player.health.max_health > 100.0, "what is learned applies to the run")
	check(run.player.weapons.cls == "druid" and run.player.weapons.weapon_id == RelicsData.get_def(run.rs.relics.weapon).weapon and run.rs.relics.size() == 3, "the chosen class goes down, with its three relics")
	var themes := {}
	var quiet_ok := true
	var reckoned_ok := true
	var last := 0.0
	run.player.health.god = true
	for f in RiftData.FLOORS:
		await frames(5)
		var room := run.room
		themes[room.def.theme] = true
		check(run.rs.floor_i == f and room.state == "hunt" and room.boss == null and not room.exit_open and is_equal_approx(room.progress, last) and room.way.is_empty() == (f == 4), "floor %d begins with the bar as it was (%d%%), and no guardian is seen" % [f + 1, last * 100.0])
		room.place_hero(room.arena_rect().get_center())   # not even in the great hall, before the bar is full
		await frames(20)
		quiet_ok = quiet_ok and room.boss == null and room.state == "hunt"
		var guard := 0
		while not room.full and not room.empty() and guard < 60:   # clear pack after pack along the way
			guard += 1
			for pk in room.packs:
				if not pk.spawned:
					room.place_hero(room.map.pos_of(pk.cell))
					break
			await frames(3)
			room.kill_all()
			await frames(1)
		check(run.dropped <= run.most_items(), "floor %d: %d things on the way" % [f + 1, run.dropped])
		if room.full: break
		check(absf(room.progress - last - RiftData.SURPLUS / RiftData.FLOORS) < 0.02, "floor %d: all of it slain, the bar is at %d%%" % [f + 1, room.progress * 100.0])
		last = room.progress
		var gate: Dictionary = room.way
		var job := Room._next
		room.use(gate)
		reckoned_ok = reckoned_ok and job.has("got") and is_same(run.room.map, job.got[0]) and run.rs.floor_i == f + 1
	var room := run.room
	check(run.rs.floor_i == 3 and room.full and room.progress == 1.0 and room.state == "rising" and room.way.is_empty(), "on the fourth floor the bar is full: the ground trembles, and no way leads on")
	run._advance()
	check(run.room == room, "nobody slips away now")
	var stood := run.player.global_position
	for i in 300:
		if room.state != "rising": break
		await physics_frame
	check(room.boss != null and room.boss.def_id == room.def.boss and room.state == "sealed_in" and room.arena_rect().has_point(stood), "%s comes up where he stands" % room.def.boss)
	check(game.save.has("down") and game.save.shards == 100, "until he is dead nothing is paid")
	await frames(20)
	var had := run.found.size()
	room.kill_all()
	await frames(3)
	check(quiet_ok, "no guardian before the bar is full")
	check(reckoned_ok, "every floor is the one that was reckoned while he still fought on the one before")
	check(themes.size() == 4, "every floor of a rift is a different place")
	check(run.over and run.found.size() - had >= RiftData.guardian_items(0, run.rs.tier), "with the guardian it is over, whichever floor that is, and he leaves %d things" % (run.found.size() - had))
	var bad := 0
	var dice := RandomNumberGenerator.new()
	dice.seed = 1
	for i in 1000:
		var plan := RunController.make_plan(dice, 1)
		bad += int(plan.size() != 5 or plan.any(func(q): return q.boss != plan[0].boss) or range(5).any(func(k): return range(k).any(func(o): return plan[o].theme == plan[k].theme)))
	check(bad == 0, "in 1000 rifts five different places and one guardian (%d)" % bad)
	var mix := {}
	var at := {}
	for i in 1000:
		var plan := RunController.make_plan(dice, 1)
		var wide := range(5).filter(func(k): return RiftMap.kind_for(FloorsData.get_floor(plan[k].theme).layout, plan[k].seed) in ["plain", "court"])
		mix[wide.size()] = mix.get(wide.size(), 0) + 1
		for k in wide: at[k] = at.get(k, 0) + 1
	check(mix.size() == 2 and mix.get(2, 0) > 400 and mix.get(3, 0) > 400 and range(5).all(func(k): return at.get(k, 0) > 400 and at.get(k, 0) < 600), "each has two or three open floors, the rest are mazes, and none has its fixed place (%s, %s)" % [mix, at])
	var few := roundi(RiftData.guardian_shards(0, run.rs.tier))
	check(game.save.shards == 100 + few and few < RiftData.guardian_shards(1) / 4.0 and (game.save.stats as Dictionary).wins == 1 and game.save.keystones == TierData.keys(run.rs.tier) and run.rs.keys == game.save.keystones and not game.save.has("down"), "the guardian of a normal rift leaves a keystone and a few shards (%d)" % few)
	check((game.save.items as Dictionary).size() > 22 and (game.save.worn.druid as Dictionary).size() >= 7 and (game.save.worn.druid as Dictionary).values().all(func(u): return game.save.items.has(u)), "items found are kept (%d), and he goes on wearing what he wore (%d places)" % [(game.save.items as Dictionary).size(), (game.save.worn.druid as Dictionary).size()])
	check(["legendary", "set"].all(func(w): return game.save.items.values().any(func(it): return RelicsData.get_def(it.id).rarity == w)), "legendaries and pieces of sets among them")
	check((game.save.gems.druid.own as Dictionary).size() == SkillsData.of("druid").size() * 2, "permanent progress kept after the run")
	(game.save.worn as Dictionary).clear()
	(game.save.gems as Dictionary).clear()
	# ---- death resets run-only state, keeps permanent
	var before: int = game.save.shards
	game.go_hub()
	await frames(2)
	game.start_run()
	await frames(2)
	var other := Room._next
	game.run.jump(3)
	check(not is_same(game.run.room.map, other.got[0]) and game.run.room.map.grid == RiftMap.generate(RiftMap.kind_for(FloorsData.get_floor(3).layout, game.run.room.def.seed), game.run.room.def.seed).grid, "sent to another floor than that, he is there")
	game.run.rs.equip("r_tyr", game.run.player)   # worn for this run only: not taken as an item
	game.run.player.health.take_damage(9999.0)
	await create_timer(0.3).timeout
	check(not game.run.over and (game.save.stats as Dictionary).deaths == 1, "a fall is counted, and ends nothing")
	game.run.finish(false)
	check(game.run.over and game.save.shards == before and (game.save.stats as Dictionary).wins == 1, "and who leaves before the guardian is dead has no shards of it")
	game.go_hub()
	await frames(2)
	game.start_run()
	await frames(2)
	check(game.run.rs.relics.is_empty() and game.run.player.mods.total("damage") == 0.0 and game.run.rs.floor_i == 0, "new run starts clean (relics gone)")
	game.scene.queue_free()
	game.hub = null
	game.run = null
	# ---- enemies: telegraph before damage, and they do hurt
	await frames(2)
	for id in EnemiesData.ENEMIES:
		var rc := RunController.new()
		game.add_child(rc)
		rc.auto_pick = true
		rc.start(SaveService.defaults(), "sword", 3)
		await frames(2)
		var p := rc.player
		p.global_position = rc.room.entry
		rc.room.packs.clear()
		rc.room._strike_t = 999.0
		var e := rc.room.add_enemy(id, p.global_position + Vector2(100, 0))
		var saw_tele := false
		var hurt_before_tele := false
		for i in 600:
			await physics_frame
			if is_instance_valid(e) and (e.state == "tele" or e.state.begins_with("t_")): saw_tele = true      # (a trick warns in its own way)
			if p.health.current < p.health.max_health and not saw_tele: hurt_before_tele = true
			if p.health.current < p.health.max_health: break
		check(saw_tele and not hurt_before_tele and p.health.current < p.health.max_health, "enemy %s telegraphs then hurts" % id)
		check(not is_instance_valid(e) or e.get_collision_exceptions().has(p), "enemy %s cannot be shoved by the hero's body" % id)
		rc.queue_free()
		await frames(1)
	# ---- bosses: attack, phase change
	for bi in 5:
		var rc := RunController.new()
		game.add_child(rc)
		rc.auto_pick = true
		rc.start(SaveService.defaults(), "sword", 5)
		rc.jump(bi, true)
		await frames(60)
		var boss := rc.room.boss
		rc.player.health.god = true
		Sfx.played.clear()
		var atks := 0
		await frames(400)
		check(Sfx.played.has("boss_attack"), "boss %s attacks" % boss.def_id)
		var tall := float(boss._sprite_info.get("top_h", 0.0)) > 200.0
		check(FileAccess.file_exists("res://art/bosses_real/%s/frames.json" % boss.def_id) and tall, "boss %s is drawn from its posed art" % boss.def_id)
		if bi == 0:   # the Warden: posed frames, and a gate slam lands where aimed and throws its ring
			check(CreatureArt.boss_pose(boss, {"walk": 6, "idle": 4})[0] in ["idle", "walk", "slam_hit", "cast", "bash", "slam_wind", "bash_wind", "cast_wind", "hurt"], "warden: picks a pose")
			check(WeaponArt._load("res://art/bosses_real/gate_warden/broken_slam_hit_0.png") != null and boss._sprite_info.h > 200.0, "warden: new posed art is drawn")
			var slam: Dictionary = (BossesData.get_def("gate_warden").phases[0].patterns as Array).filter(func(q): return q.t == "slam")[0]
			boss.state = "tele"
			boss._pending = slam
			boss._wind = 0.0
			boss.tele_dir = Vector2.RIGHT
			check(CreatureArt.boss_pose(boss, {"slam_wind": 4, "slam_hit": 3})[0] == "slam_wind", "warden: winds up the slam")
			var shots := boss.get_parent().get_children().filter(func(n: Node) -> bool: return n is Projectile).size()
			boss._cast(rc.player)
			var after := boss.get_parent().get_children().filter(func(n: Node) -> bool: return n is Projectile).size()
			check(after - shots >= int(slam.n) and boss.get_parent().get_children().any(func(n: Node) -> bool: return n is AoeZone and n.global_position.distance_to(boss.global_position + Vector2.RIGHT * float(slam.reach)) < 1.0), "warden: the slam lands ahead and throws a ring")
			check(boss.last_t == "slam" and CreatureArt.boss_pose(boss, {"slam_wind": 4, "slam_hit": 3})[0] == "slam_hit", "warden: strike pose after the slam")
		boss.health.take_damage(boss.health.max_health * 0.55)
		await frames(5)
		check(boss.phase >= 1, "boss %s enters phase 2" % boss.def_id)
		if bi == 0:
			var slam2: Dictionary = (BossesData.get_def("gate_warden").phases[1].patterns as Array).filter(func(q): return q.t == "slam")[0]
			boss._stun = 0.0
			boss._pending = slam2
			boss._cast(rc.player)
			check(boss.state == "tele" and int(boss._pending.repeat) == 1, "warden phase 2: the slam comes twice")
		if bi == 4:
			boss.health.take_damage(boss.health.max_health * 0.3)
			await frames(5)
			check(boss.phase == 2, "god-king has a third phase")
		boss.health.take_damage(1e9)
		await frames(3)
		check(rc.room.enemies.is_empty() and rc.room.state == "cleared", "boss %d defeat clears room" % bi)
		rc.queue_free()
		await frames(1)
	# ---- hazards slow/damage
	var rc2 := RunController.new()
	game.add_child(rc2)
	rc2.auto_pick = true
	rc2.start(SaveService.defaults(), "sword", 9)
	await frames(2)
	rc2.room.hazards = [{"rect": rc2.room.bounds, "dps": 10.0, "slow": 0.5, "color": Color.RED}]
	var hp0 := rc2.player.health.current
	await frames(60)
	check(rc2.player.health.current < hp0, "hazard deals damage")
	# ---- UI smoke
	for c in ClassData.ORDER:
		game.save["class"] = c
		for s in SkillsData.of(c): game.screens.altar(game.save, game.screens.close, s.id)
	game.screens.rift_gate(game.save, func(_l): pass, game.screens.close)
	game.screens.altar(game.save, game.screens.close, "", "paragon")
	game.screens.event([{"id": "item", "label": "x"}], func(_i): pass, func(): pass)
	game.screens.end_screen(true, {"floor": 2, "level": 3, "kills": 1, "found": [ItemData.of(0, "r_tyr"), ItemData.of(0, "r_gyges")]}, 5, game.screens.close)
	game.screens.pause(game.screens.close, game.screens.close, game.screens.close)
	var rsd := RunState.new()
	rsd.relics = {"ring_1": "r_tyr", "ring_2": "r_freyja", "head": "g_metal_head", "weapon": "w_sword_excalibur"}
	var rcp := RunController.new()
	game.add_child(rcp)
	rcp.auto_pick = true
	rcp.start(SaveService.defaults(), "knight", 3)
	rcp.rs = rsd
	game.screens.pause(game.screens.close, game.screens.close, game.screens.close, rcp, rcp.save_ref)
	var icons := game.screens.find_children("*", "PanelContainer", true, false).filter(func(n): return n.has_meta("hover") and not n.is_queued_for_deletion())
	check(icons.size() == 4, "Esc shows the worn relics in their slots (%d)" % icons.size())
	game.screens.close()
	rcp.queue_free()
	var picked := []
	game.screens.swap(ItemData.of(0, "r_draupnir"), rsd, func(sl): picked.append(sl), func(): pass)
	var alive := func(type: String, key: String) -> Array: return game.screens._box.find_children("*", type, true, false).filter(func(n): return n.has_meta(key))
	var press := func(txt: String) -> void:
		for b in game.screens._box.find_children("*", "Button", true, false):
			if b.text.begins_with(txt) and not b.is_queued_for_deletion():
				b.pressed.emit()
				return
		check(false, "there is a button \"%s\"" % txt)
	var shown: Array = alive.call("TextureRect", "icon").map(func(t): return t.get_meta("icon"))
	check(alive.call("Button", "slot").size() == 2 and shown == [rsd.relics.ring_1, rsd.relics.ring_2, "r_draupnir"], "a find: both rings he wears to the left, the new one to the right, either can go %s" % [shown])
	alive.call("Button", "slot")[1].pressed.emit()
	check(picked == ["ring_2"], "taking off the second ring puts the new one there")
	picked.clear()
	for worn in [{}, {"head": "h_ajax"}, {"head": "g_metal_head", "torso": "g_metal_torso"}]:   # the whole set is shown, whatever he wears, and how much of it he has
		var rse := RunState.new()
		rse.relics = worn
		game.screens.swap(ItemData.of(12, "g_metal_head"), rse, func(sl): picked.append(sl), func(): pass)
		var pieces: Array = alive.call("Label", "piece").map(func(l): return l.get_meta("piece"))
		var has := 2 if worn.has("torso") else 1
		check(pieces.size() == RelicsData.all().keys().filter(func(q): return RelicsData.get_def(q).set == "metal").size() and pieces.filter(func(q): return q[1]).size() == has and alive.call("Label", "set")[0].get_meta("set") == [has, 6], "a set piece shows all of its set, %d/6 with it, wearing %s" % [has, worn.keys()])
		check(alive.call("TextureRect", "icon").size() == (1 if worn.is_empty() else 2), "and beside it what he wears there, or nothing")
	press.call("Wear the new one")
	check(picked == ["head"], "a better copy of what he wears goes where that sits")
	game.screens.close()
	var spare := Player.new()
	root.add_child(spare)
	# --- the chest: everything owned, each class wearing its own
	var sv := SaveService.defaults()
	sv.worn = {}
	sv.items = {}
	var has := {}
	for q in [["w_sword_excalibur", 0], ["a_isis", 7], ["g_metal_head", 0], ["w_bow_apollo", 0]]: has[q[0]] = Chest.put(sv, ItemData.of(q[1], q[0]))
	for q in [["w_sword_excalibur", "weapon"], ["a_isis", "amulet"], ["g_metal_head", "head"]]: Chest.wear(sv, "knight", has[q[0]], q[1])
	check(sv.worn == {"knight": {"weapon": has.w_sword_excalibur, "amulet": has.a_isis, "head": has.g_metal_head}}, "owned items are worn by the chosen class, set pieces too")
	check(not Chest.wear(sv, "knight", has.w_bow_apollo, "weapon") and not Chest.wear(sv, "knight", "77", "ring_1") and (sv.worn.knight as Dictionary).size() == 3, "another class's item, or one not owned, can't be worn")
	game.screens.sheet(sv, game.hub.player if game.hub != null else spare, game.screens.close)
	var rel := game.screens._buttons().filter(func(b): return b.has_meta("item"))
	check(rel.map(func(b): return b.get_meta("item")) == [has.g_metal_head, has.a_isis, has.w_sword_excalibur], "the chest shows what fits the class, the newest first %s" % [rel.map(func(b): return sv.items.get(b.get_meta("item"), {}).get("id", "?"))])
	var full := sv.duplicate(true)
	for id in RelicsData.all(): Chest.put(full, ItemData.of(0, id))
	game.screens.sheet(full, game.hub.player if game.hub != null else spare, game.screens.close)
	await process_frame
	await process_frame
	var back := game.screens.find_children("*", "Button", true, false).filter(func(b): return b.text == "Back" and not b.is_queued_for_deletion())
	check(back.size() == 1 and game.screens.get_viewport().get_visible_rect().encloses((back[0] as Button).get_global_rect()), "with everything found the chest has pages and Back stays on screen")
	game.screens.close()
	var rk := RunController.new()
	game.add_child(rk)
	rk.auto_pick = true
	rk.start(sv, "knight", 3)
	check(rk.rs.relics.get("weapon", "") == "w_sword_excalibur" and rk.rs.relics.get("head", "") == "g_metal_head" and rk.player.mods.total("damage") >= 0.12, "a run begins wearing all of it")
	rk.take_item("r_tyr", 0)
	check(sv.items.values().any(func(it): return it.id == "r_tyr") and rk.rs.relics.values().has("r_tyr") and Chest.get_item(sv, sv.worn.knight.ring_1).id == "r_tyr", "an item taken in a run is owned at once, and worn in the next one too")
	rk.queue_free()
	var rb := RunController.new()
	game.add_child(rb)
	rb.auto_pick = true
	rb.start(sv, "hunter", 3)
	check(rb.rs.relics.is_empty(), "the knight's items aren't worn by the hunter")
	rb.queue_free()
	await process_frame
	spare.queue_free()
	check([0.0001, 0.3, 1.0, 1.4].all(func(k): return not Geometry2D.triangulate_polygon(Hud.sweep(Vector2(661, 679), 22.0, k)).is_empty()), "a cooldown can be drawn from its first moment to its last")
	check(not paused, "UI screens build and close cleanly")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
