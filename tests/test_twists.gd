extends SceneTree
## What the mage's and the monk's enhancements do beyond striking: charges that wait, marks that burst and spread, weakness, auras, dodging,
## the element of a circle, spells that leap on, the elemental at his shoulder, the pillars.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_twists.gd -- <mage|monk>

var fails := 0
var rc: RunController
var rm: Room
var p: Player
var o: Vector2

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func frames(n: int) -> void:
	for i in n: await physics_frame

func _init() -> void:
	var cls := OS.get_cmdline_user_args()[0]
	SaveService.path = "user://test_twists_%s_save.json" % cls
	SaveService.reset()
	await process_frame
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	var save := SaveService.defaults()
	save.worn[cls] = {}
	rc.start(save, cls, 4)
	rm = rc.room
	p = rc.player
	p.controls_enabled = false
	rc.dropped = 99
	rm.packs.clear()
	rm.kill_all()
	rm._strike_t = 99999.0
	o = rm.map.pos_of(rm.map.arena.get_center()) + Vector2(-60, 0)
	await call("_" + cls)
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

## id with enhancement k lies on the first place, ready; so many foes that stand still about him, r px out.
func lay(id: String, k: int, n: int = 6, r: float = 90.0, hp: float = 1e7) -> Array[Enemy]:
	p.skills.clear()
	p.helpers.clear_all()
	for e in rm.enemies.duplicate(): if is_instance_valid(e): e.queue_free()
	rm.enemies.clear()
	for c in rm.get_children(): if c is Projectile or c is SkillField or c is Ally: c.queue_free()
	p.skills.gems = {"own": {"%s:%d" % [id, k]: 1}, "pick": {id: k}}
	p.skills.bar[0] = id
	p.skills.refresh()
	p.skills.cd.clear()
	p.weapons.power = 100.0
	p.health.current = p.health.max_health
	p.global_position = o
	p.velocity = Vector2.ZERO
	p.facing = Vector2.RIGHT
	var out: Array[Enemy] = []
	for i in n:
		var e := rm.add_enemy("cursed_sentinel", o + Vector2.from_angle(TAU * i / n) * r)
		e.health.max_health = hp
		e.health.current = hp
		e.def = e.def.duplicate()
		e.def["speed"] = 0.0
		e.asleep = false
		e.cd = 9999.0
		out.append(e)
	await frames(3)
	return out

func lost(e: Enemy) -> float: return e.health.max_health - e.health.current

## A single blow of the same strength on e: what it takes.
func blow(e: Enemy, el: String = "", src: String = "fireball") -> float:
	p.weapons.rng.seed = 5
	var was := e.health.current
	p.weapons.hit_with(e, 100.0, p.global_position, src, 0.0, false, el)
	return was - e.health.current

func _mage() -> void:
	# fireball: one, very big, a blast, three, a ring
	var hits := []
	for k in range(-1, 4):
		var foes: Array[Enemy] = await lay("fireball", k, 12, 170.0)
		p.skills.cast(0, Vector2(170, 0))
		var balls := rm.get_children().filter(func(c): return c is Projectile).size()
		await frames(70)
		hits.append([balls, foes.filter(func(e): return lost(e) > 0.0).size()])
	check(hits[0][0] == 1 and hits[1][1] > hits[0][1] and hits[2][1] > hits[1][1] and hits[3][0] == 3 and hits[4][0] == 0 and hits[4][1] == 12, "fireball: one; bigger; a blast; three; a ring all round %s" % [hits])
	# two teleports wait, and one comes back at a time
	await lay("thunderstep", 2, 0)
	var first := p.skills.cast(0, Vector2(100, 0))
	await frames(4)
	var second := p.skills.cast(0, Vector2(-100, 0))
	await frames(4)
	var third := p.skills.cast(0, Vector2(100, 0))
	var none := p.skills.charges(0)
	await frames(int(p.skills.cooldown(0) * 60.0))
	check(first and second and not third and none == 0 and p.skills.charges(0) == 1, "two teleports, the third waits, one is back after its time (%d)" % p.skills.charges(0))
	for k in [0, 1]:
		var foes: Array[Enemy] = await lay("thunderstep", k, 10, 330.0)
		p.skills.cast(0, Vector2(330, 0))
		await frames(20)
		var there := foes.filter(func(e): return e.global_position.distance_to(p.global_position) < 150.0)
		check(p.global_position.distance_to(o) > 150.0 and there.size() > 0 and there.all(func(e): return (e.chill_t if k == 0 else e.stun_t) > 0.0), "the dash ends in a burst that %s" % ["slows" if k == 0 else "stuns"])
	# the circles: only their own element, and only on them
	for k in 4:
		var el: String = ["frost", "fire", "storm", "arcane"][k]
		var foes: Array[Enemy] = await lay("magic_circle", k, 1, 300.0)
		var before := blow(foes[0], el)
		p.skills.cast(0, Vector2(2, 0))
		await frames(8)
		var inside := blow(foes[0], el)
		var other := blow(foes[0], "fire" if el != "fire" else "frost")
		p.global_position = o + Vector2(0, 260)
		await frames(40)
		var off := blow(foes[0], el)
		check(is_equal_approx(inside / before, 1.7) and is_equal_approx(other, before) and is_equal_approx(off, before), "%s: x%.2f for its element, x%.2f for another, x%.2f once he has left it" % [SkillsData.find("magic_circle").runes[k].name, inside / before, other / before, off / before])
	# the lance breaks
	var solid := []
	for k in [-1, 2]:
		var foes: Array[Enemy] = await lay("ice_teeth", k, 0)
		for i in 5: foes.append(rm.add_enemy("cursed_sentinel", o + Vector2(110 + 45 * (i % 3), -40 + 25 * i)))
		for e in foes:
			e.health.max_health = 1e7
			e.health.current = 1e7
			e.cd = 9999.0
			e.asleep = false
		await frames(2)
		p.skills.cast(0, foes[0].global_position - o)
		await frames(50)
		solid.append(foes.filter(func(e): return lost(e) > 0.0).size())
	check(solid[0] == 1 and solid[1] >= 3, "the ice lance ends in one; breaking, its pieces find those behind %s" % [solid])
	# weakness: they strike softer, and take more
	var foes: Array[Enemy] = await lay("ring_of_frost", 3)
	var was := [foes[0]._dmg(), blow(foes[0])]
	p.skills.cast(0, Vector2.RIGHT)
	await frames(3)
	check(is_equal_approx(foes[0]._dmg(), was[0] * 0.65) and is_equal_approx(blow(foes[0]), was[1] * 1.2) and foes[0].chill_t > 0.0, "the bitter nova: %.2f of their damage, %.2f of ours" % [foes[0]._dmg() / was[0], blow(foes[0]) / was[1]])
	# the boosts
	await lay("spell_boost", 0, 0)
	var cd := p.skills.cooldown(0)
	p.skills.bar[1] = "fireball"
	var cost := p.skills.cost(1)
	p.skills.cast(0, Vector2.RIGHT)
	check(is_equal_approx(p.skills.cost(1), cost * 0.55) and is_equal_approx(p.skills.cooldown(0), cd * 0.55), "become fire: spells cost 45% less, and are ready 45% sooner")
	foes = await lay("spell_boost", 3, 6, 60.0)
	p.skills.cast(0, Vector2.RIGHT)
	await frames(10)
	var had := foes.map(func(e): return lost(e))
	p.skills.hit(foes[0], p.skills.made("fireball"), o)
	await frames(2)
	var more := range(6).filter(func(i): return lost(foes[i]) > had[i])
	check(more.size() == 5, "become thunder: one struck, four beside struck too (%d)" % more.size())
	# the armour that bursts, and the one that cuts
	foes = await lay("mail_of_frost", 1)
	p.skills.cast(0, Vector2.RIGHT)
	await frames(200)
	var early := lost(foes[0])
	await frames(130)
	check(early == 0.0 and foes.all(func(e): return lost(e) > 0.0 and e.stun_t > 0.0), "the shattering armor: nothing for five seconds, then everyone around")
	foes = await lay("mail_of_frost", 0)
	p.skills.cast(0, Vector2.RIGHT)
	await frames(2)
	p.health.ward = 0.0
	p.health._iframes = 0.0
	p.hurt(5.0, foes[0].global_position)
	check(lost(foes[0]) > 0.0 and foes[0].chill_t > 0.0, "thorns of ice: who strikes him is cut and chilled")
	foes = await lay("mail_of_frost", 2)
	p.health.current = p.health.max_health * 0.4
	p.skills.cast(0, Vector2.RIGHT)
	await frames(60)
	check(not p.hurt(50.0, foes[0].global_position) and p.health.current > p.health.max_health * 0.7, "the tomb of ice: nothing hurts him, and he is healed")
	# the elemental: behind him, upon whoever comes near, never a target
	for k in range(-1, 4):
		foes = await lay("elemental", k, 5, 150.0)
		p.skills.cast(0, Vector2.RIGHT)
		await frames(2)
		var it: Ally = p.helpers.allies[0]
		await frames(200)
		var dealt: float = foes.reduce(func(a: float, e: Enemy) -> float: return a + lost(e), 0.0)
		var touched := foes.filter(func(e): return lost(e) > 0.0).size()
		check(is_instance_valid(it) and not it.is_in_group("ally") and dealt > p.weapons.second() * 3.0 and it.global_position.distance_to(o) < 420.0, "%s: %.1f seconds' worth in 3.3 s on %d foes" % [SkillsData.with_rune(SkillsData.find("elemental"), k).kind, dealt / p.weapons.second(), touched])

func _monk() -> void:
	# away, and back
	for k in range(-1, 2):
		var foes: Array[Enemy] = await lay("open_palm", k, 8, 150.0)
		p.skills.cast(0, Vector2(150, 0))
		await frames(60)
		var far := foes.map(func(e): return e.global_position.distance_to(o))
		if k == -1: check(far.max() > 220.0 and far.filter(func(q): return q < 160.0).size() >= 4, "the palm throws back who stands before him (%.0f)" % far.max())
		if k == 0: check(far.max() < 125.0, "the drawing hand brings all of them to his feet (%.0f)" % far.max())
		if k == 1: check(far.min() > 190.0, "eight hands throw back everyone (%.0f)" % far.min())
	# punches lend speed, for a while
	await lay("hundred_fists", -1)
	var plain := p.mods.total("attack_speed")
	p.skills.cast(0, Vector2.RIGHT)
	await frames(60)
	var quick := p.mods.total("attack_speed") - plain
	await frames(330)
	check(is_equal_approx(quick, 0.4) and is_equal_approx(p.mods.total("attack_speed"), plain), "after the punches +%.0f%% attack speed, and gone after six seconds" % (quick * 100.0))
	# dashes
	await lay("flying_kick", 0, 0)
	var one := p.skills.cast(0, Vector2(300, 0))
	await frames(20)
	var two := p.skills.cast(0, Vector2(-300, 0))
	await frames(20)
	check(one and two and not p.skills.cast(0, Vector2(300, 0)), "two dashes, not three")
	await lay("flying_kick", 1, 0)
	p.skills.cast(0, Vector2(300, 0))
	await frames(20)
	check(rm.get_children().filter(func(c): return c is SkillField).size() == 4, "the floor burns behind him")
	# auras: always there, stronger when called
	for k in range(-1, 4):
		await lay("temple_aura", k, 0)
		var a: Dictionary = p.skills.def(0).aura
		var st: String = a.keys()[0]
		var base := p.mods.total(st)
		p.skills.bar[0] = "open_palm"
		p.skills.refresh()
		var bare := p.mods.total(st)
		p.skills.bar[0] = "temple_aura"
		p.skills.refresh()
		p.skills.cast(0, Vector2.RIGHT)
		await frames(3)
		var called: float = p.skills.def(0).mods.values()[0]
		check(is_equal_approx(base - bare, a[st]) and p.mods._lent.get(p.skills.def(0).mods.keys()[0], 0.0) >= called, "%s: %s %.2f while on the bar" % [p.skills.def(0).name if k < 0 else SkillsData.find("temple_aura").runes[k].name, st, base - bare])
	# dodging
	var foe: Enemy = (await lay("temple_aura", 0, 1))[0]
	p.skills.cast(0, Vector2.RIGHT)
	await frames(2)
	seed(3)
	var missed := 0
	for i in 400:
		p.health.ward = 1e6
		p.health._iframes = 0.0
		if not p.hurt(1.0, foe.global_position): missed += 1
	check(absf(missed / 400.0 - 0.5) < 0.09, "the reed, called on: %d of 400 blows miss him (at most half)" % missed)
	p.health.ward = 0.0
	# the mark
	var foes: Array[Enemy] = await lay("bursting_palm", -1, 1, 70.0)
	var was := blow(foes[0])
	p.skills.cast(0, Vector2.RIGHT)
	await frames(3)
	check(is_equal_approx(blow(foes[0]) / was, 1.4), "a marked foe takes %.2f of a blow" % (blow(foes[0]) / was))
	foes = await lay("bursting_palm", 0, 3, 70.0)
	foes[1].global_position = foes[0].global_position + Vector2(60, 40)
	foes[2].global_position = foes[0].global_position + Vector2(60, -40)
	p.skills.cast(0, Vector2.RIGHT)
	await frames(3)
	var quiet := lost(foes[1])
	for i in 3: p.weapons.hit_with(foes[0], 1.0, o, "", 1.0)
	await frames(6)
	check(lost(foes[1]) > quiet + p.weapons.second() * 2.0, "three blows, and the mark explodes on those beside")
	foes = await lay("bursting_palm", 1, 6, 80.0)
	p.skills._sway(foes[0], "brand", p.skills.def(0))
	foes[0].take_hit(1e9, o)
	await frames(3)
	check(range(1, 6).filter(func(i): return foes[i].status.has("mark")).size() == 4, "it dies, and four others bear its mark")
	foes = await lay("bursting_palm", 2, 1, 70.0)
	var strong := foes[0]._dmg()
	p.skills.cast(0, Vector2.RIGHT)
	await frames(3)
	check(is_equal_approx(foes[0]._dmg(), strong * 0.65), "the weakening mark: it deals a third less")
	foes = await lay("bursting_palm", 3, 1, 70.0)
	p.skills.cast(0, Vector2.RIGHT)
	await frames(3)
	p.weapons.power = 10.0
	p.health.current = p.health.max_health * 0.5
	p.weapons.hit_with(foes[0], 1.0, o, "", 1.0)
	check(p.weapons.power > 12.0 and p.health.current > p.health.max_health * 0.504, "the feeding mark: Power and life from a blow")
	# seven sides: the last blow, and shadows that leave him free
	foes = await lay("seven_gates", 3, 6)
	p.skills.cast(0, Vector2(80, 0))
	await frames(30)
	check(p.global_position.distance_to(o) < 5.0 and not p.flying() and foes.any(func(e): return lost(e) > 0.0), "seven shadows strike, and he stands where he stood")
	# the pillars, each its own way
	for k in range(-1, 4):
		foes = await lay("great_bell", k, 8, 180.0)
		p.health.current = p.health.max_health * 0.5
		p.skills.cast(0, Vector2(2, 0))
		await frames(170)
		var hit := foes.filter(func(e): return lost(e) > 0.0).size()
		var near := foes.filter(func(e): return e.global_position.distance_to(o) < 90.0).size()
		var ok: bool = hit >= 4
		match k:
			0: ok = hit == 8 and foes.all(func(e): return e.is_burning())
			1: ok = foes.any(func(e): return e.stun_t > 0.0 or e._stun_rest > 0.0)
			2: ok = p.mods.total("guard") >= 0.4 and p.health.current > p.health.max_health * 0.52 and foes.all(func(e): return e.status.has("weak"))
			3: ok = near >= 6
		check(ok, "%s: %d struck, %d dragged in" % ["the bell" if k < 0 else SkillsData.find("great_bell").runes[k].name, hit, near])
	# the stances
	var got := []
	for k in 4:
		await lay("waking_hour", k, 0)
		p.skills.cast(0, Vector2.RIGHT)
		got.append([p.mods.total("guard"), p.mods.total("power_gain"), p.mods.total("damage"), p.mods.total("move_speed")])
	check(range(4).all(func(k): return range(4).all(func(q): return got[k][k] >= got[q][k])), "earth is the hardest, spring the richest, fire the strongest, wind the fastest %s" % [got])
