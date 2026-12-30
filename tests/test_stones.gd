extends SceneTree
## Nothing on the floors of a rift lends the hero anything: what he gets, the Burning Tree gives, one on every floor. And the tree itself, and the bodies of finds.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_stones.gd

var fails := 0
var rc: RunController
var p: Player
var rm: Room

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func frames(n: int) -> void:
	for i in n: await physics_frame

func _init() -> void:
	SaveService.path = "user://test_stones_save.json"
	SaveService.reset()
	await process_frame
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), "druid", 5, 20)
	p = rc.player
	var bad := []
	for level in [0, 20]:
		rc.rs.level = level
		for theme in FloorsData.FLOORS.size():
			rc.jump(theme)
			var r := rc.room
			var them := r.things.filter(func(t): return not t.has("loot") and not t.has("way") and not t.has("what"))      # ("what": the demon, a cursed chest, a hidden hoard: things and shards, never strength)
			if them.size() != 1 or not them[0].has("sign") or them[0].pos != r.shrine_at: bad.append("%s: %s" % [r.fd.name, them.map(func(t): return t.get("label", "?"))])
	check(bad.is_empty(), "on every floor the tree, and nothing else that gives strength %s" % [bad.slice(0, 6)])
	rm = rc.room
	rm.packs.clear()
	rm.kill_all()
	rm._strike_t = 9999.0
	p.global_position = rm.map.pos_of(rm.map.arena.get_center())
	await frames(4)
	# the trunk of the Burning Tree: he comes round it even when he walks straight at it, a leap passes it, and its shaders are sound
	var tree_was := rm.shrine_at
	rm.shrine_at = p.global_position
	p.global_position += Vector2(100, 1)
	Input.action_press("move_left")
	var least := 999.0
	for i in 60:
		await physics_frame
		least = minf(least, p.global_position.distance_to(rm.shrine_at))
	Input.action_release("move_left")
	check(least > Room.TRUNK - 12.0 and p.global_position.x < rm.shrine_at.x - 40.0, "round the tree, not through it (%.0f, %s)" % [least, p.global_position - rm.shrine_at])
	p.global_position = rm.shrine_at + Vector2(5, 0)
	p.collision_mask = 8
	rm._round_the_trunk()
	check(p.global_position.distance_to(rm.shrine_at) < 6.0, "in a leap he passes it")
	p.collision_mask = 1
	rm.shrine_at = tree_was
	p.global_position = rm.map.pos_of(rm.map.arena.get_center())
	check(Auras.tree().size() == 2 and Auras.tree().all(func(q): return (q[0] as Mesh).get_surface_count() == 1) and (Auras.tree()[0][1].shader as Shader).get_shader_uniform_list().size() == 3, "the tree has its wood, its leaves and its bark")
	# every find has a body of its own: no orb is a plain ball of glass any more
	var orbs := RelicsData.all().keys().filter(func(id): return RelicsData.get_def(id).get("weapon", "") == "orb" and RelicsData.get_def(id).kind == "weapon")
	var poor := []
	for id in orbs:
		var it := Auras.thing(id)
		var parts := it.find_children("*", "MeshInstance3D", true, false) if it != null else []
		if parts.is_empty() or (parts[0].mesh as Mesh).get_surface_count() < 3 or parts[0].mesh is SphereMesh: poor.append(id)
		if it != null: it.free()
	check(orbs.size() == 9 and poor.is_empty(), "each of the nine orbs is a thing of its own %s" % [poor])
	check(RelicsData.all().keys().filter(func(id): return Auras._rows().get(id, []).is_empty()).is_empty(), "and nothing falls that has no body")
	await frames(4)
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
