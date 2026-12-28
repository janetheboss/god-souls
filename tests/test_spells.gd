extends SceneTree
## A class's spells, plain and with each of their four enhancements, cast at real foes in a real rift: each does what its shape says,
## costs its Power, gives none back, never ends in rock and leaves nothing behind; and every enhancement changes what happens.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_spells.gd -- <class>        (without one: all five)

var fails := 0
var rc: RunController
var rm: Room
var p: Player

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func _init() -> void:
	var one := OS.get_cmdline_user_args()
	var all: Array = [one[0]] if not one.is_empty() else ClassData.ORDER
	FoeTricks.still = true
	SaveService.path = "user://test_spells_%s_save.json" % ("all" if one.is_empty() else one[0])
	SaveService.reset()
	await process_frame
	if one.is_empty() or one[0] == ClassData.ORDER[0]: _data()
	for cls in all: await _class(cls)
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

## What is written can be read: no enhancement, legendary or set speaks of what its spell has not.
func _data() -> void:
	var ids := {}
	var bad: Array = []
	for c in ClassData.ORDER:
		var mine := SkillsData.of(c)
		check(mine.size() == {"mage": 12, "monk": 12, "knight": 17}.get(c, 13), "%s knows %d spells" % [c, mine.size()])
		check((ClassData.get_def(c).bar as Array).size() == 4 and (ClassData.get_def(c).bar as Array).all(func(id): return not SkillsData.spell(c, id).is_empty()), "%s: the four on the bar are among them" % c)
		check(["strike", "move", "power", "summon", "great"].all(func(t): return mine.any(func(s): return s.tag == t)), "%s has a spell of every kind" % c)
		for s in mine:
			ids[s.id] = true
			var may: Array = SkillsData.READS[s.shape] + SkillsData.ALL_READ
			for k in s:
				if not k in may and not k in ["id", "shape", "move", "text", "runes"]: bad.append("%s: %s" % [s.id, k])
			for k in ["leaves", "also", "trail"]:
				var o: Dictionary = s.get(k, {})
				for q in o: if not q in SkillsData.READS[o.shape] + SkillsData.ALL_READ: bad.append("%s, %s: %s" % [s.id, k, q])
			if (s.runes as Array).size() != SkillsData.RUNES: bad.append("%s: %d enhancements" % [s.id, s.runes.size()])
			for r in s.runes:
				var own: Array = SkillsData.READS[r.get("shape", s.shape)] + SkillsData.ALL_READ + ["move"]      # it may make another shape of it
				for k in r: if not k in own: bad.append("%s / %s: %s" % [s.id, r.name, k])
				for k in ["leaves", "also", "trail", "answer", "salvo", "burst"]:
					var o: Dictionary = r.get(k, {}) if k != "burst" else r.get("saves", {}).get(k, {})
					for q in o: if not q in SkillsData.READS[o.shape] + SkillsData.ALL_READ + {"answer": ["rest"], "salvo": ["every"]}.get(k, []): bad.append("%s / %s, %s: %s" % [s.id, r.name, k, q])
				if (r.say as String) == "": bad.append("%s / %s says nothing" % [s.id, r.name])
	check(ids.size() == 67, "sixty-seven different spells")
	var magic := SkillsData.of("mage")
	check(SkillsData.MAGIC.all(func(e): return magic.filter(func(s): return s.el == e).size() >= 2) and magic.all(func(s): return s.el in SkillsData.MAGIC and s.runes.all(func(r): return r.get("el", "fire") in SkillsData.MAGIC)), "the mage: fire, ice, thunder and the arcane, two spells of each at least")
	check(SkillsData.NOW.keys().all(func(old): return SkillsData.find(old).is_empty() and not SkillsData.find(SkillsData.NOW[old]).is_empty()) and SkillsData.NOW.values().all(func(n): return SkillsData.NOW.values().count(n) == 1), "every spell that is gone has one in its place, no two the same")
	var kept := GemData.clean("mage", {"bar": ["ice_teeth", "thunderstep", "three_heads", "falling_sun"], "own": {"thunderstep:0": 1, "three_heads:2": 1, "ice_teeth:1": 1, "fireball:3": 1}, "pick": {"three_heads": 2}})
	check(kept.bar == ["ice_teeth", "thunderstep", "elemental", "falling_sun"] and kept.own.size() == 4 and kept.own.has("elemental:2") and kept.pick == {"elemental": 2}, "what was learned for an old spell is learned for the one in its place %s" % [kept])
	for pair in _tunes():
		var t: Dictionary = pair[1]
		var s := SkillsData.find(t.spell)
		if s.is_empty():
			if (t.spell as String).begins_with("form:"):      # a kind of the druid's spells: there are some, and what it changes they have
				var them := SkillsData.of("druid").filter(func(q): return SkillsData.meant(t.spell, q))
				if them.size() < 2 or (t.get("times", {}) as Dictionary).keys().any(func(k): return not them.any(func(q): return q.has(k))): bad.append("%s: %s means nothing" % [pair[0], t.spell])
			elif not (t.spell as String).begins_with("tag:"): bad.append("%s: no spell %s" % [pair[0], t.spell])
			continue
		for part in ["times", "add", "set"]:
			for k in t.get(part, {}):
				if not k in SkillsData.READS[s.shape] + SkillsData.ALL_READ or (part != "set" and not s.has(k)): bad.append("%s: %s has no %s" % [pair[0], t.spell, k])
	for id in LegendData.ITEMS:
		if RelicsData.get_def(id).is_empty(): bad.append("no item " + id)
		for q in LegendData.ITEMS[id]:
			for k in ["of", "by"]:
				if q.has(k) and q[k] != "plain" and not (q[k] as String).begins_with("tag:") and (SkillsData.spell(RelicsData.class_of(id), q[k]).is_empty()): bad.append("%s: %s %s is not a spell of its class" % [id, k, q[k]])
			if q.has("tune") and not SkillsData.of(RelicsData.class_of(id)).any(func(s: Dictionary) -> bool: return SkillsData.meant(q.tune.spell, s)): bad.append("%s: %s is not a spell of its class" % [id, q.tune.spell])
			if q.has("play") and SkillsData.spell(RelicsData.class_of(id), q.play).is_empty(): bad.append("%s plays %s" % [id, q.play])
	for sid in LegendData.SETS.keys() + LegendData.PAIRS.keys():
		var c: String = RelicsData.SETS[sid].cls
		for q in (LegendData.SETS[sid][0] + LegendData.SETS[sid][1] + LegendData.SETS[sid][2] if LegendData.SETS.has(sid) else LegendData.PAIRS[sid]):
			for name in [q.get("of", ""), q.get("by", ""), q.get("play", ""), (q.get("tune", {}) as Dictionary).get("spell", "")]:
				if name != "" and name != "plain" and not (name as String).begins_with("tag:") and not SkillsData.of(c).any(func(w): return SkillsData.meant(name, w)): bad.append("%s: %s is not a spell of the %s" % [sid, name, c])
	for id in RelicsData.all():
		var d := RelicsData.get_def(id)
		if d.set == "" and LegendData.of_item(id).is_empty(): bad.append("%s has no power" % id)
	check(bad.is_empty(), "every enhancement, legendary and set speaks of what is there %s" % ["\n      ".join(bad)])
	# every spell is somebody's business: an item's or a set's
	var spoken := {}
	for pair in _tunes(): spoken[pair[1].spell] = int(spoken.get(pair[1].spell, 0)) + 1
	var alone := ids.keys().filter(func(id): return not spoken.has(id))
	check(alone.is_empty(), "every spell has items made for it %s" % [alone])
	for c in ClassData.ORDER:
		var st: Array = ClassData.get_def(c).start
		check(st.size() == 3 and st.all(func(id): return RelicsData.class_of(id) in ["", c] and RelicsData.get_def(id).set == ""), "%s is given three relics to begin with" % c)

func _tunes() -> Array:
	var out: Array = []
	for id in LegendData.ITEMS: for q in LegendData.ITEMS[id]: if q.has("tune"): out.append([id, q.tune])
	for sid in LegendData.SETS: for tier in LegendData.SETS[sid]: for q in tier: if q.has("tune"): out.append([sid, q.tune])
	for sid in LegendData.PAIRS: for q in LegendData.PAIRS[sid]: if q.has("tune"): out.append([sid, q.tune])
	return out

func _class(cls: String) -> void:
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	var save := SaveService.defaults()
	save.worn[cls] = {}
	rc.start(save, cls, 4)
	rm = rc.room
	p = rc.player
	check(p.weapons.cls == cls and p.skills.bar == ClassData.get_def(cls).bar, "%s: his four lie on the bar" % cls)
	p.controls_enabled = false
	p.health.god = true
	rc.dropped = 99   # nothing found: only his own stats count
	rm.packs.clear()
	rm.kill_all()
	rm._strike_t = 99999.0
	for s in SkillsData.of(cls):
		var plain: Array = []
		for k in range(-1, SkillsData.RUNES):
			var got := await _cast(cls, s.id, k)
			if k < 0: plain = got
			else: check(got != plain, "%s / %s changes what happens" % [s.name, s.runes[k].name])
	# a floor change with everything running
	for i in 4:
		p.skills.cd.clear()
		p.weapons.power = 100.0
		p.skills.cast(i, Vector2(120, 0))
		await frames(2)
	rc.jump(2)
	rc.dropped = 99
	await frames(30)
	check(p.get_parent() == rc.room and p.skills._orbits.is_empty() and p.skills._cries.is_empty() and p.skills._bands.keys().all(func(id: String) -> bool: return SkillsData.find(id).tag == "summon") and p.skills.form == "" and rc.room.get_children().filter(func(n): return n is SkillField).is_empty() and is_equal_approx(p.mods.total("damage"), p.skills._bands.values().reduce(func(a: float, b: Array) -> float: return a + (b[0].get("mods", {}).get("damage", 0.0) as float), 0.0)), "%s: nothing of his spells is left on a new floor but whom he called" % cls)
	# against a wall
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var stuck := 0
	for s in SkillsData.of(cls):
		for k in range(-1, SkillsData.RUNES):
			if not SkillsData.with_rune(s, k).shape in ["leap", "rush", "blink", "strikes", "flip", "ride"] or (k >= 0 and not s.runes[k].has("shape")): continue
			p.skills.gems = {"own": {"%s:%d" % [s.id, k]: 1}, "pick": {s.id: k}}
			p.skills.refresh()
			p.skills.bar[0] = s.id
			for i in 10:
				p.global_position = rc.room.map.pos_of(rc.room.map.spots(rng, 6.0, 8)[i % 8])
				p.skills.cd.clear()
				p.weapons.power = 100.0
				p.skills.cast(0, Vector2.from_angle(rng.randf() * TAU) * 400.0)
				if s.shape == "ride":      # as far as it will carry him, that way
					var way := p.facing
					for f in int((p.skills.def(0).dur as float) * 60.0) + 4:
						if p.skills.riding(): p.velocity = way * p.move_speed()
						await physics_frame
				else: await frames(26 if s.shape != "strikes" else 70)
				if rc.room.solid_at(p.global_position): stuck += 1
	check(stuck == 0, "%s: leaps and steps never end in rock (%d)" % [cls, stuck])
	p.skills.clear()
	rc.room.packs.clear()      # nobody else within reach: a shot that strikes another is not counted
	rc.room.kill_all()
	for h in p.helpers.allies.duplicate(): h.queue_free()      # nor do his own help
	p.helpers.allies.clear()
	await frames(60)
	# Power comes from blows, with every arm
	var arms := {}      # his own, and those of his sets
	for arm in ClassData.ARMS: if ClassData.ARMS[arm] == cls: arms[arm] = true
	for d in RelicsData.all().values(): if d.set != "" and d.weapon != "" and RelicsData.SETS[d.set].cls == cls: arms[d.weapon] = true
	for arm in arms:
		p.weapons.hold(arm)
		p.weapons.power = 0.0
		p.global_position = rc.room.map.pos_of(rc.room.map.arena.get_center())
		var d := rc.room.add_enemy("cursed_sentinel", p.global_position + Vector2(50, 0))
		d.health.max_health = 1e7; d.health.current = 1e7
		d.stun_t = 99.0
		for i in 480:      # long enough that a few lucky blows more or less do not decide it
			p.weapons.press_primary(d.global_position - p.global_position)
			rc.streak = 0   # Slaughter pays Power too: here only the blows count
			d.global_position = p.global_position + Vector2(50, 0)
			await physics_frame
		var second := (1e7 - d.health.current) / 8.0
		check(p.weapons.power > 40.0, "%s, %s: eight seconds of blows give %.0f Power" % [cls, arm, p.weapons.power])
		check(second > p.weapons.second() * 0.55 and second < p.weapons.second() * 2.2, "%s, %s: a second of blows is worth %.0f, his spells reckon with %.0f" % [cls, arm, second, p.weapons.second()])
		d.uncounted = true      # the next arm has a target of its own
		d.perish()
		d.queue_free()
		await frames(2)
	rc.queue_free()
	await frames(2)

## In what state they are now, as an item asks for it (LegendFx.is_so).
func _note(foes: Array[Enemy], laid: Dictionary) -> void:
	for e in foes:
		if not is_instance_valid(e): continue
		for q in [["burning", "burning"], ["poison", "poisoned"], ["held", "held"], ["marks", "marked"]]: if p.legend.is_so(e, q[1]): laid[q[0]] = true

## One spell at a field of foes; back comes everything that can be told apart: who was hurt how much, moved, held, and what it did for him.
func _cast(cls: String, id: String, rune: int) -> Array:
	var tree := GemData.fresh(cls)
	(tree.bar as Array)[0] = id
	if (ClassData.get_def(cls).bar as Array).has(id) and ClassData.get_def(cls).bar[0] != id: tree.bar[(ClassData.get_def(cls).bar as Array).find(id)] = ClassData.get_def(cls).bar[0]
	if rune >= 0:
		tree.own["%s:%d" % [id, rune]] = 1
		tree.pick[id] = rune
	p.skills.setup(cls, tree)
	p.skills.rng.seed = 5
	p.weapons.rng.seed = 5
	p.helpers.rng.seed = 5
	var s := p.skills.def(0)
	var name := "%s%s" % [s.name, " / " + (s.runes[rune].name as String) if rune >= 0 else ""]
	var mid := rm.map.pos_of(rm.map.arena.get_center())
	var o := mid + Vector2(-150, 0)
	p.global_position = o
	p.velocity = Vector2.ZERO
	p.weapons.power = 60.0
	var other: String = SkillsData.of(cls).filter(func(q): return q.id != id and not q.has("fixed"))[0].id
	p.skills.cd[other] = 5.0
	p.weapons.anim = 0.0
	p.health.ward = 0.0
	p.health.current = p.health.max_health * 0.4
	var foes: Array[Enemy] = []
	var spots: Array = []
	for r in [[80.0, 6], [160.0, 7], [245.0, 8]]:
		for i in r[1]: spots.append(o + Vector2.from_angle(TAU * i / r[1] + r[0]) * (r[0] as float) * Vector2(1.0, 0.8))
	for x in [330.0, 430.0, 530.0]: spots.append(o + Vector2(x, 0))
	for at in spots:
		if rm.solid_at(at): continue
		var e := rm.add_enemy("cursed_sentinel", at)
		e.health.max_health = 1e7
		e.health.current = 1e7
		e.def = e.def.duplicate()
		e.def["speed"] = 0.0
		e.asleep = false
		e.cd = 9999.0
		foes.append(e)
	await frames(2)
	var was := foes.map(func(e): return e.global_position)
	var had := p.mods._lent.duplicate()
	var paid := p.weapons.power
	var els := {}      # of what element its blows are
	for e in foes: e.health.damaged.connect(func(_much: float) -> void: if p.weapons.source != "": els[p.weapons.element] = true)
	var done := p.skills.cast(0, Vector2(150, 0))
	var had_power := paid
	paid -= p.weapons.power
	var owed: float = (s.cost as float) - minf((s.get("gain", 0.0) as float) * (1.0 + p.mods.total("power_gain")), 100.0 - had_power + (s.cost as float))
	var cooled: float = p.skills.cd.get(other, 0.0)
	var left := p.skills.charges(0)
	p.weapons.power = 60.0
	var twice := left < 1 and p.skills.cast(0, Vector2(150, 0))
	var lent := p.mods._lent.duplicate()
	var ward := p.health.ward
	var peak := p.weapons.power
	var p0 := peak
	var most_far := 0.0
	var them := p.helpers.allies.size()
	var kinds := p.helpers.allies.map(func(a): return a.kind)
	var held := 0.0
	var safe := 0.0
	var secs := minf((s.get("dur", 0.0) as float) + 1.5 + (s.get("wait", 0.0) as float), 6.0)
	var beast := p.skills.form
	var bears := {}      # what they are left with
	var laid := {}
	for i in int(secs * 60.0):
		await physics_frame
		_note(foes, laid)
		if i % 20 == 5: for e in foes: for k in e.status: bears[k] = true
		peak = maxf(peak, p.weapons.power)
		most_far = maxf(most_far, p.global_position.distance_to(o))
		safe = maxf(safe, p.mods.total("guard"))
		held += foes.filter(func(e): return e.stun_t > 0.0 or e.chill_t > 0.0).size()
	var hurt: Array = foes.map(func(e): return snappedf(1e7 - e.health.current, 0.5))
	var hit := hurt.filter(func(x): return x > 0.0).size()
	var moved: float = range(foes.size()).reduce(func(a: float, i: int) -> float: return a + foes[i].global_position.distance_to(was[i]), 0.0)
	var ok := done and not twice and left == (s.get("charges", 1) as int) - 1 and absf(paid - owed) < 0.2
	match s.shape as String:
		"cry": ok = ok and lent != had and (ward > 0.0 or not s.has("ward"))
		"hunt": ok = ok and them == int(s.n) and hit > 0
		"vow": ok = ok and p.skills._vow.get("id", "") == id
		"flip": ok = ok and most_far > 120.0
		"smoke": ok = ok and hit > 2
		_: ok = ok and hit >= (1 if s.get("seek", false) or s.shape in ["strafe", "sentry"] or s.get("pierce", 9) == 0 else 2)
	ok = ok and beast == s.get("turns", "")
	var rock := rm.solid_at(p.global_position) or foes.any(func(e): return rm.solid_at(e.global_position))
	check(ok and not rock and not p.flying() and p.collision_layer == 1, "%s: hits %d of %d%s" % [name, hit, foes.size(), "" if ok and not rock else " (cast %s, paid %.1f of %.1f, twice %s, lent %s, helpers %d, rock %s)" % [done, paid, s.cost, twice, lent, them, rock]])
	check(peak - p0 <= ((p.weapons.fuel.regen as float) + (lent.get("power_regen", 0.0) as float)) * secs * 1.05 + 0.5, "%s gives no Power back" % name)
	var out := [s.get("saves"), s.get("answer"), s.get("grows"), s.get("leaves") if s.shape == "cry" else null, p.skills._gratis.keys(), p.skills._next, snappedf(cooled, 0.05), snappedf(paid, 0.5), bears.keys(), left, hurt, snappedf(moved, 4.0), snappedf(held, 10.0), snappedf(safe, 0.01), lent, snappedf(ward, 0.5), snappedf(paid, 0.1), snappedf(p.skills.cooldown(0), 0.01), snappedf(most_far, 5.0), them, kinds, s.get("dur", 0.0), snappedf(p.health.current, 1.0), foes.filter(func(e): return e.is_poisoned()).size(), foes.filter(func(e): return e.is_burning()).size(), foes.filter(func(e): return e.status.has("open")).map(func(e): return snappedf(e.status.open.t if e.status.open is Dictionary and e.status.open.has("t") else 0.0, 0.5)), s.get("hide", 0.0), s.get("open", 0.0)]
	# what a card says of it (LegendData.means: burning comes from these, chill and stun from those) is what it does to them
	const OF: Array = ["burning", "poison", "held", "marks"]
	var its: Array = SkillsData.EL_COL.keys().filter(func(e: String) -> bool: return LegendData.means("el:" + e, s)) if not s.has("kind") else els.keys()      # (whom he calls up strike by themselves: Ally.power)
	if OF.any(func(w: String) -> bool: return LegendData.means(w, s) and not laid.has(w)) or its.any(func(e: String) -> bool: return not els.has(e)):      # it answers his blows, waits for a death to refuse, or for its mark to be struck
		for i in 40:
			if i % 10 == 0 and is_instance_valid(foes[0]): p.weapons._hit(foes[0], 1.0, p.global_position)
			await physics_frame
			_note(foes, laid)
		p.skills.pop()
		if s.has("saves"): p.skills.refuse_death()
		for i in 12:
			await physics_frame
			_note(foes, laid)
	var amiss: Array = OF.filter(func(w: String) -> bool: return LegendData.means(w, s) != laid.has(w)).map(func(w: String) -> String: return "%s: %s" % [w, "the card forgets it" if laid.has(w) else "the card promises it"])
	if its.size() != els.size() or its.any(func(e: String) -> bool: return not els.has(e)): amiss.append("it strikes with %s, the card says %s" % [els.keys(), its])
	check(amiss.is_empty(), "%s leaves on them what the cards say of it %s" % [name, amiss])
	p.skills.clear()
	p.helpers.clear_all()
	for e in foes:
		if is_instance_valid(e): e.queue_free()
	rm.enemies.clear()
	for n in rm.get_children():
		if n is Projectile or n is SkillField or n is Remains or n is Ally: n.queue_free()
	rm.remains.clear()
	await frames(2)
	return out
