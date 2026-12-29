extends SceneTree
## Every summon and pet: the movements HelpersData.MOVES names are there, in its own body or in the library; a blow is drawn back, lands and is followed
## through in that order; it comes, does nothing until it has arrived, fights, and is out of the count the moment it leaves. None of them ever stands in
## rock: they walk round it; they fight whoever is nearest of those about the hero, and stay with him.
## Run: godot --headless --fixed-fps 60 --path . -s tests/test_pets.gd

var fails := 0
var checks := 0
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL ", what)

func _clips(id: String) -> AnimationPlayer:
	if not ResourceLoader.exists("res://art/models/%s.glb" % id): return null
	var n: Node = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate()
	root.add_child(n)
	var a := n.find_children("*", "AnimationPlayer", true, false)
	return a[0] if not a.is_empty() else null

func _foe(rm: Room, at: Vector2) -> Enemy:
	var e := rm.add_enemy("cursed_sentinel", at)
	e.health.max_health = 1e15
	e.health.current = 1e15
	e.def = e.def.duplicate()
	e.def["speed"] = 0.0
	e.cd = 9999.0
	e.asleep = false
	return e

## [near ones, far ones] on this map.
func _pairs(m: RiftMap) -> Array:
	var cells: Array = range(m.grid.size()).filter(func(i: int) -> bool: return m.grid[i] == 1 and m._roomy(Vector2i(i % m.w, i / m.w))).map(func(i: int) -> Vector2i: return Vector2i(i % m.w, i / m.w))
	var near := []      # [he, the foe]
	var far := []
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for k in 4000:
		if near.size() >= 3 and far.size() >= 2: break
		var a: Vector2i = cells[dice.randi() % cells.size()]
		var b := a + Vector2i(dice.randi_range(-7, 7), dice.randi_range(-7, 7))
		var way := m.pos_of(a).distance_to(m.pos_of(b))
		if not b in cells or way < 150.0 or way > 420.0 or [Vector2.ZERO, Vector2(40, 0), Vector2(-40, 0), Vector2(0, 40), Vector2(0, -40)].any(func(o: Vector2) -> bool: return m.clear_line(m.pos_of(a), m.pos_of(b) + o)): continue      # (a blow may push the foe a little)
		var n := m.flow_from(a, 60)[m._i(b)]
		if n > 0 and n <= Ally.STEPS - 1 and near.size() < 3: near.append([m.pos_of(a), m.pos_of(b)])
		elif (n < 0 or n > Ally.STEPS + 4) and far.size() < 2: far.append([m.pos_of(a), m.pos_of(b)])
	return [near, far]

## Rock between him and a foe near by: round the corner (a few steps on foot) they go to it, on their feet; where the way is long they leave it alone.
func _walls(rm: Room, p: Player) -> void:
	var m := rm.map
	var both := _pairs(m)
	var near: Array = both[0]
	var far: Array = both[1]
	check(near.size() == 3 and far.size() == 2, "places with rock between are found (%d, %d)" % [near.size(), far.size()])
	for q in near.map(func(x): return x + [true]) + far.map(func(x): return x + [false]):
		var kinds := HelpersData.ALLIES.keys()
		for from in range(0, kinds.size(), 10):      # ten at a time
			rm.kill_all()
			p.helpers.clear_all()
			await physics_frame
			p.global_position = q[0]
			rm._look_around()
			var e := _foe(rm, q[1])
			var them := kinds.slice(from, from + 10).map(func(k: String) -> Ally: return p.helpers.call_ally(k, 60.0))
			var rock := {}
			var off := {}
			for i in 330:
				await physics_frame
				e.global_position = q[1]
				for a in them:
					if rm.solid_at(a.global_position): rock[a.kind] = rock.get(a.kind, 0) + 1
					off[a.kind] = maxf(off.get(a.kind, 0.0), a.global_position.distance_to(q[0]))
			check(rock.is_empty(), "none is ever in the rock %s" % [rock])
			check(off.values().max() <= Ally.LEASH + 150.0, "all stay about him %s" % [off])
			for a in them:
				var stands: bool = a.def.ai == "stand"
				if q[2] and not stands and (a.def.speed as float) > 150.0: check(a._n > 0, "%s finds its way round the corner to them" % a.kind)
				if not q[2] or stands: check(a._target == null and a._n == 0, "%s leaves alone whoever is behind the wall (%s, at %s of him, %d blows)" % [a.kind, a._target, (a._target.global_position - p.global_position) if a._target != null else Vector2.ZERO, a._n])
	# the nearest, and when another comes nearer, that one
	rm.kill_all()
	p.helpers.clear_all()
	await physics_frame
	p.global_position = m.pos_of(m.arena.get_center())
	rm._look_around()
	var e1 := _foe(rm, p.global_position + Vector2(300, 0))
	var e2 := _foe(rm, p.global_position + Vector2(-440, 0))
	var pack := range(4).map(func(_i: int) -> Ally: return p.helpers.call_ally("pet_wolf", 60.0))
	for i in 60: await physics_frame
	check(pack.all(func(a: Ally) -> bool: return a._target == e1), "all four go for the nearest")
	for i in 60: await physics_frame
	e1.global_position = p.global_position + Vector2(-440, 200)
	e2.global_position = p.global_position + Vector2(200, 0)
	for i in 40: await physics_frame
	check(pack.all(func(a: Ally) -> bool: return a._target == e2), "and when another is nearer, for that one")
	e1.asleep = true
	e2.asleep = true
	for i in 40: await physics_frame
	check(pack.all(func(a: Ally) -> bool: return a._target == null), "nobody wakes the sleeping")
	# he runs off: they are with him again
	rm.kill_all()
	p.global_position = rm.entry
	rm._look_around()
	for i in 120: await physics_frame
	check(pack.all(func(a: Ally) -> bool: return a.global_position.distance_to(p.global_position) < 200.0 and not rm.solid_at(a.global_position)), "far off, they come to him anew")
	p.helpers.clear_all()

func _init() -> void:
	SaveService.path = "user://test_pets_%d.json" % OS.get_process_id()
	SaveService.reset()
	FoeTricks.still = true
	await process_frame
	var lib := _clips("clips")
	for kind in HelpersData.ALLIES:
		var d: Dictionary = HelpersData.ALLIES[kind]
		var m := HelpersData.moves(kind)
		var body: String = "spider" if kind == "loom_mother" else d.get("model", kind)
		var its := _clips(body)
		var from := its if its != null and its.has_animation("Blow") else lib
		var want: Array = m.blows + m.get("throw", []) + m.get("cast", []) + ([m.crush] if m.has("crush") else [])
		for b in want:
			check(from.has_animation(b[0]), "%s knows %s" % [kind, b[0]])
			if from.has_animation(b[0]): check(b[1] < b[2] and b[2] < b[3] and b[3] <= from.get_animation(b[0]).length + 0.11, "%s: %s is drawn back, lands, ends (%s of %.2f)" % [kind, b[0], b.slice(1), from.get_animation(b[0]).length])
		var also: Array = m.get("gait", []).map(func(g: Array) -> String: return g[0]) + [m.get("idle", "Idle")]
		if m.has("leap"): also.append(m.leap)
		if m.get("sits", false): also.append("Sit")
		also.append_array({"bound": ["Come"], "swoop": ["Come", "Run"], "drop": ["Come"], "rise": ["Death01"], "descend": ["NinjaJump_Idle", "NinjaJump_Land"], "step": ["Call", "Flurry", "Dash", "Breath"]}[m.come])
		also.append_array({"run": ["Run", "Death01"], "fly": ["Run", "Death01"], "climb": ["Come", "Death01"], "lie": ["Death01"], "bow": ["Pray", "Death01"], "back": ["Idle_FoldArms"]}[m.leave])
		for c in also: check(from.has_animation(c), "%s knows %s" % [kind, c])
		if m.has("gait"): check(m.gait[0][1] < m.gait[1][1] and m.gait[1][1] < m.gait[2][1] or m.gait[0][1] < m.gait[1][1], "%s: walk, trot and run are each faster" % kind)
		if d.ai != "stand" and not d.get("fly", false): check(m.has("gait"), "%s has a gait" % kind)
	# in the game
	var rc := RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), "druid", 5)
	var rm := rc.room
	var p := rc.player
	p.controls_enabled = false
	p.health.god = true
	rm.packs.clear()
	rm.kill_all()
	rm._strike_t = 1e9
	p.global_position = rm.map.pos_of(rm.map.arena.get_center())
	for kind in ["pet_wolf", "pet_crow", "spider", "soldier", "spirit", "elemental"]:
		rm.kill_all()
		var e := rm.add_enemy("cursed_sentinel", p.global_position + Vector2(170, 0))
		e.health.max_health = 1e9
		e.health.current = 1e9
		var a := p.helpers.call_ally(kind, 60.0)
		var at := a.global_position
		for i in 20: await physics_frame
		check(a.def.ai == "stand" or a.global_position == at and e.health.current == 1e9, "%s stays where it lands until it has arrived" % kind)
		for i in 240: await physics_frame
		check(e.health.current < 1e9 and a._n > 0, "%s fights (%d blows)" % [kind, a._n])
		e.queue_free()
		await physics_frame
		a.leave()
		check(not a.is_in_group("ally") and a.is_queued_for_deletion(), "%s is no helper any more once it leaves" % kind)
		await physics_frame
		await physics_frame
		check(p.helpers.allies.is_empty(), "%s is off the list" % kind)
	var w := p.helpers.call_ally("pet_wolf", 60.0)
	rm.kill_all()
	for i in 420: await physics_frame
	check(w._calm > 2.2 and w._act()[0] == "Sit", "with nobody to fight the wolf sits down (%s, calm %.1f s)" % [w._act()[0], w._calm])
	w.leave()
	for theme in FloorsData.FLOORS.size():      # a place with walls, long ones
		if FloorsData.FLOORS[theme].get("chasm", false) or not FloorsData.FLOORS[theme].layout in RiftMap.BUILT: continue
		rc.jump(theme)
		var own: String = FloorsData.FLOORS[theme].layout
		for sd in 200:      # one that is no open court, and has both kinds of place
			if RiftMap.kind_for(own, sd) != own or _pairs(RiftMap.generate(own, sd)).map(func(q: Array) -> int: return q.size()) != [3, 2]: continue
			rc.plan[rc.rs.floor_i].seed = sd
			rc.load_room()
			break
		break
	rm = rc.room
	rm.packs.clear()
	rm._strike_t = 1e9
	await _walls(rm, p)
	rc.queue_free()
	SaveService.reset()
	print("%d checks\nFAILURES: %d" % [checks, fails])
	quit(1 if fails > 0 else 0)
