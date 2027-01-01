extends SceneTree
## What each class may hold, its second hand, the altar's three free places, and what weapons do for spells, for an element, and while a spell is carried.
var fails := 0
func check(ok: bool, what: String) -> void:
	if not ok: fails += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])

const MAY: Dictionary = {"knight": ["sword", "hammer", "shield"], "hunter": ["bow", "crossbow", "knife"], "monk": ["claws", "daggers", "sword"], "mage": ["staff", "orb", "book"], "druid": ["trident", "staff", "claws"]}

func _init() -> void: _run.call_deferred()
func _run() -> void:
	var arms := RelicsData.all().values().filter(func(d): return d.kind == "weapon")
	for c in ClassData.ORDER:
		var his := arms.filter(func(d): return RelicsData.class_of(d.id) == c)
		check(his.all(func(d): return d.weapon in MAY[c]) and MAY[c].all(func(w): return his.filter(func(d): return d.weapon == w).size() >= 4) and ClassData.get_def(c).arm in MAY[c], "%s: %s, and nothing else" % [c, ", ".join(MAY[c])])
		# every spell that deals damage or calls somebody has two weapons at least (of Condemn, which is there for his basic attacks, those that strengthen them)
		var few := []
		for s in SkillsData.of(c):
			if (s.get("mult", 0.0) as float) <= 0.0 and not s.has("kind"): continue
			var n := his.filter(func(d): return d.set == "" and LegendData.of_item(d.id).any(func(p): return s.id in [p.get("tune", {}).get("spell", ""), p.get("of", ""), p.get("by", ""), p.get("play", "")] or s.id in p.get("lift", []) or p.has("blows") and (s.get("gift", {}) as Dictionary).has("plain_dmg") or s.has("kind") and p.get("per", "") == ("sentry" if s.shape == "sentry" else "ally"))).size()
			if n < 2: few.append("%s %d" % [s.name, n])
		check(few.is_empty(), "%s: two weapons or more for each of the spells %s" % [c, few])
		check(his.any(func(d): return LegendData.of_item(d.id).any(func(p): return (p.get("tune", {}).get("spell", "") as String).begins_with("el:") and p.tune.times.cost < 1.0)), "%s: a weapon makes an element cheaper" % c)
		check(his.filter(func(d): return LegendData.of_item(d.id).any(func(p): return p.get("while", "") == "have" and not SkillsData.spell(c, p.spell).is_empty())).size() >= 2, "%s: weapons that protect whoever carries a certain spell" % c)
	check(arms.all(func(d): return RelicsData.class_of(d.id) != ""), "no weapon is everybody's")
	# nothing is missing to be seen
	for w in WeaponsData.ORDER:
		check((WeaponsData.WEAPONS[w].forms as Array).size() == 8 and Player.MOVES3.has(w) and Player.SURGE.has(w) and Puppets.HOLDS.has(w) and Puppets.HOLDS[w].all(func(h): return ResourceLoader.exists(Puppets.DIR + h[0] + ".glb")) and WeaponArt.skill_icon("blow_" + w) != null, "%s: its forms, its moves, its model, its picture" % w)
	var bare := arms.filter(func(d): return WeaponArt.relic_icon(d.id) == null or Auras._rows().get(d.id, []).is_empty()).map(func(d): return d.id)
	check(bare.is_empty(), "every weapon has a picture, and a body to lie on the floor with %s" % [bare])
	# the second hand
	var p := Player.new()
	root.add_child(p)
	p.equip("knight")
	var rs := RunState.new()
	rs.cls = "knight"
	rs.equip("w_sword_gram", p)
	check(rs.relics == {"weapon": "w_sword_gram"} and p.weapons.weapon_id == "sword", "the first weapon goes into the left hand")
	var was := p.mods.total("damage")
	rs.equip("w_shield_ajax", p)
	check(rs.relics.weapon_2 == "w_shield_ajax" and p.weapons.weapon_id == "sword" and p.mods.total("damage") > was and p.legend.powers.has("w_shield_ajax/0") and p.legend.powers.has("w_sword_gram/0"), "the second into the right: he strikes with the left one, and has the stats and the powers of both")
	rs.swap_hands(p)
	check(p.weapons.weapon_id == "shield" and rs.relics == {"weapon": "w_shield_ajax", "weapon_2": "w_sword_gram"} and rs.items.weapon.id == "w_shield_ajax", "they change hands: now he strikes with the shield")
	rs.swap_hands(p)
	check(is_equal_approx(p.skills.made("shield_bash").worth, LegendData.ITEMS.w_shield_ajax[0].tune.mult) and is_equal_approx(p.skills.made("iron_charge").worth, LegendData.ITEMS.w_sword_gram[0].tune.mult), "both strengthen their spells")
	rs.take_off("weapon", p)
	check(p.weapons.weapon_id == ClassData.get_def("knight").arm and rs.relics.has("weapon_2"), "with the left hand empty he fights with his class's own arm")
	rs.equip("w_shield_ajax", p)
	check(rs.relics.size() == 1, "one weapon is not worn in both hands")
	# an element made cheaper: its spells and no others
	rs.relics.clear()
	rs.refresh(p)
	var before := {}
	for s in SkillsData.of("knight"): before[s.id] = p.skills.made(s.id).cost
	rs.equip("w_sword_tizona", p)
	check(SkillsData.of("knight").all(func(s): return is_equal_approx(p.skills.made(s.id).cost, before[s.id] * (0.75 if s.el == "storm" else 1.0))), "Tizona: storm spells cost a quarter less, the others what they did")
	check(LegendData.describe(LegendData.of_item("w_sword_tizona")[0]) == "Every storm spell: -25% cost", LegendData.describe(LegendData.of_item("w_sword_tizona")[0]))
	# less harm while a certain spell is carried
	p.skills.bar.assign(["righteous_blow", "iron_skin", "circling_bells", "oath_kept"])
	rs.equip("w_sword_curtana", p)
	for i in 40: await physics_frame
	var without := p.mods.total("guard")
	p.skills.bar[1] = "heaven_ray"
	for i in 40: await physics_frame
	check(is_equal_approx(p.mods.total("guard") - without, 0.2), "Curtana: less harm only with Pillar of Heaven on the bar (%.2f, %.2f)" % [without, p.mods.total("guard")])
	print(LegendData.describe(LegendData.of_item("w_sword_curtana")[1]))
	# the altar: any three, and what was chosen when each sort had its place
	var s := SaveService.defaults()
	s.shards = Cube.COST * 5
	for id in ["w_shield_ajax", "w_sword_gram", "w_hammer_aymur"]: Cube.unlock(s, "knight", id)
	check(Cube.on(s, "knight").values() == ["w_shield_ajax", "w_sword_gram", "w_hammer_aymur"], "three weapons at once")
	var own := {"r_draupnir": 1, "h_minos": 1, "w_sword_gram": 1, "r_andvari": 1}
	check(Cube.clean({"own": own, "on": {"knight": {"weapon": "w_sword_gram", "jewel": "r_draupnir", "armor": "h_minos"}}}).on.knight == {"1": "w_sword_gram", "2": "h_minos", "3": "r_draupnir"}, "an older save keeps its three")
	check(Cube.clean({"own": own, "on": {"knight": {"1": "r_draupnir", "2": "r_draupnir", "3": "r_andvari", "4": "h_minos"}, "monk": {"1": "w_sword_gram"}}}).on == {"knight": {"1": "r_draupnir", "3": "r_andvari"}, "monk": {}}, "none twice, no fourth, nobody else's")
	p.queue_free()
	await process_frame
	print("FAILURES: %d" % fails)
	quit(1 if fails else 0)
