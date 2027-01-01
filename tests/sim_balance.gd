extends SceneTree
## Balance sim: a simple dodging bot fights a full run without god mode. Usage:
##   godot --headless --path . --script res://tests/sim_balance.gd -- <class> <rift level> [skill 0..1] [floors] [geared 0/1] [theme 0-6] [boss id] [terms, comma separated]
## Prints per-floor time, damage taken, items and deaths. skill = how reliably it reacts to telegraphs (default 0.7).
## geared: he begins with three legendaries at that level (ITEMS=<id,id,id>), with as many enhancements as the level suggests.
## PROBE=25: nothing but a boss who cannot die, for so many seconds: what he deals in one, and what they would do to him.
## SAVE=<file>: a copy of a real save, he goes down as that player would.
## He rises again after a fall, as the game lets him: how often he fell is told at the end.
## SET=<id>: and wears that whole set from the start, which no player can: to look at a set, not at a rift.

var cls := "knight"
var level := 0
var skill := 0.7
var floors := 1
var geared := false
var theme := -1
var boss_id := ""
var terms: Array = []
var cast := 0
const BOT := preload("res://tests/bot.gd")
var skilled := true   ## NOSKILL=1: only blows, to see what the skills are worth
var rng := RandomNumberGenerator.new()
var field := PackedInt32Array()
var field_to := Vector2i(-1, -1)

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: cls = a[0]
	if a.size() > 1: level = int(a[1])
	if a.size() > 2: skill = float(a[2])
	if a.size() > 3: floors = int(a[3])
	if a.size() > 4: geared = a[4] == "1"
	if a.size() > 5: theme = int(a[5])
	if a.size() > 6: boss_id = a[6] if a[6] != "-" else ""
	if a.size() > 7: terms = a[7].split(",")
	rng.seed = 7 + int(OS.get_environment("SEED"))   # SEED=1, 2...: other rolls, another map
	seed(7 + int(OS.get_environment("SEED")))
	await process_frame
	SaveService.path = "user://sim_%d.json" % OS.get_process_id()
	SaveService.reset()
	BossesData.everyone = true
	await _one_run()
	SaveService.reset()
	quit()

func _gear(save: Dictionary) -> void:
	var share := clampf(level / 100.0, 0.05, 1.0)
	var web := GemData.filled(cls, share)
	web.bar = BOT.bar(cls, OS.get_environment("SET"))
	save.gems[cls] = web
	var rs := RunState.new()
	rs.cls = cls
	var on := {}
	var ids: Array = [RelicsData.pool(cls).filter(func(q): return RelicsData.get_def(q).kind == "weapon" and RelicsData.get_def(q).set == "")[0], "r_andvari", "s_talos"]
	if OS.get_environment("ITEMS") != "": ids = OS.get_environment("ITEMS").split(",")
	for id in ids:
		rs.relics[rs.auto_slot(id)] = id
		on[rs.relics.find_key(id)] = Chest.put(save, ItemData.roll(rng, id, 1))
	save.worn[cls] = on
	# FULL=0, 1, 2: a whole set, and epic things or legendaries in every other place, all of that rank: who has played for long
	if OS.get_environment("FULL") != "":
		var rank := int(OS.get_environment("FULL"))
		save.worn[cls] = {}
		var sid: String = OS.get_environment("SET") if OS.get_environment("SET") != "" else RelicsData.SETS.keys().filter(func(q): return RelicsData.SETS[q].cls == cls and RelicsData.set_size(q) == 6)[0]
		for id in RewardRoller.missing(sid, {}).slice(0, 6) + ids:
			var u := Chest.put(save, ItemData.roll(rng, id, 1, rank))
			var sl := Chest.free_slot(save, cls, u)
			if sl != "": Chest.wear(save, cls, u, sl)
		for sl in RelicsData.SLOTS:
			if Chest.worn(save, cls).has(sl): continue
			var kind: String = RelicsData.SLOT_KIND[sl]
			Chest.wear(save, cls, Chest.put(save, ItemData.roll(rng, RelicsData.pool(cls).filter(func(id): return RelicsData.get_def(id).set == "" and RelicsData.slots_for(RelicsData.get_def(id).kind).has(sl) and RelicsData.get_def(id).weapon in ["", ClassData.get_def(cls).arm] and not (save.worn[cls] as Dictionary).values().any(func(u): return save.items[u].id == id))[0], 1)), sl)

## The next step towards a cell, down a breadth-first field laid from it.
func _towards(rm: Room, from: Vector2, cell: Vector2i) -> Vector2:
	if cell != field_to:
		field_to = cell
		field = rm.map.flow_from(cell, 1 << 30)
	var goal := rm.map.pos_of(cell)
	if rm.map.clear_line(from, goal):
		return (goal - from).normalized()
	var c := rm.map.cell_of(from)
	var best := 1 << 30
	var go := Vector2.ZERO
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var q := c + Vector2i(dx, dy)
			if rm.map.at(q) == 0 or (dx != 0 and dy != 0 and (rm.map.at(c + Vector2i(dx, 0)) == 0 or rm.map.at(c + Vector2i(0, dy)) == 0)):
				continue
			var v := field[rm.map._i(q)]
			if v >= 0 and v < best:
				best = v
				go = rm.map.pos_of(q) - from
	return go.normalized()

func _one_run() -> void:
	var run := RunController.new()
	root.add_child(run)
	run.auto_pick = true
	var save := SaveService.defaults()
	if OS.get_environment("SAVE") != "":      # as somebody really goes down: a copy of his save, in what this class wears there
		save = SaveService.validate(JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("SAVE"))))
		save["class"] = cls
	elif geared: _gear(save)
	skilled = OS.get_environment("NOSKILL") == ""
	run.start(save, cls, 1000 + maxi(theme, 0) + 97 * int(OS.get_environment("SEED")), level, terms, int(OS.get_environment("TIER")) if OS.get_environment("TIER") != "" else -1)      # TIER=0-9: how hard the dungeon burns, else as it fits him
	if level == 0: print("TIER %s" % TierData.NAMES[run.rs.tier])
	run.rs.floor_i = int(OS.get_environment("DEPTH"))   # DEPTH=2: the third floor, as deep as sets are made for
	if theme >= 0: run.jump(theme, false, boss_id)
	if OS.get_environment("ONLYBOSS") != "":   # straight into the arena
		run.jump(theme, true, boss_id)
		run.player.health.reset()
	if OS.get_environment("SET") != "" and OS.get_environment("FULL") == "":
		for id in RewardRoller.missing(OS.get_environment("SET"), {}).slice(0, 6): run.rs.equip(id, run.player, "", ItemData.roll(rng, id, 1))
	var p: Player = run.player
	p.controls_enabled = false
	var dash_cd := 0.0
	var last_pos := Vector2.ZERO
	var stuck_f := 0
	var side_f := 0
	var floor_t := 0.0
	var total_t := 0.0
	var dmg := 0.0
	var low := 1.0
	var most := 0
	var hp_prev := p.health.current
	var last_hits: Array[String] = []
	var boss_t := 0.0
	var ms := 0.0
	var fl := 0
	var room := run.room
	var bleeds := {}
	var probe := float(OS.get_environment("PROBE"))
	var begun := 0.0
	var hurt := 0.0
	var lasted := {"leader": [], "champion": []}
	var told := {"leader": [], "champion": []}
	var blows := {}
	print("%s, level %d, skill %.1f, health %.0f%s" % [cls, level, skill, p.health.max_health, ", geared" if geared else ""])
	while not run.over and total_t < 2400.0 and fl < floors:
		var t0 := Time.get_ticks_usec()
		await physics_frame
		ms += (Time.get_ticks_usec() - t0) / 1000.0
		var dt := 1.0 / 60.0
		total_t += dt
		floor_t += dt
		dash_cd = maxf(dash_cd - dt, 0.0)
		dmg += maxf(hp_prev - p.health.current, 0.0)
		if hp_prev - p.health.current > 1.0:      # what the last hits were, for when he falls
			last_hits.append("%.1fs -%.0f%%%s" % [total_t, 100.0 * (hp_prev - p.health.current) / p.health.max_health, " " + (room.boss as Boss).last_t if is_instance_valid(room.boss) and room.boss is Boss else ""])
			if last_hits.size() > 9: last_hits.pop_front()
		if probe > 0.0 and is_instance_valid(room.boss):
			if room.boss.health.max_health < 1e14:
				room.boss.health.max_health = 1e15
				room.boss.health.current = 1e15
				begun = total_t
				hurt = 0.0
			hurt += maxf(hp_prev - p.health.current, 0.0)
			p.health.current = p.health.max_health
			if total_t - begun > probe:
				print("PROBE %s %s L%d | %.0f a second | takes %.1f%% of his life a second" % [cls, OS.get_environment("SET"), level, (1e15 - room.boss.health.current) / probe, 100.0 * hurt / probe / p.health.max_health])
				break
		hp_prev = p.health.current
		low = minf(low, p.health.current / p.health.max_health)
		most = maxi(most, room.enemies.size())
		if room.boss != null and is_instance_valid(room.boss): boss_t += dt
		for e in room.enemies:      # how long an elite lasts once it bleeds
			if not is_instance_valid(e) or not e.kind in ["leader", "champion"]: continue
			if not blows.has(e):
				var tale := [e.health.max_health, 0, 0.0]      # its life, how many hits it took, the greatest of them
				blows[e] = tale
				e.health.damaged.connect(func(much: float) -> void:
					tale[1] += 1
					tale[2] = maxf(tale[2], much))
			if e.health.current < e.health.max_health and not bleeds.has(e): bleeds[e] = [total_t, e.kind, blows[e]]
		for e in bleeds.keys():
			if not is_instance_valid(e) or e.health.is_dead():
				lasted[bleeds[e][1]].append(total_t - (bleeds[e][0] as float))
				told[bleeds[e][1]].append([(bleeds[e][2] as Array)[0], (bleeds[e][2] as Array)[1], (bleeds[e][2] as Array)[2], total_t - (bleeds[e][0] as float)])
				bleeds.erase(e)
		if OS.get_environment("NOSET") != "":   # one who wants nothing of sets
			for sl in run.rs.relics.keys():
				if RelicsData.get_def(run.rs.relics[sl]).set != "": run.rs.take_off(sl, p)
		if floor_t > 200.0 and OS.get_environment("QUIET") == "" and Engine.get_physics_frames() % 900 == 0:
			print("  SLOW %.0f s at %s: speed %.0f, going %s, root %.1f chill %.1f fear %.1f, form '%s', fuel %.0f, before him %s" % [floor_t, p.global_position.round(), p.move_speed(), p.velocity.round(), p.root_t, p.chill_t, p.fear_t, p.skills.form, p.weapons.power,
				room.enemies.filter(func(e) -> bool: return is_instance_valid(e) and not e.asleep and e.global_position.distance_to(p.global_position) < 500.0).map(func(e): return [e.def.get("name", ""), e.kind, e.kit.powers if e.kit != null else [], "%.0f of %.0f" % [e.health.current, e.health.max_health], "dealt %.0f in %.0f s" % [e.health.taken, e.health.fought], (e.global_position - p.global_position).round()])])
		if floor_t > 400.0 and OS.get_environment("QUIET") == "":
			OS.set_environment("QUIET", "1")
			var left := room.packs.filter(func(k): return not k.spawned or (k.members as Array).any(func(m) -> bool: return is_instance_valid(m)))
			print("  STUCK at %s, stun %s, bar full %s, target %s, hazards %s, packs left %s" % [p.global_position, p.controls_enabled, room.full, field_to, get_nodes_in_group("hazard").map(func(z): return [z.kind, z.global_position, z.t]),
				left.slice(0, 4).map(func(k): return [k.cell, room.map.dist[room.map._i(k.cell)], k.spawned, (k.members as Array).filter(func(m): return is_instance_valid(m)).map(func(m): return [m.def.get("name", ""), m.global_position, m.asleep, m.state, m.health.current])])])
		var down: bool = not room.way.is_empty() and room.empty()      # nobody left here: on to the way down
		if down and p.global_position.distance_to(room.portal) < 100.0 or room.exit_open:
			print("  %s (%s, %s): %.0f s, boss %.0f s of it, %d packs of %d, hurt %.0f, lowest %.0f%%, %d items, %d foes at once, %.1f ms a frame" % [room.fd.name, room.map.layout, room.def.boss, floor_t, boss_t,
				room.packs.filter(func(k): return k.awake).size(), room.packs.size(), dmg, low * 100.0, run.dropped, most, ms / (floor_t * 60.0)])
			for k in lasted:
				if not (lasted[k] as Array).is_empty(): print("    %ss: %d, %.0f s each" % [k, lasted[k].size(), (lasted[k] as Array).reduce(func(x: float, y: float) -> float: return x + y, 0.0) / lasted[k].size()])
				if not (told[k] as Array).is_empty():
					var mid := func(pick: Callable) -> float:
						var all: Array = (told[k] as Array).map(pick)
						all.sort()
						return all[all.size() / 2]
					print("    ELITE %s floor %d: life %.0f, hits %.0f, greatest hit %.0f%%, %.1f s, harm a second %.0f" % [k, fl + 1, mid.call(func(q: Array) -> float: return q[0]), mid.call(func(q: Array) -> float: return q[1]),
						mid.call(func(q: Array) -> float: return 100.0 * q[2] / q[0]), mid.call(func(q: Array) -> float: return q[3]), mid.call(func(q: Array) -> float: return q[0] / maxf(q[3], 0.15))])
				lasted[k] = []
				told[k] = []
			floor_t = 0.0; boss_t = 0.0; dmg = 0.0; low = 1.0; most = 0; ms = 0.0
			fl += 1
			if fl < floors and not run.rs.won:
				run._advance()
				room = run.room
				field_to = Vector2i(-1, -1)
			continue
		var target: Node2D = null
		var best := 620.0
		for e in room.enemies:
			if is_instance_valid(e) and not e.health.is_dead() and not e.asleep:
				var d := e.global_position.distance_to(p.global_position)
				if d < best and room.map.clear_line(p.global_position, e.global_position):
					best = d
					target = e
		var move := Vector2.ZERO
		var to_t := Vector2.RIGHT
		if target == null:   # on to the next pack, or to the arena
			var cell := room.map.arena.get_center()
			if not room.full:
				var bd := 1 << 30
				for pk in room.packs:
					var left: bool = not pk.spawned or (pk.members as Array).any(func(m) -> bool: return is_instance_valid(m))
					var d2: int = room.map.dist[room.map._i(pk.cell)]
					if left and d2 < bd:
						bd = d2
						cell = pk.cell
			move = _towards(room, p.global_position, cell)
			to_t = move
		else:
			to_t = target.global_position - p.global_position
			var want := 70.0
			match p.weapons.def.kind as String:
				"thrust": want = 110.0
				"projectile": want = 260.0
			if best > want + 15.0: move = to_t.normalized()
			elif best < want - 25.0: move = -to_t.normalized()
		var danger := Vector2.ZERO
		for n in room.get_children():
			if n is Projectile and (n as Projectile).hostile:
				var rel: Vector2 = n.global_position - p.global_position
				if rel.length() < 120.0 and (n as Projectile).vel.dot(-rel) > 0.0:
					danger -= rel.normalized().rotated(0.9)
			elif n is AoeZone:
				var rel2: Vector2 = p.global_position - n.global_position
				if rel2.length() < (n as AoeZone).radius + 30.0:
					danger += rel2.normalized() * 1.5
		for e in room.enemies:
			if is_instance_valid(e) and e.state in ["tele", "charge"] and e.global_position.distance_to(p.global_position) < ((e.def.get("range", 110.0) as float) if e.def.get("behavior", "") == "charger" else 110.0) + 30.0:
				danger -= (e.global_position - p.global_position).normalized().rotated(1.3) * 1.2
		var hz := get_nodes_in_group("hazard")
		if not hz.is_empty():   # he looks where it is safe to stand, near first
			var bad := func(at: Vector2) -> int: return hz.reduce(func(n: int, z) -> int: return n + int((z as Hazard).soon(at)), 0)
			var here: int = bad.call(p.global_position)
			var still_now := hz.any(func(z) -> bool: return (z as Hazard).kind == "still" and (z as Hazard).t > (z as Hazard).warn() - 0.15)
			if still_now and rng.randf() < 0.9: 
				p.velocity = Vector2.ZERO
				continue
			if here > 0 and rng.randf() < skill:
				var pick := Vector2.ZERO
				var least := here * 1000
				for r in [70.0, 140.0, 230.0, 340.0]:
					for q in 12:
						var d3 := Vector2.from_angle(TAU * q / 12.0)
						if room.solid_at(p.global_position + d3 * r): continue
						var n3: int = bad.call(p.global_position + d3 * r) * 1000 + int(r)
						if n3 < least:
							least = n3
							pick = d3
				if pick != Vector2.ZERO:
					danger = pick * 2.0
					move = pick
		if danger != Vector2.ZERO and rng.randf() < skill:
			move = (move * 0.3 + danger).normalized()
			if dash_cd <= 0.0 and rng.randf() < 0.12 * skill and p.try_dash(move):
				dash_cd = 0.8
		stuck_f = stuck_f + 1 if move != Vector2.ZERO and p.global_position.distance_to(last_pos) < 0.5 else 0
		last_pos = p.global_position
		if stuck_f > 25:
			side_f = 30
			stuck_f = 0
		if side_f > 0:
			side_f -= 1
			move = move.orthogonal()
		p.facing = to_t.normalized()
		if move != Vector2.ZERO: p.velocity = move * p.move_speed()
		if p.health.current < p.health.max_health * 0.4:
			p.drink()
		if target != null and best < 400.0 and skilled:
			if BOT.cast(p, to_t): cast += 1
			if best < 300.0: BOT.dash(p, to_t)      # whoever's things live on his dash uses it
		if target != null and best < 330.0:
			p.weapons.press_primary(to_t)
	if run.rs.falls > 0: print("  fell to: ", ", ".join(last_hits))
	if run.referee != null: print("  REFEREE ", "fair" if run.referee.why == "" else "CALLED OUT: " + run.referee.why)
	print("  %s%s after %.0f s: %d slain, %d shards, found %s; floor %d %.0f%% full, lowest %.0f%%, %d skills" % ["DEAD" if run.over and p.health.is_dead() else "done", " (fell %d times)" % run.rs.falls if run.rs.falls > 0 else "", total_t, run.rs.kills, run.rs.shards, run.found.map(func(it): return ["", "a!", "P!"][ItemData.rank_of(it)] + (it.id as String)) + [run.found.size()], run.rs.floor_i + 1, room.progress * 100.0, low * 100.0, cast])
