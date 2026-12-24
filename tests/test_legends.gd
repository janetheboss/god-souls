extends SceneTree
## Every power of every legendary and set tier, set off for real in a rift: the hero wears only that, does what sets it off,
## and something must be measurably different from the bare hero. Text is written from the same data and checked for holes.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_legends.gd

var fails := 0
var rc: RunController
var p: Player
var rm: Room
var foes: Array[Enemy] = []

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func stage(pw: Dictionary, weapon: String) -> void:
	for n in rm.get_children():
		if n is Projectile or n is SkillField or n is Ally or n is Enemy or n is Remains or n is Fx: n.free()
	rm.enemies.clear()
	rm.remains.clear()
	foes.clear()
	p.weapons._seen_at = Vector2i(-1, -1)   # freed in the middle of a tick, as the game never does
	if p.weapons.weapon_id != weapon: p.equip(weapon)
	p.legend.wear({})
	p.legend.clear()
	p.set_fx.clear_all()
	p.mods.set_layer("test", {})
	p.skills.clear()
	p.skills.cd.clear()
	p.set_fx.allies.clear()
	p.mods.clear()
	p.apply_mods()
	p.health.reset()
	p.health._iframes = 0.0
	p.health.current = p.health.max_health * 0.6
	p.weapons.power = 40.0
	p.weapons._paid = false
	p.potion_cd = 0.0
	p.dash_cooldown_left = 0.0
	p._dash_left = 0.0
	p._fling_t = 0.0
	p.velocity = Vector2.ZERO
	p.dash_since = 99.0
	p.collision_mask = 1
	p.health.invulnerable = false
	p.weapons.rng.seed = 5
	p.skills.rng.seed = 5
	p.legend.rng.seed = 5
	p.global_position = rm.map.pos_of(rm.map.arena.get_center())
	p.facing = Vector2.RIGHT
	for i in 5: _foe(p.global_position + Vector2.from_angle(i * 1.25) * 85.0)
	if not pw.is_empty():
		p.legend.wear({"k": pw})
	p.apply_mods()

func _foe(at: Vector2, hp: float = 1e7) -> Enemy:
	var e := rm.add_enemy("cursed_sentinel", at)
	e.health.max_health = hp
	e.health.current = hp
	e.def = e.def.duplicate()
	e.def["speed"] = 0.0
	e.cd = 9999.0
	foes.append(e)
	return e

func lost() -> float:
	return foes.reduce(func(a: float, e) -> float: return a + (1e7 - e.health.current if is_instance_valid(e) and e.health.max_health > 1e6 else 0.0), 0.0)

## Does what the power waits for, once.
func trigger(pw: Dictionary) -> void:
	p.health._iframes = 0.0
	p.weapons.power = maxf(p.weapons.power, 40.0)
	match pw.get("on", "") as String:
		"hit", "crit":
			if pw.on == "crit": p.mods.set_layer("test", {"crit": 0.75})
			for i in 12:
				if int(pw.get("by", -1)) >= 0:
					var s := p.skills.def(int(pw.by))
					p.weapons.hit_with(foes[i % 5], 1.0, p.global_position, s.id as String, 1.0)
				else:
					p.weapons._hit(foes[i % 5], 1.0, p.global_position)
		"kill", "elite":
			for i in 13:
				var e := _foe(p.global_position + Vector2(60, 20), 1.0)
				e.elite = pw.on == "elite"
				foes.erase(e)
				p.weapons._hit(e, 1e5, p.global_position)
		"hurt": p.hurt(3.0, p.global_position + Vector2(10, 0))
		"dash":
			p.dash_cooldown_left = 0.0
			p.try_dash(Vector2(0, 1))
		"potion":
			p.potion_cd = 0.0
			p.health.current = p.health.max_health * 0.3
			p.drink()
		"orb": p.orb_taken.emit()
		"q", "w", "e", "r", "cast":
			var i := maxi("qwer".find(pw.on), 0) if pw.on != "cast" else 0
			p.skills.cd.clear()
			p.weapons.power = 60.0
			for k in 40:
				if p.skills.cast(i, Vector2(90, 0)): break
				await physics_frame   # still in the air from the last one

func try_power(name: String, pw: Dictionary, weapon: String) -> void:
	var txt := LegendData.describe(pw, weapon if pw.has("tune") or pw.has("by") or pw.get("on", "") in ["q", "w", "e", "r"] else "")
	if txt.length() < 10 or txt.contains("%") and txt.contains("%s") or txt.contains("{") or txt.contains(": ,") or txt.ends_with(": "):
		check(false, "%s reads badly: %s" % [name, txt])
	if pw.has("joker") or pw.has("wheel"):
		return   # _new_ones
	var ok := true
	var why := ""
	stage({}, weapon)
	if pw.has("tune"):
		var i := maxi(int(pw.tune.slot), 0)
		var bare := p.skills.def(i).duplicate()
		stage(pw, weapon)
		var now := p.skills.def(i)
		for k in (pw.tune.get("times", {}) as Dictionary).keys() + (pw.tune.get("add", {}) as Dictionary).keys() + (pw.tune.get("set", {}) as Dictionary).keys() + (["mult"] if pw.tune.has("mult") else []):
			if str(bare.get(k)) == str(now.get(k)):
				ok = false
				why = "%s unchanged" % k
			if not (pw.tune.get("set", {}) as Dictionary).has(k) and not bare.has(k) and not (k == "n" and now.shape == "wave"):
				ok = false
				why = "the ability has no %s" % k
		if ok and float(pw.tune.get("mult", 1.0)) > 1.0:   # and the damage follows, not only the number
			var dealt := []
			for with in [false, true]:
				stage(pw if with else {}, weapon)
				if p.skills.def(i).shape == "corpse":
					for k in 3: Remains.leave(rm, p.global_position + Vector2(60 + 20 * k, 0), {}, Color.WHITE, 12.0)
				p.weapons.power = 100.0
				p.weapons.rng.seed = 5
				p.skills.rng.seed = 5
				p.skills.cast(i, Vector2(90, 0))
				await frames(int((float(p.skills.def(i).get("dur", 0.3)) + 0.7) * 60.0))
				dealt.append(lost())
			if dealt[1] < dealt[0] * (1.0 + (float(pw.tune.mult) - 1.0) * 0.5):
				ok = false
				why = "deals %.0f, bare %.0f" % [dealt[1], dealt[0]]
		check(ok, "%s: %s%s" % [name, txt, "" if ok else "   <- " + why])
		return
	if pw.has("mods") and not pw.has("while"):
		stage(pw, weapon)
		for k in pw.mods: ok = ok and p.mods.total(k) > 0.0
		check(ok, "%s: %s" % [name, txt])
		return
	if pw.has("save"):
		stage(pw, weapon)
		p.hurt(1e9, p.global_position)
		var lives := not p.health.is_dead() and absf(p.health.current / p.health.max_health - (pw.save as float)) < 0.01
		check(lives and not p.legend._refuse_death(), "%s: %s" % [name, txt])
		return
	if pw.has("vs"):
		stage(pw, weapon)
		var e := foes[0]
		var before := p.legend.against(e)
		match pw.vs as String:
			"burning": e.ignite(1.0, 3.0)
			"poisoned": e.add_status("poison", 1.0, 3.0)
			"held": e.chill_t = 2.0
			"doomed": e.add_status("doom", 0.0, 3.0)
			"dying": e.health.current = 1e6
			"elite": e.elite = true
			"far": e.global_position.x += 400.0
		if pw.vs == "whole": before = 1.0
		check(is_equal_approx(p.legend.against(e), 1.0 + (pw.more as float)) and is_equal_approx(before, 1.0), "%s: %s" % [name, txt])
		return
	if pw.has("while"):
		stage(pw, weapon)
		var want := 1.0
		p.health.current = p.health.max_health * 0.6
		match pw["while"] as String:
			"hurt": p.health.current = p.health.max_health * 0.2
			"whole": p.health.current = p.health.max_health
			"rich": p.weapons.power = 95.0
			"form": p.legend._r_at = p.legend._t
			"per":
				match pw.per as String:
					"ally": p.set_fx.call_ally("skill", "hound", 5.0); p.set_fx.call_ally("skill", "hound", 5.0); want = 2.0
					"sentry":
						p.skills._made[2]["max"] = 2
						for k in 2: p.skills.play(p.skills.def(2), Vector2.RIGHT, Vector2(80, 0))
						want = 2.0
					"burning":
						for e in foes: e.ignite(1.0, 9.0)
						want = 5.0
		if pw["while"] == "unhurt": p.legend._hurt_at = -99.0
		for i in 16:
			if pw["while"] == "moving": p.velocity = Vector2(300, 0)
			await physics_frame
		if pw["while"] == "moving":
			p.velocity = Vector2(300, 0)
			p.legend._physics_process(0.0)
		for k in pw.mods:
			if not is_equal_approx(p.mods.layer("legend_k").get(k, 0.0) as float, (pw.mods[k] as float) * want):
				ok = false
				why = "%s is %s" % [k, p.mods.layer("legend_k").get(k, 0.0)]
		check(ok, "%s: %s%s" % [name, txt, "" if ok else "   <- " + why])
		return
	# what is set off: the same deeds without it, then with it
	var tick: bool = pw.on == "tick"
	var res: Array = []
	for with in [false, true]:
		stage(pw if with else {}, weapon)
		if pw.has("chorus"):
			p.set_fx.call_ally("skill", "hound", 9.0)
			p.set_fx.allies[0].def = p.set_fx.allies[0].def.duplicate()
			p.set_fx.allies[0].def["dmg"] = 0.0
		if pw.get("need", "") == "form": p.legend._r_at = p.legend._t
		var seen := {"ward": 0.0, "heal": 0.0, "power": 0.0, "cool": 0.0, "ally": 0, "buff": {}, "sway": false, "lost": 0.0}
		if tick: p.legend._every.clear()
		for go in 1 if tick else (36 if pw.has("chance") else 2):
			if pw.has("cool"):
				for s in p.skills._made: p.skills.cd[s.id] = 50.0
			var hp := p.health.max_health * 0.5
			p.health.current = hp
			var pow0 := 40.0
			p.weapons.power = pow0
			await trigger(pw)
			seen.power = maxf(seen.power, p.weapons.power - (60.0 if pw.on in ["q", "w", "e", "r", "cast"] else pow0))
			if pw.has("cool"): seen.cool = maxf(seen.cool, 50.0 - (p.skills.cd.values().filter(func(v): return v > 0.0 or true).min() as float)) if not pw.on in ["q", "w", "e", "r", "cast"] else maxf(seen.cool, 99.0 if (p.skills.cd.get(p.skills.def(int(pw.cool[0])).id, 0.0) as float) <= 0.0 else 0.0)
			seen.heal = maxf(seen.heal, p.health.current - hp)
			for k in (int((pw.every as float) * 60.0) + 40) if tick else 3 if pw.has("chance") else 24:
				if pw.get("need", "") == "moving":
					p.velocity = Vector2(200, 0)
				await physics_frame
				seen.ward = maxf(seen.ward, p.health.ward)
				seen.ally = maxi(seen.ally, p.set_fx.allies.size())
				seen.heal = maxf(seen.heal, p.health.current - hp)
				for st in p.mods.layer("legend_k"): seen.buff[st] = maxf(seen.buff.get(st, 0.0), p.mods.layer("legend_k")[st])
				seen.sway = seen.sway or foes.any(func(e): return e.is_burning() or e.is_poisoned() or e.chill_t > 0.0 or e.stun_t > 0.0 or e.status.has("doom"))
			p.legend._t += 30.0 if pw.has("icd") else 0.0
		await frames(40)
		seen.lost = lost()
		res.append(seen)
	var a: Dictionary = res[0]
	var b: Dictionary = res[1]
	if (pw.has("cast") or pw.has("cycle") or pw.has("chorus") or pw.has("recast")) and b.lost <= a.lost * 1.001 + 1.0: ok = false; why += " no damage (%.0f, bare %.0f)" % [b.lost, a.lost]
	if pw.has("ward") and b.ward <= 0.0: ok = false; why += " no ward"
	if pw.has("heal") and b.heal <= a.heal: ok = false; why += " no healing"
	if pw.has("power") and b.power <= a.power: ok = false; why += " no Power"
	if pw.has("cool") and b.cool <= a.cool: ok = false; why += " no cooldown (%s, bare %s)" % [b.cool, a.cool]
	if pw.has("ally") and b.ally <= a.ally: ok = false; why += " no helper"
	if pw.has("sway") and not b.sway: ok = false; why += " nothing left on the foe"
	if pw.has("buff"):
		for st in pw.buff:
			if (b.buff.get(st, 0.0) as float) < (pw.buff[st] as float) * 0.99: ok = false; why += " no %s" % st
			if (b.buff.get(st, 0.0) as float) > (pw.buff[st] as float) * (pw.get("max", 1) as float) * 1.01: ok = false; why += " too much %s" % st
	check(ok, "%s: %s%s" % [name, txt, "" if ok else "   <-" + why])

func _init() -> void:
	SaveService.path = "user://test_legends_save.json"
	SaveService.reset()
	await process_frame
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), "sword", 4)
	rm = rc.room
	p = rc.player
	p.controls_enabled = false
	rm.packs.clear()
	rm.kill_all()
	rm._strike_t = 99999.0
	rc.dropped = 99
	rc.rs.relics.clear()   # what the slain may have dropped
	rc.rs.refresh(p)
	rc.set_process(false)
	await frames(5)
	var all := RelicsData.all()
	for id in all:
		var d: Dictionary = all[id]
		if d.set == "" and LegendData.of_item(id).is_empty(): check(false, "%s is a legendary with no power" % d.name)
		var i := 0
		for pw in LegendData.of_item(id):
			await try_power(d.name, pw, d.weapon if d.weapon != "" else ["sword", "gun", "hammer"][i % 3])
			i += 1
	for id in LegendData.ITEMS: if not all.has(id): check(false, "%s is no item" % id)
	for sid in LegendData.SETS:
		var w := ""
		for id in all: if all[id].set == sid: w = all[id].weapon
		check(w != "" and all.values().filter(func(d): return d.set == sid).size() == 6, "%s: six pieces" % RelicsData.SETS[sid].name)
		for tier in 3:
			for pw in (LegendData.SETS[sid][tier] as Array).filter(func(q): return not q.has("sign")): await try_power("%s (%d)" % [sid, tier * 2 + 2], pw, w)
	for sid in LegendData.PAIRS:
		var two: Array = RewardRoller.missing(sid, {})
		var pw_w: String = all[two[0]].weapon
		var both := {}
		for id in two: both[RelicsData.slots_for(all[id].kind).filter(func(sl): return not both.has(sl))[0]] = id
		var one := both.duplicate()
		one.erase(one.keys()[0])
		one[RunState.new().slots_for("r_proteus").filter(func(sl): return not one.has(sl))[0]] = "r_proteus"   # nor does the Ring of Proteus stand in for the other
		check(two.size() == 2 and both.size() == 2 and LegendData.worn(both).size() == (LegendData.PAIRS[sid] as Array).size() and LegendData.worn(one).keys().all(func(k): return (k as String).begins_with("r_proteus") or not (k as String).contains(":")) and LegendData.tier_text(sid, 0) != "", "%s: two pieces, and only together" % RelicsData.SETS[sid].name)
		for pw in LegendData.PAIRS[sid]: await try_power("%s (pair)" % sid, pw, pw_w if pw_w != "" else "sword")
	for w in WeaponsData.ORDER:
		var mine := {}
		for id in all: if all[id].weapon == w and all[id].set != "" and RelicsData.set_size(all[id].set) == 6: mine[all[id].set] = true
		check(mine.size() == 3, "%s has three sets %s" % [w, mine.keys()])
	await _deaths()
	await _new_ones()
	# looks: every set dresses him, every helm and pauldron can be seen on him, and his head is known in every frame
	for sid in LegendData.SETS:
		var on := {}
		for id in RewardRoller.missing(sid, {}): on[RelicsData.slots_for(all[id].kind)[0]] = id
		check(LookData.dressed(on) == sid and LookData.SETS.has(sid) and WeaponArt.worn(LookData.worn(on, "head")) != null and WeaponArt.worn(LookData.worn(on, "shoulders")) != null and WeaponArt.worn("back_" + sid) != null, "%s dresses him: helm, pauldrons, back" % sid)
	check(LookData.dressed({"head": "g_waste_head"}) == "" and LookData.worn({"head": "h_ajax"}, "head") == "h_ajax", "one piece dresses nobody; a legendary helm is worn as it is")
	var unseen: Array = all.keys().filter(func(id): return all[id].kind in ["head", "shoulders"] and WeaponArt.worn(id) == null)
	check(unseen.is_empty() and all.keys().all(func(id): return WeaponArt.relic_icon(id) != null), "every helm and pauldron is seen on him, every item has its picture %s" % [unseen])
	var lost_heads: Array = []
	for f in ["run", "walk", "idle"]:
		for i in 12 if f != "idle" else 8:
			if LookData.anchor(WeaponArt.hero_sheet(f, i).get_meta("frame")).size() != 3: lost_heads.append("%s %d" % [f, i])
	for w in WeaponsData.ORDER:
		var idx := Player.paint_index(w)
		for mv in idx:
			for i in int(idx[mv].n):
				if LookData.anchor("%s/%s_%02d" % [w, mv, i]).size() != 3: lost_heads.append("%s %s %d" % [w, mv, i])
	check(lost_heads.is_empty(), "his head is known in every painted frame %s" % [lost_heads.slice(0, 5)])
	# drops: a set begun is finished in one rift
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for ring in [false, true]:
		var after := []
		var full := []
		for f in RiftData.FLOORS:
			after.append(0.0)
			full.append(0)
		var runs := 280
		for r in runs:
			var rs := RunState.new()
			rs.weapon_id = WeaponsData.ORDER[r % 7]
			for id in (["r_proteus"] if ring else ["r_tyr"]) + ["a_horus", "l_perseus"]: rs.relics[rs.auto_slot(id)] = id
			for fl in RiftData.FLOORS:
				for k in RiftData.MAX_ITEMS:   # the last two from the boss, the first of those a set piece
					var id := RewardRoller.roll(rs.weapon_id, rs.relics, rng, k == RiftData.MAX_ITEMS - RiftData.BOSS_ITEMS)
					if rs.can_take(id) and not rs.spoils(id): rs.relics[rs.auto_slot(id)] = id
				var most := 0
				for s in LegendData.SETS: most = maxi(most, RelicsData.set_count(rs.relics, s))
				after[fl] += most / float(runs)
				if most >= 6: full[fl] += 1
		print("  three legendaries%s: pieces after each floor %s; whole in %% of rifts %s" % [" (the Ring of Proteus one of them)" if ring else "", after.map(func(v): return snappedf(v, 0.1)), full.map(func(v): return v * 100 / runs)])
		check(after[0] >= 1.5 and full[1] < runs / 3 and full[3] > runs * 0.6 and full[4] > runs * 0.9, "from nothing: a set begun on the first floor, whole for the last two or three")
	rc.queue_free()
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

## The ring that is a piece of anything, the mantle that turns, the hour that strikes, and the two bonuses that multiply on their own.
func _new_ones() -> void:
	var six := RewardRoller.missing("waste", {})
	for case in [[0, 0], [1, 2], [2, 3], [3, 4], [5, 6], [6, 6]]:
		var on := {"ring_1": "r_proteus"}
		for i in case[0]: on[RelicsData.slots_for(RelicsData.get_def(six[i]).kind)[0]] = six[i]
		var n := RelicsData.set_count(on, "waste")
		var tiers := LegendData.worn(on).keys().filter(func(k): return k.ends_with("/0") and k.begins_with("waste")).size()
		var bare := on.duplicate()
		bare.erase("ring_1")
		check(n == case[1] and tiers == case[1] / 2 and RelicsData.set_count(bare, "waste") == case[0], "Ring of Proteus: %d pieces count as %d, and as %d without it" % [case[0], n, RelicsData.set_count(bare, "waste")])
	check(RewardRoller.calling({"head": "g_waste_head"}) == "waste" and RewardRoller.calling({"ring_1": "r_proteus"}) == "", "the ring alone calls no set")
	# the mantle: each element its five seconds, and only blows of it are better
	stage(LegendData.ITEMS.s_empedocles[0], "gun")
	var seen := {}
	for k in 4:
		var el := p.legend.hour()
		seen[el] = true
		var good := true
		for i in 4:
			var s := p.skills.def(i)
			var dealt := []
			for with in [true, false]:
				p.weapons.rng.seed = 5
				var was := lost()
				p.legend._wheel = LegendData.ITEMS.s_empedocles[0] if with else {}
				p.weapons.hit_with(foes[0], 1000.0, p.global_position, s.id, 0.0, false, s.el)
				dealt.append(lost() - was)
			p.legend._wheel = LegendData.ITEMS.s_empedocles[0]
			good = good and is_equal_approx(dealt[0] / dealt[1], 2.0 if s.el == el else 1.0)
		check(good and SkillsData.ELEMENTS.has(el), "Mantle of Empedocles, %s: that ability deals twice as much, the other three as before" % el)
		await frames(300)
	check(seen.size() == 4, "in twenty seconds it has been all four %s" % [seen.keys()])
	for w in WeaponsData.ORDER:
		var els := {}
		for s in SkillsData.of(w): if s.has("el"): els[s.el] = true
		check(els.size() >= 3 and els.keys().all(func(e): return SkillsData.ELEMENTS.has(e)) and SkillsData.of(w).all(func(s): return s.has("el") or float(s.get("mult", 0.0)) == 0.0) and SkillsData.PLAIN_EL.has(w), "%s: every ability that deals damage has an element, three kinds at least" % w)
	check(LegendData.PROCS.values().all(func(c): return SkillsData.ELEMENTS.has(c.el)), "and so has everything items set off")
	# the witching hour: five seconds in every ten
	stage(LegendData.ITEMS.m_witching[0], "sword")
	var on_t := 0
	var starts := 0
	var before := false
	for i in 1800:
		await physics_frame
		var now := p.mods.total("crit") >= 0.5 and p.mods.total("crit_dmg") >= 0.5
		on_t += int(now)
		starts += int(now and not before)
		before = now
	check(starts == 3 and absf(on_t / 60.0 - 15.0) < 0.5, "Witching Hour: struck %d times in 30 s, %.1f s in all" % [starts, on_t / 60.0])
	stage({}, "sword")
	p.mods.set_layer("test", {"crit": 1.5, "crit_dmg": 9.0})
	var lim := [p.mods.total("crit"), p.mods.total("crit_dmg")]
	p.mods.set_layer("test2", LegendData.ITEMS.m_witching[0].buff)
	check(is_equal_approx(p.mods.total("crit"), lim[0] + 0.25) and is_equal_approx(p.mods.total("crit"), 1.0) and is_equal_approx(p.mods.total("crit_dmg"), lim[1] + 0.5), "one who crits as often as the game allows still gains from it: every blow, and harder")
	p.mods.set_layer("test2", {})
	check(RelicsData.slots_for(RelicsData.get_def("m_witching").kind) == ["arm_l"], "it is worn on the left arm")
	# guard and might stand outside armour and damage
	stage({}, "sword")
	var plain := p.weapons.second()
	p.mods.set_layer("test", {"damage": 1.0, "might": 1.0})
	check(is_equal_approx(p.weapons.second(), plain * 4.0), "might multiplies what damage gives")
	var took := []
	for m in [{"armor": 0.6}, {"armor": 0.6, "guard": 0.5}]:
		p.mods.set_layer("test", m)
		p.health.reset()
		p.health._iframes = 0.0
		p.hurt(40.0, p.global_position)
		took.append(p.health.max_health - p.health.current)
	check(took[0] > 0.0 and is_equal_approx(took[1], took[0] * 0.5), "guard halves what armour lets through (%.1f, %.1f)" % took)
	# summons grow with him
	stage({}, "spear")
	var a := p.set_fx.call_ally("demon", "imp", 9.0)
	var weak := a.power()
	p.mods.set_layer("test", {"damage": 3.0})
	check(is_equal_approx(a.power(), weak * 4.0), "a summon hits as much harder as he does")
	p.mods.set_layer("test", {})

## A death counts once, whatever dealt it; clothes heal nobody; the barrage is as good as the ability it replaces.
func _deaths() -> void:
	for how in ["burn", "poison", "ally", "blow", "set"]:
		stage({"on": "kill", "power": 5.0}, "claws")
		var told := [0]
		var ear := func(_t, _s): told[0] += 1
		p.weapons.killed.connect(ear)
		var e := _foe(p.global_position + Vector2(60, 0), 20.0)
		e.add_status("doom", 0.0, 9.0)
		e.add_status("plague", 0.0, 9.0)
		foes.erase(e)
		p.weapons.power = 10.0
		match how:
			"burn": e.ignite(4000.0, 1.0)
			"poison": e.add_status("poison", 4000.0, 1.0)
			"ally":
				var a := p.set_fx.call_ally("skill", "hound", 5.0)
				for k in 6:
					if is_instance_valid(e) and not e.health.is_dead(): a._strike(e)
			"blow": p.weapons._hit(e, 1e4, p.global_position)
			"set": p.set_fx._deal(e, 1e4, p.global_position, Color.WHITE)
		await frames(14)
		var spread := foes.any(func(f): return is_instance_valid(f) and f.status.has("plague"))
		check(told[0] == 1 and p.weapons.power >= 15.0 and spread and lost() > 0.0, "slain by %s: counted once, the wound bursts, the plague goes on (told %d, plague %s, burst %.0f)" % [how, told[0], spread, lost()])
		p.weapons.killed.disconnect(ear)
	stage({}, "sword")
	rc.rs.relics.clear()
	rc.rs.items.clear()
	rc.rs.weapon_id = "sword"
	rc.rs.refresh(p)
	p.health.current = 20.0
	for i in 10:
		rc.rs.equip("a_brisingamen", p)
		rc.rs.take_off("amulet", p)
	check(is_equal_approx(p.health.current, 20.0), "putting a relic on and off ten times heals nothing (%.0f)" % p.health.current)
	p.health.ward = 30.0
	p.health._iframes = 0.0
	p.health.take_damage(25.0)
	check(is_equal_approx(p.health.current, 20.0) and is_equal_approx(p.health.ward, 5.0), "a ward is spent before his life")
	var dealt := []
	for with in [false, true]:
		stage({}, "bow")
		p.mods.set_layer("test", {"mech_tempest": 1.0, "crit": -1.0})
		if with: p.legend.wear({"k": LegendData.ITEMS.w_bow_gandiva[0]})
		p.set_fx.rng.seed = 5
		p.set_fx._storm_spin = 0.0
		p.skills.cast(3, Vector2(90, 0))
		await frames(200)
		dealt.append(lost())
	p.mods.set_layer("test", {})
	check(dealt[0] > 0.0 and dealt[1] > dealt[0] * 1.4, "Gandiva betters the Tempest Barrage too (%.0f, without %.0f)" % [dealt[1], dealt[0]])
	stage({}, "sword")
