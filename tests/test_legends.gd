extends SceneTree
## Every power of every legendary and set tier, set off for real in a rift: the hero wears only that, does what sets it off,
## and something must be measurably different from the bare hero. Text is written from the same data and checked for holes.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_legends.gd -- <class|all>      ("all": what is everyone's, the pairs, what falls)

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

func stage(pw: Dictionary, cls: String) -> void:
	for n in rm.get_children():
		if n is Projectile or n is SkillField or n is Ally or n is Enemy or n is Remains or n is Fx: n.free()
	rm.enemies.clear()
	rm.remains.clear()
	foes.clear()
	p.weapons._seen_at = Vector3i(-1, -1, 0)   # freed in the middle of a tick, as the game never does
	p.legend.wear({})
	p.legend.clear()
	p.helpers.clear_all()
	p.mods.set_layer("test", {})
	p.skills.clear()
	p.equip(cls, GemData.fresh(cls))
	p.mods.set_layer("class", {})      # what the class itself lends would only blur what the item does
	p.skills.cd.clear()
	p.mods.clear()
	p.apply_mods()
	p.health.reset()
	p.health.ward = 0.0
	p.health._iframes = 0.0
	p.health.current = p.health.max_health * 0.6
	p.weapons.power = 40.0
	p.weapons._paid = false
	p.potion_cd = 0.0
	p.skills.cd.clear()
	p._fling_t = 0.0
	p.velocity = Vector2.ZERO
	p.dash_since = 99.0
	p.collision_mask = 1
	p.health.invulnerable = false
	p.weapons.rng.seed = 5
	p.skills.rng.seed = 5
	p.legend.rng.seed = 5
	p.helpers.rng.seed = 5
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

## The spell a power speaks of, or the first of its kind.
func meant(who: String) -> Dictionary:
	for s in SkillsData.of(p.weapons.cls):
		if who != "*" and SkillsData.meant(who, s): return s
	for s in SkillsData.of(p.weapons.cls):
		if not s.shape in SkillRunner.HIS: return s
	return {}

## All it speaks of, as he has them now.
func theirs(who: String) -> Array:
	return SkillsData.of(p.weapons.cls).map(func(s: Dictionary) -> String: return s.id).filter(func(id: String) -> bool: return SkillsData.meant(who, p.skills.made(id)))

func in_shape(need: String) -> void:
	if need == "heavy": for i in 10: p.legend._add_stack({"stack": "wrath", "max": 10, "stay": 30.0})
	if need in ["bear", "wolf", "stag"] and p.skills.form != need:
		p.skills.change(need)
	if need == "beast" and p.skills.form == "": p.skills.change("bear")
	if need == "great": p.legend._r_at = p.legend._t

## Does what the power waits for, once.
func trigger(pw: Dictionary) -> void:
	p.health._iframes = 0.0
	p.weapons.power = maxf(p.weapons.power, 40.0)
	in_shape(pw.get("need", "") as String)
	match pw.get("on", "") as String:
		"hit", "crit":
			if pw.on == "crit": p.mods.set_layer("test", {"crit": 0.75})
			var by: String = pw.get("by", "")
			for i in 12:
				if pw.has("pop"): p.skills._sway(foes[i % 5], "brand", {"id": "x", "brand": "burst"})
				if by != "" and by != "plain": p.weapons.hit_with(foes[i % 5], 1.0, p.global_position, meant(by).id as String, 1.0 if not pw.has("pop") else 0.0)
				else: p.weapons._hit(foes[i % 5], 1.0, p.global_position)
		"swing":
			for i in 4:
				p.weapons._cd = 0.0
				p.weapons.press_primary(foes[0].global_position - p.global_position)
				await frames(20)
		"kill", "elite":
			for i in 13:
				var e := _foe(p.global_position + Vector2(60, 20), 1.0)
				e.elite = pw.on == "elite"
				foes.erase(e)
				p.weapons._hit(e, 1e5, p.global_position)
		"hurt": p.hurt(3.0, p.global_position + Vector2(10, 0))
		"dash":
			p.skills.cd.erase(SkillsData.DASH[p.weapons.cls])
			p.try_dash(Vector2(0, 1))
		"potion":
			p.potion_cd = 0.0
			p.health.current = p.health.max_health * 0.3
			p.drink()
		"orb": p.orb_taken.emit()
		"change": p.skills.change("wolf" if p.skills.form != "wolf" else "bear")
		"full":
			for i in (LegendData.PAIRS.values() + LegendData.SETS.values().map(func(s): return s[0] + s[1] + s[2])).reduce(func(a, s): return a + s, []).filter(func(q): return q.get("stack", "") == pw.full)[0].max: p.legend._add_stack({"stack": pw.full, "max": 7, "stay": 9.0})
		"cast":
			p.skills.bar[0] = meant(pw.get("of", "*")).id
			p.skills.cd.erase(p.skills.bar[0])
			p.weapons.power = 60.0 if pw.has("power") else 90.0      # (room for what it gives)
			if pw.has("pop"): for e in foes: p.skills._sway(e, "brand", {"id": "x", "brand": "burst"})
			for k in 40:
				if p.skills.cast(0, Vector2(90, 0)): break
				await physics_frame   # still in the air from the last one

## Every word a power may use. One this test does not know is a power nobody has tried.
const KNOWN: Array[String] = ["voiced", "blows", "close", "drain", "most", "again", "uses", "on", "of", "by", "need", "n", "chance", "icd", "cast", "cycle", "mult", "at", "play", "mimic", "sway", "buff", "dur", "max", "ward", "heal", "power", "cool", "ally", "recast", "while", "mods", "per", "cap", "vs", "more", "tune",
	"wheel", "every", "joker", "save", "cd", "shout", "stack", "stay", "keep", "lift", "each", "spend", "swirl", "blast", "r", "pass_on", "blade", "dream", "full", "next", "refund", "pop", "blows", "spell"]

## As many of what a power counts as there may be.
func give(per: String, most: int) -> int:
	match per:
		"ally": for i in mini(most, 6): p.helpers.call_ally("hound", 9.0)
		"sentry": for i in mini(most, 3): p.skills.play(p.skills.made("watcher").merged({"max": 5, "mult": 0.0}, true), Vector2.RIGHT, Vector2(80 + 20 * i, 0))
		"fuel": p.weapons.power = 60.0
		"near": for i in 12: p.legend._physics_process(1.0 / 60.0)
		"burning":
			for e in foes: e.ignite(1.0, 9.0)
			p.legend._look = 0.0
			p.legend._physics_process(0.0)
		_: if per.begins_with("stack:"): p.legend._stacks[per.substr(6)] = [most, p.legend._t + 99.0, {}, 99.0]
	return roundi(minf(p.legend.count(per), most))

func who_only_cries(s: Dictionary) -> bool: return (s.get("mult", 0.0) as float) <= 0.0

## The words that need no deed to set them off. True: it was one of them.
func quiet_word(name: String, pw: Dictionary, cls: String, txt: String) -> bool:
	if pw.has("keep"):
		p.legend.wear({"k": pw, "s": {"on": "crit", "stack": pw.keep, "max": 5, "stay": 0.5}})
		p.legend._do("s", p.legend.powers.s, null, {})
		await frames(90)
		check(p.legend.stack(pw.keep) == 1, "%s: %s" % [name, txt])
	elif pw.has("lift"):
		stage(pw, cls)
		var n := give(pw.per, pw.cap)
		var ids: Array = (pw.lift as Array).reduce(func(a: Array, who: String) -> Array: return a + theirs(who), [])
		check(not ids.is_empty(), "%s: there are spells it means" % name)
		for id: String in ids:
			var s := p.skills.made(id)
			if who_only_cries(s): continue
			var with := p.skills.damage(s)
			var l := p.legend._lifts
			p.legend._lifts = []
			var bare := p.skills.damage(s)
			p.legend._lifts = l
			check(n > 0 and bare > 0.0 and is_equal_approx(with / bare, 1.0 + n * (pw.each as float)), "%s: %s [%s, %d of them: x%.2f]" % [name, txt, id, n, with / maxf(bare, 0.001)])
	elif pw.has("spend"):
		stage(pw, cls)
		p.legend._stacks[pw.spend] = [6, p.legend._t + 99.0, {}, 99.0]
		var x := p.legend.spend(p.skills.made(pw.of))
		check(is_equal_approx(x, 1.0 + 6.0 * (pw.each as float)) and p.legend.stack(pw.spend) == 0 and is_equal_approx(p.legend.spend(p.skills.made(pw.of)), 1.0), "%s: %s" % [name, txt])
	elif pw.has("swirl"):
		stage(pw, cls)
		await frames(70)
		var none := lost()
		p.legend._stacks[pw.swirl] = [10, p.legend._t + 99.0, {}, 99.0]
		p.global_position += Vector2(30, 0)
		await frames(65)
		var some := lost()
		var there := is_instance_valid(p.legend._swirl) and p.legend._swirl.global_position.distance_to(p.global_position) < 5.0
		p.legend._stacks.clear()
		await frames(40)
		check(none == 0.0 and there and some >= p.weapons.second() * (pw.each as float) * 10.0 * 2.0 * 5.0 * 0.9 and not is_instance_valid(p.legend._swirl), "%s: %s [%.0f]" % [name, txt, some])
	elif pw.has("blast"):
		var got := []
		for with in [false, true]:
			stage(pw if with else {}, cls)
			var far := _foe(p.global_position + Vector2(320, 0))
			p.skills._sway(foes[0], "brand", {"id": "x", "brand": "burst"})
			p.skills.pop()
			await frames(10)
			got.append([lost(), foes.any(func(e): return e.status.has("brand_burst"))])
		check(got[1][0] > got[0][0] * (pw.blast as float) * 0.95 and got[1][1] == pw.has("pass_on"), "%s: %s [%.0f, bare %.0f]" % [name, txt, got[1][0], got[0][0]])
	elif pw.has("close"):
		var bare := p.skills.made("fireball").shape as String
		stage(pw, cls)
		check(bare == "bomb" and CloseData.SPELLS.keys().all(func(id): return p.skills.made(id).get("close", false)), "%s: %s" % [name, txt])
	elif pw.has("drain"):
		stage(pw, cls)
		p.health.current = p.health.max_health * 0.5
		p.weapons._drain_left = 0.0
		await frames(66)
		p.health.current = p.health.max_health * 0.5
		p.weapons.hit_with(foes[0], 1e6, p.global_position, "fireball")
		var got := p.health.current / p.health.max_health - 0.5
		p.weapons.hit_with(foes[0], 1e6, p.global_position, "fireball")
		check(absf(got - (pw.most as float)) < 0.02 and absf(p.health.current / p.health.max_health - 0.5 - got) < 0.02, "%s: %s [%.3f of his life]" % [name, txt, got])
	elif pw.has("blade"):
		stage(pw, cls)
		p.weapons._cd = 0.0
		p.weapons.press_primary(Vector2.RIGHT)
		await frames(14)
		check(p.weapons.def.kind == "arc" and foes.filter(func(e): return e.health.current < 1e7).size() >= 2, "%s: %s" % [name, txt])
		p.legend.wear({})
		check(p.weapons.def.kind == "projectile", "%s: and without it he shoots as before" % name)
	elif pw.has("blows"):
		var got := []
		for with in [false, true]:
			stage(pw if with else {}, cls)
			p.weapons._hit(foes[0], 10.0, p.global_position)
			p.weapons.hit_with(foes[1], 10.0, p.global_position, "fireball")
			got.append([1e7 - foes[0].health.current, 1e7 - foes[1].health.current])
		check(is_equal_approx(got[1][0], got[0][0] * (pw.blows as float)) and is_equal_approx(got[1][1], got[0][1]), "%s: %s" % [name, txt])
	elif pw.has("dream"): return true      # test_sets
	else: return false
	return true

func try_power(name: String, pw: Dictionary, cls: String) -> void:
	var txt := LegendData.describe(pw)
	for k in pw: if not KNOWN.has(k): check(false, "%s: nobody tries '%s'" % [name, k])
	if txt.length() < 10 or txt.contains("{") or txt.contains("%s") or txt.contains(": ,") or txt.ends_with(": ") or txt.contains("  ") or txt.contains("_"):
		check(false, "%s reads badly: %s" % [name, txt])
	if pw.has("joker") or pw.has("wheel"):
		return   # _new_ones
	var ok := true
	var why := ""
	stage({}, cls)
	if await quiet_word(name, pw, cls, txt): return
	if pw.has("tune") and (pw.tune.spell as String).begins_with("form:"):      # a whole kind: each of them, and nobody else
		var were := {}
		for s in SkillsData.of(cls): were[s.id] = p.skills.made(s.id).duplicate()
		var ids := theirs(pw.tune.spell)
		stage(pw, cls)
		for id: String in were:
			var now := p.skills.made(id)
			var must: Dictionary = (pw.tune.get("times", {}) as Dictionary).duplicate()
			if pw.tune.has("mult"): must["mult"] = pw.tune.mult
			for k in must:
				var was: float = were[id].get(k, 0.0)
				if not is_equal_approx(now.get(k, 0.0) as float, was * ((must[k] as float) if id in ids else 1.0)):
					ok = false
					why = "%s: %s is %s, was %s" % [id, k, now.get(k), was]
		check(ok and ids.size() >= 2, "%s: %s%s" % [name, txt, "" if ok else "   <- " + why])
		return
	if pw.has("tune"):
		var id: String = pw.tune.spell
		if id.begins_with("el:"):      # tried on a spell of it that has all it changes
			id = SkillsData.of(cls).filter(func(q): return SkillsData.meant(id, q) and (not pw.tune.has("mult") or (q.get("mult", 0.0) as float) > 0.0) and (pw.tune.get("times", {}) as Dictionary).keys().all(func(k): return (q.get(k, 0) as float) > 0.0))[0].id
		var bare := p.skills.made(id).duplicate()
		stage(pw, cls)
		var now := p.skills.made(id)
		if pw.tune.get("all", false) and str(bare) == str(now): ok = false; why = "nothing changed"
		for k in (pw.tune.get("times", {}) as Dictionary).keys() + (pw.tune.get("add", {}) as Dictionary).keys() + (pw.tune.get("set", {}) as Dictionary).keys() + (["mult"] if pw.tune.has("mult") else []):
			if str(bare.get(k)) == str(now.get(k)):
				ok = false
				why = "%s unchanged" % k
			if not (pw.tune.get("set", {}) as Dictionary).has(k) and not bare.has(k):
				ok = false
				why = "the spell has no %s" % k
		if ok and float(pw.tune.get("mult", 1.0)) > 1.0:   # and the damage follows, not only the number
			var dealt := []
			for with in [false, true]:
				stage(pw if with else {}, cls)
				p.skills.bar[0] = id
				p.weapons.power = 100.0
				p.skills.cast(0, Vector2(90, 0))
				await frames(int((minf(float(p.skills.def(0).get("dur", 0.3)), 5.0) + 1.0 + float(p.skills.def(0).get("wait", 0.0))) * 60.0))
				dealt.append(lost())
			if dealt[1] < dealt[0] * (1.0 + (float(pw.tune.mult) - 1.0) * 0.5) or dealt[0] <= 0.0:
				ok = false
				why = "deals %.0f, bare %.0f" % [dealt[1], dealt[0]]
		check(ok, "%s: %s%s" % [name, txt, "" if ok else "   <- " + why])
		return
	if pw.has("mods") and not pw.has("while"):
		stage(pw, cls)
		for k in pw.mods: ok = ok and p.mods.total(k) > 0.0
		check(ok, "%s: %s" % [name, txt])
		return
	if pw.has("save"):
		stage(pw, cls)
		p.hurt(1e9, p.global_position)
		var lives := not p.health.is_dead() and absf(p.health.current / p.health.max_health - (pw.save as float)) < 0.01
		check(lives and not p.legend._refuse_death(), "%s: %s" % [name, txt])
		return
	if pw.has("vs"):
		stage(pw, cls)
		var e := foes[0]
		var before := p.legend.against(e)
		match pw.vs as String:
			"burning": e.ignite(1.0, 3.0)
			"poisoned": e.add_status("poison", 1.0, 3.0)
			"held": e.chill_t = 2.0
			"doomed": e.add_status("doom", 0.0, 3.0)
			"dying": e.health.current = 1e6
			"elite": e.elite = true
			"marked": e.add_status("brand_burst", 0.0, 3.0)
			"far": e.global_position.x += 400.0
		if pw.vs in ["whole", "near"]: before = 1.0
		check(is_equal_approx(p.legend.against(e), 1.0 + (pw.more as float)) and is_equal_approx(before, 1.0), "%s: %s" % [name, txt])
		return
	if pw.has("while"):
		stage(pw, cls)
		var want := 1.0
		p.health.current = p.health.max_health * 0.6
		in_shape(pw["while"] as String)
		match pw["while"] as String:
			"hurt": p.health.current = p.health.max_health * 0.2
			"whole": p.health.current = p.health.max_health
			"rich": p.weapons.power = 95.0
			"per":
				match pw.per as String:
					"burning":
						for e in foes: e.ignite(1.0, 9.0)
						want = minf(5.0, pw.cap)
					"near": want = minf(5.0, pw.cap)
					_: want = give(pw.per, pw.cap)
			"knife": p.weapons.hold("knife")
			"have": p.skills.bar[0] = pw.spell
			"ground": p.mods.set_layer("shelter", p.skills.made("hallowed_ground").shelter)
		if pw["while"] == "unhurt": p.legend._hurt_at = -99.0
		for i in 16:
			if pw["while"] == "moving": p.velocity = Vector2(300, 0)
			await physics_frame
		if pw["while"] == "moving":
			p.velocity = Vector2(300, 0)
			p.legend._physics_process(0.0)
		if pw["while"] == "ground": p.mods.set_layer("shelter", {})
		for k in pw.mods:
			if not is_equal_approx(p.mods.layer("legend_k").get(k, 0.0) as float, (pw.mods[k] as float) * want):
				ok = false
				why = "%s is %s" % [k, p.mods.layer("legend_k").get(k, 0.0)]
		check(ok, "%s: %s%s" % [name, txt, "" if ok else "   <- " + why])
		return
	# what is set off: the same deeds without it, then with it
	var tick: bool = pw.on == "tick"
	var res: Array = []
	var them: Array = SkillsData.of(cls).filter(func(s): return pw.has("cool") and SkillsData.meant(pw.cool[0], s)).map(func(s): return s.id)
	var again: String = meant(pw.get("of", "*")).id if pw.has("recast") else ""
	for with in [false, true]:
		stage(pw if with else {}, cls)
		if with and pw.has("uses"): p.legend._stacks[pw.uses] = [3, p.legend._t + 99.0, {}, 99.0]
		if pw.has("mimic"):
			if pw.mimic == "sentry": p.skills.play(p.skills.made("watcher").merged({"mult": 0.0}, true), Vector2.RIGHT, Vector2(40, 0))
			else:
				var a := p.helpers.call_ally("hound", 9.0)
				a.def = a.def.duplicate()
				a.def["dmg"] = 0.0
		var seen := {"ward": 0.0, "heal": 0.0, "power": 0.0, "cool": 0.0, "ally": 0, "buff": {}, "sway": false, "lost": 0.0, "ready": false, "stack": 0, "next": 0.0, "popped": false, "back": false, "left": 0.0}
		if tick: p.legend._every.clear()
		for go in 1 if tick else (36 if pw.has("chance") else maxi(2, pw.get("n", 0) as int) if pw.on == "cast" else 2):
			for id in them: p.skills.cd[id] = 50.0
			var hp := p.health.max_health * 0.5
			p.health.current = hp
			var pow0 := 40.0
			p.weapons.power = pow0
			await trigger(pw)
			if pw.has("stack"): seen.stack = maxi(seen.stack, p.legend.stack(pw.stack))
			seen.next = maxf(seen.next, p.skills._next)
			if go == 0: seen.popped = foes.any(func(e): return is_instance_valid(e) and not e.status.has("brand_burst"))
			seen.back = seen.back or is_equal_approx(p.weapons.power, 90.0)
			seen.left = maxf(seen.left, p.weapons.power)
			seen.power = maxf(seen.power, p.weapons.power - (60.0 if pw.on == "cast" else pow0))
			for id in them: if not (pw.on == "cast" and id == p.skills.bar[0] or pw.on == "dash" and id == SkillsData.DASH[cls]): seen.cool = maxf(seen.cool, 50.0 - (p.skills.cd.get(id, 0.0) as float))
			seen.heal = maxf(seen.heal, p.health.current - hp)
			if again != "": seen.ready = seen.ready or p.skills.cd.get(again, 0.0) == 0.0
			for k in (int((pw.every as float) * 60.0) + 40) if tick else 3 if pw.has("chance") and again == "" else 24:
				if pw.get("need", "") == "moving":
					p.velocity = Vector2(200, 0)
				await physics_frame
				if tick and pw.has("stack"): seen.stack = maxi(seen.stack, p.legend.stack(pw.stack))
				seen.ward = maxf(seen.ward, p.health.ward)
				seen.ally = maxi(seen.ally, p.helpers.allies.size())
				seen.heal = maxf(seen.heal, p.health.current - hp)
				for st in p.mods.layer("legend_k"): seen.buff[st] = maxf(seen.buff.get(st, 0.0), p.mods.layer("legend_k")[st])
				seen.sway = seen.sway or foes.any(func(e): return e.is_burning() or e.is_poisoned() or e.chill_t > 0.0 or e.stun_t > 0.0 or e.status.has("doom"))
			p.legend._t += 30.0 if pw.has("icd") else 0.0
		await frames(50)
		seen.lost = lost()
		res.append(seen)
	var a: Dictionary = res[0]
	var b: Dictionary = res[1]
	if (pw.has("cast") or pw.has("cycle") or pw.has("play") or pw.has("mimic")) and b.lost <= a.lost * 1.001 + 1.0: ok = false; why += " no damage (%.0f, bare %.0f)" % [b.lost, a.lost]
	if pw.has("recast") and not (b.ready if SkillsData.find(again).shape in SkillRunner.HIS else b.lost > a.lost * 1.02): ok = false; why += " not again (%.0f, bare %.0f)" % [b.lost, a.lost]
	if pw.has("ward") and b.ward <= 0.0: ok = false; why += " no ward"
	if pw.has("heal") and b.heal <= a.heal: ok = false; why += " no healing"
	if pw.has("power") and b.power <= a.power and b.left <= a.left: ok = false; why += " no Power"
	if pw.has("cool") and b.cool <= a.cool: ok = false; why += " no cooldown (%s, bare %s)" % [b.cool, a.cool]
	if pw.has("ally") and b.ally <= a.ally: ok = false; why += " no helper"
	if pw.has("stack") and (b.stack < 1 or b.stack > int(pw.max)): ok = false; why += " %d stacks" % b.stack
	if pw.has("next") and not is_equal_approx(b.next, pw.next): ok = false; why += " next %.2f" % b.next
	if pw.has("refund") and (not b.back or a.back if is_equal_approx(pw.refund, 1.0) else b.left <= a.left): ok = false; why += " nothing back"
	if pw.has("pop") and (not b.popped or a.popped): ok = false; why += " no mark burst"
	if pw.has("sway") and not b.sway: ok = false; why += " nothing left on the foe"
	if pw.has("buff"):
		for st in pw.buff:
			if (b.buff.get(st, 0.0) as float) < (pw.buff[st] as float) * 0.99: ok = false; why += " no %s" % st
			if (b.buff.get(st, 0.0) as float) > (pw.buff[st] as float) * (pw.get("max", 1) as float) * 1.01: ok = false; why += " too much %s" % st
	check(ok, "%s: %s%s" % [name, txt, "" if ok else "   <-" + why])

func _init() -> void:
	var one := OS.get_cmdline_user_args()
	var whose: Array = [one[0]] if not one.is_empty() else ["all"] + ClassData.ORDER
	FoeTricks.still = true
	SaveService.path = "user://test_legends_%s_save.json" % whose[0]
	SaveService.reset()
	await process_frame
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), "knight" if whose[0] == "all" else whose[0], 4)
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
	for who in whose:
		if who == "all": await _everyones()
		else: await _class(who)
	rc.queue_free()
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

## A class's own legendaries and sets.
func _class(cls: String) -> void:
	var all := RelicsData.all()
	for id in all:
		if RelicsData.class_of(id) != cls: continue
		for pw in LegendData.of_item(id): await try_power(all[id].name, pw, cls)
	var sets := LegendData.SETS.keys().filter(func(sid): return RelicsData.SETS[sid].cls == cls)
	var small := LegendData.PAIRS.keys().filter(func(sid): return RelicsData.SETS[sid].cls == cls)
	check(sets.size() == 3 and small.size() == 2, "%s: three great sets %s, two small ones %s" % [cls, sets, small])
	for sid in sets:
		check(all.values().filter(func(d): return d.set == sid).map(func(d): return d.kind).reduce(func(a, k): return a if a.has(k) else a + [k], []).size() == 8, "%s: eight pieces, each for another place" % RelicsData.SETS[sid].name)
		for tier in 3:
			for pw in LegendData.SETS[sid][tier] as Array: await try_power("%s (%d)" % [sid, tier * 2 + 2], pw, cls)
	for sid in LegendData.PAIRS:
		if RelicsData.SETS[sid].cls != cls: continue
		_pair(sid)
		for pw in LegendData.PAIRS[sid]: await try_power("%s (pair)" % sid, pw, cls)
	for place in ["weapon", "head", "shoulders", "torso", "legs", "boots", "ring", "amulet"]:
		var mine := all.keys().filter(func(id): return all[id].set == "" and RelicsData.class_of(id) == cls and (all[id].kind == place or place in ["legs", "boots"] and RelicsData.slots_for(all[id].kind).any(func(sl): return (sl as String).contains(place.left(3)))))
		if mine.is_empty() and not place in ["legs", "boots"]: check(false, "%s has a legendary for %s" % [cls, place])
	await _band(cls)

## Those he calls make HIM stronger by what he wears, not themselves (but the druid's set brings the Dire Pack's strength, as all of its enhancements); the boots, the sets and the enhancement bring more of them.
func _band(cls: String) -> void:
	var how: Dictionary = {"monk": ["faces", "spirit_host", "l_league"], "druid": [["g_brood_weapon", "g_brood_torso"], "great_hunt", "s_veles"], "knight": [["g_rev_weapon", "g_rev_head"], "old_guard", "s_atlas"]}
	if not how.has(cls): return
	var his: Array = how[cls][0] if how[cls][0] is Array else RewardRoller.missing(how[cls][0], {}).slice(0, 6)
	var spell: String = how[cls][1]
	var item: String = how[cls][2]
	var got: Array = []
	for step in 4:
		stage({}, cls)
		var on := {}
		if step >= 1: for id in his: on[RelicsData.slots_for(RelicsData.get_def(id).kind)[0]] = id
		if step >= 2: on[RelicsData.slots_for(RelicsData.get_def(item).kind)[-1] if not on.has(RelicsData.slots_for(RelicsData.get_def(item).kind)[-1]) else "extra"] = item
		var tree := GemData.fresh(cls)
		if step >= 3:
			var most := -1
			for k in 4:
				var n: int = SkillsData.spell(cls, spell).runes[k].get("n", 0)
				if n > most and n > 0 and not SkillsData.spell(cls, spell).runes[k].has("shape"): most = n; tree.pick[spell] = k; tree.own = {"%s:%d" % [spell, k]: 1}
		p.skills.setup(cls, tree)
		p.legend.wear(LegendData.worn(on))
		p.skills.bar[0] = spell
		p.weapons.power = 100.0
		await frames(12)
		var alone := p.weapons.second()
		p.skills.cast(0, Vector2(90, 0))
		await frames(14)
		var a: Ally = p.helpers.allies[0]
		got.append([p.helpers.allies.size(), p.weapons.second() / alone, a.power() / p.weapons.second()])
	print("   %s: %s" % [spell, got.map(func(g): return "%d of them, he x%.2f, one of them %.3f of him" % g)])
	check(got[1][1] > got[0][1] * 1.7 and got[2][0] > got[1][0] and got[3][0] >= got[2][0] and got[2][1] >= got[1][1], "%s: what he wears gives him their strength, and more of them more" % cls)
	check(got.all(func(g): return g[0] <= HelpersData.MOST and g[2] <= got[0][2] * (2.45 if cls == "druid" else 1.05)), "%s: and they themselves are what they were" % cls)

func _pair(sid: String) -> void:
	var all := RelicsData.all()
	var two: Array = RewardRoller.missing(sid, {})
	var both := {}
	for id in two: both[RelicsData.slots_for(all[id].kind).filter(func(sl): return not both.has(sl))[0]] = id
	var one := both.duplicate()
	one.erase(one.keys()[0])
	one[RunState.new().slots_for("r_proteus").filter(func(sl): return not one.has(sl))[0]] = "r_proteus"   # nor does the Ring of Proteus stand in for the other
	check(two.size() == 2 and both.size() == 2 and LegendData.worn(both).size() == (LegendData.PAIRS[sid] as Array).size() and LegendData.worn(one).keys().all(func(k): return (k as String).begins_with("r_proteus") or not (k as String).contains(":")) and LegendData.tier_text(sid, 0) != "", "%s: two pieces, and only together" % RelicsData.SETS[sid].name)

func _everyones() -> void:
	var all := RelicsData.all()
	var i := 0
	for id in all:
		if RelicsData.class_of(id) != "" or all[id].set != "": continue
		for pw in LegendData.of_item(id):
			await try_power(all[id].name, pw, ClassData.ORDER[i % 5])
			i += 1
	for sid in LegendData.PAIRS:
		if RelicsData.SETS[sid].cls != "": continue
		_pair(sid)
		for pw in LegendData.PAIRS[sid]:
			await try_power("%s (pair)" % sid, pw, ClassData.ORDER[i % 5])
			i += 1
	await _deaths()
	await _new_ones()
	# looks: every set dresses him, every helm and pauldron can be seen on him
	for sid in LegendData.SETS:
		var on := {}
		for id in RewardRoller.missing(sid, {}).slice(0, 6): on[RelicsData.slots_for(all[id].kind)[0]] = id
		check(LookData.dressed(on) == sid and LookData.SETS.has(sid) and WeaponArt.worn(LookData.worn(on, "head")) != null and WeaponArt.worn(LookData.worn(on, "shoulders")) != null and WeaponArt.worn("back_" + sid) != null, "%s dresses him: helm, pauldrons, back" % sid)
	check(LookData.dressed({"head": "g_bell_head"}) == "" and LookData.worn({"head": "h_ajax"}, "head") == "h_ajax", "one piece dresses nobody; a legendary helm is worn as it is")
	var unseen: Array = all.keys().filter(func(id): return all[id].kind in ["head", "shoulders"] and WeaponArt.worn(id) == null)
	check(unseen.is_empty(), "every helm and pauldron is seen on him %s" % [unseen])
	unseen = all.keys().filter(func(id): return WeaponArt.relic_icon(id) == null)
	check(unseen.is_empty(), "every item has its picture %s" % [unseen])
	# drops: a set begun in the first rift is whole after the second or third (what he found stays his)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for ring in [false, true]:
		var after := []
		var full := []
		for f in 4:
			after.append(0.0)
			full.append(0)
		var runs := 280
		var strange := 0
		for r in runs:
			var rs := RunState.new()
			rs.cls = ClassData.ORDER[r % 5]
			for id in (["r_proteus"] if ring else ["r_draupnir"]) + ["a_khepri", "l_theseus"]: rs.relics[rs.auto_slot(id)] = id
			for fl in 4:      # rifts: things on four floors, then the guardian's, every third of them a set piece
				for k in 4 * RiftData.MAX_ITEMS + RiftData.guardian_items(0):
					var id := RewardRoller.roll(rs.cls, rs.relics, rng, k >= 4 * RiftData.MAX_ITEMS and (k - 4 * RiftData.MAX_ITEMS) % 3 == 0)
					strange += int(not RelicsData.class_of(id) in ["", rs.cls])
					if rs.can_take(id) and not rs.spoils(id): rs.relics[rs.auto_slot(id)] = id
				var most := 0
				for s in LegendData.SETS: most = maxi(most, RelicsData.set_count(rs.relics, s))
				after[fl] += most / float(runs)
				if most >= 6: full[fl] += 1
		print("  three legendaries%s: pieces after each rift %s; whole in %% of rifts %s" % [" (the Ring of Proteus one of them)" if ring else "", after.map(func(v): return snappedf(v, 0.1)), full.map(func(v): return v * 100 / runs)])
		check(strange == 0 and after[0] >= 3.0 and full[0] < runs * 0.7 and full[1] > runs * 0.6 and full[2] > runs * 0.9, "from nothing: a set begun in the first rift, whole after the second or third; nothing falls for another class (%d)" % strange)

## The ring that is a piece of anything, the mantle that turns, the hour that strikes, and the two bonuses that multiply on their own.
func _new_ones() -> void:
	var six := RewardRoller.missing("bell", {})
	for case in [[0, 0], [1, 2], [2, 3], [3, 4], [5, 6], [6, 6]]:
		var on := {"ring_1": "r_proteus"}
		for i in case[0]: on[RelicsData.slots_for(RelicsData.get_def(six[i]).kind)[0]] = six[i]
		var n := RelicsData.set_count(on, "bell")
		var tiers := LegendData.worn(on).keys().filter(func(k): return k.ends_with("/0") and k.begins_with("bell")).size()
		var bare := on.duplicate()
		bare.erase("ring_1")
		check(n == case[1] and tiers == case[1] / 2 and RelicsData.set_count(bare, "bell") == case[0], "Ring of Proteus: %d pieces count as %d, and as %d without it" % [case[0], n, RelicsData.set_count(bare, "bell")])
	check(RewardRoller.calling({"head": "g_bell_head"}) == "bell" and RewardRoller.calling({"ring_1": "r_proteus"}) == "", "the ring alone calls no set")
	# the sandals of Theseus: a dash brings the other spells back sooner, never itself
	stage(LegendData.ITEMS.l_theseus[0], "knight")
	p.skills.cd.clear()
	p.try_dash(Vector2(0, 1))
	var own: float = p.skills.cd.get(SkillsData.DASH.knight, 0.0)
	var other: String = p.skills._made.keys().filter(func(id: String) -> bool: return id != SkillsData.DASH.knight and not p.skills.made(id).get("fixed", false))[0]
	p.skills.cd[other] = 5.0
	p.dashed.emit()
	check(own > 1.6 and is_equal_approx(p.skills.cd[SkillsData.DASH.knight], own) and is_equal_approx(p.skills.cd[other], 5.0 - 1.6), "Sandals of Theseus: the other spells come back sooner, the dash does not (%.2f, %.2f)" % [own, p.skills.cd[other]])
	# the mantle: each element its five seconds, and only blows of it are better
	stage(LegendData.ITEMS.s_empedocles[0], "mage")
	var seen := {}
	for k in 4:
		var el := p.legend.hour()
		seen[el] = true
		var good := true
		for s in SkillsData.of("mage"):
			if not s.has("el"): continue
			var dealt := []
			for with in [true, false]:
				p.weapons.rng.seed = 5
				var was := lost()
				p.legend._wheel = LegendData.ITEMS.s_empedocles[0] if with else {}
				p.weapons.hit_with(foes[0], 1000.0, p.global_position, s.id, 0.0, false, s.el)
				dealt.append(lost() - was)
			p.legend._wheel = LegendData.ITEMS.s_empedocles[0]
			good = good and is_equal_approx(dealt[0] / dealt[1], 1.0 + LegendData.ITEMS.s_empedocles[0].wheel if s.el == el else 1.0)
		check(good and SkillsData.MAGIC.has(el), "Mantle of Empedocles, %s: his spells of it deal so much more, the others as before" % el)
		await frames(300)
	check(seen.size() == 4, "in twenty seconds it has been all four of the mage %s" % [seen.keys()])
	check(p.legend.swell("shadow") == p.legend.swell("arcane"), "an item's void is arcane to him")
	stage(LegendData.ITEMS.s_empedocles[0], "druid")
	var four := {}
	for k in 4:
		four[p.legend.hour()] = true
		await frames(300)
	check(four.size() == 4, "the others have their four %s" % [four.keys()])
	for c in ClassData.ORDER:
		var els := {}
		for s in SkillsData.of(c): if s.has("el"): els[s.el] = true
		check(els.size() >= 3 and els.keys().all(func(e): return SkillsData.elements(c).has(e)) and SkillsData.of(c).all(func(s): return s.has("el") or float(s.get("mult", 0.0)) == 0.0), "%s: every spell that deals damage has an element, three kinds at least" % c)
	check(WeaponsData.ORDER.all(func(w): return SkillsData.PLAIN_EL.has(w)), "every arm's plain blow has one")
	check(LegendData.PROCS.values().all(func(c): return SkillsData.EL_COL.has(c.el)), "and so has everything items set off")
	# the witching hour: five seconds in every ten
	stage(LegendData.ITEMS.m_witching[0], "knight")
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
	stage({}, "knight")
	p.mods.set_layer("test", {"crit": 1.5, "crit_dmg": 9.0})
	var lim := [p.mods.total("crit"), p.mods.total("crit_dmg")]
	p.mods.set_layer("test2", LegendData.ITEMS.m_witching[0].buff)
	check(is_equal_approx(p.mods.total("crit"), lim[0] + 0.25) and is_equal_approx(p.mods.total("crit"), 1.0) and is_equal_approx(p.mods.total("crit_dmg"), lim[1] + 0.5), "one who crits as often as the game allows still gains from it: every blow, and harder")
	p.mods.set_layer("test2", {})
	check(RelicsData.slots_for(RelicsData.get_def("m_witching").kind) == ["arm_l"], "it is worn on the left arm")
	# guard and might stand outside armour and damage
	stage({}, "knight")
	p.mods.set_layer("aura", {})      # his vow would take the guard past its limit
	var plain := p.weapons.second()
	p.mods.set_layer("test", {"damage": 1.0, "might": 1.0})
	check(is_equal_approx(p.weapons.second(), plain * 4.0), "might multiplies what damage gives")
	var took := []
	for m in [{"armor": 0.2}, {"armor": 0.2, "guard": 0.5}, {"armor": 0.6, "guard": 0.55}]:
		p.mods.set_layer("test", m)
		p.health.reset()
		p.health._iframes = 0.0
		p.hurt(40.0, p.global_position)
		took.append(p.health.max_health - p.health.current)
	check(took[0] > 0.0 and is_equal_approx(took[1], took[0] * 0.5), "guard halves what armour lets through (%.1f, %.1f)" % took.slice(0, 2))
	check(is_equal_approx(took[2], 40.0 * (p.get_parent() as Room).threat * Modifiers.LEAST), "but both together never keep all of it from him (%.1f of 40)" % took[2])
	# summons grow with him
	stage({}, "monk")
	var a := p.helpers.call_ally("imp", 9.0)
	var weak := a.power()
	p.mods.set_layer("test", {"damage": 3.0})
	check(is_equal_approx(a.power(), weak * 4.0), "a summon hits as much harder as he does")
	p.mods.set_layer("test", {})

## A death counts once, whatever dealt it; clothes heal nobody; the barrage is as good as the ability it replaces.
func _deaths() -> void:
	for how in ["burn", "poison", "ally", "blow", "item"]:
		stage({"on": "kill", "power": 5.0}, "monk")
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
				var a := p.helpers.call_ally("hound", 5.0)
				for k in 6:
					if is_instance_valid(e) and not e.health.is_dead(): a._strike(e)
			"blow": p.weapons._hit(e, 1e4, p.global_position)
			"item": p.skills.proc({"shape": "nova", "mult": 1e3, "r": 90.0, "col": Color.WHITE}, e.global_position)
		await frames(14)
		var spread := foes.any(func(f): return is_instance_valid(f) and f.status.has("plague"))
		check(told[0] == 1 and p.weapons.power >= 15.0 and spread and lost() > 0.0, "slain by %s: counted once, the wound bursts, the plague goes on (told %d, plague %s, burst %.0f)" % [how, told[0], spread, lost()])
		p.weapons.killed.disconnect(ear)
	stage({}, "knight")
	rc.rs.relics.clear()
	rc.rs.items.clear()
	rc.rs.cls = "knight"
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
	stage({}, "knight")
