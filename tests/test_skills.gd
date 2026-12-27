extends SceneTree
## Spells beside everything else (each by itself: test_spells.gd): in the lobby, on the sheet, next to a plain blow, out of hiding, in a beast's
## shape; what the slain pass on, and what is lent under a name. Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_skills.gd

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func _init() -> void:
	FoeTricks.still = true
	SaveService.path = "user://test_skills_save.json"
	SaveService.reset()
	await process_frame
	await _lobby()
	await _plain_blow()
	await _shapes()
	var bare: Array = []
	for c in ClassData.ORDER:
		if WeaponArt.face(c) == null: bare.append(c)
		for s in SkillsData.of(c): if WeaponArt.skill_icon(s.id) == null: bare.append(s.id)
	for a in ClassData.ARMS: if WeaponArt.blow_icon(a) == null: bare.append(a)
	check(bare.is_empty(), "every spell, every arm's blow and every class has its picture %s" % [bare])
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
	for w in ClassData.ORDER:
		hub.save["class"] = w
		hub.refresh_hero()
		for s in SkillsData.of(w) + [{"id": "dash", "shape": "dash", "cost": 0}]:
			if not s.shape in ["leap", "rush", "blink", "dash", "flip", "ride"]:
				continue
			for way in [[Vector2(1270, 250), Vector2.UP], [Vector2(1440, 850), Vector2.DOWN], [Vector2(220, 560), Vector2.LEFT], [Vector2(2660, 700), Vector2.RIGHT]]:
				for turn in [1.0, -1.0]:   # some step backwards
					p.global_position = way[0]
					p.velocity = Vector2.ZERO
					p.dash_cooldown_left = 0.0
					p.skills.cd.clear()
					p.weapons.power = 100.0
					if s.shape == "dash":
						p.try_dash((way[1] as Vector2) * turn)
					else:
						p.skills.bar[0] = s.id
						p.skills.cast(0, (way[1] as Vector2) * turn * 400.0)
					for f in 30 if s.shape != "ride" else 150:
						if p.skills.riding(): p.velocity = (way[1] as Vector2) * turn * p.move_speed()
						await physics_frame
					if (Hub._laid[0] as RiftMap).at((Hub._laid[0] as RiftMap).cell_of(p.global_position)) != 1: out.append([w, s.id, p.global_position])
	check(out.is_empty(), "no skill or dash leaves the lobby %s" % [out.slice(0, 4)])
	# the sheet: its numbers follow the choice
	hub.save["class"] = "knight"
	hub.save.worn["knight"] = {}
	hub.save.items = {}
	Chest.put(hub.save, {"id": "h_ajax", "level": 50, "rank": 0, "lines": [["max_health", 100, 0]], "sealed": false})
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
	rc.start(SaveService.defaults(), "knight", 4)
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
	p.equip("monk")
	p.weapons.hold("daggers")
	for q in rc.room.enemies: if is_instance_valid(q): q.queue_free()
	rc.room.enemies.clear()
	rc.room.packs.clear()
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
	mark.state = "tele"; mark.state_t = 5.0
	p.skills.play(SkillsData.find("cover_of_night"), Vector2.RIGHT, Vector2.ZERO)
	await frames(3)
	check(p.skills.hidden() and mark.state == "move" and mark._target(p, 0.0) == null, "in the dark he is gone: the foe drops its blow and finds nobody")
	mark.status.clear()
	check(is_equal_approx(cut.call(), plain * SkillRunner.AMBUSH), "the blow out of hiding strikes %.1f times as hard" % SkillRunner.AMBUSH)
	await frames(6)
	check(not p.skills.hidden() and is_equal_approx(cut.call(), plain) and mark._target(p, 0.0) == p, "and gives him away")
	p.equip("knight")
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
	var own := p.mods.total("damage")
	p.mods.set_layer("x", {"damage": 0.5}); p.mods.set_layer("x", {"damage": 0.2}); p.mods.set_layer("y", {"damage": 0.1})
	var sum := p.mods.total("damage")
	p.mods.set_layer("x", {}); p.mods.set_layer("y", {})
	check(is_equal_approx(sum, own + 0.3) and is_equal_approx(p.mods.total("damage"), own), "stats lent under a name never stack on themselves and leave nothing behind")
	rc.queue_free()
	await frames(2)

## The druid's beasts come with the spell: each fights in its own way, a wound stays a wound, nature's magic or a while without a blow makes a man of him.
func _shapes() -> void:
	var rc := RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	var save := SaveService.defaults()
	save.worn["druid"] = {}
	rc.start(save, "druid", 4)
	var p := rc.player
	p.controls_enabled = false
	p.health.god = true
	rc.room.packs.clear()
	rc.room.kill_all()
	var own := p.weapons.def.duplicate()
	var arm := p.weapons.weapon_id
	var life := p.health.max_health
	var go := func(id: String) -> bool:
		p.skills.bar[0] = id
		p.skills.cd.clear()
		p.weapons.power = 100.0
		return p.skills.cast(0, Vector2.RIGHT * 100.0)
	for q in [["crushing_paws", "bear"], ["rending_claws", "wolf"], ["trample", "bear"], ["rabid_bite", "wolf"]]:
		p.health.current = p.health.max_health * 0.5
		go.call(q[0])
		await frames(20)
		check(p.skills.form == q[1] and p.weapons.def.cooldown != own.cooldown and absf(p.health.current / p.health.max_health - 0.5) < 0.05 and p.weapons.weapon_id == arm, "%s: he is the %s, as hurt as he was" % q)
	go.call("great_hunt")
	await frames(2)
	check(p.skills.form == "wolf", "calling the pack leaves him the wolf")
	go.call("storm_call")
	await frames(2)
	check(p.skills.form == "" and p.weapons.def == own and is_equal_approx(p.health.max_health, life), "calling the storm makes a man of him")
	go.call("crushing_paws")
	await frames(int(SkillRunner.BEAST_S * 60.0) - 60)
	var still := p.skills.form
	await frames(90)
	check(still == "bear" and p.skills.form == "", "and so do eight seconds without a blow")
	go.call("great_bear")
	await frames(2)
	go.call("storm_call")
	await frames(2)
	var as_man := p.skills.form
	go.call("rending_claws")
	await frames(2)
	check(as_man == "bear" and p.skills.form == "bear", "nothing turns the great bear back, or into a wolf")
	await frames(11 * 60)
	check(p.skills._beast_hold > 0.0, "for twelve seconds")
	await frames(2 * 60 + int(SkillRunner.BEAST_S * 60.0))
	check(p.skills.form == "", "then he is himself")
	go.call("crushing_paws")
	p.health.god = false
	p.health.take_damage(1e9)
	await frames(3)
	check(p.health.is_dead(), "a dead bear is dead")
	rc.queue_free()
	await frames(2)
