extends SceneTree
## What enhancements do beyond striking: charges that wait, marks that burst and spread, weakness, auras, dodging,
## the element of a circle, spells that leap on, the elemental at his shoulder, the pillars; Fury that comes and goes, free flips, refused deaths, beasts, a ride.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_twists.gd -- <mage|monk|hunter|druid|knight>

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
	FoeTricks.still = true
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
	for dice in [p.skills.rng, p.weapons.rng, p.helpers.rng, p.legend.rng]: dice.seed = 5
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
		var ring: Array = rm.get_children().filter(func(f): return f is SkillField and f.s.id == "magic_circle")
		check(ring.size() == 1 and ring[0].global_position.distance_to(p.global_position) < 20.0 and is_equal_approx(blow(foes[0], el), inside), "the circle stays under the mage wherever he goes")
		for f in ring: f.queue_free()
		await frames(4)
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
	# seven sides: through the enemies from every side, and it looks the same whatever is learned
	var ways := []
	for k in range(-1, 4):
		foes = await lay("seven_gates", k, 1)
		p.skills.cast(0, foes[0].global_position - p.global_position)
		var sides := []
		var way := []
		for i in 90:
			await frames(1)
			if not p.skills._seven.is_empty() and p.skills._seven.i == sides.size():
				sides.append(roundi(fposmod(rad_to_deg(((p.skills._seven.a as Vector2) - (p.skills._seven.at as Vector2)).angle() - (p.skills._seven.first as float)), 360.0) / (360.0 / 7.0)) % 7)
				way.append(p.skills.seven_pose()[0])
		var each := sides.duplicate()
		each.sort()
		ways.append(way)
		check(each == [0, 1, 2, 3, 4, 5, 6] and lost(foes[0]) > 0.0 and not p.flying() and p.skills.eye == Vector2.INF, "%s: in from all seven sides %s" % ["seven sides" if k < 0 else SkillsData.find("seven_gates").runes[k].name, sides])
	check(ways.all(func(w): return w == ways[0]) and ways[0].size() == 7, "and it looks the same whatever is learned")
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

func total(foes: Array) -> float: return foes.reduce(func(a: float, e: Enemy) -> float: return a + lost(e), 0.0)
func things(shape: String) -> int: return rm.get_children().filter(func(c): return c is SkillField and c.s.shape == shape).size()

func _hunter() -> void:
	# Fury: its own name, quicker back by itself, less from a blow
	check(p.weapons.fuel.name == "Fury" and p.weapons.fuel.regen > ClassData.FUEL[""].regen and p.weapons.fuel.blows < 1.0 and GemData.describe({"power_gain": 0.1}).contains("Fury"), "his strength is called Fury")
	# the volley and its four elements
	var said := []
	for k in range(-1, 4):
		var foes: Array[Enemy] = await lay("splinter_volley", k, 0)
		for i in 9: foes.append(rm.add_enemy("cursed_sentinel", o + Vector2.RIGHT.rotated(deg_to_rad(-28 + 7 * i)) * (170.0 + 60.0 * (i % 2))))
		for e in foes:
			e.health.max_health = 1e7; e.health.current = 1e7; e.asleep = false; e.cd = 9999.0
			e.def = e.def.duplicate(); e.def["speed"] = 0.0
		await frames(2)
		p.skills.cast(0, Vector2(200, 0))
		await frames(30)
		said.append([foes.filter(func(e): return lost(e) > 0.0).size(), foes.filter(func(e): return e.is_burning()).size(), foes.filter(func(e): return e.chill_t > 0.0).size(), snappedf(total(foes) / p.weapons.second(), 0.1)])
	check(said[0][0] >= 6 and said[1][1] >= 6 and said[0][1] == 0 and said[2][2] >= 6 and said[3][0] >= 8 and said[4][0] >= 8, "the volley: many struck; fire burns, frost slows, powder and lightning reach those beside [struck, burning, slowed, worth] %s" % [said])
	# the back flip
	for walk in [Vector2.ZERO, Vector2(0, 200)]:
		await lay("tumble", -1, 0)
		p.velocity = walk
		p.skills.cast(0, Vector2(200, 0))
		await frames(4)
		var safe := not p.health.take_damage(5.0)
		await frames(24)
		var went := p.global_position - o
		check(went.length() > 200.0 and safe and (went.x < -190.0 if walk == Vector2.ZERO else went.y > 190.0), "the flip: %s, untouched in the air" % ["backwards from where he looks" if walk == Vector2.ZERO else "the way he walks"])
	await lay("tumble", -1, 0)      # the stick already points there, but he has not moved yet
	Input.action_press("move_right")
	p.skills.cast(0, Vector2(200, 0))
	Input.action_release("move_right")
	await frames(28)
	check(p.global_position.x - o.x > 190.0, "the flip: the way his keys or his stick say, though he stands")
	var prices := []
	for k in range(-1, 2):
		await lay("tumble", k, 0)
		prices.append([p.skills.cost(0), p.skills.cooldown(0)])
	check(prices[1][0] == 0.0 and prices[1][1] > prices[0][1] and prices[2][0] < prices[0][0] * 0.5 and prices[2][0] > 0.0, "one costs nothing and takes longer, one costs less %s" % [prices])
	await lay("tumble", 0, 0)
	p.skills.cast(0, Vector2(200, 0))
	await frames(30)
	check(p.mods.total("guard") >= 0.4, "and lands in iron")
	var foes: Array[Enemy] = await lay("tumble", 2, 6, 90.0)
	p.skills.cast(0, Vector2(200, 0))
	await frames(10)
	var early := total(foes)
	await frames(30)
	check(early == 0.0 and foes.all(func(e): return lost(e) > 0.0 and e.stun_t > 0.0), "the parting gift goes off behind him and stuns them")
	foes = await lay("tumble", 3, 8, 200.0)
	p.skills.cast(0, Vector2(200, 0))
	await frames(50)
	check(foes.filter(func(e): return lost(e) > 0.0).size() >= 6, "eight arrows out of the air find %d of eight" % foes.filter(func(e): return lost(e) > 0.0).size())
	# the beasts at heel
	var pets := []
	for k in range(-1, 4):
		foes = await lay("night_companions", k, 4, 160.0)
		var before := p.mods._lent.duplicate()
		p.skills.cast(0, Vector2.RIGHT)
		await frames(4)
		var it: Ally = p.helpers.allies[0]
		await frames(260)
		pets.append(it.kind)
		check(p.helpers.allies.size() == 1 and total(foes) > p.weapons.second() * 1.5 and (k < 0 or p.mods._lent != before), "%s fights: %.1f seconds' worth in 4.3 s, and lends him %s" % [it.def.name, total(foes) / p.weapons.second(), p.skills.def(0).get("mods", {})])
	check(pets == ["fox", "pet_crow", "pet_wolf", "pet_bat", "pet_cat"], "a fox; a crow, a wolf, a bat, a cat")
	# the knife
	foes = await lay("thrown_knife", 3, 1, 120.0)
	p.skills.bar[1] = "tumble"
	p.skills.refresh()
	p.skills.cd["tumble"] = 50.0
	var shut := p.skills.missing(1)
	p.skills.cast(0, Vector2(120, 0))
	await frames(20)
	p.weapons.power = 0.0
	var open_ := p.skills.missing(1) == "" and p.skills.cost(1) == 0.0
	p.skills.cast(1, Vector2(100, 0))
	await frames(2)
	check(shut == "cooldown" and open_ and p.skills._flip_t > 0.0 and p.skills.cd["tumble"] > 45.0 and p.skills.missing(1) != "", "a knife that hits makes one flip ready, and free")
	await frames(30)
	await lay("thrown_knife", 1, 0)
	var slow := p.move_speed()
	p.skills.cast(0, Vector2(100, 0))
	check(p.move_speed() > slow * 1.3, "the thrower runs faster")
	# the avatar
	var worth := []
	for k in range(-1, 4):
		foes = await lay("avatar_of_vengeance", k, 6, 130.0)
		p.weapons.power = 0.0
		p.skills.cast(0, Vector2.RIGHT)
		await frames(3)
		var fury := p.weapons.power
		var was := total(foes)
		p.weapons.rng.seed = 4
		for i in 8:
			p.weapons.hit_with(foes[0], 1.0, o, "", 1.0)
			await frames(15)
		worth.append([snappedf((total(foes) - was) / p.weapons.second(), 0.1), p.mods.total("guard"), p.mods.total("damage")])
		check(p.weapons.power - fury > 35.0, "avatar %d: %.0f Fury in two seconds" % [k, p.weapons.power - fury])
	check(worth[1][0] > worth[0][0] + 4.0 and worth[2][0] > worth[0][0] + 4.0 and worth[3][1] >= 0.45 and worth[4][2] >= 1.3, "grenades for his blows, rockets by themselves, iron, wrath [worth, guard, damage] %s" % [worth])
	# the laden arrow bursts where he points, each head in its own way
	var heads := []
	for k in range(-1, 4):
		foes = await lay("laden_arrow", k, 0)
		for i in 5:
			var e := rm.add_enemy("cursed_sentinel", o + Vector2(330, 0) + Vector2.from_angle(TAU * i / 5.0) * 95.0)
			e.health.max_health = 1e7; e.health.current = 1e7; e.asleep = false; e.cd = 9999.0
			e.def = e.def.duplicate(); e.def["speed"] = 0.0
			foes.append(e)
		await frames(2)
		p.skills.cast(0, Vector2(330, 0))
		await frames(28)
		heads.append([foes.filter(func(e): return lost(e) > 0.0).size(), foes.any(func(e): return e.is_poisoned()), foes.any(func(e): return e.stun_t > 0.0 and e.chill_t > 0.0), foes.any(func(e): return e.is_burning()), snappedf(foes.map(func(e): return e.stun_t).max(), 0.1), things("field")])
	check(heads.all(func(h): return h[0] == 5) and heads[1][1] and heads[1][5] == 1 and heads[2][2] and heads[3][3] and heads[3][5] == 1 and heads[4][4] > 2.0 and heads[2][4] < 1.4, "the laden arrow: venom, ice, fire, thunder [struck, poisoned, frozen, burning, stunned for, ground] %s" % [heads])
	# the cloak
	var cloaks := []
	for k in 4:
		await lay("shadow_cloak", k, 0)
		p.skills.cast(0, Vector2.RIGHT)
		cloaks.append([p.mods.total("dodge"), p.mods.total("cost_red"), p.mods.total("lifesteal"), p.mods.total("damage")])
	check(range(4).all(func(k): return range(4).all(func(j): return cloaks[k][k] > cloaks[j][k] or j == k)), "four cloaks, four gifts %s" % [cloaks])
	# the triple shot
	var got := []
	for k in range(-1, 4):
		foes = await lay("triple_shot", k, 1, 70.0)
		p.skills.bar[1] = "thrown_knife"
		p.skills.refresh()
		p.skills.cd["thrown_knife"] = 3.0
		p.weapons.power = 10.0
		p.skills.cast(0, Vector2(70, 0))
		got.append([snappedf(p.weapons.power - 10.0, 0.1), p.skills._next, snappedf(p.skills.cd["thrown_knife"], 0.01)])
		await frames(20)
		check(lost(foes[0]) > 0.0 and (k != 3 or foes[0].is_burning()), "triple shot %d strikes who stands close" % k)
	check(got[0][0] == 10.0 and got[1][0] == 18.0 and got[2][1] == 0.6 and got[3][2] < 2.6, "it brings Fury, more of it, readies the next, shortens the others %s" % [got])
	foes = await lay("triple_shot", 1, 1, 100.0)
	p.skills.bar[1] = "thrown_knife"
	p.skills.refresh()
	p.mods.set_layer("x", {"crit": -9.0})
	p.skills.cast(1, Vector2(100, 0))
	await frames(16)
	var plain := lost(foes[0])
	p.skills.cd.clear()
	p.skills.cast(0, Vector2(100, 0))
	await frames(24)
	var mid := lost(foes[0])
	p.skills.cast(1, Vector2(100, 0))
	await frames(16)
	check(is_equal_approx((lost(foes[0]) - mid) / plain, 1.6) and p.skills._next == 0.0, "the one after strikes %.2f times as hard, once" % ((lost(foes[0]) - mid) / plain))
	p.mods.set_layer("x", {})
	# death, refused
	for k in range(-1, 4):
		foes = await lay("undying_rage", k, 6, 200.0)
		p.skills.cast(0, Vector2.RIGHT)
		p.skills.cd["splinter_volley"] = 9.0
		p.weapons.power = 5.0
		var cd := p.skills.cooldown(0)
		p.mods.set_layer("x", {"special_cd": 0.5})
		var fixed := is_equal_approx(p.skills.cooldown(0), cd) and is_equal_approx(cd, 90.0)
		p.mods.set_layer("x", {})
		p.skills.cool("*", 50.0)
		await frames(300)      # it waits for as long as it takes
		p.health.ward = 0.0
		p.health._iframes = 0.0
		var had := total(foes)
		p.health.take_damage(1e9)
		var up := p.health.current / p.health.max_health
		await frames(10)
		var again := p.health.take_damage(1e9)
		await frames(220)
		var still := p.health.take_damage(1e9)
		var worth_ := (total(foes) - had) / p.weapons.second()
		var ok: bool = fixed and p.skills.cd["undying_rage"] > 80.0 and absf(up - (1.0 if k == 2 else 0.25)) < 0.02 and not again and not still and not p.health.is_dead() and p.skills._vow.is_empty()
		match k:
			0: ok = ok and p.mods.total("damage") >= 2.0
			1: ok = ok and worth_ > 100.0
			2: ok = ok and p.mods.total("lifesteal") >= 0.06
			3: ok = ok and p.skills.cd["splinter_volley"] == 0.0 and p.weapons.power > 95.0
		check(ok, "undying rage%s: he stands again at %.0f%%, four seconds untouched, its 90 s cannot be shortened" % ["" if k < 0 else " / " + (SkillsData.find("undying_rage").runes[k].name as String), up * 100.0])
		p.health._iframes = 0.0
		p.health.take_damage(1e9)
		check(p.health.is_dead(), "and once only (%d: %.1f, god %s, vow %s)" % [k, p.health.current, p.health.god, p.skills._vow.size()])
		p.reset_for_run()
	await lay("undying_rage", -1, 0)
	p.skills.cast(0, Vector2.RIGHT)
	p.skills.cd["undying_rage"] = 0.0      # ninety seconds later
	var sworn := p.skills.missing(0)
	p.health._iframes = 0.0
	p.health.ward = 0.0
	p.health.take_damage(1e9)
	check(sworn == "cooldown" and not p.health.is_dead() and p.skills.cd["undying_rage"] == 90.0 and not p.skills.cast(0, Vector2.RIGHT), "however late death comes, the next is refused 90 s after it, not before")
	p.reset_for_run()
	await lay("undying_rage", -1, 0)
	p.skills.cast(0, Vector2.RIGHT)
	rc.jump(2)
	await frames(20)
	check(not p.skills._vow.is_empty() and p.skills.refuse_death(), "it goes with him to the next floor")
	rm = rc.room
	rm.packs.clear()
	rm.kill_all()
	rm._strike_t = 99999.0
	rc.dropped = 99
	o = rm.map.pos_of(rm.map.arena.get_center()) + Vector2(-60, 0)
	# the dark
	var dark := []
	for k in range(-1, 4):
		foes = await lay("cover_of_night", k, 6, 120.0)
		p.weapons.power = 5.0
		p.health.current = p.health.max_health * 0.4
		p.skills.cast(0, Vector2.RIGHT)
		var full := p.weapons.power
		await frames(4)
		var unseen := foes[0]._target(p, 0.0) == null
		await frames(150)
		dark.append([full, unseen, p.skills.hidden(), snappedf(p.health.current / p.health.max_health, 0.01), foes.all(func(e): return lost(e) > 0.0 and e.status.has("weak"))])
	check(dark.all(func(d): return d[1]) and absf(dark[0][0] - 50.0) < 0.5 and dark[1][0] >= 100.0 and dark[2][2] and not dark[0][2] and dark[3][3] > 0.65 and dark[4][4], "the dark: 45 Fury and nobody sees him; all of it; longer; it heals; it breaks out %s" % [dark])
	# the knives come back
	var cuts := []
	for k in [-1, 0]:
		foes = await lay("knife_fan", k, 8, 150.0)
		p.skills.cast(0, Vector2(100, 0))
		await frames(80)
		cuts.append(total(foes) / p.weapons.second())
	check(cuts[1] > cuts[0] * 1.6, "knives that come back cut twice (%.1f, %.1f)" % cuts)

func _druid() -> void:
	check(p.weapons.fuel.name == "Spirit", "his strength is called Spirit")
	# earth that claps shut, and what the graves find
	var foes: Array[Enemy] = await lay("clashing_earth", 1, 6, 170.0)
	p.skills.cast(0, Vector2(20, 0))
	await frames(80)
	check(foes.filter(func(e): return lost(e) > 0.0).size() >= 3, "five graves, each on somebody (%d)" % foes.filter(func(e): return lost(e) > 0.0).size())
	# a tornado that goes after them
	var far := []
	for k in [-1, 2]:
		foes = await lay("whirlwind_child", k, 0)
		foes.append(rm.add_enemy("cursed_sentinel", o + Vector2(150, 190)))
		foes[0].health.max_health = 1e7; foes[0].health.current = 1e7; foes[0].asleep = false; foes[0].cd = 9999.0
		foes[0].def = foes[0].def.duplicate(); foes[0].def["speed"] = 0.0
		await frames(2)
		p.skills.cast(0, Vector2(200, 0))
		await frames(200)
		far.append(total(foes) / p.weapons.second())
	check(far[1] > far[0] + 0.5, "it goes after whoever is near, wherever he stands (%.1f, %.1f)" % far)
	# the sick
	var sick := []
	for k in [-1, 0]:
		foes = await lay("rabid_bite", k, 3, 70.0)
		p.skills.cast(0, foes[0].global_position - o)
		await frames(6)
		var bitten := foes.filter(func(e): return e.status.has("plague"))
		sick.append(bitten[0].status.poison[0] if not bitten.is_empty() else 0.0)
	check(sick[0] > 0.0 and is_equal_approx(sick[1] / sick[0], 2.0), "the black fever bites twice as hard")
	# living stone: a ward, a howl, a roar, winds
	var stones := []
	for k in range(-1, 4):
		foes = await lay("stone_bulwark", k, 6, 120.0)
		p.health.current = p.health.max_health * 0.4
		p.health.ward = 0.0
		p.skills.cast(0, Vector2.RIGHT)
		await frames(40)
		stones.append([p.skills.form, p.health.ward > p.health.max_health * 0.2, p.health.current > p.health.max_health * 0.65, foes.all(func(e): return e.status.has("weak")), foes.map(func(e): return e.global_position.distance_to(p.global_position)).min() > 125.0])
	check(stones[0] == ["", true, false, false, false] and stones[2][0] == "wolf" and stones[2][2] and stones[3][0] == "bear" and stones[3][3] and stones[4][4], "stone; the wolf's howl heals; the bear's roar weakens; winds throw back %s" % [stones])
	foes = await lay("stone_bulwark", 0, 6, 120.0)
	p.skills.cast(0, Vector2.RIGHT)
	await frames(340)
	var calm := total(foes)
	await frames(60)
	check(calm == 0.0 and foes.all(func(e): return lost(e) > 0.0), "and the stones fly out at the end")
	# the vine
	foes = await lay("great_hunt", 3, 6, 200.0)
	p.skills.cast(0, Vector2.RIGHT)
	await frames(80)
	check(foes.filter(func(e): return e.is_poisoned()).size() >= 4, "vines under %d of six" % foes.filter(func(e): return e.is_poisoned()).size())
	# the great bear
	foes = await lay("great_bear", 0, 4, 60.0)
	p.skills.cast(0, Vector2.RIGHT)
	await frames(30)
	var young := p.mods.total("damage")
	await frames(480)
	check(p.mods.total("damage") > young + 0.8, "it grows: %.2f, %.2f" % [young, p.mods.total("damage")])
	await lay("great_bear", 1, 0)
	p.skills.cast(0, Vector2.RIGHT)
	p.health._iframes = 0.0
	p.health.ward = 0.0
	p.health.take_damage(1e9)
	var up := p.health.current / p.health.max_health
	await frames(130)
	p.health.take_damage(1e9)
	check(absf(up - 0.4) < 0.02 and p.health.is_dead(), "too old to die: once")
	p.reset_for_run()
	foes = await lay("great_bear", 2, 6, 100.0)
	p.skills.cast(0, Vector2.RIGHT)
	await frames(3)
	p.weapons.hit_with(foes[0], 1.0, o, "", 1.0)
	await frames(6)
	check(foes.all(func(e): return lost(e) > p.weapons.second() * 0.5), "one blow, and the ground breaks under all of them")
	for e in foes: e.health.current = e.health.max_health
	await frames(170)
	check(foes.filter(func(e): return lost(e) > p.weapons.second()).size() >= 2, "and boulders come down on them all the while")
	foes = await lay("great_bear", 3, 6, 120.0)
	p.skills.cast(0, Vector2(100, 0))
	await frames(100)
	check(p.skills.form == "wolf" and foes.all(func(e): return lost(e) > 0.0), "moon-mad: the wolf tears at all of them")
	foes = await lay("the_uprooting", 3, 6, 300.0)
	p.skills.cast(0, Vector2.RIGHT)
	await frames(6)
	check(foes.all(func(e): return e.stun_t > 3.5), "all turned to stone")
	await lay("the_uprooting", 1, 0)
	p.skills.cast(0, Vector2.RIGHT)
	await frames(4)
	check(p.skills.form == "stag" and p.mods.total("skill_dmg") >= 0.7, "the crowned stag: +%.0f%% spell damage" % (p.mods.total("skill_dmg") * 100.0))
	# earth cast as the bear, for who wears the dragon
	await lay("rolling_stone", -1, 0)
	p.skills.change("bear")
	p.skills.tunes = [{"spell": "rolling_stone", "set": {"turns": "bear"}}]
	p.skills.refresh()
	p.skills.cast(0, Vector2(100, 0))
	await frames(2)
	check(p.skills.form == "bear", "the dragon's stones do not end the bear")
	p.skills.tunes = []

func _knight() -> void:
	check(p.weapons.fuel.name == "Wrath", "his strength is called Wrath")
	# the generator, and how it reaches
	var got := []
	for k in range(-1, 4):
		var foes: Array[Enemy] = await lay("righteous_blow", k, 8, 105.0)
		p.weapons.power = 10.0
		p.skills.cast(0, Vector2(100, 0))
		var full := p.weapons.power
		await frames(40)
		got.append([snappedf(full - 10.0, 0.1), foes.filter(func(e): return lost(e) > 0.0).size(), foes.any(func(e): return e.is_burning())])
	check(got[0][0] == 10.0 and got[4][0] == 13.0 and got[1][1] > got[0][1] and got[1][2] and got[2][1] > got[0][1], "it brings Wrath; an arc of fire; chains of light; more for an eye for an eye %s" % [got])
	# the horse
	for k in range(-1, 4):
		var foes: Array[Enemy] = await lay("iron_charge", k, 0)
		for i in 5:
			var e := rm.add_enemy("cursed_sentinel", o + Vector2(120 + 60 * i, 12 * (i % 2)))
			e.health.max_health = 1e7; e.health.current = 1e7; e.asleep = false; e.cd = 9999.0
			e.def = e.def.duplicate(); e.def["speed"] = 0.0
			foes.append(e)
		await frames(2)
		var quick := p.move_speed()
		p.skills.cast(0, Vector2(300, 0))
		p.controls_enabled = true      # it carries him where he looks
		var most := 0.0
		for i in 50:
			p.facing = Vector2.RIGHT
			p.velocity = Vector2.RIGHT * p.move_speed()
			await physics_frame
			most = maxf(most, p.move_speed())
		p.controls_enabled = false
		var struck := foes.filter(func(e): return lost(e) > 0.0)
		var ok: bool = p.skills.riding() and most > quick * 1.9 and struck.size() >= 3
		match k:
			1: ok = ok and things("field") > 1
			3: ok = ok and struck.any(func(e): return e.stun_t > 0.0 or e._stun_rest > 0.0)
		await frames(int((p.skills.def(0).dur as float) * 60.0))
		check(ok and not p.skills.riding() and p.collision_layer == 1, "the war horse %d: %d ridden down, twice as fast as he runs, and off it again" % [k, struck.size()])
	await lay("iron_charge", 0, 0)
	p.skills.cast(0, Vector2(300, 0))
	await frames(5)
	p.skills.bar[1] = "righteous_blow"
	p.skills.cast(1, Vector2(100, 0))
	check(not p.skills.riding(), "a spell brings him down from it")
	# the sentence waits
	var foes: Array[Enemy] = await lay("deep_pull", -1, 6, 150.0)
	p.skills.cast(0, Vector2.RIGHT)
	await frames(80)
	var early := total(foes)
	await frames(30)
	check(early == 0.0 and foes.all(func(e): return lost(e) > 0.0), "the sentence is carried out a breath later")
	foes = await lay("reaping_circle", 1, 0)
	for i in 3: foes.append(rm.add_enemy("cursed_sentinel", o + Vector2(160, -50 + 50 * i)))
	for e in foes:
		e.health.max_health = 1e7; e.health.current = 1e7; e.asleep = false; e.cd = 9999.0
	await frames(2)
	p.skills.cast(0, Vector2(100, 0))
	await frames(30)
	check(foes.all(func(e): return e.global_position.distance_to(o) < 125.0), "the gathering sweep drags them in")
	# heaven looks for them
	foes = await lay("heaven_ray", -1, 1, 200.0)
	foes[0].global_position = o + Vector2(-150, 160)
	p.skills.cast(0, Vector2(200, 0))
	await frames(240)
	check(total(foes) > p.weapons.second() * 2.0, "the pillar of heaven finds him behind his back")
	# his shield comes back, and strikes on both ways
	foes = await lay("shield_throw", 3, 1, 200.0)
	p.skills.cast(0, Vector2(200, 0))
	await frames(14)
	var once := total(foes)
	await frames(50)
	check(once > 0.0 and is_equal_approx(total(foes), once * 2.0), "the thrown shield goes through him, and through him again on its way back")
	foes = await lay("shield_throw", -1, 6, 150.0)
	p.skills.cast(0, Vector2(150, 0))
	await frames(20)
	check(foes.filter(func(e): return lost(e) > 0.0).size() == 5, "it flies through five of them")
	# steel, and what it does when it is over
	foes = await lay("iron_skin", 2, 5, 120.0)
	var calm := p.mods.total("guard")
	p.skills.cast(0, Vector2.RIGHT)
	await frames(60)
	var harm := p.mods.total("guard")
	check(harm >= 0.5 and total(foes) == 0.0, "iron skin takes half of the harm")
	await frames(270)
	check(is_equal_approx(p.mods.total("guard"), calm) and foes.all(func(e): return lost(e) > 0.0), "and flies apart when it is over (still %.2f less harm, %d of 5 struck, %s)" % [p.mods.total("guard"), foes.filter(func(e): return lost(e) > 0.0).size(), p.skills._cries.keys()])
	# the challenge brings Wrath from all sides
	foes = await lay("blinding_shield", 0, 8, 200.0)
	p.weapons.power = 10.0
	p.skills.cast(0, Vector2.RIGHT)
	check(p.weapons.power >= 44.0, "the challenge brings Wrath")
	await frames(10)
	check(foes.all(func(e): return e.status.has("weak")), "and weakens everyone around")
	# the champion: light leaps from his blows
	foes = await lay("oath_kept", -1, 6, 120.0)
	p.skills.cast(0, Vector2.RIGHT)
	await frames(5)
	var none := total(foes)
	p.weapons._cd = 0.0
	p.weapons.press_primary(Vector2.RIGHT)
	await frames(40)
	check(foes.filter(func(e): return lost(e) > 0.0).size() >= 3 and total(foes) > none, "light leaps from the champion's blows to those beside")
	# the laws, and an oath that keeps him
	for k in range(-1, 4):
		await lay("iron_vow", k, 0)
		var a: Dictionary = p.skills.def(0).aura
		check(a.keys().all(func(st): return p.mods.total(st) >= a[st] - 0.001), "%s: %s all the time" % ["the law of iron" if k < 0 else SkillsData.find("iron_vow").runes[k].name, a])
	await lay("oath_kept", 1, 0)
	p.skills.cast(0, Vector2.RIGHT)
	p.health._iframes = 0.0
	p.health.ward = 0.0
	p.health.take_damage(1e9)
	check(absf(p.health.current / p.health.max_health - 0.4) < 0.02, "the oath keeps him once")
