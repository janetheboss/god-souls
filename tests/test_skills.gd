extends SceneTree
## All 42 skills cast at real foes in a real rift: each does what it says, costs its Power, gives none back, never ends inside
## rock and survives a change of floor. Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_skills.gd

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func _init() -> void:
	SaveService.path = "user://test_skills_save.json"
	SaveService.reset()
	await process_frame
	var ids := {}
	for w in WeaponsData.ORDER:
		var all := SkillsData.of(w)
		check(all.size() == 6, "%s has six skills" % w)
		var gems := {"c": 1}
		check(SkillsData.known(w, gems) == [all[0].id], "%s: the first is known from the start" % w)
		for i in range(1, 6): gems["a%d_3" % i] = 1
		check(SkillsData.known(w, gems).size() == 6 and SkillsData.bar(w, gems, [all[4].id, "bogus", all[1].id]).slice(0, 2) == [all[4].id, all[1].id], "%s: notable gems teach the others, and he picks four" % w)
		var rc := RunController.new()
		root.add_child(rc)
		rc.auto_pick = true
		rc.start(SaveService.defaults(), w, 4)
		var rm := rc.room
		var p := rc.player
		p.controls_enabled = false
		p.health.god = true
		p.weapons.rng.seed = 1
		rm.packs.clear()
		rm.kill_all()
		rm._strike_t = 99999.0
		for s in all:
			ids[s.id] = true
			var mid := rm.map.pos_of(rm.map.arena.get_center())
			p.global_position = mid + Vector2(-150, 0)
			p.skills.clear()
			p.skills.cd.clear()
			p.skills.gems = gems
			p.skills.bar.assign([s.id])
			p.weapons.power = s.cost as float
			p.weapons.anim = 0.0
			var foes: Array[Enemy] = []
			var near: bool = s.shape in ["whirl", "nova", "orbit", "cry"] or (s.shape == "blink" and (s.dist as float) < 0.0)
			for i in 6:
				var e := rm.add_enemy("cursed_sentinel", (p.global_position if near else mid) + Vector2.from_angle(TAU * i / 6.0) * (70.0 if near else 46.0))
				e.health.max_health = 1e7
				e.health.current = 1e7
				e.def = e.def.duplicate()
				e.def["speed"] = 0.0
				e.cd = 9999.0
				foes.append(e)
			await frames(2)
			var before := p.weapons._m("damage") + p.weapons._m("crit") + p.weapons._m("attack_speed") + p.weapons._m("armor")
			var away := foes.map(func(e): return e.global_position.distance_to(p.global_position))
			var done := p.skills.cast(0, Vector2(150, 0))
			var paid := p.weapons.power < 1.0
			var again := p.skills.cast(0, Vector2(150, 0))
			var lent := p.weapons._m("damage") + p.weapons._m("crit") + p.weapons._m("attack_speed") + p.weapons._m("armor") > before
			var most_power := 0.0
			for i in int(((s.get("dur", 0.0) as float) + 1.2) * 60.0):
				await physics_frame
				most_power = maxf(most_power, p.weapons.power)
			var hit := foes.filter(func(e): return e.health.current < 1e7).size()
			var ok := done and paid and not again
			if s.shape == "cry":
				ok = ok and lent and is_equal_approx(before, p.weapons._m("damage") + p.weapons._m("crit") + p.weapons._m("attack_speed") + p.weapons._m("armor"))
			else:
				ok = ok and hit >= (1 if s.get("seek", false) else 2)
			if s.shape == "pull":
				ok = ok and foes.all(func(e): return e.global_position.distance_to(p.global_position) < 130.0)
			var rock := rm.solid_at(p.global_position) or foes.any(func(e): return rm.solid_at(e.global_position))
			check(ok and not rock and not p.flying() and p.collision_layer == 1 and not p.health.invulnerable, "%s: %s hits %d of 6%s" % [w, s.name, hit, "" if ok else " (cast %s paid %s twice %s rock %s)" % [done, paid, again, rock]])
			check(most_power <= WeaponController.POWER_REGEN * ((s.get("dur", 0.0) as float) + 1.3) + 0.5, "%s gives no Power back" % s.name)
			for e in foes:
				if is_instance_valid(e): e.queue_free()
			rm.enemies.clear()
			for n in rm.get_children():
				if n is Projectile or n is SkillField: n.queue_free()
			await frames(2)
		# a floor change with everything running
		for shape in ["orbit", "cry", "field", "sentry", "rain", "leap", "whirl"]:
			for s in all:
				if s.shape == shape:
					p.skills.cd.clear()
					p.weapons.power = 100.0
					p.skills.bar.assign([s.id])
					p.skills.cast(0, Vector2(120, 0))
		rc.jump(2)
		await frames(30)
		check(p.get_parent() == rc.room and p.skills._orbit.is_empty() and p.skills._cry.is_empty() and rc.room.get_children().filter(func(n): return n is SkillField).is_empty() and is_equal_approx(p.mods.total("damage"), 0.0), "%s: nothing of his skills is left on a new floor" % w)
		# against a wall
		var rng := RandomNumberGenerator.new()
		rng.seed = 9
		var bad := 0
		for s in all:
			if s.shape in ["leap", "rush", "blink"]:
				for i in 10:
					p.global_position = rc.room.map.pos_of(rc.room.map.spots(rng, 6.0, 8)[i % 8])
					p.skills.cd.clear()
					p.weapons.power = 100.0
					p.skills.bar.assign([s.id])
					p.skills.cast(0, Vector2.from_angle(rng.randf() * TAU) * 400.0)
					await frames(26)
					if rc.room.solid_at(p.global_position): bad += 1
		check(bad == 0, "%s: leaps and steps never end in rock (%d)" % [w, bad])
		# Power comes from blows
		p.weapons.power = 0.0
		var d := rc.room.add_enemy("cursed_sentinel", p.global_position + Vector2(50, 0))
		d.health.max_health = 1e7; d.health.current = 1e7
		d.stun_t = 99.0
		for i in 180:
			p.weapons.press_primary(d.global_position - p.global_position)
			rc.streak = 0   # Slaughter pays Power too: here only the blows count
			await physics_frame
		check(p.weapons.power > 22.0 and p.weapons.power < 75.0, "%s: three seconds of blows give %.0f Power" % [w, p.weapons.power])
		rc.queue_free()
		await frames(2)
	check(ids.size() == 42, "42 different skills")
	check(ids.keys().all(func(i): return FileAccess.file_exists("res://art/icons/skills/%s.png" % i)), "each has its icon")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
