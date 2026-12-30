extends SceneTree
## An honest guardian fight with each of the best builds, every spell and item at work: the Referee says nothing, and the rift stands on the scoreboard. -- <class>
const BOT := preload("res://tests/bot.gd")
var fails := 0
func check(ok: bool, what: String) -> void:
	if not ok: fails += 1
	print("%s  %s" % ["ok  " if ok else "FAIL", what])

func _init() -> void: _run.call_deferred()
func _run() -> void:
	var cls: String = OS.get_cmdline_user_args()[0]
	SaveService.path = "user://test_fair_%s.sav" % cls
	SaveService.reset()
	var g := Game.new()
	root.add_child(g)
	await process_frame
	var level := 70
	for id in OutfitsData.ALL[cls]:
		if g.run != null: g.shared.done()
		var o: Dictionary = OutfitsData.ALL[cls][id]
		var b := OutfitsData.build(cls, id)
		g.save["class"] = cls
		g.save.items = (b[0].items as Dictionary).duplicate(true)
		g.save.worn[cls] = (b[1].worn as Dictionary).duplicate()
		g.save.cube.on[cls] = (b[1].cube as Dictionary).duplicate()
		for x in o.cube: g.save.cube.own[x] = 1
		g.save.gems[cls] = GemData.filled(cls, 1.0)
		g.save.gems[cls].bar = (o.bar as Array).duplicate()
		for s in o.runes: g.save.gems[cls].pick[s] = o.runes[s]
		level += 1
		g.save.keystones = 9
		g.save.rift_best = 100
		g.go_hub()
		await process_frame
		g.start_run(level)
		for i in 5: await process_frame
		var run := g.run
		var p := run.player
		var rm := run.room
		rm.packs.clear()
		rm.kill_all()
		p.controls_enabled = false
		rm.fill_bar()
		var sec := 0.0
		while sec < 150.0 and not run.rs.won and run.referee.why == "":
			await physics_frame
			sec += 1.0 / 60.0
			if not is_instance_valid(rm.boss): continue
			if not p.health.is_dead(): p.health.heal(p.health.max_health * 0.02)
			var to := WeaponController.center_of(rm.boss) - p.global_position
			p.facing = to.normalized()
			p.velocity = to.normalized() * p.move_speed() if to.length() > (260.0 if p.weapons.def.kind == "projectile" else 95.0) else Vector2.ZERO
			BOT.cast(p, to)
			BOT.dash(p, to)
			p.weapons.press_primary(to)
		check(run.rs.won and run.referee.why == "", "%s %s: the guardian fell after %.0f s, nothing said %s" % [cls, id, sec, run.referee.why])
		check(Ladder.best(g.save, cls, level) > 0.0, "and it stands on the scoreboard")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails else 0)
