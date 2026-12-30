extends SceneTree
## Space casts the dash of the class: with its enhancement, what items say of a dash, and the run after it; always, even with an empty orb; and old bars make room for it.

var fails := 0
func check(ok: bool, what: String) -> void:
	if not ok: fails += 1
	print("%s  %s" % ["ok  " if ok else "FAIL", what])

func frames(n: int) -> void:
	for i in n: await physics_frame

func space(on: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_SPACE
	ev.pressed = on
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _init() -> void: _run.call_deferred()

func _run() -> void:
	SaveService.path = "user://test_dash_save.json"
	InputSetup.ensure()
	# an old bar with the dash on it: only that place changes, and what was learned stays
	for cls in ClassData.ORDER:
		var dash: String = SkillsData.DASH[cls]
		check(SkillsData.spell(cls, dash).get("tag", "") == "move" and not (ClassData.get_def(cls).bar as Array).has(dash), "%s: a movement spell, and not on the bar he begins with" % cls)
		var three := SkillsData.of(cls).map(func(s: Dictionary) -> String: return s.id).filter(func(s: String) -> bool: return s != dash).slice(-3)
		var kept := GemData.clean(cls, {"bar": [three[0], dash, three[1], three[2]], "own": {dash + ":2": 1}, "pick": {dash: 2}})
		check(kept.bar[0] == three[0] and kept.bar[2] == three[1] and kept.bar[3] == three[2] and kept.bar[1] != dash and kept.bar.count(kept.bar[1]) == 1 and kept.pick == {dash: 2}, "%s: an old bar keeps its other three %s" % [cls, kept.bar])
		var save := SaveService.defaults()
		GemData.lay(save, cls, dash, 0)
		check(not GemData.of(save, cls).bar.has(dash), "%s: it cannot be laid on the bar" % cls)
	var rc := RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), "monk", 4)
	var p := rc.player
	var rm := rc.room
	await frames(3)
	rm.packs.clear()
	rm.kill_all()
	rm._strike_t = 9999.0
	p.health.god = true
	var mid := rm.map.pos_of(rm.map.arena.get_center())
	var told := []
	p.acted.connect(func(what: String, i: int, aim: Vector2) -> void: told.append([what, i, aim]))
	for cls in ClassData.ORDER:
		var dash: String = SkillsData.DASH[cls]
		for k in [-1, 0, 1, 2, 3]:
			var tree := GemData.fresh(cls)
			if k >= 0:
				tree.own["%s:%d" % [dash, k]] = 1
				tree.pick[dash] = k
			p.equip(cls, tree)
			p.skills.cd.clear()
			p.skills.clear()
			p._land()
			p._sprint = 0.0
			p.mover.clear()
			p.global_position = mid
			p.velocity = Vector2.ZERO
			p.weapons.power = 0.0
			p.health._iframes = 0.0
			await frames(30)
			p.weapons.power = 0.0
			var cast_ := []
			var note := func(s: Dictionary) -> void: cast_.append(s)
			var dashed := [0]
			var count := func() -> void: dashed[0] += 1
			p.skills.cast_done.connect(note)
			p.dashed.connect(count)
			told.clear()
			var from := p.global_position
			space(true)
			await frames(3)
			space(false)
			var safe: bool = p.health._iframes > 0.0 or p.health.invulnerable
			var runs := p._sprint > 0.0
			await frames(40)
			p.skills.cast_done.disconnect(note)
			p.dashed.disconnect(count)
			var want := SkillsData.with_rune(SkillsData.spell(cls, dash), k)
			var got: Dictionary = cast_[0] if not cast_.is_empty() else {}
			check(cast_.size() == 1 and got.get("id", "") == dash and got.shape == want.shape and got.has("leaves") == want.has("leaves") and got.has("trail") == want.has("trail") and got.has("also") == want.has("also"), "%s, enhancement %d: Space casts %s as it is enhanced, with an empty orb too" % [cls, k, dash])
			check(dashed[0] == 1 and told.size() == 1 and told[0][0] == "cast" and told[0][1] == SkillsData.BAR, "  it counts as a dash, and the others are told")
			check(safe and runs and p.global_position.distance_to(from) > 60.0, "  nothing hurts him, he moves (%d px) and runs on" % p.global_position.distance_to(from))
			if k == 0:      # another's hero does it too
				p.skills.clear()
				p._land()
				p.global_position = mid
				p.weapons.power = 100.0
				var there := p.global_position
				p.again("cast", SkillsData.BAR, told[0][2])
				await frames(30)
				check(p.global_position.distance_to(there) > 60.0, "  and is seen to do it by the others")
	# what items say of a dash
	p.equip("monk")
	p.skills.clear()
	p.skills.cd.clear()
	var d := SkillsData.BAR
	var plain := p.skills.cooldown(d)
	var other := p.skills.cooldown(0)
	p.mods.set_layer("x", {"dash_cd": 0.5, "dash_charges": 1.0, "dash_dist": 0.5})
	check(is_equal_approx(p.skills.cooldown(d), plain * 0.5) and is_equal_approx(p.skills.cooldown(0), other) and p.skills.most(d) == 2 and p.skills.most(0) == 1, "dash cooldown and charges change the dash and nothing else")
	p._land()
	p.global_position = mid
	var at := p.global_position
	p.try_dash(Vector2.RIGHT)
	await frames(20)
	var long := p.global_position.distance_to(at)
	check(p.try_dash(Vector2.LEFT) and not p.skills.missing(d) == "", "two charges, then it must recharge")
	await frames(20)
	p.mods.set_layer("x", {})
	p.skills.cd.clear()
	p.global_position = mid
	p.try_dash(Vector2.RIGHT)
	await frames(20)
	check(long > p.global_position.distance_to(at) * 1.3, "dash distance carries him farther (%d, before %d)" % [long, p.global_position.distance_to(at)])
	# an empty orb: he gets away, but strikes no harder than he has paid for
	await frames(20)
	var struck := []
	for full in [1.0, 0.5, 0.0]:
		p.skills.clear()
		p.skills.cd.clear()
		p.global_position = mid
		var e := rm.add_enemy("cursed_sentinel", mid + Vector2(150, 0))
		e.health.max_health = 1e7
		e.health.current = 1e7
		e.set_physics_process(false)
		p.mods.set_layer("x", {"crit": -1.0})
		p.weapons.power = p.skills.cost(d) * full
		p.try_dash(Vector2.RIGHT)
		await frames(20)
		struck.append(1e7 - e.health.current)
		rm.enemies.erase(e)
		e.queue_free()
		await frames(20)
	p.mods.set_layer("x", {})
	check(struck[0] > 0.0 and absf(struck[1] / struck[0] - 0.5) < 0.05 and struck[2] <= 1.0, "half the Power, half the damage; none, none %s" % [struck])
	# the druid stays the beast he is
	p.equip("druid")
	p.skills.change("wolf")
	p.skills.cd.clear()
	check(p.try_dash(Vector2.RIGHT) and p.skills.form == "wolf", "as a wolf he dashes as a wolf")
	await frames(20)
	p.skills.change("")
	p.skills.cd.clear()
	check(p.try_dash(Vector2.LEFT) and p.skills.form == "bear", "as a man he turns into the bear")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails else 0)
