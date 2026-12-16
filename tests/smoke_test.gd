extends SceneTree
## Run: godot --headless --path . --script res://tests/smoke_test.gd

var fails := 0

func check(ok: bool, name: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)
	if not ok:
		fails += 1

func _init() -> void:
	var room: TestRoom = load("res://scenes/test_room.tscn").instantiate()
	root.add_child(room)
	await process_frame
	await physics_frame
	var p := room.player
	check(p != null and p.health.current == 100.0, "player spawns with full health")
	# damage + i-frames
	check(p.health.take_damage(10.0), "player takes damage")
	check(not p.health.take_damage(10.0), "hit i-frames block immediate second hit")
	# dash invulnerability
	p.health.reset()
	check(p.try_dash(Vector2.RIGHT), "dash starts")
	check(not p.health.take_damage(10.0) and p.health.current == 100.0, "no damage during dash")
	check(not p.try_dash(Vector2.RIGHT), "dash blocked by cooldown")
	for i in 30:
		await physics_frame
	check(not p.is_dashing() and not p.health.invulnerable, "dash ends and i-frames clear")
	# attack hits dummy
	var dummy: TrainingDummy = null
	for n in room.get_children():
		if n is TrainingDummy:
			dummy = n
			break
	p.global_position = dummy.global_position - Vector2(50, 0)
	check(p.try_attack(Vector2.RIGHT) == 1 and dummy.total_damage == 20.0, "attack damages dummy in arc")
	await create_timer(0.5).timeout
	p.global_position = dummy.global_position + Vector2(50, 0)
	check(p.try_attack(Vector2.RIGHT) == 0, "attack misses target behind player")
	# death
	var died := [false]
	p.health.died.connect(func() -> void: died[0] = true)
	p.health.reset()
	await create_timer(0.7).timeout
	p.health.take_damage(500.0)
	check(died[0] and p.health.is_dead(), "player dies at 0 health")
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
