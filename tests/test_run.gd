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
	# ---- planning / data
	var boss_ids := {}
	for f in 5:
		var plan := RoomPlanner.plan(f, 42)
		check(plan.size() == 5 and (plan[4] as Dictionary).type == "boss" and (plan[0] as Dictionary).type == "combat", "floor %d plan: 5 rooms, slot5 boss" % (f + 1))
		boss_ids[(plan[4] as Dictionary).boss] = true
		var fd := FloorsData.get_floor(f)
		check((fd.enemies as Array).size() >= 3 and EnemiesData.ENEMIES.has(fd.elite) and BossesData.BOSSES.has(fd.boss) and (fd.templates as Array).size() >= 2 and (fd.props as Array).size() >= 6, "floor %d data complete" % (f + 1))
	check(boss_ids.size() == 5, "five distinct bosses")
	# ---- full game flow
	var game := Game.new()
	root.add_child(game)
	await process_frame
	var ts := game.screens.find_children("*", "TitleScreen", true, false)
	check(ts.size() == 1 and (ts[0] as Control).size.x >= 1280.0, "the title painting fills the screen")
	game.go_hub()
	await frames(3)
	check(game.hub != null and game.hub.player != null, "hub loads with player")
	var key := InputEventKey.new()   # practice at the dummy: 3 picks the hammer, T slows time, leaving the hub restores it
	key.pressed = true
	key.physical_keycode = KEY_3
	game.hub._unhandled_input(key)
	check(game.hub.player.weapons.weapon_id == "hammer" and game.save.selected_weapon == "hammer", "hub practice: number keys swap the weapon")
	key.physical_keycode = KEY_T
	game.hub._unhandled_input(key)
	check(is_equal_approx(Engine.time_scale, Hub.SLOW), "hub practice: T turns on slow motion")
	game.hub.dummy.take_hit(12.0, Vector2.ZERO)
	game.hub._process(0.016)
	check(game.hub._readout.text.contains("last 12"), "hub practice: the readout shows the last hit")
	game.save.shards = 100
	(game.save.perm as Dictionary)["vitality"] = 2
	game.save.selected_weapon = "spear"
	game.start_run()
	await frames(2)
	var run := game.run
	check(Engine.time_scale == 1.0, "slow motion ends when leaving the hub")
	run.auto_pick = true
	check(run.player.health.max_health > 100.0, "permanent upgrade applied to run (vitality)")
	check(run.player.weapons.weapon_id == "spear", "selected weapon equipped")
	var rooms_done := 0
	var boss_gate_ok := true
	var seen_types := {}
	for f in 5:
		for r in 5:
			await frames(60)
			var room := run.room
			seen_types[room.type] = true
			if (run.rs.floor_i != f) or (run.rs.room_i != r): check(false, "run position f%d r%d" % [f, r])
			if r == 4:
				check(room.type == "boss" and room.boss != null, "f%d room5 is boss" % (f + 1))
				# boss gate: exit stays closed while boss lives
				run.player.global_position = Room.EXIT
				await frames(5)
				if run.rs.room_i != 4 or room.exit_open: boss_gate_ok = false
				run.player.global_position = Vector2(600, 400)
				run.player.health.god = true
			else:
				run.player.health.god = true
			# let enemies act a bit, then clear
			await frames(30)
			room.kill_all()
			await frames(3)
			if f == 4 and r == 4:
				break
			check(room.exit_open, "f%d r%d cleared -> exit opens after reward" % [f + 1, r + 1])
			run.player.global_position = Room.EXIT
			await frames(3)
			rooms_done += 1
	check(boss_gate_ok, "boss gate: exit locked while boss alive (all floors)")
	check(run.over and run.rs.floor_i == 4, "final boss defeat ends run")
	check(seen_types.has("elite") and seen_types.has("combat") and seen_types.size() >= 4, "varied room types seen: %s" % str(seen_types.keys()))
	check(game.save.shards > 100 and (game.save.stats as Dictionary).wins == 1, "victory banks shards + stats")
	check((game.save.perm as Dictionary).vitality == 2 and (game.save.unlocked as Array).has("sword"), "permanent progress kept after run")
	# ---- death resets run-only state, keeps permanent
	var before: int = game.save.shards
	game.go_hub()
	await frames(2)
	game.start_run()
	await frames(2)
	game.run.rs.shards = 40
	game.run.rs.equip("r_tyr", game.run.player)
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
		p.global_position = Vector2(600, 400)
		var e := rc.room.add_enemy(id, Vector2(700, 400))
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
		rc.jump(bi, 4)
		await frames(60)
		var boss := rc.room.boss
		rc.player.health.god = true
		Sfx.played.clear()
		var atks := 0
		await frames(400)
		check(Sfx.played.has("boss_attack"), "boss %s attacks" % boss.def_id)
		var tall := float(boss._sprite_info.get("top_h", 0.0)) > 200.0
		check(FileAccess.file_exists("res://art/bosses/%s/frames.json" % boss.def_id) and tall, "boss %s is drawn from its posed art" % boss.def_id)
		if bi == 0:   # the Warden: posed frames, and a gate slam lands where aimed and throws its ring
			check(CreatureArt.boss_pose(boss, {"walk": 6, "idle": 4})[0] in ["idle", "walk", "slam_hit", "cast", "bash", "slam_wind", "bash_wind", "cast_wind", "hurt"], "warden: picks a pose")
			check(WeaponArt._load("res://art/bosses_real/gate_warden/broken_slam_hit_0.png") != null and boss._sprite_info.h > 200.0, "warden: new posed art is drawn")
			var slam: Dictionary = (BossesData.get_def("gate_warden").phases[0].patterns as Array)[0]
			boss.state = "tele"
			boss._pending = slam
			boss._wind = 0.0
			boss.tele_dir = Vector2.RIGHT
			check(CreatureArt.boss_pose(boss, {})[0] == "slam_wind", "warden: winds up the slam")
			var shots := boss.get_parent().get_children().filter(func(n: Node) -> bool: return n is Projectile).size()
			boss._cast(rc.player)
			var after := boss.get_parent().get_children().filter(func(n: Node) -> bool: return n is Projectile).size()
			check(after - shots >= int(slam.n) and boss.get_parent().get_children().any(func(n: Node) -> bool: return n is AoeZone and n.global_position.distance_to(boss.global_position + Vector2.RIGHT * float(slam.reach)) < 1.0), "warden: the slam lands ahead and throws a ring")
			check(boss.last_t == "slam" and CreatureArt.boss_pose(boss, {})[0] == "slam_hit", "warden: strike pose after the slam")
		boss.health.take_damage(boss.health.max_health * 0.55)
		await frames(5)
		check(boss.phase >= 1, "boss %s enters phase 2" % boss.def_id)
		if bi == 0:
			var slam2: Dictionary = (BossesData.get_def("gate_warden").phases[1].patterns as Array)[0]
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
	var plan := RoomPlanner.plan(0, 9)
	rc2.rs.plan = plan
	await frames(2)
	rc2.room.hazards = [{"rect": Rect2(0, 0, 1200, 660), "dps": 10.0, "slow": 0.5, "color": Color.RED}]
	var hp0 := rc2.player.health.current
	await frames(60)
	check(rc2.player.health.current < hp0, "hazard deals damage")
	# ---- UI smoke
	game.screens.weapon_select(game.save, game.screens.close)
	game.screens.perm_tree(game.save, game.screens.close)
	game.screens.reward(["r_tyr", "w_sword_excalibur", "g_berserk_head"], RunState.new(), func(_i, _s): pass)
	game.screens.event([{"id": "heal", "label": "x"}], func(_i): pass)
	game.screens.end_screen(true, {"floor": 4, "room": 4, "kills": 1}, 5, game.screens.close)
	game.screens.pause(game.screens.close, game.screens.close, game.screens.close)
	var rsd := RunState.new()
	rsd.relics = {"ring_1": "r_tyr", "ring_2": "r_freyja", "head": "g_berserk_head", "weapon": "w_sword_excalibur"}
	game.screens.pause(game.screens.close, game.screens.close, game.screens.close, rsd)
	var icons := game.screens.find_children("*", "TextureRect", true, false).filter(func(n): return n.texture != null and n.tooltip_text != "")
	check(icons.size() == 4, "Esc shows the worn relics in their slots (%d)" % icons.size())
	var picked := []
	game.screens.reward(["r_draupnir"], rsd, func(i, sl): picked.append(sl))
	var btns := game.screens.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Replace"))
	check(btns.size() == 2, "a ring with both ring slots full asks which ring to replace")
	btns[1].pressed.emit()
	check(picked == ["ring_2"], "choosing the second ring replaces the second ring")
	game.screens.close()
	# --- the Reliquary: one relic, found in a run and enshrined in the hub, is worn into every run
	var vs := SaveService.validate({"relics_found": ["junk", "a_horus", "a_horus"], "relics_shrined": ["a_horus"], "start_relic": "w_sword_gram"})
	check(vs.relics_found == ["a_horus"] and vs.start_relic == "", "save keeps only real relics, and only an enshrined one can be worn")
	var sv := SaveService.defaults()
	sv.shards = 450
	sv.relics_found = ["w_sword_excalibur", "a_horus", "g_berserk_head"]
	check(Screens.enshrine(sv, "w_sword_excalibur") and sv.shards == 50 and sv.start_relic == "w_sword_excalibur", "enshrining a legendary costs 400 shards")
	check(not Screens.enshrine(sv, "a_horus") and sv.start_relic == "w_sword_excalibur", "can't enshrine without the shards")
	sv.shards = 0
	check(Screens.enshrine(sv, "w_sword_excalibur") and sv.shards == 0, "wearing an enshrined relic again is free")
	game.screens.reliquary(sv, game.screens.close)
	var rel := game.screens.find_children("*", "Button", true, false).filter(func(b): return b.icon != null)
	check(rel.size() == 3 and rel.filter(func(b): return not b.disabled).size() == 1, "Reliquary shows found relics; only affordable or enshrined ones can be picked")
	game.screens.close()
	var full := sv.duplicate(true)
	full.relics_found = RelicsData.all().keys()
	game.screens.reliquary(full, game.screens.close)
	await process_frame
	await process_frame
	var back := game.screens.find_children("*", "Button", true, false).filter(func(b): return b.text == "Back" and not b.is_queued_for_deletion())
	check(back.size() == 1 and game.screens.get_viewport().get_visible_rect().encloses((back[0] as Button).get_global_rect()), "with every relic found the Reliquary scrolls and Back stays on screen")
	game.screens.close()
	var rk := RunController.new()
	game.add_child(rk)
	rk.auto_pick = true
	rk.start(sv, "sword", 3)
	check(rk.rs.relics.get("weapon", "") == "w_sword_excalibur", "a new run begins wearing the enshrined relic")
	rk.pick_relic("r_tyr")
	check((sv.relics_found as Array).has("r_tyr"), "a relic picked in a run is recorded for the Reliquary")
	rk.queue_free()
	var rb := RunController.new()
	game.add_child(rb)
	rb.auto_pick = true
	rb.start(sv, "bow", 3)
	check(rb.rs.relics.is_empty(), "a sword relic isn't worn into a bow run")
	rb.queue_free()
	await process_frame
	check(not paused, "UI screens build and close cleanly")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
