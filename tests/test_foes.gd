extends SceneTree
## The later foes' ways of fighting (FoeMoves): what bursts warns, what is stunned stops, what is bred is worth nothing, what vanishes comes back.
## Run: godot --headless --fixed-fps 60 --path . -s tests/test_foes.gd

var fails := 0
var p: Player
var rm: Room

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func ticks(n: int) -> void:
	for i in n: await physics_frame

func hazards() -> Array:
	return get_nodes_in_group("hazard").filter(func(z) -> bool: return not z.is_queued_for_deletion())

## Alone with one foe, `far` px from the hero, ready to strike.
func alone(id: String, far: float = 90.0) -> Enemy:
	for n in rm.get_children():
		if n is Hazard or n is Projectile or n is AoeZone or n is Enemy: n.free()
	rm.enemies.clear()
	p.global_position = rm.arena_rect().get_center()
	p.velocity = Vector2.ZERO
	p.health.reset()
	p.stun_t = 0.0
	var e := rm.add_enemy(id, p.global_position + Vector2(far, 0))
	e.cd = 0.0
	return e

func until(e: Enemy, state: String, most: int = 240) -> bool:
	for i in most:
		await physics_frame
		if not is_instance_valid(e): return false
		if e.state == state: return true
	return false

func _initialize() -> void:
	SaveService.path = "user://test_foes_save.json"
	SaveService.reset()
	_go()

func _go() -> void:
	await ticks(2)
	var g := Node2D.new()
	root.add_child(g)
	var rc := RunController.new()
	g.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), "knight", 7)
	await ticks(3)
	rm = rc.room; p = rc.player; rm.packs.clear(); rm._strike_t = 99999.0; rm.full = true
	p.controls_enabled = false
	# --- burst
	var e := alone("lantern_ghoul", 60.0)
	check(await until(e, "tele") and p.health.current == p.health.max_health, "the ghoul swells before it bursts")
	await ticks(70)
	check(not is_instance_valid(e) and p.health.current < p.health.max_health, "and it goes with the blast")
	e = alone("lantern_ghoul", 60.0)
	e.health.take_damage(1e9)
	await ticks(2)
	check(hazards().size() == 1 and p.health.current == p.health.max_health, "slain, it leaves a warned blast")
	await ticks(60)
	check(p.health.current < p.health.max_health, "which hurts who stays")
	e = alone("lantern_ghoul", 60.0); e.uncounted = true; e.health.take_damage(1e9)
	await ticks(2)
	check(hazards().is_empty(), "swept away with its master it leaves none")
	# --- leap
	e = alone("gale_gargoyle", 260.0)
	check(await until(e, "tele") and hazards().size() == 1 and hazards()[0].global_position.distance_to(p.global_position) < 2.0, "the gargoyle marks where it will land")
	var mark: Vector2 = hazards()[0].global_position
	p.global_position += Vector2(0, 170)
	check(await until(e, "leap"), "leaps")
	check(await until(e, "move") and e.global_position.distance_to(mark) < 40.0 and e.hop == 0.0, "and comes down there (%.0f px off)" % e.global_position.distance_to(mark))
	await ticks(20)
	check(p.health.current == p.health.max_health, "sparing one who stepped aside")
	e = alone("gale_gargoyle", 260.0)
	await until(e, "leap")
	await ticks(6)
	e.stun(1.0)
	await ticks(3)
	check(e.hop == 0.0 and hazards().is_empty() and e.stun_t > 0.0, "a stun takes it out of the air and its mark with it")
	# --- beam
	e = alone("prism_watcher", 300.0)
	await until(e, "tele")
	var n := 0
	while hazards().is_empty() and n < 120: await physics_frame; n += 1
	p.global_position += Vector2(0, 90)
	await ticks(70)
	check(p.health.current == p.health.max_health, "the watcher's ray holds still before it burns: a step aside is enough")
	# --- quake
	for id in ["toll_warden", "geode_golem"]:
		e = alone(id, 140.0)
		await until(e, "tele", 400)
		await ticks(90)
		check(p.health.current < p.health.max_health, "%s reaches one who stands by it" % id)
	# --- blink
	e = alone("rift_walker", 260.0)
	check(await until(e, "gone") and not e.visible and e.health.invulnerable, "the walker is gone")
	check(await until(e, "tele") and e.visible and not e.health.invulnerable and e.global_position.distance_to(p.global_position) < 90.0 and e.health.current == e.health.max_health, "and is beside him, warning again")
	e = alone("ink_wraith", 260.0)
	await until(e, "gone")
	e.stun(1.0)
	check(e.visible and not e.health.invulnerable, "a stun finds it wherever it is")
	# --- call
	e = alone("brood_bearer", 300.0)
	e.health.max_health = 1e6; e.health.current = 1e6
	for i in 1200: await physics_frame
	var young := rm.enemies.filter(func(x): return is_instance_valid(x) and x != e)
	check(young.size() == 3 and young.all(func(x): return x.def_id == "spawnling" and x.uncounted and x.points == 0.0), "the bearer breeds three and no more, worth nothing (%d)" % young.size())
	# --- mend
	e = alone("candle_monk", 300.0)
	var hurt := rm.add_enemy("stitched_ogre", e.global_position + Vector2(0, 60)); hurt.asleep = true
	hurt.health.current = hurt.health.max_health * 0.4
	await until(e, "tele")
	check(e.errand == [hurt] and get_nodes_in_group("hazard").is_empty(), "the monk turns to who is hurt")
	await ticks(60)
	check(hurt.health.current > hurt.health.max_health * 0.6, "and mends it")
	# --- fan, pool
	e = alone("spine_spitter", 240.0)
	await until(e, "tele")
	n = 0
	while n < 60 and rm.get_children().filter(func(x): return x is Projectile).is_empty(): await physics_frame; n += 1
	check(rm.get_children().filter(func(x): return x is Projectile).size() == 5, "five spines in a fan")
	e = alone("plague_doctor", 300.0)
	await until(e, "tele")
	await ticks(90)
	check(hazards().size() == 1 and hazards()[0].live(), "the doctor's flask leaves the ground bad for a while")
	# --- a pack comes one foe a step, and those who come after it was woken are awake
	rm.kill_all()
	await ticks(2)
	var pk := {"cell": rm.map.cell_of(p.global_position + Vector2(200, 0)), "foes": range(5).map(func(_i: int) -> Dictionary: return {"id": "cursed_sentinel", "kind": "", "powers": []}), "spawned": false, "awake": false, "members": []}
	rm.packs = [pk]
	rm._look_around()
	var first: int = pk.members.size()
	await ticks(8)
	check(first == 1 and pk.members.size() == 5 and pk.members.all(func(m): return is_instance_valid(m) and m.asleep != pk.awake), "a pack of five comes one by one (%d, then %d)" % [first, pk.members.size()])
	rm.packs.clear()
	rm.kill_all()
	await ticks(2)
	# --- the figures' sheet has room for 36, a second one for 60 more; nobody ever stands in another's place, and each is seen in his own
	Puppets._known["cursed_sentinel"] = true
	Puppets._known["gate_hound"] = true
	var pp := Puppets.one(rm)
	var there: Array = []
	var fine := func() -> bool:
		var seen := {}
		for b in pp._live.values():
			for i in (b.span as int) * (b.span as int):
				var c: Vector2i = (b.cell as Vector2i) + Vector2i(i % (b.span as int), i / (b.span as int))
				if seen.has(c) or pp._free.has(c): return false
				seen[c] = true
			var on: SubViewport = pp._more if (b.cell as Vector2i).y >= Puppets.THERE else pp as SubViewport
			if not Rect2(Vector2.ZERO, on.size).encloses(pp.region(b)) or pp.sheet(b) != on.get_texture(): return false
			(b.node as Node3D).position = pp._spot(b.cell as Vector2i, b.span as int) - Vector3.UP * Puppets.FILL * (b.span as int) * 0.5      # as pose() stands him
			var at := pp.feet(b) / (Puppets.fine(b) * (b.span as int))      # his feet in his cell: the same place in every one
			if absf(at.x - 0.5) > 0.01 or absf(at.y - (0.5 + Puppets.FILL * 0.5 * cos(Puppets.TILT))) > 0.01: return false
		return seen.size() + pp._free.size() == Puppets.WIDE * Puppets.WIDE + Puppets.MORE.x * Puppets.MORE.y
	var none := pp._live.size()
	for i in 45:
		var who := Node2D.new()
		rm.add_child(who)
		there.append(who)
		pp.body(who, "cursed_sentinel" if i % 2 else "gate_hound", 2 if i == 3 else 1)
	var second := pp._live.values().filter(func(b): return (b.cell as Vector2i).y >= Puppets.THERE).size()
	pp._process(0.0)
	check(pp.size == Vector2i(2304, 2304) and pp._live.size() == none + 45 and second >= 12 and fine.call() and (pp._rests or pp._more.render_target_update_mode != SubViewport.UPDATE_DISABLED), "44 and a boss: %d of them in the second sheet, each in his own cell" % second)
	for w in there.slice(6): w.free()
	pp._process(0.0)
	check(pp._live.size() == none + 6 and fine.call() and pp._more.render_target_update_mode == SubViewport.UPDATE_DISABLED, "six of them left: the second one rests")
	# a change of shape: each body is made once, waits unseen in the same place, and goes with him
	for id in ["druid", "bear", "wolf"]: Puppets._known[id] = true
	var him := Node2D.new()
	rm.add_child(him)
	var free_ := pp._free.size()
	var man: Dictionary = pp.body(him, "druid")
	man.yaw = 1.5
	var bear: Dictionary = pp.body(him, "bear")
	var nodes := pp.get_child_count()
	check(bear.node != man.node and bear.cell == man.cell and bear.yaw == 1.5 and not man.node.visible and bear.node.visible and pp._free.size() == free_ - 1, "he turns into a bear where he stands, looking the same way")
	pp.body(him, "wolf")
	for i in 6: pp.body(him, ["druid", "bear", "wolf"][i % 3])
	var again := pp.body(him, "druid")
	check(is_same(again.node, man.node) and again.node.visible and not bear.node.visible and pp.get_child_count() == nodes + 1 and pp._free.size() == free_ - 1 and fine.call(), "nine changes, three bodies (%d)" % (pp.get_child_count() - nodes + 2))
	him.free()
	await ticks(2)
	check(pp._free.size() == free_ and not is_instance_valid(man.node) and not is_instance_valid(bear.node), "and all of them go with him")
	Puppets._known.clear()
	# --- every foe can be drawn, and every floor's are known
	check(FloorsData.FLOORS.all(func(f): return ((f.enemies as Array) + f.get("guests", [])).all(func(i): return EnemiesData.ENEMIES.has(i))), "every floor's foes exist")
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
