extends SceneTree
## All 28 abilities, plain and with their runes, cast at real foes in a real rift: each does what it says, costs its Power, gives
## none back, never ends inside rock and survives a change of floor. Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_skills.gd

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func _init() -> void:
	SaveService.path = "user://test_skills_save.json"
	SaveService.reset()
	await process_frame
	var ids := {}
	for w in WeaponsData.ORDER:
		var all := SkillsData.of(w)
		check(all.size() == 4, "%s has its four abilities" % w)
		var trees: Array = [{"c": 1}]   # bare, then each of the three runes on all four
		for k in 3:
			trees.append({"c": 1})
			for i in 4: trees[-1]["u%d_%d" % [i, k]] = 1
		var rc := RunController.new()
		root.add_child(rc)
		rc.auto_pick = true
		rc.start(SaveService.defaults(), w, 4)
		check(rc.player.skills.bar == all.map(func(x): return x.id), "%s: all four are his from the start" % w)
		var rm := rc.room
		var p := rc.player
		p.controls_enabled = false
		p.health.god = true
		p.weapons.rng.seed = 1
		rc.dropped = 99   # nothing found: only his own stats count
		rm.packs.clear()
		rm.kill_all()
		rm._strike_t = 99999.0
		for turn in 16:
			var slot := turn % 4
			p.skills.gems = trees[turn / 4]
			p.skills.refresh()
			var s := p.skills.def(slot)
			ids[s.id] = true
			var mid := rm.map.pos_of(rm.map.arena.get_center())
			p.global_position = mid + Vector2(-150, 0)
			p.skills.clear()
			p.skills.cd.clear()
			p.weapons.power = maxf(s.cost as float, 1.0)
			p.weapons.anim = 0.0
			var foes: Array[Enemy] = []
			var near: bool = s.shape in ["whirl", "nova", "orbit", "cry", "cone", "spiral", "hunt", "smoke"] or s.get("leave", false)
			for i in 6:
				var e := rm.add_enemy("cursed_sentinel", (p.global_position if near else mid) + Vector2.from_angle(TAU * i / 6.0) * (70.0 if near else 46.0))
				e.health.max_health = 1e7
				e.health.current = 1e7
				e.def = e.def.duplicate()
				e.def["speed"] = 0.0
				e.cd = 9999.0
				foes.append(e)
			if s.shape == "corpse":
				for i in 3: Remains.leave(rm, mid + Vector2(i * 30.0, 0), {}, Color.WHITE, 12.0)
			await frames(2)
			var stats := func() -> float: return ["damage", "attack_speed", "move_speed", "lifesteal"].reduce(func(a: float, k: String) -> float: return a + p.weapons._m(k), 0.0)
			var before: float = stats.call()
			var power := p.weapons.power
			var done := p.skills.cast(slot, Vector2(150, 0))
			var paid := absf(power - p.weapons.power - p.skills.cost(slot)) < 0.2
			var again := p.skills.cast(slot, Vector2(150, 0))
			var lent: bool = stats.call() > before
			var allies := p.set_fx.allies.size()
			var bodies := rm.remains.size()
			var p0 := p.weapons.power
			var most_power := p0
			for i in int(((s.get("dur", 0.0) as float) + 1.4) * 60.0):
				await physics_frame
				most_power = maxf(most_power, p.weapons.power)
			var hit := foes.filter(func(e): return e.health.current < 1e7).size()
			var ok := done and paid and not again
			match s.shape as String:
				"cry", "hunt": ok = ok and lent and is_equal_approx(before, stats.call()) and (s.shape == "cry" or (allies == int(s.n) and hit > 0 and p.set_fx.allies.is_empty()))
				"corpse": ok = ok and hit >= 2 and bodies == 0
				_: ok = ok and hit >= (1 if s.get("seek", false) else 2)
			if s.shape == "pull" or s.has("pull"):
				var c := p.global_position if s.shape == "pull" else mid
				ok = ok and foes.all(func(e): return e.global_position.distance_to(c) < 130.0)
			var rock := rm.solid_at(p.global_position) or foes.any(func(e): return rm.solid_at(e.global_position))
			var name := "%s %s%s" % ["QWER"[slot], s.name, " (rune)" if turn > 3 else ""]
			check(ok and not rock and not p.flying() and p.collision_layer == 1 and not p.health.invulnerable, "%s: %s hits %d of 6%s" % [w, name, hit, "" if ok else " (cast %s paid %s twice %s lent %s rock %s allies %d bodies %d)" % [done, paid, again, lent, rock, allies, bodies]])
			check(most_power - p0 <= WeaponController.POWER_REGEN * ((s.get("dur", 0.0) as float) + 1.5) + 0.5, "%s gives no Power back" % name)
			for e in foes:
				if is_instance_valid(e): e.queue_free()
			rm.enemies.clear()
			for n in rm.get_children():
				if n is Projectile or n is SkillField or n is Remains or n is Ally: n.queue_free()
			rm.remains.clear()
			await frames(2)
		# a floor change with everything running
		for i in 4:
			p.skills.cd.clear()
			p.weapons.power = 100.0
			p.skills.cast(i, Vector2(120, 0))
			await frames(1)
		rc.jump(2)
		rc.dropped = 99
		await frames(30)
		check(p.get_parent() == rc.room and p.skills._orbits.is_empty() and p.skills._cry.is_empty() and rc.room.get_children().filter(func(n): return n is SkillField).is_empty() and is_equal_approx(p.mods.total("damage"), 0.0), "%s: nothing of his skills is left on a new floor" % w)
		# against a wall
		var rng := RandomNumberGenerator.new()
		rng.seed = 9
		var bad := 0
		for s in all:
			if s.shape in ["leap", "rush", "blink", "strikes"]:
				for i in 10:
					p.global_position = rc.room.map.pos_of(rc.room.map.spots(rng, 6.0, 8)[i % 8])
					p.skills.cd.clear()
					p.weapons.power = 100.0
					p.skills.cast(all.find(s), Vector2.from_angle(rng.randf() * TAU) * 400.0)
					await frames(26 if s.shape != "strikes" else 70)
					if rc.room.solid_at(p.global_position): bad += 1
		check(bad == 0, "%s: leaps and steps never end in rock (%d)" % [w, bad])
		# Power comes from blows
		p.weapons.power = 0.0
		var d := rc.room.add_enemy("cursed_sentinel", p.global_position + Vector2(50, 0))
		d.health.max_health = 1e7; d.health.current = 1e7
		d.stun_t = 99.0
		for i in 180:
			p.weapons.press_primary(d.global_position - p.global_position)
			rc.streak = 0   # Slaughter pays Power too: here only the blows count
			await physics_frame
		check(p.weapons.power > 35.0 and p.weapons.power < 100.0, "%s: three seconds of blows give %.0f Power" % [w, p.weapons.power])
		rc.queue_free()
		await frames(2)
	await _lobby()
	await _plain_blow()
	check(ids.size() == 28, "28 different abilities")
	check(ids.keys().all(func(i): return FileAccess.file_exists("res://art/icons/skills/%s.png" % i)), "each has its icon")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

## Practice in the lobby: nothing he can do puts him outside it.
func _lobby() -> void:
	var out: Array = []
	var hub := Hub.new()
	hub.save = SaveService.defaults()
	root.add_child(hub)
	var p := hub.player
	p.controls_enabled = false
	for w in WeaponsData.ORDER:
		hub.save.selected_weapon = w
		hub.refresh_hero()
		for s in SkillsData.of(w) + [{"id": "dash", "shape": "dash", "cost": 0}]:
			if not s.shape in ["leap", "rush", "blink", "dash"]:
				continue
			for way in [[Vector2(640, 260), Vector2.UP], [Vector2(640, 690), Vector2.DOWN], [Vector2(40, 480), Vector2.LEFT], [Vector2(1240, 480), Vector2.RIGHT]]:
				for turn in [1.0, -1.0]:   # some step backwards
					p.global_position = way[0]
					p.velocity = Vector2.ZERO
					p.dash_cooldown_left = 0.0
					p.skills.cd.clear()
					p.weapons.power = 100.0
					if s.shape == "dash":
						p.try_dash((way[1] as Vector2) * turn)
					else:
						p.skills.cast(SkillsData.of(w).find(s), (way[1] as Vector2) * turn * 400.0)
					await frames(30)
					if not Rect2(0, 200, 1280, 520).has_point(p.global_position): out.append([w, s.id, p.global_position])
	check(out.is_empty(), "no skill or dash leaves the lobby %s" % [out.slice(0, 4)])
	# the sheet: its numbers follow the choice
	hub.save.selected_weapon = "sword"
	hub.save.items = {"h_ajax": {"level": 50, "lines": [["max_health", 100, 0]], "sealed": false}}
	hub.save.gems = {"sword": {"c": 1, "s1": 2, "u1_0": 1}}
	hub.refresh_hero()
	var sc := Screens.new()
	root.add_child(sc)
	sc.sheet(hub.save, p, sc.close)
	var by := func(key: String) -> Button: return sc.find_children("*", "Button", true, false).filter(func(b): return b.has_meta(key) and not b.is_queued_for_deletion())[0]
	var before := p.health.max_health
	(by.call("item") as Button).pressed.emit()
	await process_frame
	var shown := sc.find_children("*", "Label", true, false).filter(func(l): return not l.is_queued_for_deletion()).map(func(l): return l.text)
	check(p.health.max_health > before and shown.has("%.0f" % p.health.max_health), "the sheet shows what the chosen item changes, at once")
	sc.close()
	hub.queue_free()
	sc.queue_free()
	await frames(2)

## A blow already swung that lands while a skill is being cast is still a plain blow: it pays Power and is no special.
func _plain_blow() -> void:
	var rc := RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), "sword", 4)
	var p := rc.player
	var e := rc.room.add_enemy("cursed_sentinel", p.global_position + Vector2(50, 0))
	e.health.max_health = 1e7; e.health.current = 1e7
	p.mods.add("special_dmg", 1.0)
	p.mods.add("crit", -1.0)
	p.weapons._start_anim(0.3)
	p.weapons.anim_step = 0
	p.weapons.show_move("cut3")
	p.weapons.power = 0.0
	p.weapons._hit(e, 100.0, p.global_position)
	check(is_equal_approx(1e7 - e.health.current, 100.0) and p.weapons.power > 0.0 and not p.weapons.last_heavy, "a blow landing during an ability is still a plain blow")
	# what an item sets off sets off nothing itself, but its kills count
	var told := [0, 0]
	p.weapons.hit_landed.connect(func(_t, _a, _c): told[0] += 1)
	p.weapons.killed.connect(func(_t, src): told[1] += 1 if src == "proc" else 0)
	e.health.current = 5.0
	p.weapons.power = 0.0
	p.skills.proc({"shape": "nova", "mult": 1.0, "r": 200.0, "col": Color.WHITE}, e.global_position)
	check(told == [0, 1] and p.weapons.power == 0.0, "a proc sets nothing off, gives no Power, and its kill is counted")
	# --- the assassin: the fourth blow goes by the foe into its back; a shadow step leaves it open; out of the smoke he strikes far harder
	p.equip("daggers")
	for q in rc.room.enemies: if is_instance_valid(q): q.queue_free()
	rc.room.enemies.clear()
	await frames(2)
	var mark := rc.room.add_enemy("cursed_sentinel", rc.room.map.pos_of(rc.room.map.arena.get_center()))
	mark.health.max_health = 1e9; mark.health.current = 1e9; mark.cd = 9999.0
	mark.def = mark.def.duplicate(); mark.def["speed"] = 0.0
	p.global_position = mark.global_position + Vector2(-60, 0)
	p.dash_since = 99.0
	mark.face_dir = Vector2.LEFT
	p.weapons._combo_t = 0.0
	for i in 4:
		p.weapons._cd = 0.0
		p.weapons.press_primary((mark.global_position - p.global_position).normalized())
		await frames(12)
	check(p.global_position.x > mark.global_position.x + 20.0 and p.facing.x < 0.0, "the fourth dagger blow ends behind the foe, facing its back (%.0f)" % (p.global_position.x - mark.global_position.x))
	var cut := func() -> float:      # one plain hit from in front
		p.mods.set_layer("x", {"crit": -9.0})
		var had := mark.health.current
		p.weapons._hit(mark, 1000.0, mark.global_position + mark.face_dir * 50.0)
		p.mods.set_layer("x", {})
		return had - mark.health.current
	var plain: float = cut.call()
	mark.add_status("open", 0.0, 2.0)
	check(is_equal_approx(cut.call(), plain * 2.0), "a foe that stands open is stabbed in the back from any side")
	mark.status.clear()
	mark.state = "tele"; mark.state_t = 5.0
	p.skills.play(SkillsData.of("daggers")[2].merged({"slot": 2}), Vector2.RIGHT, Vector2.ZERO)
	await frames(3)
	check(p.skills.hidden() and mark.state == "move" and mark._target(p, 0.0) == null, "in the smoke he is gone: the foe drops its blow and finds nobody")
	mark.status.clear()
	check(is_equal_approx(cut.call(), plain * SkillRunner.AMBUSH), "the blow out of hiding strikes %.1f times as hard" % SkillRunner.AMBUSH)
	await frames(6)
	check(not p.skills.hidden() and is_equal_approx(cut.call(), plain) and mark._target(p, 0.0) == p, "and gives him away")
	p.equip("sword")
	mark.queue_free()
	await frames(2)
	# a Bursting Wound bursts among the living
	var a := rc.room.add_enemy("cursed_sentinel", p.global_position + Vector2(60, 0))
	var b := rc.room.add_enemy("cursed_sentinel", p.global_position + Vector2(90, 0))
	b.health.max_health = 1e6; b.health.current = 1e6
	a.add_status("doom", 0.0, 5.0)
	p.weapons._hit(a, 1e6, p.global_position)
	await frames(10)
	check(b.health.current < 1e6 and b.status.has("doom"), "the slain burst and pass the wound on")
	p.mods.set_layer("x", {"damage": 0.5}); p.mods.set_layer("x", {"damage": 0.2}); p.mods.set_layer("y", {"damage": 0.1})
	var sum := p.mods.total("damage")
	p.mods.set_layer("x", {}); p.mods.set_layer("y", {})
	check(is_equal_approx(sum, 0.3) and is_equal_approx(p.mods.total("damage"), 0.0), "stats lent under a name never stack on themselves and leave nothing behind")
	rc.queue_free()
	await frames(2)
