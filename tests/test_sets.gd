extends SceneTree
## The user's own numbers for the sets (docs/SETS_REWORK_PLAN.md), worn as a player wears them, one check each.
## Run: godot --headless --fixed-fps 60 --path . -s tests/test_sets.gd -- <class>

var fails := 0
var rc: RunController
var p: Player
var rm: Room
var foes: Array[Enemy] = []

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func frames(n: int) -> void:
	for i in n: await physics_frame

func _init() -> void:
	var cls: String = OS.get_cmdline_user_args()[0]
	FoeTricks.still = true
	SaveService.path = "user://test_sets_%s_save.json" % cls
	SaveService.reset()
	await process_frame
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), cls, 4)
	rm = rc.room
	p = rc.player
	p.controls_enabled = false
	rm.packs.clear()
	rm.kill_all()
	rm._strike_t = 99999.0
	rc.dropped = 99
	rc.set_process(false)
	await frames(5)
	await call("_" + cls)
	await _ring(cls)
	await _dream(cls)
	await _outfits(cls)
	_rise(cls)
	_thrift(cls)
	rc.queue_free()
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

## Wears the first n pieces of a set, and what else is named; cube: powers of the altar. bar: his four spells. runes: spell id -> enhancement.
func wear(sid: String, n: int, more: Array = [], cube: Array = [], bar: Array = [], runes: Dictionary = {}, crowd: int = 5) -> void:
	for q in rm.get_children(): if q is Projectile or q is SkillField or q is Ally or q is Enemy or q is Remains or q is Fx: q.free()
	rm.enemies.clear()
	rm.remains.clear()
	foes.clear()
	p.weapons._seen_at = Vector3i(-1, -1, 0)
	p.legend.wear({})
	p.legend.clear()
	p.helpers.clear_all()
	p.skills.clear()
	var tree := GemData.fresh(p.weapons.cls)
	if not bar.is_empty(): tree.bar = bar
	for id in runes:
		tree.own["%s:%d" % [id, runes[id]]] = 1
		tree.pick[id] = runes[id]
	p.equip(rc.rs.cls, tree)
	rc.rs.relics.clear()
	rc.rs.items.clear()
	rc.rs.cube = cube
	rc.rs.refresh(p)
	for id in RewardRoller.missing(sid, {}).slice(0, n) + more: check(rc.rs.equip(id, p, "", ItemData.of(0, id)), "puts on %s" % id) if not rc.rs.equip(id, p, "", ItemData.of(0, id)) and not rc.rs.relics.values().has(id) else null
	p.skills.cd.clear()
	p.weapons.power = 100.0
	p.health.reset()
	p.velocity = Vector2.ZERO
	p._fling_t = 0.0
	p.collision_mask = 1
	p.global_position = rm.map.pos_of(rm.map.arena.get_center())
	p.facing = Vector2.RIGHT
	for s in [p.weapons.rng, p.skills.rng, p.legend.rng, p.helpers.rng]: s.seed = 5
	for i in crowd: foe(p.global_position + Vector2.from_angle(i * TAU / maxi(crowd, 1)) * 85.0)

func foe(at: Vector2, hp: float = 1e8) -> Enemy:
	var e := rm.add_enemy("cursed_sentinel", at)
	e.health.max_health = hp
	e.health.current = hp
	e.def = e.def.duplicate()
	e.def["speed"] = 0.0
	e.cd = 9999.0
	foes.append(e)
	return e

func lost() -> float:
	return foes.reduce(func(a: float, e) -> float: return a + (e.health.max_health - e.health.current if is_instance_valid(e) else 0.0), 0.0)

## Casts a spell by its id, waiting out what holds him.
func cast(id: String, aim: Vector2 = Vector2(80, 0)) -> bool:
	for k in 60:
		if p.skills.cast(p.skills.bar.find(id), aim): return true
		await physics_frame
	return false

## How many times harder a spell of his strikes than it does by itself (his plain stats aside).
func worth(id: String) -> float:
	return p.legend.lift(p.skills.made(id)) * (p.skills.made(id).mult as float) / (SkillsData.find(id).mult as float)

func _monk() -> void:
	# 1: the spirits
	var many := []
	var hits := []
	for w in [[0, [], []], [2, [], []], [4, [], []], [6, [], []], [6, ["l_league"], []], [6, [], ["l_league"]], [5, ["r_proteus"], []], [6, ["l_league"], ["r_proteus"]]]:
		wear("faces", w[0], w[1], w[2], ["spirit_host", "crane_kick", "great_bell", "seven_gates"])
		await cast("spirit_host")
		await frames(12)
		many.append(p.helpers.of_kind("spirit"))
		hits.append(p.weapons.second())
	check(many == [1, 2, 3, 5, 10, 10, 5, 10], "spirits: the spell 1, two pieces 2, four 3, six 5; with the boots 10, worn or from the altar; five pieces and the ring 5 %s" % [many])
	check(hits[4] > hits[3] * 1.5 and hits[3] > hits[0] * 3.0, "and every one of them makes him stronger: %s" % [hits.map(func(h): return snappedf(h / hits[0], 0.01))])
	check(RewardRoller.missing("faces", {}).size() == 8 and not RewardRoller.missing("faces", {}).any(func(id): return RelicsData.get_def(id).kind == "legs"), "eight pieces, any six of them enough, and no boots among them")
	# 2: the Monkey King
	for w in [[2, 5.0, 2.0], [4, 20.0, 4.0], [6, 20.0, 20.0]]:
		wear("storms", w[0], [], [], ["crane_kick", "great_bell", "five_beasts", "flying_kick"])
		p.mods.set_layer("test", {"crit": 0.75})
		for i in 60: p.weapons.hit_with(foes[i % 5], 1.0, p.global_position, "crane_kick", 0.0)
		check(p.legend.stack("grace") == 20, "%d pieces: every crit a stack, 20 at most (%d)" % [w[0], p.legend.stack("grace")])
		for id in ["crane_kick", "great_bell", "five_beasts"]: check(is_equal_approx(worth(id), w[2]), "%d pieces, 20 stacks: %s x%.2f" % [w[0], id, worth(id)])
		check(is_equal_approx(worth("flying_kick"), 1.0), "and no other spell")
		p.mods.set_layer("test", {})
		var shown := p.legend.clocks().filter(func(c): return c.size() > 4)
		check(shown.size() == 1 and shown[0][5] == "20" and WeaponArt.relic_icon(shown[0][4]) != null, "a little icon shows it")
		p.global_position += Vector2(900, 0)      # nobody near: he deals no damage
		await frames(int((w[1] - 0.5) * 60.0))
		var still := p.legend.stack("grace")
		await frames(60)
		check(still == 20 and p.legend.stack("grace") == 0, "without dealing damage they are gone after %d s" % w[1])
	wear("storms", 4, [], [], ["crane_kick", "great_bell", "five_beasts", "flying_kick"])
	p.legend._stacks["grace"] = [20, p.legend._t + 20.0, {}, 20.0]
	var was := p.global_position
	await frames(40)
	var dealt := lost()
	check(dealt > 0.0 and is_instance_valid(p.legend._swirl), "with four the tornado is there, he in the middle of it, and it strikes them (%.0f)" % dealt)
	p.global_position = was + Vector2(60, 0)
	await frames(2)
	check(p.legend._swirl.global_position.distance_to(p.global_position) < 2.0 and is_equal_approx(p.legend._swirl.s.mult, 20 * 0.15), "it goes where he goes; its blow is the 20 stacks' damage three times over")
	for sl in rc.rs.relics.keys(): rc.rs.take_off(sl, p)
	await frames(30)
	check(not is_instance_valid(p.legend._swirl) and p.legend.stack("grace") == 0, "it is gone with the set")
	# 3: the marks
	wear("names", 0, [], [], ["hundred_fists", "seven_gates", "flying_kick", "crane_kick"])
	await cast("hundred_fists")
	await frames(30)
	check(not foes.any(func(e): return e.status.has("brand_burst")), "without the set his punches leave no mark")
	wear("names", 2, [], [], ["hundred_fists", "seven_gates", "flying_kick", "crane_kick"], {"hundred_fists": 1})
	await cast("hundred_fists")
	await frames(5)
	check(foes.any(func(e): return e.status.has("brand_burst") and e.status.has("brand_spread") and e.is_burning()), "two: Thousand Punches leaves the bursting, spreading mark, and Burning Fists still burn")
	var dies := foe(p.global_position + Vector2(60, 10), 10.0)
	for e in foes: e.status.clear()
	p.skills.sway(dies, {"sway": "brand", "brand": "burst spread", "id": "hundred_fists"})
	dies.take_hit(1e9, p.global_position)
	await frames(8)
	check(foes.filter(func(e): return is_instance_valid(e) and e.status.has("brand_burst")).size() == 4, "a marked foe dies: four others bear the mark")
	var bang := []
	for n in [2, 4]:
		wear("names", n, [], [], ["hundred_fists", "seven_gates", "flying_kick", "crane_kick"])
		foe(p.global_position + Vector2(200, 0))
		p.skills.sway(foes[0], {"sway": "brand", "brand": "burst spread", "id": "hundred_fists"})
		p.skills.pop()
		await frames(6)
		bang.append([lost() / p.weapons.second(), foes.filter(func(e): return e.status.has("brand_burst")).size()])
	check(is_equal_approx(snappedf(bang[1][0] / bang[0][0], 0.1), 2.0) and bang[0][1] == 0 and bang[1][1] == 3, "four: twice the damage, and the mark passes to the nearest when they explode %s" % [bang])
	wear("names", 0, [], [], ["seven_gates", "hundred_fists", "flying_kick", "crane_kick"])
	var cd := p.skills.cooldown(0)
	wear("names", 6, [], [], ["seven_gates", "hundred_fists", "flying_kick", "crane_kick"])
	check(is_equal_approx(p.skills.cooldown(0) / (1.0 - p.mods.total("special_cd")), cd * 0.5), "six: Strike of Seven Sides is ready in half the time")
	for e in foes: p.skills.sway(e, {"sway": "brand", "brand": "burst spread", "id": "hundred_fists"})
	await cast("seven_gates")
	var at_once := foes.filter(func(e): return e.status.has("brand_burst")).size()
	check(at_once == 0, "and the moment it is cast every mark goes off")
	await frames(70)
	check(lost() > 0.0, "all of them alive to tell")

func _hunter() -> void:
	# 1: Multishot and the beasts
	var four := ["splinter_volley", "night_companions", "cover_of_night", "tumble"]
	var pays := []
	for n in [0, 2, 6]:
		wear("wildhunt", n, [], [], four)
		pays.append(p.skills.made("splinter_volley").cost)
	check(is_equal_approx(pays[1], pays[0] * 0.5) and pays[2] < pays[1] and is_equal_approx(pays[2], pays[0] * 0.25), "Multishot costs half with two, a quarter with six %s" % [pays])
	wear("wildhunt", 2, [], [], four)
	check(worth("splinter_volley") > 1.5, "and strikes harder with two (x%.1f)" % worth("splinter_volley"))
	wear("wildhunt", 4, [], [], four)
	var none := worth("splinter_volley")
	await cast("night_companions")
	await frames(10)
	var kinds := p.helpers.allies.map(func(a): return a.kind)
	kinds.sort()
	check(kinds == ["pet_bat", "pet_cat", "pet_crow", "pet_wolf"], "four: one cast, all four companions %s" % [kinds])
	var has := p.mods.layer("band_night_companions")
	var want := {}
	for r in SkillsData.find("night_companions").runes: for k in r.get("mods", {}): want[k] = maxf(want.get(k, 0.0), r.mods[k])
	check(want.size() >= 6 and want.keys().all(func(k): return is_equal_approx(has.get(k, 0.0), want[k])), "and the blessings of all four enhancements %s" % [has])
	check(worth("splinter_volley") >= none * 2.9, "each makes Multishot stronger (x%.1f, alone x%.1f)" % [worth("splinter_volley"), none])
	wear("wildhunt", 6, [], [], four)
	p.weapons.power = 0.0
	var dry := worth("splinter_volley")
	p.weapons.power = 100.0
	check(worth("splinter_volley") > dry * 3.5, "six: stronger with every point of Fury he has (x%.1f, without any x%.1f)" % [worth("splinter_volley"), dry])
	check(is_equal_approx(p.skills.made("cover_of_night").cd, SkillsData.find("cover_of_night").cd * 0.5) and SkillsData.find("cover_of_night").has("gain"), "and the spell that brings Fury back is ready in half the time")
	check(not RewardRoller.missing("wildhunt", {}).any(func(id): return RelicsData.get_def(id).kind == "weapon"), "no weapon in the set, so the bow goes with it")
	wear("wildhunt", 6, ["w_bow_odysseus"], [], four)
	p.weapons.power = 0.0
	check(worth("splinter_volley") > dry * 2.0, "the Bow of Odysseus: Multishot x%.1f more" % (worth("splinter_volley") / dry))
	# 2: knives
	four = ["cover_of_night", "thrown_knife", "knife_fan", "tumble"]
	wear("knives", 2, [], [], four)
	p.weapons.power = 0.0
	p.health.current = p.health.max_health * 0.4
	await cast("cover_of_night")
	await frames(5)
	check(p.weapons.power >= 99.0 and p.health.current > p.health.max_health * 0.6 and p.skills._hide_t > 4.0 and foes[0].chill_t > 0.0 and foes[0].status.has("weak") and lost() > 0.0, "two: the darkness has all four enhancements: full Fury, longer unseen, healing, and it breaks out of him")
	check(p.mods.layer("legend_knives:0/1").get("might", 0.0) >= 0.5, "and he deals more damage")
	var hurts := []
	for arm in ["w_bow_odysseus", "w_daggers_skadi"]:
		wear("knives", 4, [arm], [], four)
		await frames(12)
		hurts.append(p.mods.total("guard"))
	check(hurts[1] > hurts[0] + 0.3 and RelicsData.class_of("w_daggers_skadi") == "hunter" and RelicsData.class_of("w_daggers_medea") == "monk", "four: tougher with knives in his hands %s" % [hurts])
	for id in ["thrown_knife", "knife_fan"]:
		p.weapons.power = 50.0
		await cast(id)
		check(is_equal_approx(p.weapons.power, 50.0) and p.skills.paid > 5.0, "%s gives its cost back" % id)
	wear("knives", 4, [], [], four)
	var one: int = p.skills.made("thrown_knife").n
	wear("knives", 6, [], [], four)
	check(one == 1 and p.skills.made("thrown_knife").n == 3, "six: three knives instead of one")
	check(worth("thrown_knife") >= 3.0 and worth("knife_fan") >= 5.0, "and both strike enormously hard (x%.0f, x%.0f)" % [worth("thrown_knife"), worth("knife_fan")])
	check(p.weapons.weapon_id == "knife" and rc.rs.relics.weapon == "g_knives_weapon", "she holds the set's own knife")
	# 3: turrets
	var stand := []
	for n in [0, 2, 4, 6]:
		wear("eye", n, [], [], ["watcher", "splinter_volley", "tumble", "triple_shot"])
		var alone := p.weapons.second()
		for i in 7:
			p.skills.cd.clear()
			p.weapons.power = 100.0
			await cast("watcher", Vector2(60 + 20 * i, 40))
		await frames(12)
		stand.append([p.skills.sentries(), snappedf(p.weapons.second() / alone, 0.1), snappedf(worth("watcher"), 0.1)])
	check(stand[0][0] == 1 and stand[1][0] > 1 and stand[2][0] > stand[1][0] and stand[3][0] > stand[2][0], "more turrets with every step [standing, he, each]: %s" % [stand])
	check(stand[3][1] > 2.0 and stand[3][2] > stand[2][2] and stand[1][2] > 1.0, "they strike harder, and he does for each that stands")

func _knight() -> void:
	# every basic attack that hits is a note; the fourth a chord; and each swing a riff
	var four := ["righteous_blow", "deep_pull", "heaven_fist", "iron_vow"]
	wear("metal", 6, [], [], four)
	var calm := [p.weapons.second(), p.weapons._basic_cd()]
	p.skills.cd["iron_vow"] = 9.0
	p.weapons.power = 0.0
	for i in 12:
		p.weapons._hit(foes[0], 1.0, p.global_position)
		await frames(6)
	check(p.legend.stack("note") == 10, "every basic attack that hits is a note, ten at most (%d)" % p.legend.stack("note"))
	check(p.weapons.second() > calm[0] * 4.0 and p.weapons._basic_cd() < calm[1] * 0.75, "the notes make him stronger and quicker (x%.1f, every %.2f s instead of %.2f)" % [p.weapons.second() / calm[0], p.weapons._basic_cd(), calm[1]])
	check(p.skills.cd.iron_vow < 9.0 - 1.2 - 1.0 and p.weapons.power > 10.0, "and bring Wrath and shorter cooldowns (%.1f s, %.0f)" % [p.skills.cd.iron_vow, p.weapons.power])
	p.legend._stacks.erase("note")
	for i in 11: await cast("righteous_blow")
	check(p.legend.stack("note") == 0, "a spell is none")
	wear("metal", 6, [], [], four)
	var waves := func() -> int: return rm.get_children().filter(func(n): return n is Projectile and n.look == "riff").size()
	var sent := 0
	p.weapons._cd = 0.0
	p.weapons.press_primary(Vector2.LEFT)
	await frames(2)
	sent = waves.call()
	check(sent == 1, "a swing that hits nobody sends its riff all the same (%d)" % sent)
	# what strengthens basic attacks: items multiply, spells add for a while
	var blow := func() -> float:
		var was := lost()
		p.weapons.rng.seed = 4
		p.weapons._hit(foes[0], 1000.0, p.global_position)
		return lost() - was
	wear("metal", 0, [], [], ["deep_pull", "iron_skin", "iron_vow", "oath_kept"])
	var plain: float = blow.call()
	for id in ["w_sword_ascalon", "w_sword_hrotti", "w_hammer_kanabo", "w_shield_abas", "l_ajax"]:
		wear("metal", 0, [id], [], ["deep_pull", "iron_skin", "iron_vow", "oath_kept"])
		check(blow.call() > plain * 1.6, "%s: basic attacks x%.1f" % [RelicsData.get_def(id).name, p.legend.blows])
	for id in ["deep_pull", "iron_skin", "iron_vow", "oath_kept"]:
		wear("metal", 0, [], [], ["deep_pull", "iron_skin", "iron_vow", "oath_kept"])
		p.skills.cd.clear()
		p.weapons.power = 100.0
		await cast(id)
		await frames(6)
		check(p.mods.total("plain_dmg") >= 0.5 and blow.call() > plain * 1.4, "%s: basic attacks +%d%%" % [SkillsData.find(id).name, roundi(p.mods.total("plain_dmg") * 100.0)])
	# flying hammers
	four = ["circling_bells", "falling_star", "righteous_blow", "iron_vow"]
	var fly := []
	for n in [0, 2, 4]:
		wear("bell", n, [], [], four)
		await cast("circling_bells")
		fly.append(rm.get_children().filter(func(f): return f is SkillField and f.s.shape == "spiral").size())
	check(fly[1] == fly[0] + 2, "two more hammers fly at a time %s" % [fly])
	wear("bell", 4, [], [], four)
	await cast("falling_star")
	await frames(30)
	check(rm.get_children().filter(func(f): return f is SkillField and f.s.shape == "spiral").size() == 3, "and they fly out where he lands")
	# and there they stay, about him wherever he goes: one more with each cast, longer with each step of the set
	var ring := func() -> Array: return rm.get_children().filter(func(f): return f is SkillField and f.s.shape == "spiral" and not f.is_queued_for_deletion())
	var last := []
	for n in [0, 2, 4, 6]:
		wear("bell", n, [], [], four)
		last.append(p.skills.made("circling_bells").dur)
	check(last[1] > last[0] * 1.45 and last[2] > last[1] * 1.45 and last[3] > last[2] * 1.45, "the hammers last longer with two, four and six pieces %s" % [last.map(func(v): return snappedf(v, 0.1))])
	wear("bell", 0, [], [], four)
	var grew := []
	for i in 10:
		p.weapons.power = 100.0
		p.skills.cd.clear()
		p.skills.cast(0, Vector2(100, 0))
		await frames(3)
		grew.append(ring.call().size())
	check(grew == [1, 2, 3, 4, 5, 6, 7, 8, 8, 8], "every cast sets one more about him, until the ring is full %s" % [grew])
	p.global_position += Vector2(160, 40)
	await frames(60)
	check(ring.call().size() == 8 and ring.call().all(func(f): return absf(f._bell().distance_to(p.global_position) - 92.0) < 75.0) and ring.call().map(func(f): return f.place).all(func(k): return k < 8), "they follow him")
	await frames(int(last[0] * 60.0))
	check(ring.call().is_empty(), "and are gone after their time")
	# the ground that is his
	four = ["hallowed_ground", "heaven_fist", "righteous_blow", "iron_vow"]
	wear("holy", 6, [], [], four)
	var off := [p.weapons.second(), p.mods.total("guard")]
	await cast("hallowed_ground", Vector2(2.1, 0))
	await frames(50)
	check(p.legend.holds("ground") and p.weapons.second() > off[0] * 1.7 and p.mods.total("guard") > off[1] + 0.35, "on his ground he deals twice as much and takes half")
	p.global_position += Vector2(420, 0)
	await frames(50)
	check(not p.legend.holds("ground") and is_equal_approx(p.weapons.second(), off[0]), "and off it he does not")

func _druid() -> void:
	var one := func(id: String) -> void:      # each time out of their midst
		p.weapons.power = 100.0
		p.skills.cd.clear()
		p.global_position = rm.map.pos_of(rm.map.arena.get_center())
		await cast(id)
		await frames(20)
	# the wolf
	wear("moon", 6, [], [], ["rending_claws", "rabid_bite", "crushing_paws", "cutting_gale"])
	var raw := SkillsData.find("rabid_bite")
	check(p.skills.made("rabid_bite").cost == raw.cost * 0.5 and p.skills.made("rabid_bite").cd == raw.cd * 0.5 and p.skills.made("crushing_paws").cost == SkillsData.find("crushing_paws").cost, "the wolf's spells cost half and are ready in half the time, the bear's are what they were")
	var calm: float = p.mods.total("guard")
	await one.call("rending_claws")
	await one.call("rending_claws")
	var scents := p.legend.stack("scent")
	check(scents >= 6 and p.legend.lift(p.skills.made("rending_claws")) > 1.0 + scents * 0.19 and p.legend.lift(p.skills.made("crushing_paws")) == 1.0, "every hit as the wolf is a scent of blood, and his spells grow with it (%d, x%.1f)" % [scents, p.legend.lift(p.skills.made("rending_claws"))])
	check(p.mods.total("guard") > calm + 0.45, "as the wolf he takes half")
	var pack := false
	for i in 12:
		await one.call("rending_claws")
		pack = pack or rm.get_children().any(func(f): return f is SkillField and f.s.id == "proc_pack")
	check(pack and p.legend.stack("scent") == 20, "and the pack comes to help him")
	await one.call("cutting_gale")
	check(p.skills.form == "" and p.mods.total("guard") < calm + 0.1, "himself again he is without all that")
	# the bear
	wear("jade", 6, [], [], ["crushing_paws", "trample", "rending_claws", "cutting_gale"])
	var small := p.skills.girth()
	await one.call("crushing_paws")
	await frames(10)
	var one_ := p.legend.stack("wrath")
	check(p.skills.form == "bear" and one_ >= 1 and one_ <= 3 and is_equal_approx(p.legend.lift(p.skills.made("crushing_paws")), 1.0 + one_ * (LegendData.SETS.jade[2][0].each as float)) and p.legend.lift(p.skills.made("rending_claws")) == 1.0, "each blow of the bear makes him heavier (%d, x%.1f)" % [one_, p.legend.lift(p.skills.made("crushing_paws"))])
	var there := rm.get_children().filter(func(q): return q is SkillField and q.s.get("look", "") == "boulder").size()
	for i in 14:
		await one.call("crushing_paws")
		await frames(9)
		if p.legend.stack("wrath") >= 10: break
	check(p.legend.stack("wrath") == 10 and p.skills.girth() > small + 0.2, "ten stacks, and he has grown (x%.2f)" % p.skills.girth())
	p.legend._rest.clear()
	var far := foe(p.global_position + Vector2(-330, 0))      # behind him, where no paw reaches
	var before := far.health.current
	var dazed := false
	for i in 24:
		if i % 4 == 0:
			p.legend._rest.clear()
			await one.call("crushing_paws")
		await frames(15)
		dazed = dazed or far.stun_t > 0.0
	check(there == 0 and far.health.current < before and dazed, "at full weight the mountain comes down, on those far from him too")
	p.legend._rest.clear()
	var near := foes[0] as Enemy
	near.global_position = p.global_position + Vector2(90, 0)
	await frames(2)
	before = near.health.current
	p.health._iframes = 0.0
	p.hurt(5.0, p.global_position + Vector2(20, 0))
	await frames(6)
	check(near.health.current < before and p.health.ward > 0.0, "struck, rock breaks out of his hide")
	await frames(560)
	check(p.legend.stack("wrath") == 0, "and his weight is gone when he strikes nobody")
	# neither: storm and stone
	wear("dragon", 2, [], [], ["rolling_stone", "storm_call", "clashing_earth", "cutting_gale"])
	await cast("rolling_stone")
	await frames(3)
	check(rm.get_children().any(func(f): return f is SkillField and f.s.shape == "rain"), "the stone calls the storm")
	wear("dragon", 2, [], [], ["rolling_stone", "storm_call", "clashing_earth", "cutting_gale"])
	await cast("storm_call")
	await frames(3)
	check(rm.get_children().any(func(f): return f is SkillField and f.s.shape == "orb"), "and the storm the stone")
	wear("dragon", 6, [], [], ["clashing_earth", "whirlwind_child", "cutting_gale", "crushing_paws"])
	var seen := []
	for id in ["clashing_earth", "clashing_earth", "whirlwind_child", "cutting_gale"]:
		await one.call(id)
		seen.append(p.legend.stack("nature"))
	check(seen == [1, 1, 2, 3] and is_equal_approx(p.skills.made("clashing_earth").mult, SkillsData.find("clashing_earth").mult * (LegendData.SETS.dragon[2][0].tune.mult as float)) and p.skills.made("crushing_paws").mult == SkillsData.find("crushing_paws").mult, "each different one of his spells counts once, and none of the bear's is stronger %s" % [seen])
	var man := p.mods.total("guard")
	await one.call("crushing_paws")
	check(p.skills.form == "bear" and p.mods.total("guard") < man, "as a beast he is without the dragon's scales")
	wear("moon", 0, ["g_brood_head", "g_brood_shoulders", "g_brood_weapon", "g_brood_ring"], [], ["great_hunt", "rending_claws", "cutting_gale", "crushing_paws"])
	var alone := p.weapons.second()
	await cast("great_hunt")
	await frames(20)
	check(p.helpers.of_kind("hound") >= 3 and p.helpers.of_kind("crow") >= 3 and p.helpers.of_kind("loom_mother") == 1 and p.helpers.allies.size() <= HelpersData.MOST, "wolves, ravens and the Loom Mother together (%d)" % p.helpers.allies.size())
	check(p.weapons.second() > alone * 1.8, "and he is stronger for each (x%.1f)" % (p.weapons.second() / alone))

func _mage() -> void:
	wear("verdict", 6, [], [], ["fireball", "ice_teeth", "leaping_light", "unmaking_ray"])
	var up := []
	for id in ["fireball", "fireball", "ice_teeth", "leaping_light", "unmaking_ray"]:
		p.weapons.power = 100.0
		await cast(id)
		await frames(12)
		up.append([p.legend.stack("element"), snappedf(p.mods.total("might"), 0.01)])
	check(up.map(func(u): return u[0]) == [1, 1, 2, 3, 4] and up[4][1] > up[2][1] and up[2][1] > up[0][1], "each element used lends its strength, one and the same only once %s" % [up])
	wear("phoenix", 2, [], [], ["fireball", "thunderstep", "mail_of_frost", "spell_boost"])
	check(p.weapons.def.kind == "arc" and p.moves() == Player.MOVES3.sword, "the battle mage strikes hand to hand")
	p.weapons._hit(foes[0], 1.0, p.global_position)
	check(p.legend.stack("chain") == 0, "with two pieces no spell frees his chains")
	wear("phoenix", 6, [], [], ["fireball", "thunderstep", "mail_of_frost", "spell_boost"])
	var far := foe(p.global_position + Vector2(420, 0))
	check(p.legend.against(foes[0]) >= p.legend.against(far) * 3.0, "and belongs in the middle of them")
	for i in 5:
		p.weapons.power = 100.0
		p.skills.cd.clear()
		await cast("fireball")
	check(p.legend.stack("chain") == 3, "his spells free his chains, three at most")
	var before_ := lost()
	p.weapons._hit(foes[0], 1.0, p.global_position)
	await frames(12)
	check(p.legend.stack("chain") == 2 and foes.filter(func(e): return e.health.current < e.health.max_health).size() >= 5 and lost() > before_ + p.weapons.second() * 4.0, "and a plain blow uses one: they whirl about him")
	# the stand: another for each enhancement
	var it := {}
	for k in [-1, 0, 1, 2, 3]:
		wear("demon", 4, [], [], ["elemental", "fireball", "thunderstep", "spell_boost"], {"elemental": k} if k >= 0 else {})
		await cast("elemental")
		await frames(4)
		var a: Ally = p.helpers.allies[0]
		it[k] = a.kind
		match a.def.gift as String:
			"stop":
				var shot := Projectile.spawn(rm, p.global_position + Vector2(-300, 0), Vector2(400, 0), 5.0, Color.RED, true)
				a._gift_t = 0.0
				await frames(3)
				var where := shot.global_position
				var hp := lost()
				for e in foes: e.cd = 0.0
				await frames(60)
				check(foes.all(func(e): return e.process_mode == Node.PROCESS_MODE_DISABLED) and shot.global_position == where and lost() > hp, "%s: time stands still for them and their shots, and it goes on striking" % a.def.name)
				var slain := foe(p.global_position + Vector2(0, 60), 10.0)
				slain.process_mode = Node.PROCESS_MODE_DISABLED
				rm.get_children().filter(func(n): return n is TimeStop)[0]._held.append(slain)
				foes.erase(slain)
				slain.take_hit(1e6, p.global_position)
				await frames(150)
				check(not is_instance_valid(slain) or slain.health.is_dead(), "who dies while it stands is dead")
				check(foes.all(func(e): return e.process_mode == Node.PROCESS_MODE_INHERIT) and shot.global_position != where if is_instance_valid(shot) else true, "and then it goes on")
			"undo":
				a._gift_t = 0.0
				var life := p.health.current
				var got := lost()
				check(not p.hurt(30.0, foes[0].global_position) and p.health.current >= life and lost() > got + p.weapons.second() * 10.0, "%s: the blow never happened, and who struck it is struck" % a.def.name)
				p.health._iframes = 0.0
				check(p.hurt(30.0, foes[0].global_position) and p.health.current < life, "but not two of them at once")
			"click":
				await frames(40)
				var bombs := foes.filter(func(e): return e.status.has("brand_burst")).size()
				check(bombs > 0, "%s: whoever it touches is a bomb (%d)" % [a.def.name, bombs])
				var had := lost()
				a._gift_t = 0.0
				await frames(8)
				check(lost() > had + p.weapons.second() * 5.0, "and they go off at once")
			"skip":
				p.skills.cd["spell_boost"] = 30.0
				var before := lost()
				a._gift_t = 0.0
				await frames(3)
				check(p.health._iframes > 2.0 and p.skills.cd.spell_boost < 27.5 and lost() > before + p.weapons.second() * 40.0, "%s: he cannot be hurt, his spells are three seconds on, and they have been struck" % a.def.name)
	check(it == {-1: "stand_star", 0: "stand_fuse", 1: "stand_king", 2: "stand_dawn", 3: "stand_star"}, "a stand for every enhancement %s" % [it])
	wear("demon", 0, [], [], ["elemental", "fireball", "thunderstep", "spell_boost"])
	await cast("elemental")
	await frames(3)
	check(p.helpers.allies[0].kind == "elemental", "without the set it is the elemental it was")
	wear("star", 2, [], [], ["fireball", "ice_teeth", "leaping_light", "unmaking_ray"])
	var seen := []
	for i in 7:
		p.skills.cd.clear()
		p.weapons.power = 100.0
		if i == 6: await frames(20)
		var was := lost()
		await cast("fireball")
		seen.append(p.legend.stack("star"))
		if i == 6:
			await frames(110)
			seen.append(lost() - was)
	check(seen.slice(0, 7) == [1, 2, 3, 4, 5, 6, 0] and seen[7] > p.weapons.second() * 15.0, "seven spells light seven stars, and all of them fall %s" % [seen])

## The Ring of Proteus: five pieces and the ring are six, worn or from the altar.
func _ring(cls: String) -> void:
	for sid in RelicsData.SETS:
		if RelicsData.SETS[sid].cls != cls or RelicsData.set_size(sid) != 6: continue
		wear(sid, 5)
		var five := p.legend.powers.keys().filter(func(k): return (k as String).begins_with(sid + ":2")).size()
		wear(sid, 5, ["r_proteus"])
		var worn := p.legend.powers.keys().filter(func(k): return (k as String).begins_with(sid + ":2")).size()
		wear(sid, 5, [], ["r_proteus"])
		var altar := p.legend.powers.keys().filter(func(k): return (k as String).begins_with(sid + ":2")).size()
		check(five == 0 and worn == LegendData.SETS[sid][2].size() and altar == worn, "%s: five pieces and the ring are the whole set" % RelicsData.SETS[sid].name)

## Every set makes the spells it is about cheaper, or gives back what they cost (the user's rule): two pieces are enough, and it is felt.
func _thrift(cls: String) -> void:
	for sid in RelicsData.SETS:
		var whose: String = RelicsData.SETS[sid].cls
		if whose != cls and not (whose == "" and cls == "knight"): continue
		var row: Array = LegendData.PAIRS.get(sid, []) if RelicsData.set_size(sid) == 2 else LegendData.SETS[sid][0]
		var gives := row.filter(func(q: Dictionary) -> bool: return q.has("power") or q.has("refund") or q.get("mods", {}).has("cost_red") or (q.get("tune", {}).get("times", {}).get("cost", 1.0) as float) < 1.0 or (q.get("tune", {}).get("times", {}).get("gain", 1.0) as float) > 1.0)
		check(not gives.is_empty() or RelicsData.SETS[sid].two.has("cost_red"), "%s: cheaper spells, or more to spend on them" % RelicsData.SETS[sid].name)
		var mine := SkillsData.of(cls).filter(func(s: Dictionary) -> bool: return gives.any(func(q: Dictionary) -> bool: return q.has("tune") and SkillsData.meant(q.tune.spell, s) or q.get("on", "") == "cast" and SkillsData.meant(q.get("of", "*"), s)))
		if mine.is_empty() and RelicsData.SETS[sid].two.get("cost_red", 0.0) + gives.filter(func(q: Dictionary) -> bool: return q.has("mods")).size() > 0.0: mine = SkillsData.of(cls)
		for s in mine:      # what one use of it takes from him, or gives him
			if (s.cost as float) == 0.0 and not gives.any(func(q: Dictionary) -> bool: return q.has("power") or q.get("tune", {}).get("times", {}).has("gain")): continue      # what is free cannot be cheaper
			var left := []
			for n in [0, 2]:
				wear(sid, n, [], [], [s.id])
				p.weapons.power = 30.0
				p.skills.cd.clear()
				p.skills.cast(0, Vector2(80, 0))
				left.append(p.weapons.power)
			check(left[1] > left[0] + 0.9, "%s: after %s %.0f are left, without it %.0f" % [sid, s.name, left[1], left[0]])

## A whole great set grows with the rank of all he wears, as the Dream does; five pieces, or two small sets, do not.
func _rise(cls: String) -> void:
	var them: Dictionary = OutfitsData.ALL[cls]
	for of in them:
		var o: Dictionary = them[of]
		if not o.has("set"): continue
		var got := []
		for rank in 3:
			wear("faces", 0, o.items, o.cube, o.bar)
			for sl in rc.rs.items: rc.rs.items[sl].rank = rank
			rc.rs.refresh(p)
			got.append(p.mods.layer("relics").get("rise", 0.0))
		check(rc.rs.relics.size() == 12 and RelicsData.set_count(rc.rs.seen(), o.set) == 6 and is_equal_approx(got[0], 0.0) and is_equal_approx(got[1], 12.0 * RelicsData.RISE[1]) and is_equal_approx(got[2], 12.0 * RelicsData.RISE[2]), "%s whole: all ancient +%d%%, all primal +%d%%" % [o.set, roundi(got[1] * 100.0), roundi(got[2] * 100.0)])
		var with: float = p.mods.total("might")
		rc.rs.cube = []
		rc.rs.refresh(p)
		check(not p.mods.layer("relics").has("rise") and p.mods.total("might") < with * 0.5, "and with five pieces nothing of it")
	check(LegendData.tier_text(LegendData.SETS.keys().filter(func(s): return RelicsData.SETS[s].cls == cls)[0], 2).contains("primal"), "its card says so")

func _six(cls: String) -> Dictionary:
	var on := {}
	for id in RelicsData.pieces(LegendData.SETS.keys().filter(func(s): return RelicsData.SETS[s].cls == cls)[0]).slice(0, 6): on[id] = id
	return on

## Whole outfits without a set (OutfitsData): eleven legendaries he can wear together, the Dream awake at the altar, and the spell they are for far stronger.
func _outfits(cls: String) -> void:
	var them: Dictionary = OutfitsData.ALL[cls]
	for of in them:
		var o: Dictionary = them[of]
		if o.has("set"): continue
		wear("faces", 0, [], [], o.bar)
		var bare := p.weapons.second()
		wear("faces", 0, o.items, o.cube, o.bar)
		var now: float = p.legend.powers.values().filter(func(q): return q.has("dream"))[0].now
		check(rc.rs.relics.size() == 12 and (o.items as Array).all(func(id): return rc.rs.relics.values().has(id)) and is_equal_approx(now, 3.6) and not p.legend.powers.keys().any(func(k): return (k as String).contains(":")), "%s: twelve legendaries, no set, the Dream awake (+%d%%)" % [of, roundi(now * 100.0)])
		check(is_equal_approx(rc.rs.dream(), now) and RiftData.guess(rc.rs.seen(), rc.rs.dream()).boss == RiftData.guess(_six(cls)).boss, "%s: the gate takes him for one in a whole set" % of)
		check(p.weapons.second() > bare * 4.0, "%s: his blows alone are x%.1f" % [of, p.weapons.second() / bare])

## The Dream of Morpheus: worth more for every thing worn, pieces of sets as well, far more for ancient and primal ones; nothing beside an active set bonus.
func _dream(cls: String) -> void:
	var mine := RelicsData.all().keys().filter(func(id): return RelicsData.all()[id].set == "" and RelicsData.class_of(id) in ["", cls])
	check(mine.all(func(id): return Cube.all_for(cls).has(id)) and mine.has("a_morpheus") and mine.has("r_proteus") and Cube.PLACES.size() == 3, "all %d legendaries can be unlocked at the altar with shards, three of them chosen" % mine.size())
	var places := {}
	for id in RelicsData.all():
		var d := RelicsData.get_def(id)
		if d.set != "" or id == "a_morpheus" or not RelicsData.class_of(id) in ["", cls]: continue
		for sl in RelicsData.slots_for(d.kind): if not places.has(sl) and not places.values().has(id): places[sl] = id
	places["amulet"] = "a_morpheus"
	var got := []
	for rank in 3:
		wear("faces", 0)
		for sl in places: rc.rs.equip(places[sl], p, sl, {"id": places[sl], "rank": rank, "lines": [], "sealed": false})
		got.append(p.mods.layer(p.legend.powers.keys().filter(func(k): return p.legend.powers[k].has("dream")).map(func(k): return "legend_" + k)[0]).might)
	var each: Array = LegendData.of_item("a_morpheus")[0].dream
	check(places.size() == 12 and range(3).all(func(r): return is_equal_approx(got[r], 12.0 * each[r])), "the Dream: +%.0f%%, all ancient +%.0f%%, all primal +%.0f%%" % (got.map(func(g): return g * 100.0)))
	check(p.mods.total("might") >= got[2] - 0.01, "and nothing cuts it short")
	var worse := ItemData.of(0, places.head)
	check(rc.rs.would(worse, "head")[0] < -0.05, "the comparison knows what an ordinary copy costs the Dream (%d%%)" % roundi(rc.rs.would(worse, "head")[0] * 100.0))
	var sid: String = LegendData.SETS.keys().filter(func(s): return RelicsData.SETS[s].cls == cls)[0]
	var pcs := RewardRoller.missing(sid, {}).filter(func(id): return RelicsData.get_def(id).kind != "amulet")
	var dreamt := func() -> float: return p.legend.powers.values().filter(func(q): return q.has("dream"))[0].now
	var primal := func(id: String) -> void: rc.rs.equip(id, p, "", {"id": id, "rank": 2, "lines": [], "sealed": false})
	primal.call(pcs[0])
	check(is_equal_approx(dreamt.call(), 12.0 * each[2]), "one primal piece of a set counts like any other primal")
	var other: String = LegendData.SETS.keys().filter(func(s): return RelicsData.SETS[s].cls == cls)[1]
	primal.call(RewardRoller.missing(other, {}).filter(func(id): return not RelicsData.get_def(id).kind in ["amulet", RelicsData.get_def(pcs[0]).kind, RelicsData.get_def(pcs[1]).kind])[0])
	check(is_equal_approx(dreamt.call(), 12.0 * each[2]), "and so do two of different sets: no set bonus is active")
	rc.rs.equip(pcs[1], p)
	check(p.legend.powers.values().filter(func(q): return q.has("dream"))[0].now == 0.0, "two of the same set end it: its bonus is active")
	wear("faces", 0, [places.head, places.torso], ["a_morpheus"])
	check(is_equal_approx(p.mods.total("might"), 2.0 * each[0]), "from the altar it counts what he wears, not itself")
