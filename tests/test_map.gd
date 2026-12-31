extends SceneTree
## The map of a rift, the war horse's gait, weapons in the hands of foes, and what can be won back by fighting.
var fails := 0
func check(ok: bool, what: String) -> void:
	if not ok: fails += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
func frames(n: int) -> void: for i in n: await physics_frame

func _init() -> void: _run.call_deferred()
func _run() -> void:
	SaveService.path = "user://test_map_%d.json" % OS.get_process_id()
	SaveService.reset()
	var g := Game.new()
	root.add_child(g)
	await frames(3)
	g.save["class"] = "knight"
	g.go_hub()
	await frames(3)
	check(not g.hud.map.visible, "the town has no map of a rift")
	g.start_run(0, [], 0)
	await frames(4)
	var rm := g.run.room
	var p := g.run.player
	p.health.god = true
	p.controls_enabled = false
	rm._strike_t = 1e9
	rm.packs.clear()
	rm.kill_all()
	await frames(3)
	var map := g.hud.map
	var here := rm.map.cell_of(p.global_position)
	check(map.visible and rm.fog.get_pixelv(here).a == 1.0 and map.at(p.global_position).is_equal_approx(MapView.SMALL.size * 0.5), "in a rift he stands in the middle of it")
	# floor and rock he has looked at, and nothing beyond
	var rock := 0
	var wrong := 0
	for y in rm.map.rows: for x in rm.map.w:
		var c := rm.fog.get_pixel(x, y)
		if c.g == 0.0: continue
		wrong += int((c.a > 0.0) != (rm.map.grid[y * rm.map.w + x] == 1))
		rock += int(c.a == 0.0)
	check(wrong == 0 and rock > 0, "it knows floor from rock where he has looked (%d cells of rock)" % rock)
	var far := Vector2i(rm.map.w - 3 if here.x < rm.map.w / 2 else 3, here.y)
	check(rm.fog.get_pixelv(far).g == 0.0, "and nothing of what he has not seen")
	# what is on it
	var sorts := func() -> Array: return map.marks().map(func(m): return m[1])
	check((sorts.call() as Array).count("tree") == 1, "the Burning Tree from the start")
	check(not (sorts.call() as Array).has("gate"), "the way down only once he has seen it")
	for t in rm.things: if t.has("way"): p.global_position = t.pos + Vector2(90, 0)
	rm._look_around()
	await frames(2)
	check((sorts.call() as Array).has("gate"), "then it stands there")
	var e := rm.add_enemy("cursed_sentinel", p.global_position + Vector2(200, 0), "champion")
	e.asleep = false
	check((sorts.call() as Array).has("foe") == e.elite, "and an elite that is after him")
	# all of it, at the press of a key
	for on in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_M
		ev.pressed = true
		Input.parse_input_event(ev)
		await process_frame
		await process_frame
		check(map.large == on, "M %s it" % ["opens" if on else "closes"])
		if on:
			var all := map.part()
			check(all.grow(0.01).encloses(Rect2(0, 0, rm.map.w, rm.map.rows)) and Rect2(Vector2.ZERO, MapView.LARGE.size).has_point(map.at(p.global_position)), "the whole floor, and him on it")
		ev = ev.duplicate()
		ev.pressed = false
		Input.parse_input_event(ev)
		await process_frame
	# the horse
	p.skills.bar.assign(["iron_charge"])
	p.skills.refresh()
	for s in [[800.0, "Run"], [300.0, "Trot"], [90.0, "Walk"], [0.0, "Idle"]]:
		p.velocity = Vector2(s[0], 0)
		var was := p.skills._hoof
		p.skills._trot(0.1)
		var step: float = (p.skills._hoof - was) * float(p.skills._gait[1]) * SkillRunner.HORSE_H
		check(p.skills._gait[0] == s[1] and (s[0] == 0.0 or is_equal_approx(step, s[0] * 0.1)), "at %d px a second it goes: %s, no hoof slides" % s)
	var horse := (load("res://art/models/horse.glb") as PackedScene).instantiate()
	var anim: AnimationPlayer = horse.find_children("*", "AnimationPlayer", true, false)[0]
	check(SkillRunner.GAITS.all(func(q): return anim.has_animation(q[0]) and anim.get_animation(q[0]).loop_mode != Animation.LOOP_NONE) and anim.has_animation("Idle"), "and it has learned all of them")
	horse.free()
	# foes hold what they are painted with
	var pp := Puppets.one(rm)
	for id in Puppets.ARMED:
		var foe := rm.add_enemy(id, p.global_position + Vector2(300, 0)) if EnemiesData.ENEMIES.has(id) else null
		if foe == null or not Puppets.has(id): continue
		var b := pp.body(foe, id)
		if b.is_empty(): continue
		pp.skin(b, foe)
		check(b.get("own", false) or (b.held as Array).size() == 1, "%s has a %s in its hand" % [id, Puppets.ARMED[id]])
	# fighting heals, but not without end
	rm.kill_all()
	rm.set_process(false)
	rm.set_physics_process(false)
	p.legend.wear({})
	p.health.god = false
	p.health.max_health = 1000.0
	p.health.heal_scale = 1.5
	p.health.current = 100.0
	await frames(150)
	for i in 120:
		for k in 20: p.health.win(50.0)
		await physics_frame
	check(absf(p.health.current - 100.0 - 1000.0 * Health.WON * 3.5) < 12.0, "whatever strikes and kills give back: %.1f%% of his life a second at most (%.0f in two, and what was saved up)" % [Health.WON * 100.0, p.health.current - 100.0])
	g.queue_free()
	await frames(2)
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails else 0)
