extends SceneTree
## Every move of every boss, stopped in the middle: while time stands still nothing hurts him; afterwards the boss goes on.
## Run: godot --headless --fixed-fps 60 --path . -s tests/test_timestop.gd

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func _init() -> void:
	SaveService.path = "user://test_timestop_save.json"
	SaveService.reset()
	await process_frame
	var rc := RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), "mage", 4)
	var rm := rc.room
	var p := rc.player
	p.controls_enabled = false
	rm.packs.clear()
	rm.kill_all()
	rc.set_process(false)
	for i in 5: await physics_frame
	var bad: Array = []
	var still: Array = []
	var n := 0
	for id in BossesData.BOSSES:
		for n2 in rm.get_children(): if n2 is Boss or n2 is Hazard or n2 is Projectile or n2 is AoeZone or n2 is Enemy or n2 is TimeStop: n2.free()
		rm.enemies.clear()
		rm.def.boss = id
		rm.state = "hunt"
		rm._boss_wakes()
		var b := rm.boss
		b.health.max_health = 1e9
		b.health.current = 1e9
		b.set_physics_process(true)
		p.global_position = b.arena.get_center() + Vector2(110, 60)
		p.health.max_health = 1e6
		p.health.current = 1e6
		for go in 3:
			for i in 50 + 35 * go: await physics_frame      # somewhere in the middle of what it does
			var stop := TimeStop.begin(rm, 1.5)
			await physics_frame
			await physics_frame
			var life := p.health.current
			var at := b.global_position
			for i in 80: await physics_frame
			n += 1
			if p.health.current < life: bad.append("%s %d" % [id, go])
			if b.global_position != at: bad.append("%s moved" % id)
			for i in 20: await physics_frame
			if is_instance_valid(stop) or b.process_mode != Node.PROCESS_MODE_INHERIT: still.append(id)
	check(n > 80 and bad.is_empty(), "%d times in the middle of a boss's attack: nothing hurts him while time stands still %s" % [n, bad])
	check(still.is_empty(), "and every boss goes on afterwards %s" % [still])
	rc.queue_free()
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
