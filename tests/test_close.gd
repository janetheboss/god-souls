extends SceneTree
## The battle mage (the Phoenix Ledger): every spell he strikes hand to hand, bare and with each enhancement. Who stands close is struck, who stands far off is not, and he
## is healed by it. Each enhancement still makes something else of its spell, the cards tell it, and without the pieces he has his spells back.

var fails := 0
var rc: RunController
var p: Player
var rm: Room

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1
func frames(n: int) -> void: for i in n: await physics_frame

func foe(at: Vector2) -> Enemy:
	var e := rm.add_enemy("cursed_sentinel", at)
	e.health.max_health = 1e9
	e.health.current = 1e9
	e.def = e.def.duplicate()
	e.def["speed"] = 0.0
	e.cd = 9999.0
	return e

func hurt(e: Enemy) -> float: return 1e9 - e.health.current

func _init() -> void:
	FoeTricks.still = true
	SaveService.path = "user://test_close_%d.json" % OS.get_process_id()
	SaveService.reset()
	await process_frame
	var bad := []
	for id in CloseData.SPELLS:      # they read what their shapes read, and keep what everything else goes by
		var s: Dictionary = CloseData.SPELLS[id]
		var raw := SkillsData.find(id)
		for k in ["id", "tag", "el", "name"]: if s[k] != raw[k]: bad.append("%s: another %s" % [id, k])
		for r in [{}] + s.runes:
			var o: Dictionary = s.merged(r, true)
			for k in o: if not k in SkillsData.READS[o.shape] + SkillsData.ALL_READ + ["id", "move", "text", "runes"] and (r.has(k) or not r.has("shape")): bad.append("%s / %s: %s" % [id, r.get("name", "-"), k])
			for what in ["leaves", "trail", "also"]: for k in o.get(what, {}): if not k in SkillsData.READS[o[what].shape] + SkillsData.ALL_READ: bad.append("%s / %s, %s: %s" % [id, r.get("name", "-"), what, k])
			if o.shape in SkillRunner.HIS and not raw.shape in SkillRunner.HIS and not id in ["falling_sun", "unmaking_ray"]: bad.append("%s / %s cannot go off by itself" % [id, r.get("name", "-")])
		if s.runes.map(func(r): return r.name) != raw.runes.map(func(r): return r.name): bad.append("%s: other enhancements" % id)
	check(CloseData.SPELLS.size() == 9 and bad.is_empty(), "nine spells, written as spells are %s" % [bad.slice(0, 6)])
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), "mage", 4)
	rm = rc.room
	p = rc.player
	p.controls_enabled = false
	rm.packs.clear()
	rm.kill_all()
	rm._strike_t = 99999.0
	rc.dropped = 99
	rc.set_process(false)
	await frames(5)
	var o := rm.map.pos_of(rm.map.arena.get_center())
	var ids := RelicsData.pieces("phoenix").slice(0, 2)
	for id in CloseData.SPELLS:
		var said := {}
		for k in range(-1, 4):
			for n in rm.get_children(): if n is Projectile or n is SkillField or n is Enemy or n is Remains or n is Fx: n.free()
			rm.enemies.clear()
			rm.remains.clear()
			p.weapons._seen_at = Vector3i(-1, -1, 0)
			var tree := GemData.fresh("mage")
			tree.bar = [id] + ["elemental", "spell_boost", "mail_of_frost"]
			if k >= 0:
				tree.own["%s:%d" % [id, k]] = 1
				tree.pick[id] = k
			p.skills.clear()
			p.legend.clear()
			p.equip("mage", tree)
			rc.rs.relics.clear()
			rc.rs.items.clear()
			for q in ids: rc.rs.equip(q, p, "", ItemData.of(0, q))
			p.global_position = o
			p.velocity = Vector2.ZERO
			p._fling_t = 0.0
			p.facing = Vector2.RIGHT
			p.weapons.power = 100.0
			var by := foe(o + Vector2(105, 0))
			var off := foe(o + Vector2(-560, 0))
			await frames(2)
			p.health.current = p.health.max_health * 0.5
			p.weapons._drain_left = p.health.max_health * 0.12
			var s := p.skills.def(0)
			var ok := p.skills.cast(0, Vector2(105, 0))
			await frames(roundi((minf(s.get("dur", 0.3), 3.0) + 0.9 + (s.get("wait", 0.0) as float) + (s.get("times", 1) as int) * (s.get("gap", 0.0) as float)) * 60.0))
			var name: String = "%s / %s" % [s.name, CloseData.SPELLS[id].runes[k].name if k >= 0 else "-"]
			var heals := p.health.current / p.health.max_health - 0.5
			if not (ok and hurt(by) > 0.0 and hurt(off) == 0.0 and heals > 0.02): check(false, "%s: close %.0f, far %.0f, healed %.2f" % [name, hurt(by), hurt(off), heals])
			said[str([s.shape, s.get("r"), s.get("mult"), s.get("times"), s.get("leaves"), s.get("sway"), s.get("cost"), s.get("cd"), s.get("n"), s.get("shelter"), s.get("charges"), s.get("trail"), s.get("w"), s.get("arc")])] = true
		check(said.size() == 5, "%s: struck close, never far, it heals, and each enhancement makes something else of it" % CloseData.SPELLS[id].name)
	# with a gamepad he runs up to whom he means before he strikes, and leaps from where he is
	var tree_ := GemData.fresh("mage")
	tree_.bar = ["fireball", "unmaking_ray", "falling_sun", "ring_of_frost"]
	p.equip("mage", tree_)
	for q in ids: rc.rs.equip(q, p, "", ItemData.of(0, q))
	var reach := []
	for i in 4:
		p._want = i
		reach.append(p._blow_reach())
	p._want = -1
	check(reach[0] > 120.0 and reach[0] < 205.0 and reach[1] < 235.0 and reach[2] == INF and reach[3] < 330.0, "a gamepad takes him within reach of each blow %s" % [reach])
	# what items change about them is not lost
	var lash := SkillsData.with_rune(CloseData.SPELLS.fireball, -1)
	SkillRunner.tune(lash, [LegendData.ITEMS.w_orb_phanes[0].tune])
	var spear := SkillsData.with_rune(CloseData.SPELLS.ice_teeth, -1)
	SkillRunner.tune(spear, [LegendData.ITEMS.w_staff_ruyi[1].tune])
	var leaps := SkillsData.with_rune(CloseData.SPELLS.leaping_light, -1)
	SkillRunner.tune(leaps, [LegendData.ITEMS.m_nuada[0].tune])
	check(lash.times == 3 and is_equal_approx(spear.r, 215.0 * 1.5) and leaps.leaves.n == 6 and leaps.times == 1 and CloseData.SPELLS.leaping_light.leaves.n == 3, "more balls are more lashes, a bigger lance a longer one, more leaps more leaps")
	# he is not healed without end, and more while he is badly hurt
	var most := []
	for share in [0.7, 0.2]:
		p.weapons._drain_left = 0.0
		p.health.current = p.health.max_health * share
		var sum := 0.0
		for i in 60:
			p.health.current = p.health.max_health * share
			p.weapons.hit_with(rm.enemies[0], 1e5, p.global_position, "fireball")
			sum += p.health.current / p.health.max_health - share
			await physics_frame
		most.append(sum)
	check(absf(most[0] - 0.05) < 0.015 and absf(most[1] - 0.075) < 0.02, "at most 5%% of his life a second, half as much again below 40%% %s" % [most.map(func(v): return snappedf(v, 0.001))])
	# off with the pieces, and he throws again
	rc.rs.take_off(rc.rs.relics.keys()[0], p)
	check(not p.skills.close and CloseData.SPELLS.keys().all(func(id): return not p.skills.made(id).has("close")) and p.skills.made("fireball").shape == "bomb" and p.weapons.def.kind == "projectile", "one piece less, and every spell is what it was")
	check(LegendData.tier_text("phoenix", 0).contains("Fireball") and CloseData.SPELLS.keys().all(func(id): return not SkillsData.find("close:" + id).is_empty() and LegendData.tier_marked("phoenix", 0)[0].contains("close:" + id)), "the set's card names all nine, and each word leads to the spell as he strikes it")
	rc.queue_free()
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
