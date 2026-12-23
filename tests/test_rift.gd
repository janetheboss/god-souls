extends SceneTree
## Rifts: walls hold, packs find their way, elites' powers work, items grow, levels climb, old saves convert once, and the
## numbers stay sane from level 1 to 150. Run: godot --headless --path . --script res://tests/test_rift.gd

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func _run(theme: int, level: int = 0, weapon: String = "sword") -> RunController:
	var rc := RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), weapon, 11, level)
	rc.jump(theme)
	rc.player.controls_enabled = false
	return rc

func _init() -> void:
	SaveService.path = "user://test_rift_save.json"
	SaveService.reset()
	await process_frame
	await _walls()
	await _packs()
	await _powers()
	_items()
	_saves()
	_balance()
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

func _walls() -> void:
	for theme in [0, 1, 2]:
		var rc := _run(theme)
		var rm := rc.room
		rm.packs.clear()
		var p := rc.player
		p.health.god = true
		p.mods.add("dash_dist", 0.8)
		var bad := 0
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		for i in 25:   # dash at walls from random floor cells: never ends inside rock
			p.global_position = rm.map.pos_of(rm.map.spots(rng, 5.0, 12)[i % 12])
			for k in 3:
				p.dash_cooldown_left = 0.0
				p.try_dash(Vector2.from_angle(rng.randf() * TAU))
				await frames(18)
				if rm.solid_at(p.global_position): bad += 1
		check(bad == 0, "theme %d: 75 dashes, none ends in rock (%d)" % [theme, bad])
		var d := rm.map.world_rect(rm.map.door)
		var side := signf(rm.arena_rect().get_center().x - d.get_center().x)
		p.global_position = d.get_center() - Vector2(side * 70.0, 0)
		p.dash_cooldown_left = 0.0
		p.try_dash(Vector2(side, 0))
		await frames(20)
		check((p.global_position.x - d.get_center().x) * side < 0.0, "theme %d: the seal stops a dash" % theme)
		rc.queue_free()
		await frames(1)

func _packs() -> void:
	var rc := _run(2)
	var rm := rc.room
	var p := rc.player
	p.health.god = true
	var elite := rm.packs.filter(func(k): return (k.foes[0] as Dictionary).kind != "")
	check(elite.size() == RiftData.ELITE_PACKS, "%d elite packs on a floor" % elite.size())
	check(elite.all(func(k): return not ((k.foes[0] as Dictionary).powers as Array).is_empty()), "every elite has a power")
	var alive := rm.enemies.size()
	check(alive < 45, "only packs near the hero exist (%d foes)" % alive)
	rm.packs.clear()
	rm.kill_all()
	# a foe round the corner comes: put it 9 steps away without a clear line
	var from := p.global_position
	var flow := rm.map.flow_from(rm.map.cell_of(from), 22)
	var at := Vector2.ZERO
	for i in flow.size():
		var q := rm.map.pos_of(Vector2i(i % rm.map.w, i / rm.map.w))
		if flow[i] >= 10 and not rm.map.clear_line(from, q):
			at = q
			break
	check(at != Vector2.ZERO, "found a place round a corner")
	var e := rm.add_enemy("throne_guard", at)
	rm._strike_t = 999.0
	var got := false
	for i in 900:
		await physics_frame
		if e.global_position.distance_to(from) < 90.0:
			got = true
			break
	check(got, "a foe finds its way round the corner")
	e.queue_free()
	rm.enemies.clear()
	var hidden := Projectile.spawn(rm, from, Vector2(-1400, 0), 1.0, Color.RED, true)
	await frames(90)
	check(not is_instance_valid(hidden), "shots stop at rock")
	rc.queue_free()
	await frames(1)

func _powers() -> void:
	var rc := _run(0, 40)
	var rm := rc.room
	rm.packs.clear()
	rm.kill_all()
	rm._strike_t = 9999.0
	var p := rc.player
	for pw in AffixData.POWERS:
		p.health.reset()
		p.reset_for_run()
		p.global_position = rm.map.pos_of(rm.map.arena.get_center())
		var e := rm.add_enemy("cursed_sentinel", p.global_position + Vector2(230, 0), "leader", [pw])
		e.cd = 999.0
		if pw != "swift" and pw != "molten": e.def = e.def.duplicate(); e.def["speed"] = 0.0
		for k in e.kit._cd: e.kit._cd[k] = 0.05
		var ok := false
		var hp0 := e.health.current
		if pw == "swift": ok = (e.def.speed as float) > (EnemiesData.get_def("cursed_sentinel").speed as float)
		for i in 260:
			await physics_frame
			match pw:
				"molten", "frozen", "mortar", "blighted": ok = ok or p.health.current < p.health.max_health or (pw == "molten" and rm.get_children().any(func(n): return n is AoeZone))
				"arcane": ok = ok or rm.get_children().any(func(n): return n is Projectile and n.hostile)
				"vortex": ok = ok or p.global_position.distance_to(e.global_position) < 120.0
				"jailer": ok = ok or p.root_t > 0.0
				"teleporter": ok = ok or p.global_position.distance_to(e.global_position) < 140.0
				"shielding":
					if e.kit.shield > 0.0 and not ok:
						e.take_hit(50.0, p.global_position)
						ok = e.health.current == hp0
				"electrified":
					e.take_hit(0.01, p.global_position)
					ok = ok or rm.get_children().any(func(n): return n is Projectile and n.hostile)
				"vampiric":
					if i == 5:
						e.health.take_damage(e.health.max_health * 0.5)
						hp0 = e.health.current
						p.hurt(3.0, e.global_position)
					ok = ok or (i > 5 and e.health.current > hp0)
			if ok: break
		check(ok, "elite power %s works" % pw)
		rm.kill_all()
		for n in rm.get_children():
			if n is AoeZone or n is Projectile: n.queue_free()
		await frames(2)
	rc.jump(0, true)
	await frames(10)
	check(rc.room.boss != null and rc.room.boss.kit != null and rc.room.boss.kit.powers.size() == RiftData.boss_powers(40), "an enhanced boss carries powers of its own")
	rc.queue_free()
	await frames(1)

func _items() -> void:
	check(is_equal_approx(RiftData.item_mods("w_sword_excalibur", 100).damage as float, 0.24) and is_equal_approx(RiftData.item_mods("w_sword_excalibur", 0).damage as float, 0.12), "a level 100 item is twice as strong")
	check(is_equal_approx(RiftData.item_mods("g_cyber_legs", 150).dash_charges as float, 1.0), "counts do not grow")
	var rs := RunState.new()
	var pl := Player.new()
	root.add_child(pl)
	check(rs.equip("r_tyr", pl, "", 5) and not rs.equip("r_tyr", pl, "", 5) and rs.equip("r_tyr", pl, "", 9) and rs.levels.r_tyr == 9 and rs.relics.size() == 1, "found again at a higher level, an item improves")
	pl.queue_free()

func _saves() -> void:
	var old := {"version": 1, "shards": 26, "perm": {"vitality": 2}, "tree": {"sword": ["sword_0_0", "sword_1_1"]}, "relics_found": ["g_cyber_ring", "junk", "w_sword_gram"],
		"relics_shrined": ["w_sword_gram"], "start_relic": "w_sword_gram", "selected_weapon": "sword"}
	var f := FileAccess.open(SaveService.path, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var a := SaveService.load_data()
	check(a.shards == 26 + 40 + 64 + 50 + 120, "shards spent on the old skills come back (%d)" % a.shards)
	check(a.items == {"g_cyber_ring": 0, "w_sword_gram": 0} and a.worn == {"sword": {"weapon": "w_sword_gram"}}, "old relics become owned items, the shrined one is worn")
	var b := SaveService.load_data()
	check(b.shards == a.shards and b.worn == a.worn and int(JSON.parse_string(FileAccess.get_file_as_string(SaveService.path)).version) == 2, "the conversion happens once")
	var c := SaveService.validate({"version": 2, "rift_best": 999, "keystones": -4, "items": {"r_tyr": 900, "nope": 1}, "worn": {"sword": {"ring_1": "r_tyr", "ring_2": "r_tyr", "head": "r_tyr", "amulet": "a_horus"}}})
	check(c.rift_best == 150 and c.keystones == 0 and c.items == {"r_tyr": 150} and c.worn == {"sword": {"ring_1": "r_tyr"}}, "a broken save is cleaned")
	var g := Game.new()
	root.add_child(g)
	g.save = SaveService.defaults()
	g.go_hub()
	g.start_run(1)
	check(g.run == null, "no enhanced rift without a keystone")
	g.save.keystones = 1
	g.start_run(40)
	check(g.run.rs.level == 1 and g.save.keystones == 0, "the first enhanced rift is level 1 whatever is asked, and takes the keystone")
	g._on_run_finished(true, {"victory": true, "floor": 2, "level": 1, "kills": 0, "shards": 10, "weapon": "sword", "found": []})
	check(g.save.rift_best == 1 and g.save.keystones == 1, "closing level 1 opens level 2 and returns the keystone")
	g.go_hub()
	g.start_run(2)
	check(g.run.rs.level == 2, "level 2 can be entered")
	g._on_run_finished(false, {"victory": false, "floor": 0, "level": 2, "kills": 0, "shards": 10, "weapon": "sword", "found": []})
	check(g.save.rift_best == 1 and g.save.keystones == 0, "falling spends the keystone and opens nothing")
	g.queue_free()

## What a hero can deal and take against the curve: a full web and the best stat items at the rift's level.
func _balance() -> void:
	var best := {}
	for lv in [1, 10, 50, 100, 150]:
		var share := clampf(lv / 100.0, 0.05, 1.0)   # how far his web has come by then
		var m := Modifiers.new()
		var web := {}
		for id in GemData.web("sword"): web[id] = GemData.MAX_RANK
		var gm := GemData.mods_for(web, "sword")
		for k in gm: m.add(k, (gm[k] as float) * share)
		for id in ["g_berserk_head", "g_berserk_torso", "g_berserk_arml", "g_berserk_armr", "g_berserk_pants", "g_berserk_legs", "r_draupnir", "r_nibelung", "a_brisingamen", "w_sword_excalibur"]:
			m.add_all(RiftData.item_mods(id, lv))
		m.add_all(RelicsData.set_mods({"head": "g_berserk_head", "torso": "g_berserk_torso", "arm_l": "g_berserk_arml", "arm_r": "g_berserk_armr", "pants": "g_berserk_pants", "legs": "g_berserk_legs"}))
		var w := WeaponsData.get_def("sword")
		var dps := (w.damage as float) * 1.27 / (w.cooldown as float) * (1.0 + m.total("damage")) * (1.0 + m.total("attack_speed")) * (1.0 + m.total("crit"))
		var hp := 100.0 * (1.0 + m.total("max_health"))
		var foe := 110.0 * RiftData.hp_mult(lv, 1) / dps
		var boss := RiftData.BOSS_HP * RiftData.hp_mult(lv, 2) / dps
		var blow := 12.0 * RiftData.dmg_mult(lv, 1) * (1.0 - minf(m.total("armor"), 0.6))
		print("  level %3d: foe %.1f s, boss %.0f s, a plain blow takes %.0f%% of his health (dps %.0f, health %.0f, armour %.0f%%)" % [lv, foe, boss, 100.0 * blow / hp, dps, hp, m.total("armor") * 100.0])
		best[lv] = [foe, boss, blow / hp]
	check((best[1][0] as float) < 3.0 and (best[150][0] as float) < 20.0, "a common foe never becomes a wall")
	check((best[150][1] as float) > (best[1][1] as float) * 2.0 and (best[150][1] as float) < 900.0, "a level 150 boss is far harder and still can be slain")
	check((best[150][2] as float) < 0.5 and (best[150][2] as float) > (best[1][2] as float), "blows hurt more at 150 but never kill at once")
	var up := true
	for lv in range(1, 150):
		up = up and RiftData.hp_mult(lv + 1, 0) > RiftData.hp_mult(lv, 0) and RiftData.dmg_mult(lv + 1, 0) > RiftData.dmg_mult(lv, 0)
	check(up and RiftData.hp_mult(1, 0) > 1.2, "every level is harder than the last, and level 1 than the dungeon")
