extends SceneTree
## Into a rift and out of it as he does it: with the darkness between two places (Game.behind), which the other tests go without.
## And his cloak: however long he has stood about, it does not flutter when he walks off (Puppets.sway).

var fails := 0
var g: Game
func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1
func frames(n: int) -> void: for i in n: await process_frame
func settle() -> void:      # until it is light again
	await frames(3)
	for i in 400:
		if not g.get_children().any(func(n: Node) -> bool: return n is Veil): break
		await process_frame
	await frames(3)
func press(says: String) -> bool:
	for b in g.screens.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and b.text.begins_with(says) and not b.disabled:
			b.pressed.emit()
			await settle()
			return true
	return false
func inside() -> bool: return g.run != null and is_instance_valid(g.run) and g.scene == g.run and g.run.player != null and g.hub == null and not paused
func home() -> bool: return g.hub != null and g.run == null and not paused
func gate() -> void:
	g._on_interact("gate")
	await frames(3)

func _initialize() -> void:
	SaveService.path = "user://test_gate_%d.json" % OS.get_process_id()
	SaveService.reset()
	Game.veiled = true
	g = Game.new()
	root.add_child(g)
	await frames(3)
	g.save.keystones = 3
	g.behind(g.go_hub, "Loading")
	await settle()
	check(home(), "out of the darkness into the town")
	await gate()
	check(await press("Open the rift") and inside() and g.run.rs.level == 0, "the gate opens a normal rift, and he is in it")
	if not inside():
		cloak()
		print("FAILURES: %d" % fails)
		return quit(1)
	g.leave_run()
	await settle()
	check(home() and g.shared.open(), "he leaves it: in the town, and it stays open")
	g._on_interact("back")
	await settle()
	check(inside(), "through the portal back into it")
	g.run.finish(false)
	await settle()
	check(await press("Return") or await press("Back"), "the end of it has a way home")
	check(home() and not g.shared.open(), "and home he goes")
	# one that waits from before the game was closed
	for words in [["Go on"], ["Begin it anew", "Sure?"]]:
		var rng := RandomNumberGenerator.new()
		g.save["down"] = {"cls": "knight", "tier": 1, "floor": 1, "progress": 0.3, "plan": RunController.make_plan(rng, 0), "blessed": {}, "found": [], "keys": 0, "kills": 0, "falls": 0, "paid": false}
		await gate()
		for w in words: await press(w)
		check(inside() and (g.run.rs.floor_i == 1) == (words.size() == 1), "%s: he is in it, on floor %d" % [words[0], g.run.rs.floor_i + 1 if g.run != null else 0])
		if inside():
			g.run.finish(false)
			await settle()
		g.behind(g.go_hub)
		await settle()
	# a keystone rift, as the gate opens it
	g._on_interact("gate")
	await frames(3)
	g.behind(g.start_run.bind(1, [], -1, false))
	await settle()
	check(inside() and g.run.rs.level == 1 and g.save.keystones == 2, "a keystone rift: he is in it, for one keystone (%d left)" % g.save.keystones)
	if inside():
		g.run.finish(false)
		await settle()
		g.behind(g.start_run.bind(1, [], -1, false))      # what the end's own button does
		await settle()
		check(inside() and g.run.rs.level == 1 and g.save.keystones == 1, "and from its end straight into the next (%d left)" % g.save.keystones)
	# somebody else opens one while it is dark here
	if inside():
		g.run.finish(false)
		await settle()
	g.behind(g.go_hub)
	await frames(2)
	g.shared.begin(0, [], 0)
	await settle()
	await settle()
	check(inside(), "a rift that opens while it is still growing dark is not lost")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path))
	cloak()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

func cloak() -> void:
	var pp := Puppets.one(root)
	for who in ["hero", "hunter", "monk", "mage", "druid"]:
		var worst := []
		var lines := 0
		for stood in [2.0, 1800.0]:      # it has swayed for a moment, or for a quarter of an hour
			var b := {"node": (load("res://art/models/%s.glb" % who) as PackedScene).instantiate(), "yaw": 0.0}
			root.add_child(b.node)
			pp.sway(b, 0.0, 1.0 / 60.0)
			b.ct = stood
			lines = b.cape.size()
			var sk: Skeleton3D = b.bones
			var most := 0.0
			var was := {}
			for i in 90:
				pp.sway(b, 0.0 if i < 5 else 1.0, 1.0 / 60.0)
				for line in b.cape: for q in line:
					var now := sk.get_bone_pose_rotation(q)
					if was.has(q): most = maxf(most, rad_to_deg((was[q] as Quaternion).angle_to(now)))
					was[q] = now
			worst.append(snappedf(most, 0.1))
			(b.node as Node).free()
		if lines > 0: check(worst[1] < worst[0] * 1.3 + 0.5, "%s walks off: the cloak turns %s degrees a picture at most, new here and after a long stand" % [who, worst])
		else: print("      %s wears no cloak" % who)
