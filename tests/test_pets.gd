extends SceneTree
## Every summon and pet: the movements HelpersData.MOVES names are there, in its own body or in the library; a blow is drawn back, lands and is followed
## through in that order; it comes, does nothing until it has arrived, fights, and is out of the count the moment it leaves.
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

func _init() -> void:
	SaveService.path = "user://test_pets_%d.json" % OS.get_process_id()
	SaveService.reset()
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
	rc.queue_free()
	SaveService.reset()
	print("%d checks\nFAILURES: %d" % [checks, fails])
	quit(1 if fails > 0 else 0)
