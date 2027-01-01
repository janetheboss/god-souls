extends SceneTree
## Auto aim: a class played with a gamepad and no right stick. Wherever the foe stands, his arm and every spell of his that strikes finds it: a runner is led, a sleeper
## is found, one out of a blade's reach is run up to; he stays with the one he has, and the right stick chooses another.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_aim.gd -- <class>        (without one: all five)

var fails := 0
var rc: RunController
var rm: Room
var p: Player
var mid: Vector2

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func frames(n: int) -> void:
	for i in n: await physics_frame

func stick(ax: JoyAxis, v: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = ax
	ev.axis_value = v
	Input.parse_input_event(ev)

func press(a: String, on: bool) -> void:
	if on: Input.action_press(a)
	else: Input.action_release(a)

func _init() -> void:
	var one := OS.get_cmdline_user_args()
	SaveService.path = "user://test_aim_%s_save.json" % ("all" if one.is_empty() else one[0])
	SaveService.reset()
	await process_frame
	InputSetup.ensure()
	for cls in ([one[0]] if not one.is_empty() else ClassData.ORDER): await _class(cls)
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

func foe(at: Vector2) -> Enemy:
	var e := rm.add_enemy("cursed_sentinel", rm._free(at))
	e.health.max_health = 1e7
	e.health.current = 1e7
	e.def = e.def.duplicate()
	e.def["speed"] = 0.0
	e.asleep = false
	e.cd = 9999.0
	return e

func clean() -> void:
	for a in ["attack", "skill_1", "skill_2", "skill_3", "skill_4"]: press(a, false)
	for ax in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]: stick(ax, 0.0)
	p.skills.clear()
	p.helpers.clear_all()
	for e in rm.enemies: if is_instance_valid(e): e.queue_free()
	rm.enemies.clear()
	for n in rm.get_children(): if n is Projectile or n is SkillField or n is Ally: n.queue_free()
	await frames(3)
	p.global_position = mid
	p.velocity = Vector2.ZERO
	p.facing = Vector2.RIGHT
	p.weapons.power = 100.0
	p.skills.cd.clear()
	InputSetup.pad = true

func hurt(e: Enemy) -> float: return 1e7 - e.health.current

func _class(cls: String) -> void:
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	var save := SaveService.defaults()
	save.worn[cls] = {}
	rc.start(save, cls, 4)
	rm = rc.room
	p = rc.player
	p.health.god = true
	rc.dropped = 99
	rm.packs.clear()
	rm.kill_all()
	rm._strike_t = 99999.0
	mid = rm.map.pos_of(rm.map.arena.get_center())
	var far: bool = p.weapons.def.kind == "projectile"
	# his arm: the foe stands behind him, out of a blade's reach
	for off in [Vector2(-230, -60), Vector2(60, 210), Vector2(-90, -190)]:
		await clean()
		var e := foe(mid + off)
		await frames(3)
		press("attack", true)
		await frames(100)
		check(p.aimed == e and hurt(e) > 0.0, "%s: his arm finds a foe at %s, whichever way he looked" % [cls, off])
		check(far == (p.global_position.distance_to(mid) < 40.0), "%s: %s" % [cls, "and he shoots from where he stands" if far else "he runs the last steps up to it (%d px)" % p.global_position.distance_to(mid)])
	# every spell that strikes
	var missed := []
	for s in SkillsData.of(cls):
		if (s.get("mult", 0.0) as float) <= 0.0: continue
		await clean()
		var tree := GemData.fresh(cls)
		(tree.bar as Array)[0] = s.id
		p.skills.setup(cls, tree)
		p.skills.rng.seed = 3
		p.weapons.power = 100.0
		p.skills.cd.clear()
		var e := foe(mid + Vector2(-215, 85) * (0.6 if s.shape == "nova" and (s.r as float) >= 200.0 or s.has("about") or s.has("under") or s.get("round", false) else 1.0))      # (for what is laid about him he does not run into the crowd)
		await frames(3)
		press("skill_1", true)
		await frames(4)
		press("skill_1", false)
		await frames(140)
		if hurt(e) <= 0.0: missed.append(s.name)
	check(missed.is_empty(), "%s: pressed once, every spell that strikes finds the foe behind him %s" % [cls, missed])
	# a runner across his way
	await clean()
	p.skills.setup(cls, GemData.fresh(cls))
	if far:
		var hits := 0
		for side in [1.0, -1.0]:
			await clean()
			var e := foe(mid + Vector2(330, -150 * side))
			e.set_physics_process(false)
			await frames(2)
			press("attack", true)
			var shots := 0.0
			for i in 100:
				e.velocity = Vector2(0, 170 * side)
				e.global_position += e.velocity / 60.0
				await physics_frame
			hits += int(hurt(e) > p.weapons._dmg() * 1.5)
		check(hits == 2, "%s: who runs across his way is hit all the same, up and down (%d of 2)" % [cls, hits])
	# he stays with the one he has; the right stick chooses another, and he stays with that one
	await clean()
	var a := foe(mid + Vector2(-150, 0))
	var b := foe(mid + Vector2(162, 0))
	await frames(4)
	var first := p.aimed
	var turned := 0
	for i in 60:
		p.global_position = mid + Vector2(sin(i * 0.5) * 9.0 + 6.0, 0)
		await physics_frame
		turned += int(p.aimed != first)
	check(first == b and turned == 0, "%s: between two as near as each other he takes the one before him and does not waver" % cls)
	stick(JOY_AXIS_RIGHT_X, -1.0)
	await frames(4)
	var chose := p.aimed == a
	stick(JOY_AXIS_RIGHT_X, 0.0)
	await frames(20)
	check(chose and p.aimed == a, "%s: the right stick chooses the other, and let go he stays with it" % cls)
	a.queue_free()
	await frames(4)
	check(p.aimed == b, "%s: and when that one is gone, the next" % cls)
	# asleep: only if nobody else is there
	await clean()
	var z := foe(mid + Vector2(120, 0))
	z.asleep = true
	await frames(4)
	var on_z := p.aimed == z
	var w := foe(mid + Vector2(-165, 0))
	await frames(4)
	check(on_z and p.aimed == w, "%s: a sleeper is aimed at too, but rather one that is awake" % cls)
	# he walks where the stick says, and looks there while he only walks
	await clean()
	foe(mid + Vector2(-160, 0))
	stick(JOY_AXIS_LEFT_X, 1.0)
	await frames(14)
	var looks := p.facing
	press("attack", true)
	await frames(6)
	check(looks.x > 0.9 and p.facing.x < -0.9 and p.global_position.x > mid.x + 20.0, "%s: walking he looks ahead; striking he turns to the foe and walks on" % cls)
	await clean()
	rc.queue_free()
	await frames(2)
