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
		check(WeaponArt.world("floor_%d_0" % fd.get("ground", fd.art)) != null and WeaponArt.world("floor_%d_1" % fd.get("ground", fd.art)) != null and WeaponArt.world("wall_%d" % fd.get("wall", fd.art)) != null and WeaponArt.world("abyss_%d" % fd.art) != null and WeaponArt.world("hazard_%d" % fd.art) != null, "theme %d has its painted ground" % (f + 1))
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
	var key := InputEventKey.new()   # practice at the dummy: Tab goes on to the hammer
	key.pressed = true
	key.physical_keycode = KEY_TAB
	game.hub._unhandled_input(key)
	game.hub._unhandled_input(key)
	check(game.hub.player.weapons.weapon_id == "hammer" and game.save.selected_weapon == "hammer", "hub practice: Tab swaps the weapon")
	game.hub.dummy.take_hit(12.0, Vector2.ZERO)
	game.hub._process(0.016)
	check(game.hub._readout.text.contains("last 12"), "hub practice: the readout shows the last hit")
	game.save.shards = 100
	(game.save.gems as Dictionary)["spear"] = {"c": 5}
	game.save.selected_weapon = "spear"
	game.start_run()
	await frames(2)
	var run := game.run
	run.auto_pick = true
	check(run.player.health.max_health > 100.0, "set gems apply to the run (heart of the web)")
	check(run.player.weapons.weapon_id == "spear", "selected weapon equipped")
	var themes := {}
	var guards := {}
	var sealed_ok := true
	for f in RiftData.FLOORS:
		await frames(5)
		var room := run.room
		themes[room.def.theme] = true
		guards[room.def.boss] = true
		run.player.health.god = true
		check(run.rs.floor_i == f and room.sealed() and room.boss == null and not room.exit_open, "floor %d begins sealed, its boss asleep" % (f + 1))
		room.place_hero(room.arena_rect().get_center())   # even inside, nothing wakes before the bar is full
		await frames(20)
		sealed_ok = sealed_ok and room.boss == null
		var guard := 0
		while not room.full and guard < 60:   # clear pack after pack along the way
			guard += 1
			for pk in room.packs:
				if not pk.spawned:
					room.place_hero(room.map.pos_of(pk.cell))
					break
			await frames(3)
			room.kill_all()
			await frames(1)
		check(room.full and room.progress == 1.0 and not room.sealed(), "floor %d: slaying packs fills the bar and breaks the seal (%d packs of %d)" % [f + 1, room.packs.filter(func(p): return p.spawned).size(), room.packs.size()])
		check(run.dropped <= RiftData.MAX_ITEMS - RiftData.BOSS_ITEMS, "floor %d keeps items back for its boss" % (f + 1))
		room.place_hero(room.arena_rect().get_center())
		await frames(5)
		check(room.boss != null and room.boss.def_id == room.def.boss and room.sealed(), "floor %d: its boss wakes and the arena shuts" % (f + 1))
		await frames(20)
		room.kill_all()
		await frames(3)
		check(room.exit_open and run.dropped <= RiftData.MAX_ITEMS and run.dropped >= 1, "floor %d: boss dead, portal open, %d items" % [f + 1, run.dropped])
		if f < RiftData.FLOORS - 1:
			var gate: Dictionary = room.things.filter(func(t): return (t.label as String).contains("portal"))[0]
			room.use(gate)
	check(sealed_ok, "no boss before the bar is full")
	check(themes.size() == RiftData.FLOORS and guards.size() == RiftData.FLOORS, "every floor of a run is a different place with a different boss")
	var again := 0
	var dice := RandomNumberGenerator.new()
	dice.seed = 1
	for i in 4000:   # once in 700 runs all three who may guard a place have been met before
		var seen := {}
		for q in RunController.make_plan(dice, 1): seen[q.boss] = true
		again += int(seen.size() < RiftData.FLOORS)
	check(again == 0, "in 4000 runs nobody is met twice (%d)" % again)
	check(run.over and run.rs.floor_i == RiftData.FLOORS - 1, "the last boss ends the run")
	check(game.save.shards > 100 and (game.save.stats as Dictionary).wins == 1 and game.save.keystones == 1, "victory banks shards and gives a keystone")
	check(not (game.save.items as Dictionary).is_empty() and (game.save.worn as Dictionary).is_empty(), "items found are kept; what the next run wears is chosen at the Reliquary")
	check((game.save.gems as Dictionary).spear == {"c": 5} and (game.save.unlocked as Array).has("sword"), "permanent progress kept after the run")
	(game.save.worn as Dictionary).clear()
	(game.save.gems as Dictionary).clear()
	# ---- death resets run-only state, keeps permanent
	var before: int = game.save.shards
	game.go_hub()
	await frames(2)
	game.start_run()
	await frames(2)
	game.run.rs.shards = 40
	game.run.rs.equip("r_tyr", game.run.player)   # worn for this run only: not taken as an item
	game.run.player.health.take_damage(9999.0)
	await create_timer(1.3).timeout
	check(game.run.over and (game.save.stats as Dictionary).deaths == 1 and game.save.shards == before + 20, "death banks 50%% of run shards (got +%d)" % (game.save.shards - before))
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
			if is_instance_valid(e) and e.state == "tele": saw_tele = true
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
	game.screens.weapon_select(game.save, game.screens.close)
	game.screens.rift_gate(game.save, func(_l): pass, game.screens.close)
	game.screens.skill_tree(game.save, game.screens.close)
	game.screens.skill_tree(game.save, game.screens.close, "armor")
	game.screens.loot("g_berserk_head", ItemData.of(12), RunState.new(), null, func(_s, _o): pass, func(): pass, func(): pass)
	game.screens.loot("g_berserk_head", ItemData.of(12), RunState.new(), ItemData.of(3), func(_s, _o): pass, func(): pass, func(): pass)
	game.screens.event([{"id": "heal", "label": "x"}], func(_i): pass, func(): pass)
	game.screens.end_screen(true, {"floor": 2, "level": 3, "kills": 1, "found": ["r_tyr"]}, 5, game.screens.close)
	game.screens.pause(game.screens.close, game.screens.close, game.screens.close)
	var rsd := RunState.new()
	rsd.relics = {"ring_1": "r_tyr", "ring_2": "r_freyja", "head": "g_berserk_head", "weapon": "w_sword_excalibur"}
	game.screens.pause(game.screens.close, game.screens.close, game.screens.close, rsd)
	var icons := game.screens.find_children("*", "PanelContainer", true, false).filter(func(n): return n.has_meta("hover") and not n.is_queued_for_deletion())
	check(icons.size() == 4, "Esc shows the worn relics in their slots (%d)" % icons.size())
	var picked := []
	var find := func(own: Variant) -> void: game.screens.loot("r_draupnir", ItemData.of(0), rsd, own, func(sl, _o): picked.append(sl), func(): pass, func(): pass)
	find.call(null)
	var alive := func(type: String, key: String) -> Array: return game.screens._box.find_children("*", type, true, false).filter(func(n): return n.has_meta(key))
	var press := func(txt: String) -> void:
		for b in game.screens._box.find_children("*", "Button", true, false):
			if b.text.begins_with(txt) and not b.is_queued_for_deletion():
				b.pressed.emit()
				return
		check(false, "there is a button \"%s\"" % txt)
	var shown: Array = alive.call("TextureRect", "icon").map(func(t): return t.get_meta("icon"))
	check(alive.call("Button", "slot").size() == 2 and shown == ["r_draupnir", rsd.relics.ring_1, rsd.relics.ring_2], "a find: the new one to the left, both rings he wears to the right, either can go %s" % [shown])
	alive.call("Button", "slot")[1].pressed.emit()
	check(picked == ["ring_2"], "taking off the second ring puts the new one there")
	picked.clear()
	find.call(ItemData.of(3))
	press.call("Wear yours")
	check(alive.call("Button", "slot").size() == 2 and picked.is_empty(), "his own copy, both fingers full: it asks which ring goes")
	press.call("Keep what I am wearing")
	check(picked.is_empty() and game.screens.open, "keeping them goes back to the find")
	for worn in [{}, {"head": "h_ajax"}, {"head": "g_berserk_head", "torso": "g_berserk_torso"}]:   # the whole set is shown, whatever he wears
		var rse := RunState.new()
		rse.relics = worn
		game.screens.loot("g_berserk_head", ItemData.of(12), rse, null, func(sl, _o): picked.append(sl), func(): pass, func(): pass)
		check(alive.call("VBoxContainer", "piece").size() == RelicsData.all().keys().filter(func(q): return RelicsData.get_def(q).set == "berserker").size(), "a set piece shows all of its set, wearing %s" % [worn.keys()])
	press.call("Wear the new one")
	check(picked == [""], "a better copy of what he wears goes where that sits")
	game.screens.close()
	var spare := Player.new()
	root.add_child(spare)
	# --- the Reliquary: every item owned, each weapon wearing its own
	var sv := SaveService.defaults()
	sv.items = {"w_sword_excalibur": 0, "a_horus": 7, "g_berserk_head": 0, "w_bow_apollo": 0}
	Screens.wear(sv, "w_sword_excalibur")
	Screens.wear(sv, "a_horus")
	check(sv.worn == {"sword": {"weapon": "w_sword_excalibur", "amulet": "a_horus"}}, "owned items are worn by the chosen weapon")
	Screens.wear(sv, "w_bow_apollo")
	Screens.wear(sv, "r_tyr")
	check((sv.worn.sword as Dictionary).size() == 2, "another weapon's item, or one not owned, can't be worn")
	game.screens.sheet(sv, game.hub.player if game.hub != null else spare, game.screens.close)
	var rel := game.screens.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("item"))
	check(rel.map(func(b): return b.get_meta("item")) == ["a_horus", "w_sword_excalibur"], "the Reliquary shows the legendaries that fit the weapon, and no set piece")
	var full := sv.duplicate(true)
	full.items = {}
	for id in RelicsData.all(): full.items[id] = 0
	game.screens.sheet(full, game.hub.player if game.hub != null else spare, game.screens.close)
	await process_frame
	await process_frame
	var back := game.screens.find_children("*", "Button", true, false).filter(func(b): return b.text == "Back" and not b.is_queued_for_deletion())
	check(back.size() == 1 and game.screens.get_viewport().get_visible_rect().encloses((back[0] as Button).get_global_rect()), "with everything found the Reliquary scrolls and Back stays on screen")
	game.screens.close()
	var rk := RunController.new()
	game.add_child(rk)
	rk.auto_pick = true
	rk.start(sv, "sword", 3)
	check(rk.rs.relics.get("weapon", "") == "w_sword_excalibur" and is_equal_approx(rk.player.mods.total("damage"), 0.12), "a run begins wearing the items owned")
	rk.take_item("r_tyr", 0)
	check((sv.items as Dictionary).has("r_tyr") and rk.rs.relics.values().has("r_tyr") and not (sv.worn.sword as Dictionary).values().has("r_tyr"), "an item taken in a run is owned at once and worn for that run")
	for id in ["r_tyr", "g_berserk_head", "l_perseus"]:
		sv.items[id] = 0
		Screens.wear(sv, id)
	check((sv.worn.sword as Dictionary).size() == 3 and SaveService.validate({"version": 2, "items": {"r_tyr": 0, "a_horus": 0, "h_ajax": 0, "l_perseus": 0}, "worn": {"sword": {"ring_1": "r_tyr", "amulet": "a_horus", "head": "h_ajax", "legs": "l_perseus"}}}).worn.sword.size() == 3, "three relics at most, in the Reliquary and in the save")
	sv.items["m_witching"] = 0
	Screens.wear(sv, "g_berserk_head")
	check(not (sv.worn.sword as Dictionary).values().has("g_berserk_head"), "the Reliquary gives legendaries only: a piece of a set stays where it is")
	var old_save := SaveService.validate({"version": 4, "items": {"g_waste_head": 3, "r_tyr": 0, "c_sol": 1}, "worn": {"sword": {"head": "g_waste_head", "ring_1": "r_tyr", "amulet": "c_sol"}}})
	check(old_save.worn.sword == {"ring_1": "r_tyr"} and old_save.items.keys() == ["g_waste_head", "r_tyr", "c_sol"], "a loadout from before keeps its legendaries; the set pieces stay owned")
	Screens.wear(sv, "r_tyr")
	Screens.wear(sv, "l_perseus")
	check((sv.worn.sword as Dictionary).values().has("l_perseus") and not (sv.worn.sword as Dictionary).values().has("r_tyr"), "putting one back makes room for another")
	rk.queue_free()
	var rb := RunController.new()
	game.add_child(rb)
	rb.auto_pick = true
	rb.start(sv, "bow", 3)
	check(rb.rs.relics.is_empty(), "the sword's items aren't worn into a bow run")
	rb.queue_free()
	await process_frame
	spare.queue_free()
	check([0.0001, 0.3, 1.0, 1.4].all(func(k): return not Geometry2D.triangulate_polygon(Hud.sweep(Vector2(661, 679), 22.0, k)).is_empty()), "a cooldown can be drawn from its first moment to its last")
	check(not paused, "UI screens build and close cleanly")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
