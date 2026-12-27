extends SceneTree
## Whom a hero has called up goes with him from floor to floor of a run, with the time and the life they have left, and nowhere else.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_follow.gd

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func frames(n: int) -> void:
	for i in n: await physics_frame

func _init() -> void:
	SaveService.path = "user://test_follow_save.json"
	SaveService.reset()
	await process_frame
	for cls in ClassData.ORDER:
		var rc := RunController.new()
		root.add_child(rc)
		rc.auto_pick = true
		rc.start(SaveService.defaults(), cls, 5, 20)
		var p := rc.player
		p.health.god = true
		var calls := SkillsData.of(cls).filter(func(s): return s.shape in ["hunt", "sentry"]).map(func(s): return s.id)
		check(not calls.is_empty(), "%s can call somebody (%s)" % [cls, ", ".join(calls)])
		for floor_ in 2:
			rc.room.packs.clear()
			rc.room.kill_all()
			rc.room._strike_t = 9999.0
			if floor_ == 0:
				for id in calls:
					p.skills.bar[0] = id
					p.skills.cd.clear()
					p.weapons.power = 100.0
					p.skills.cast(0, Vector2(80, 0))
					await frames(20)
				await frames(60)
				if not p.helpers.allies.is_empty(): p.helpers.allies[0].health.current *= 0.4
			var kinds := p.helpers.allies.map(func(a): return a.kind)
			var left := p.helpers.allies.map(func(a): return a.life)
			var share := p.helpers.allies.map(func(a): return snappedf(a.health.current / a.health.max_health, 0.01))
			var towers := p.skills.sentries()
			var bands := p.skills._bands.keys()
			var lent := p.mods._layers.keys().filter(func(k): return k.begins_with("band_"))
			var old := rc.room
			rc._advance()
			var again := p.helpers.allies
			check(rc.room != old and kinds.size() + towers > 0 and again.map(func(a): return a.kind) == kinds and p.skills.sentries() == towers and range(kinds.size()).all(func(i): return is_equal_approx(again[i].life, left[i]) and absf(again[i].health.current / again[i].health.max_health - share[i]) < 0.02),
				"%s, floor %d: they come along, with what they have left (%s, %d turrets)" % [cls, floor_ + 2, ", ".join(kinds), towers])
			check(p.skills._bands.keys() == bands and p.mods._layers.keys().filter(func(k): return k.begins_with("band_")) == lent and again.all(func(a): return a.get_parent() == rc.room), "%s, floor %d: and they are still his spell's" % [cls, floor_ + 2])
			await frames(30)
			check(again.all(func(a): return is_instance_valid(a) and a.global_position.distance_to(p.global_position) < 500.0), "%s, floor %d: beside him" % [cls, floor_ + 2])
		rc.queue_free()
		await frames(2)
	# not into the lobby
	var g := Game.new()
	root.add_child(g)
	await process_frame
	g.go_hub()
	g.save["class"] = "hunter"
	g.start_run()
	await frames(3)
	g.run.player.helpers.call_ally("hound", 90.0)
	g.go_hub()
	await frames(3)
	check(g.hub.player.helpers.allies.is_empty(), "in the lobby he stands alone")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
