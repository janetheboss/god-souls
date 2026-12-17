extends SceneTree
## Balance sim: a simple dodging bot fights a full run without god mode. Usage:
##   godot --headless --path . --script res://tests/sim_balance.gd -- <weapon> <runs> [skill 0..1] [floors]
## Prints per-room clear time, damage taken and deaths. skill = how reliably it reacts to telegraphs (default 0.7).

var weapon := "sword"
var runs := 1
var skill := 0.7
var floors := 5
var rng := RandomNumberGenerator.new()

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: weapon = a[0]
	if a.size() > 1: runs = int(a[1])
	if a.size() > 2: skill = float(a[2])
	if a.size() > 3: floors = int(a[3])   # stop once this many floors are cleared
	rng.seed = 7
	await process_frame
	SaveService.path = "user://sim_save.json"
	SaveService.reset()
	for r in runs:
		await _one_run(r)
	quit()

func _one_run(idx: int) -> void:
	var run := RunController.new()
	root.add_child(run)
	run.auto_pick = true
	run.start(SaveService.load_data(), weapon, 1000 + idx)
	var p: Player = run.player
	p.controls_enabled = false
	var dash_cd := 0.0
	var last_pos := Vector2.ZERO
	var stuck_f := 0
	var strafe_f := 0
	var lines: Array[String] = []
	var room_dmg := 0.0
	var room_low := 999.0
	var room_t := 0.0
	var last_key := ""
	var hp_prev := p.health.current
	var total_t := 0.0
	while not run.over and total_t < 1500.0 and run.rs.floor_i < floors:
		await physics_frame
		var dt := 1.0 / 60.0
		total_t += dt
		room_t += dt
		dash_cd = maxf(dash_cd - dt, 0.0)
		var key := "%d-%d" % [run.rs.floor_i + 1, run.rs.room_i + 1]
		if key != last_key:
			if last_key != "":
				var ln := "  room %s  %5.1fs  dmg taken %5.1f  hp %3d/%d  low %3d" % [last_key, room_t, room_dmg, int(p.health.current), int(p.health.max_health), int(room_low)]
				lines.append(ln)
				print(ln)
			last_key = key
			room_t = 0.0
			room_dmg = 0.0
			room_low = p.health.current
			hp_prev = p.health.current
		if p.health.current < hp_prev:
			room_dmg += hp_prev - p.health.current
		hp_prev = p.health.current
		room_low = minf(room_low, p.health.current)
		if not is_instance_valid(run.room):
			continue
		var room := run.room
		# exit when cleared
		if room.exit_open and room.enemies.is_empty():
			p.global_position = Room.EXIT
			continue
		if room.type in ["event", "reward"] and room.enemies.is_empty():
			if room.type == "event":
				run.event_choice("heal") if run.has_method("event_choice") else null
			room.exit_open = true
			p.global_position = Room.EXIT
			continue
		if room_t > 90.0 and int(room_t) % 30 == 0 and int(room_t * 60.0) % 60 == 0:
			print("  STUCK? room ", last_key, " t=", int(room_t), " player=", p.global_position)
			for e in room.enemies: print("    ", e.def_id, " state=", e.state, " pos=", e.global_position, " hp=", int(e.health.current), " spd=", e.velocity)
		if room_t > 150.0:
			room.kill_all()
		var target: Node2D = null
		var best := 1e9
		for e in room.enemies:
			if is_instance_valid(e) and not e.health.is_dead():
				var d := e.global_position.distance_to(p.global_position)
				if d < best:
					best = d
					target = e
		if target == null:
			continue
		var to_t := target.global_position - p.global_position
		var kind: String = p.weapons.def.kind
		var want := 70.0
		match kind:
			"thrust": want = 110.0
			"projectile": want = 260.0
			"slam": want = 60.0
		if p.weapons.def.get("range", 0.0) as float > 150.0: want = 170.0
		var move := Vector2.ZERO
		if best > want + 15.0: move = to_t.normalized()
		elif best < want - 25.0: move = -to_t.normalized()
		# danger: hostile projectiles, AoE zones, telegraphing melee/charge enemies
		var danger := Vector2.ZERO
		var threat := false
		for n in room.get_children():
			if n is Projectile and (n as Projectile).hostile:
				var rel: Vector2 = n.global_position - p.global_position
				if rel.length() < 120.0 and (n as Projectile).vel.dot(-rel) > 0.0:
					danger -= rel.normalized().rotated(0.9) * 1.0
					threat = true
			elif n is AoeZone:
				var rel2: Vector2 = p.global_position - n.global_position
				if rel2.length() < (n as AoeZone).radius + 30.0:
					danger += rel2.normalized() * 1.5
					threat = true
		for e in room.enemies:
			if is_instance_valid(e) and e.state in ["tele", "charge"] and e.global_position.distance_to(p.global_position) < ((e.def.get("range", 110.0) as float) if e.def.get("behavior", "") == "charger" else 110.0) + 30.0:
				danger -= (e.global_position - p.global_position).normalized().rotated(1.3) * 1.2
				threat = true
		if threat and rng.randf() < skill:
			move = (move * 0.3 + danger).normalized()
			if dash_cd <= 0.0 and rng.randf() < 0.12 * skill:
				if p.try_dash(move): dash_cd = p.dash_cooldown()
		# the bot also sidesteps when it stops making progress against scenery
		if move != Vector2.ZERO and p.global_position.distance_to(last_pos) < 0.5:
			stuck_f += 1
		else:
			stuck_f = 0
		last_pos = p.global_position
		if stuck_f > 25:
			strafe_f = 40
			stuck_f = 0
		if strafe_f > 0:
			strafe_f -= 1
			move = to_t.normalized().orthogonal()
		p.facing = to_t.normalized()
		p.velocity = move * p.move_speed() if move != Vector2.ZERO else p.velocity
		p.weapons.press_primary(to_t)
		if p.weapons.charging:
			if p.weapons.charge >= (p.weapons.def.special.charge as float):
				p.weapons.release_special()
		else:
			p.weapons.press_special(to_t)
	lines.append("  room %s  %5.1fs  dmg taken %5.1f  hp %3d/%d  low %3d" % [last_key, room_t, room_dmg, int(p.health.current), int(p.health.max_health), int(room_low)])
	print("RUN %d (%s) %s after %.0fs, kills %d, floor %d" % [idx, weapon, "VICTORY" if run.rs.floor_i >= 4 and not p.health.is_dead() else "DEAD", total_t, run.rs.kills, run.rs.floor_i + 1])
	for l in lines: print(l)
	run.queue_free()
