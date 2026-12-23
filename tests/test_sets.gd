extends SceneTree
## godot --headless --path . --script res://tests/test_sets.gd
## The nine set-equipment sets: tiers turn on and off with the pieces, meters clamp, ultimates end, summons and pets are
## real bodies with limits, the caps hold.

var fails := 0
func check(ok: bool, name: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)
	if not ok: fails += 1

var room: TestRoom
var p: Player

func pieces(sid: String) -> Array[String]:
	var out: Array[String] = []
	for id in RelicsData.all():
		if RelicsData.get_def(id).set == sid:
			out.append(id)
	return out

func wear(sid: String, n: int) -> RunState:
	var rs := RunState.new()
	var ps := pieces(sid)
	rs.weapon_id = RelicsData.get_def(ps[0]).weapon
	p.equip(rs.weapon_id)
	for i in n:
		rs.equip(ps[i], p)
	return rs

func strip(rs: RunState) -> void:
	rs.relics.clear()
	rs.refresh(p)
	p.set_fx.clear_all()

func foe(at: Vector2, id: String = "spawnling") -> Enemy:
	var e := Enemy.new()
	e.setup(id)
	e.position = at
	room.add_child(e)
	return e

func frames(n: int) -> void:
	for i in n: await physics_frame

func _init() -> void:
	SaveService.path = "user://test_save.json"
	room = load("res://scenes/test_room.tscn").instantiate()
	root.add_child(room)
	await process_frame
	await physics_frame
	p = room.player
	for n in room.get_children():
		if n is TrainingDummy: n.queue_free()
	var fx := p.set_fx
	# --- data: nine sets, six pieces each in their own slots, only for their weapon
	var nine := ["holy", "dragon", "demon", "berserker", "cyber", "metal", "revenant", "wildhunt", "tempest"]
	var want_w := {"holy": "spear", "dragon": "spear", "demon": "spear", "berserker": "sword", "cyber": "sword", "metal": "hammer", "revenant": "hammer", "wildhunt": "bow", "tempest": "bow"}
	for sid in nine:
		var ps := pieces(sid)
		var kinds := {}
		for id in ps: kinds[RelicsData.get_def(id).kind] = true
		check(ps.size() == 6 and kinds.size() == 6 and ps.all(func(id: String) -> bool: return RelicsData.get_def(id).weapon == want_w[sid]), "%s: 6 pieces, 6 slots, %s only" % [sid, want_w[sid]])
		check(not RelicsData.pool("gun").any(func(id: String) -> bool: return RelicsData.get_def(id).set == sid), "%s never drops on a gun run" % sid)
	check(not RelicsData.pool("sword").has("g_holy_head") and RelicsData.pool("spear").has("g_holy_head"), "a spear set piece drops only on spear runs")
	check(RelicsData.slots_for("arm_l") == (["arm_l"] as Array[String]), "a left-arm piece fits only the left arm")
	# --- tiers turn on with 2/4/6 pieces and off when a piece comes off
	for sid in nine:
		var rs := wear(sid, 1)
		var t1 := fx.tier(sid)
		rs.equip(pieces(sid)[1], p)
		var t2 := fx.tier(sid)
		rs.equip(pieces(sid)[2], p); rs.equip(pieces(sid)[3], p)
		var t4 := fx.tier(sid)
		rs.equip(pieces(sid)[4], p); rs.equip(pieces(sid)[5], p)
		var t6 := fx.tier(sid)
		var gone_slot: String = rs.relics.find_key(pieces(sid)[5])
		rs.relics.erase(gone_slot)
		rs.refresh(p)
		check(t1 == 0 and t2 == 1 and t4 == 2 and t6 == 3 and fx.tier(sid) == 2, "%s: tiers 0/1/2/3 with 1/2/4/6 pieces, back to 2 with 5" % sid)
		strip(rs)
		check(fx.tier(sid) == 0 and p.mods.total("damage") < 0.0001, "%s: every bonus goes when the pieces come off" % sid)
	var rs6 := wear("holy", 6)
	check(not rs6.equip("g_holy_head", p), "the same piece can't be worn twice")
	strip(rs6)
	# --- Berserker: Rage from damage taken (with an internal cooldown), capped, ultimate ends and resets it
	var rs := wear("berserker", 6)
	p.health.reset()
	for i in 20:
		p.health._iframes = 0.0
		p.hurt(30.0, p.global_position + Vector2(50, 0))
		p.health.heal(999.0)
	check((fx.meter.get("berserker", 0.0) as float) > 0.0 and (fx.meter.get("berserker", 0.0) as float) < 30.0, "berserker: 20 blows at once give Rage only once (internal cooldown)")
	fx.meter["berserker"] = 250.0
	fx.gain("berserker", "kill")
	check(fx.meter.berserker <= SetMechanicsData.METER_CAP, "berserker: Rage never passes 100")
	check(fx.press_ultimate() and fx.ult_set == "berserker" and p.mods.total("armor") <= 0.6, "berserker: F at 100 Rage unleashes the Dread Beast; damage reduction stays under the global cap")
	fx.gain("berserker", "kill", 10.0)
	check(not fx.press_ultimate(), "berserker: no second transformation while one runs")
	fx.ult_left = 0.01
	await frames(3)
	check(fx.ult_set == "" and fx.meter.get("berserker", 0.0) == 0.0 and (fx.ult_cd.berserker as float) > 20.0 and absf(p.mods.total("damage") - 0.0) < 0.0001, "berserker: the transformation ends, Rage resets, cooldown starts, its stats go")
	strip(rs)
	# --- Holy Corpse: impalement stacks on one foe, execution on a heavy at 5, Sacred Wound
	rs = wear("holy", 4)
	var e := foe(p.global_position + Vector2(90, 0))
	await frames(2)
	p.facing = Vector2.RIGHT
	for i in 5:
		p.weapons.anim_special = false
		p.weapons.anim_step = 0
		p.weapons._hit(e, 1.0, p.global_position)
	check(fx.impale == 5, "holy: five hits on one foe build five stacks")
	var hp0 := e.health.current
	p.weapons.anim_special = true
	p.weapons._hit(e, 1.0, p.global_position)
	p.weapons.anim_special = false
	check(fx.impale == 0 and e.status.has("wound") and hp0 - e.health.current > 20.0, "holy: a heavy at 5 stacks is a Holy Execution that wounds")
	e.queue_free()
	strip(rs)
	# --- Dragon (4): burn and poison on the same foe; breath at full Fury
	rs = wear("dragon", 4)
	e = foe(p.global_position + Vector2(80, 0))
	await frames(2)
	e.ignite(1.0, 5.0)
	e.add_status("poison", 1.0, 5.0)
	check(e.is_burning() and e.is_poisoned(), "dragon (4): a foe can burn and be poisoned at once")
	fx.meter["dragon"] = 100.0
	hp0 = e.health.current
	p.facing = Vector2.RIGHT
	var pu := fx.press_ultimate()
	check(pu and fx.meter.dragon < 10.0 and (not is_instance_valid(e) or e.health.current < hp0), "dragon: F at full Fury breathes fire and spends it")
	if is_instance_valid(e): e.queue_free()
	strip(rs)
	# --- Demon: real summons with health, a cap, army ignores it, foes turn on them for a while (never bosses)
	rs = wear("demon", 2)
	fx.meter["demon"] = 100.0
	check(fx.press_summon(), "demon: C summons with Soul Energy")
	fx._summon_cd = 0.0
	fx.press_summon()
	fx._summon_cd = 0.0
	check(not fx.press_summon() and fx.allies.size() == 2, "demon (2): at most two summons")
	var imp: Ally = fx.allies[0]
	check(imp.kind == "imp" and imp.health.max_health > 0.0 and imp.is_in_group("ally") and is_equal_approx(fx.meter.demon, 60.0), "demon: an Imp is a body with health (20 Soul each)")
	e = foe(imp.global_position + Vector2(60, 0))
	await frames(20)
	check(e._aggro == imp or e._aggro is Ally, "an ordinary foe next to a summon fights it")
	await frames(200)
	check(not is_instance_valid(e) or e._aggro == null or e._aggro_t > 0.0, "a foe's attention on a summon lasts a few seconds at most")
	check(imp.hurt(9999.0, Vector2.ZERO) or not is_instance_valid(imp), "summons die")
	await frames(2)
	check(fx.allies.size() <= 1, "a dead summon leaves the list")
	if is_instance_valid(e): e.queue_free()
	strip(rs)
	rs = wear("demon", 6)
	check(fx.press_ultimate() and fx.allies.size() == 6, "demon (6): Army of the Damned calls six past the cap")
	fx.ult_left = 0.01
	await frames(3)
	check(fx.ult_set == "", "demon: the army's ultimate ends")
	strip(rs)
	check(fx.allies.is_empty(), "taking the set off sends its summons away")
	# --- Wild Hunt: pets per tier, Pack Bond counts the living, they come back
	rs = wear("wildhunt", 4)
	await frames(3)
	var kinds2 := fx.allies.map(func(a: Ally) -> String: return a.kind)
	check(kinds2.has("bat") and kinds2.has("hound") and kinds2.size() == 2, "wild hunt (4): a bat and a hound")
	check(absf((fx._temp.bond as Dictionary).get("damage", 0.0) - 0.10) < 0.001, "wild hunt (4): +10% damage with both alive")
	(fx.allies.filter(func(a: Ally) -> bool: return a.kind == "hound")[0] as Ally).hurt(9999.0, Vector2.ZERO)
	await frames(3)
	check(absf((fx._temp.bond as Dictionary).get("damage", 0.0) - 0.05) < 0.001, "wild hunt: a dead pet stops counting for Pack Bond")
	fx._pet_wait["hound"] = 0.0
	await frames(3)
	check(fx.allies.any(func(a: Ally) -> bool: return a.kind == "hound"), "wild hunt: a pet comes back after its wait")
	strip(rs)
	# --- Tempest: the bow's special is the barrage, it can't be restarted mid-way
	rs = wear("tempest", 2)
	e = foe(p.global_position + Vector2(150, 0))
	await frames(2)
	p.weapons._special_cd = 0.0
	check(p.weapons.press_special(Vector2.RIGHT) and fx.storm_left > 0.0, "tempest: the special starts the barrage")
	var left := fx.storm_left
	p.weapons._special_cd = 0.0
	var specials := [0]
	p.weapons.special_used.connect(func() -> void: specials[0] += 1)
	check(not p.weapons.press_special(Vector2.RIGHT) and fx.storm_left <= left and specials[0] == 0, "tempest: a press mid-barrage is refused (no restart, no second special signal)")
	hp0 = e.health.current
	await frames(90)
	check(not is_instance_valid(e) or e.health.current < hp0, "tempest: the arrows hit")
	if is_instance_valid(e): e.queue_free()
	strip(rs)
	# --- Cyber Samurai: a dash into a blow is a parry (no damage, Overcharge); a second dash charge
	rs = wear("cyber", 4)
	p.health.reset()
	await frames(40)
	check(p.try_dash(Vector2.RIGHT), "cyber: dash")
	var hp1 := p.health.current
	check(not p.hurt(20.0, p.global_position + Vector2(30, 0)) and p.health.current == hp1 and (fx.meter.get("cyber", 0.0) as float) >= 12.0, "cyber: a blow in the first moment of a dash is parried (+12 Overcharge)")
	await frames(20)
	check(p.try_dash(Vector2.LEFT), "cyber (Servo Greaves): a second dash while the cooldown runs")
	strip(rs)
	# --- Metalhead: hits in a row add damage, a hit on you breaks the chain
	rs = wear("metal", 4)
	await frames(30)   # the cyber test's dash ends first
	fx._chain = 20
	var big := fx.hit_mult(p, false)
	p.health.reset()
	p.health._iframes = 0.0
	p.hurt(5.0, p.global_position)
	check(absf(big - 1.2) < 0.001 and fx._chain == 0, "metal (4): chain caps at +20% and breaks when you are hit")
	strip(rs)
	# --- healing from sets is capped per second
	p.health.current = 1.0
	fx._heal_used = 0.0
	for i in 50: fx._heal(0.05)
	check(p.health.current - 1.0 <= SetMechanicsData.HEAL_PER_S_CAP * p.health.max_health + 0.01, "set healing is capped per second")
	# --- equipment screen text
	var lines := Screens._set_lines("berserker", 4)
	check((lines[0][0] as String).begins_with("2/6 Living Armour: ACTIVE") and (lines[2][0] as String).contains("LOCKED (2 more)"), "set lines read 2/6 ... ACTIVE and 6/6 ... LOCKED")
	# --- real room changes with summons and pets out (allies are freed with the old room)
	room.queue_free()
	for wid in ["bow", "spear"]:
		var rc := RunController.new()
		root.add_child(rc)
		rc.start(SaveService.defaults(), wid, 7)
		rc.room.packs.clear()
		await frames(3)
		var sid := "wildhunt" if wid == "bow" else "demon"
		for id in pieces(sid): rc.rs.equip(id, rc.player)
		var sfx := rc.player.set_fx
		if sid == "demon":
			sfx.meter["demon"] = 100.0
			sfx.press_summon()
			sfx.press_ultimate()
		await frames(5)
		var before := sfx.allies.size()
		rc.jump(0)
		await process_frame
		await frames(5)
		var valid := sfx.allies.all(func(a) -> bool: return is_instance_valid(a))
		var here := sfx.allies.all(func(a) -> bool: return is_instance_valid(a) and a.get_parent() == rc.room)
		if sid == "wildhunt":
			check(before == 4 and valid and here and sfx.allies.size() == 4, "wild hunt: after a room change the four pets come back in the new room")
		else:
			check(before >= 6 and valid and sfx.allies.is_empty(), "demon: summons are gone after a room change and the list holds no freed ones")
			check(sfx.press_summon() or sfx.ult_set != "", "demon: summoning still works in the next room")
		rc.queue_free()
		await frames(2)
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
