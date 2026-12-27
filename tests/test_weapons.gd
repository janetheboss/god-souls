extends SceneTree
## godot --headless --path . --script res://tests/test_weapons.gd

const ALIKE := 6.0       ## of 255, the mean difference two pictures need
var fails := 0
func check(ok: bool, name: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)
	if not ok: fails += 1

func _init() -> void:
	SaveService.path = "user://test_save.json"
	var room: TestRoom = load("res://scenes/test_room.tscn").instantiate()
	root.add_child(room)
	await process_frame
	await physics_frame
	var p := room.player
	# --- player basics
	check(p.health.current == 100.0, "player spawns with full health")
	check(p.health.take_damage(10.0) and not p.health.take_damage(10.0), "damage + hit i-frames")
	p.health.reset()
	check(p.try_dash(Vector2.RIGHT) and not p.health.take_damage(10.0), "dash grants invulnerability")
	check(not p.try_dash(Vector2.RIGHT), "dash on cooldown")
	for i in 30: await physics_frame
	check(not p.is_dashing() and not p.health.invulnerable, "dash ends, i-frames clear")
	# --- every weapon: a plain blow and Q deal damage to a dummy in front
	var dummy: TrainingDummy = null
	for n in room.get_children():
		if n is TrainingDummy: dummy = n; break
	for id in ClassData.ARMS:
		p.equip(ClassData.ARMS[id])
		p.weapons.hold(id)
		p.global_position = dummy.global_position - Vector2(70, 0)
		p.facing = Vector2.RIGHT
		p.dash_since = 99.0
		var before := dummy.total_damage
		p.weapons.press_primary(Vector2.RIGHT)
		for i in 40: await physics_frame
		check(dummy.total_damage > before, "%s primary damages dummy" % id)
		for i in 60: await physics_frame
		before = dummy.total_damage
		p.global_position = dummy.global_position - Vector2(70, 0)
		p.weapons.power = 100.0
		p.skills.cast(0, Vector2(70, 0))
		for i in 40: await physics_frame
		check(dummy.total_damage > before, "%s: Q damages the dummy" % ClassData.ARMS[id])
		for i in 60: await physics_frame
	# --- procedural audio: every gameplay Sfx key resolves to a non-empty stream
	var au := Audio.new()
	root.add_child(au)
	await process_frame
	var keys: Array[String] = ["hit", "dash", "enemy_die", "enemy_shoot", "enemy_telegraph", "boss_attack", "boss_phase", "aoe_blast", "hazard", "player_hurt", "reload", "attack_blade", "attack_heavy", "attack_bow", "attack_gun", "special_blade", "special_heavy", "special_bow", "special_gun"]
	var audio_ok := true
	for k in keys:
		if not au.streams.has(k) or (au.streams[k] as AudioStreamWAV).data.size() < 100:
			audio_ok = false
	check(audio_ok, "all %d synthesized sfx exist" % keys.size())
	check(Player.heavy_frame(0.0, 0.6, 5) == 0 and Player.heavy_frame(0.59, 0.6, 5) == 3 and Player.heavy_frame(0.6, 0.6, 5) == 4 and Player.heavy_frame(1.0, 0.6, 5) == 4, "hammer impact frame lands with the damage")
	check(WeaponController.feel_scale(20.0, 20.0) == 1.0 and WeaponController.feel_scale(32.0, 20.0) == 1.6 and WeaponController.feel_scale(200.0, 20.0) == 2.5 and WeaponController.feel_scale(5.0, 20.0) == 1.0, "sword/bow hit weight scales with how hard the hit is")
	check(Audio._family("hammer") == "heavy" and Audio._family("sword") == "blade", "weapon -> sfx family mapping")
	au.queue_free()
	# --- dagger backstab geometry: facing right, a hit from the left is behind, from the right/side is not
	var bs := Enemy.new()
	bs.face_dir = Vector2.RIGHT
	check(bs.is_behind(Vector2(-60, 0)) and bs.is_behind(Vector2(-40, 30)), "backstab: attacker behind counts")
	check(not bs.is_behind(Vector2(60, 0)) and not bs.is_behind(Vector2(0, 60)), "backstab: front and side do not count")
	bs.free()
	# --- periodic floor strikes defined and sane for every floor
	var strikes_ok := true
	for fi in FloorsData.FLOORS.size():
		var sk: Dictionary = FloorsData.get_floor(fi).get("strike", {})
		if sk.is_empty() or (sk.delay as float) < 0.8 or (sk.radius as float) < 30.0 or (sk.interval as float) < 4.0 or (sk.dmg as float) <= 0.0:
			strikes_ok = false
	check(strikes_ok, "every floor has a fair (telegraphed >= 0.8s) periodic strike hazard")
	# --- dash phases through collisions and restores them afterwards
	p.dash_cooldown_left = 0.0
	p.try_dash(Vector2.RIGHT)
	check(p.collision_mask == 8 and p.collision_layer == 0, "a dash passes everything but rock")
	for i in 40: await physics_frame
	check(p.collision_mask == 1 and p.collision_layer == 1 and not p.is_dashing(), "collision restored after dash")
	# --- enhancements: four for every spell of a class, bought with shards, one of a spell's in use, all of them worth something for good
	for c in ClassData.ORDER:
		var sv0 := SaveService.defaults()
		sv0.shards = 1000000
		var spent := 0
		var all_ok := true
		for s in SkillsData.of(c):
			for k in 4:
				var price := GemData.cost(GemData.of(sv0, c), s.id)
				spent += price
				all_ok = all_ok and price == GemData.COST[k] and GemData.buy(sv0, c, s.id, k) and SkillsData.rune_of(s.id, sv0.gems[c]) == k and not GemData.buy(sv0, c, s.id, k)
		var m0 := GemData.mods_for(sv0.gems[c], c)
		check(all_ok and sv0.shards == 1000000 - spent and is_equal_approx(m0.damage, mini(SkillsData.of(c).size(), 13) * 4 * (GemData.EACH.damage as float)) and (sv0.gems[c].own as Dictionary).size() == SkillsData.of(c).size() * 4, "%s: %d enhancements, each paid once (%d shards in all): %s" % [c, (sv0.gems[c].own as Dictionary).size(), spent, GemData.describe(m0)])
		check(GemData.clean(c, JSON.parse_string(JSON.stringify(sv0.gems[c]))) == sv0.gems[c] and SaveService.validate(JSON.parse_string(JSON.stringify(sv0))).gems == sv0.gems, "%s: and all of it comes back out of the save" % c)
	var gs := SaveService.defaults()
	gs.shards = 460
	check(GemData.buy(gs, "knight", "falling_star", 1) and not GemData.buy(gs, "knight", "falling_star", 7) and not GemData.buy(gs, "knight", "fireball", 0) and GemData.buy(gs, "knight", "falling_star", 2) and gs.shards == 10 and not GemData.buy(gs, "knight", "deep_pull", 0), "150, then 300; not another class's spell, and nothing on credit")
	GemData.pick(gs, "knight", "falling_star", 1)
	var sr := SkillsData.with_rune(SkillsData.find("falling_star"), SkillsData.rune_of("falling_star", gs.gems.knight))
	check(SkillsData.rune_of("falling_star", gs.gems.knight) == 1 and sr != SkillsData.find("falling_star"), "of two learned, the chosen one works")
	GemData.pick(gs, "knight", "falling_star", 3)
	check(SkillsData.rune_of("falling_star", gs.gems.knight) == 1, "one that is not learned cannot be chosen")
	var bar0: Array = (gs.gems.knight.bar as Array).duplicate()
	GemData.lay(gs, "knight", bar0[0], 3)
	check(gs.gems.knight.bar[3] == bar0[0] and gs.gems.knight.bar[0] == bar0[3], "a spell laid where another lies changes places with it")
	var rest: String = SkillsData.of("knight").filter(func(s): return not s.id in bar0)[0].id
	GemData.lay(gs, "knight", rest, 1)
	check(gs.gems.knight.bar[1] == rest and gs.gems.knight.bar.size() == 4 and not gs.gems.knight.bar.has(bar0[1]), "one that lies nowhere takes its place")
	check(GemData.clean("monk", {"bar": ["open_palm", "open_palm", "fireball", 3], "own": {"open_palm:9": 1, "fireball:0": 1, "open_palm:1": 1}, "pick": {"open_palm": 2}}) == {"bar": ClassData.get_def("monk").bar, "own": {"open_palm:1": 1}, "pick": {}}, "a broken tree is mended")
	# what the weapons' trees had cost comes back, once
	var web_save := SaveService.validate({"version": 4, "shards": 10, "gems": {"sword": {"c": 2, "a0_1": 1, "a0_3": 1}, "zzz": {}}})
	check(web_save.shards == 10 + 20 + roundi(20 * pow(2, 1.6)) + 25 + 70 and web_save.gems.values().all(func(g): return (g.own as Dictionary).is_empty()), "what an old web had cost comes back (%d shards)" % web_save.shards)
	var tree_save := SaveService.validate({"version": 5, "shards": 1, "selected_weapon": "claws", "gems": {"sword": {"c": 1, "s0": 2, "u0_1": 1, "pick0": 1}}, "items": {"r_tyr": 3}, "worn": {"sword": {"ring_1": "r_tyr"}}})
	check(tree_save.shards == 1 + 20 + 35 + roundi(35 * pow(2, 1.1)) + 150 and tree_save["class"] == "monk" and tree_save.items.values().any(func(it): return it.id == "r_tyr"), "and a weapon's tree (%d shards); who fought with claws is a monk now, and keeps what he owns" % tree_save.shards)
	check(ClassData.ORDER.all(func(c): return (tree_save.worn[c] as Dictionary).size() == 3 and (tree_save.worn[c] as Dictionary).values().all(func(id): return tree_save.items.has(id))), "every class has three relics to go down with")
	# --- armor: pieces validate, mods sum, save sanitizes, damage reduction applies
	var ar_ok := true
	for sl in ArmorData.SLOTS:
		for ti in 4:
			ar_ok = ar_ok and ArmorData.is_piece(ArmorData.piece_id(sl, ti)) and not ArmorData.mods_of(ArmorData.piece_id(sl, ti)).is_empty()
	check(ar_ok, "armor: 3 slots x 4 tiers defined")
	check(is_equal_approx(ArmorData.total_mods({"helm": "helm_1", "chest": "chest_0"}).get("armor", 0.0) as float, 0.04), "armor: mods sum")
	var av := SaveService.validate({"armor": {"owned": ["helm_0", "bogus"], "equipped": {"helm": "helm_0", "chest": "chest_3"}}})
	check((av.armor.owned as Array) == ["helm_0"] and (av.armor.equipped as Dictionary) == {"helm": "helm_0"}, "armor: save only equips owned pieces")
	var hp0: float = p.health.current
	p.mods.add("armor", 0.5)
	p.health.invulnerable = false
	p.hurt(20.0, p.global_position + Vector2(10, 0))
	check(absf((hp0 - p.health.current) - 10.0) < 0.01, "armor: 50% reduction halves damage")
	p.mods.add("armor", -0.5)
	p.health.heal(100.0)
	# --- sprite facing: walking left while aiming right faces left; attacking aims the sprite at the target
	p.weapons.anim = 0.0
	p.velocity = Vector2(-200, 0)
	p.facing = Vector2.RIGHT
	p._process(0.016)
	check(p._look_x < 0.0, "walking left faces left")
	p.weapons.anim = 0.5
	p._process(0.016)
	check(p._look_x > 0.0, "attacking right faces right while moving left")
	p.weapons.anim = 0.0
	p.velocity = Vector2.ZERO
	# --- weapon misses behind
	p.equip("knight")
	p.global_position = dummy.global_position + Vector2(60, 0)
	var b := dummy.total_damage
	p.weapons.press_primary(Vector2.RIGHT)
	for i in 20: await physics_frame
	check(dummy.total_damage == b, "sword does not hit target behind")
	# --- dash attack bonus (daggers)
	p.equip("monk")
	p.weapons.hold("daggers")
	p.global_position = dummy.global_position - Vector2(50, 0)
	p.dash_since = 99.0
	var d0 := dummy.total_damage
	p.weapons.press_primary(Vector2.RIGHT)
	for i in 10: await physics_frame
	var normal := dummy.total_damage - d0
	for i in 30: await physics_frame
	p.dash_since = 0.0
	p.global_position = dummy.global_position - Vector2(50, 0)
	d0 = dummy.total_damage
	p.weapons.press_primary(Vector2.RIGHT)
	for i in 10: await physics_frame
	check(dummy.total_damage - d0 > normal * 1.5, "dagger dash attack hits harder")
	# --- spear: mid range thrusts, the third hit sweeps wide
	p.equip("druid")
	p.weapons.hold("spear")
	p.dash_since = 99.0
	var dc := WeaponController.center_of(dummy)
	p.global_position = dc - Vector2(150.0 + (dummy.body_rx + dummy.body_ry) * 0.5 + 30.0, 0)   # thrusts count the body's size
	d0 = dummy.total_damage
	p.weapons.press_primary(Vector2.RIGHT)
	for i in 30: await physics_frame
	check(dummy.total_damage == d0, "spear thrust stops 30 px short of a target just past its 150 px range")
	p.global_position = dc + Vector2(0, 115)
	p.weapons.press_primary(Vector2.RIGHT)
	for i in 30: await physics_frame
	check(dummy.total_damage == d0, "spear thrust misses a target to the side")
	p.weapons.press_primary(Vector2.RIGHT)
	for i in 30: await physics_frame
	check(dummy.total_damage > d0, "spear third hit sweeps and catches a target to the side")
	for i in 60: await physics_frame
	# --- gun ammo / reload
	p.equip("hunter")
	p.weapons.hold("gun")
	p.dash_since = 99.0
	check(p.weapons.def.mag == 6 and InputMap.action_get_events("reload").any(func(e: InputEvent) -> bool: return e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_X), "gun: a six-shot revolver, X reloads")
	for i in 6:
		p.weapons._cd = 0.0
		p.weapons.press_primary(Vector2.RIGHT)
	check(p.weapons.ammo == 0, "gun spends magazine")
	p.weapons._cd = 0.0
	check(not p.weapons.press_primary(Vector2.RIGHT) and p.weapons.reload_left > 0.0, "empty gun starts reload")
	for i in 100: await physics_frame
	check(p.weapons.ammo == 6, "gun reload refills magazine")
	# --- claws: hits build frenzy (faster slashes, healing), lost after a pause
	p.equip("monk")
	var fz_cd0 := p.weapons._basic_cd()
	var fz_dummy := Enemy.new(); fz_dummy.setup("spawnling"); fz_dummy.position = p.global_position + Vector2(40, 0); p.get_parent().add_child(fz_dummy)
	fz_dummy.health.max_health = 99999.0; fz_dummy.health.reset()
	await physics_frame
	for i in 4:
		p.weapons._hit(fz_dummy, 1.0, p.global_position)
	check(p.weapons.frenzy == 4 and p.weapons._basic_cd() < fz_cd0, "claws: hits build frenzy, slashes quicken")
	var fz_took: Array[float] = []
	for n in [0, 8]:      # the same blow, calm and in full frenzy
		p.weapons.frenzy = n
		p.health.reset()
		p.hurt(10.0, Vector2.ZERO)
		fz_took.append(p.health.hit_taken)
	p.health.reset()
	p.weapons.frenzy = 4
	check(fz_took[0] > 0.0 and absf(fz_took[1] / fz_took[0] - 0.8) < 0.01, "claws: full frenzy takes a fifth off a blow (%s)" % [fz_took])
	for i in 120: await physics_frame
	check(p.weapons.frenzy == 0, "claws: frenzy fades after a pause")
	fz_dummy.queue_free()
	# --- relics
	var rs := RunState.new()
	rs.cls = "knight"
	p.equip("knight")
	p.mods.set_layer("class", {})
	var base_hp := p.health.max_health
	check(rs.equip("a_khepri", p) and p.health.max_health > base_hp and rs.relics.amulet == "a_khepri", "a relic goes in its slot and applies (max health)")
	check(not rs.equip("w_bow_gandiva", p), "another class's relic is refused")
	check(not rs.equip("a_khepri", p), "the same relic can't be worn twice")
	var hp_amulet := p.health.max_health
	check(rs.equip("a_isis", p) and rs.relics.amulet == "a_isis" and p.health.max_health < hp_amulet and (RelicsData.get_def("a_isis").mods as Dictionary).keys().all(func(k): return p.mods.total(k) >= (RelicsData.get_def("a_isis").mods[k] as float) - 0.001), "a new amulet replaces the old one (its stats go with it)")
	check(rs.equip("r_tyr", p) and rs.equip("r_andvari", p) and rs.relics.ring_1 == "r_tyr" and rs.relics.ring_2 == "r_andvari", "two rings fill both ring slots")
	check(rs.equip("r_draupnir", p) and rs.relics.ring_1 == "r_draupnir" and rs.relics.ring_2 == "r_andvari", "a third ring replaces the first by default")
	check(rs.equip("r_nibelung", p, "ring_2") and rs.relics.ring_2 == "r_nibelung", "the player can choose which ring to replace")
	check(not rs.equip("m_pollux", p, "head"), "a relic can't go in the wrong slot")
	check(rs.equip("w_sword_excalibur", p) and p.weapons.form_index == RelicsData.form_of("w_sword_excalibur") and rs.equip("w_sword_hrunting", p) and p.weapons.form_index == 0 and RelicsData.form_of("g_cyber_weapon") == 6 and rs.equip("w_hammer_dagda", p) and p.weapons.weapon_id == "hammer" and p.weapons.cls == "knight", "each weapon relic gives the weapon its own form")
	for id in ["g_berserk_head", "g_berserk_torso"]: rs.equip(id, p)
	var tiers := func() -> int: return p.legend.powers.keys().filter(func(k): return (k as String).begins_with("berserker:") and (k as String).ends_with("/0")).size()
	check(tiers.call() == 1, "two set pieces give the 2-piece bonus")
	check(rs.equip("g_berserk_arml", p) and rs.equip("g_berserk_armr", p) and tiers.call() == 2, "four set pieces add the 4-piece bonus")
	check(rs.equip("g_berserk_pants", p) and rs.equip("g_berserk_legs", p) and tiers.call() == 3, "all six pieces add the (6) bonus on top")
	rs.equip("h_ajax", p)
	rs.equip("p_gilgamesh", p)
	rs.equip("l_achilles", p)
	check(tiers.call() == 1, "breaking the set takes the (4) and (6) away (3 pieces keep the 2-piece bonus)")
	check(rs.equip("c_huginn", p, "ring_1") and p.mods.total("pair_thought") == 0.0 and rs.equip("c_muninn", p, "ring_2") and p.mods.total("pair_thought") == RelicsData.SETS.thought.two.pair_thought, "a pair (two rings) gives its bonus only together")
	check(RelicsData.set_size("thought") == 2 and RelicsData.set_size("berserker") == 6 and RelicsData.pool("hunter").has("c_huginn") and RelicsData.pool("mage").has("c_huginn"), "pairs have 2 pieces, most drop for every class; sets have 6")
	var m := Modifiers.new()
	for i in 100: m.add("attack_speed", 0.15)
	check(m.total("attack_speed") == Modifiers.CAPS.attack_speed, "stat cap enforced")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var bad := 0
	for wid in ClassData.ORDER:
		for i in 150:
			var got := RewardRoller.roll(wid, {}, rng, i % 3 == 0)
			if not RelicsData.class_of(got) in ["", wid] or (i % 3 == 0 and RelicsData.get_def(got).set == ""): bad += 1
	for arm in ClassData.ARMS:
		check(RelicsData.all().values().filter(func(d): return d.weapon == arm and d.rarity == "legendary").size() == (12 if arm == "daggers" else 8), "%s has its legendaries: eight, and four knives that are the hunter's" % arm)
	for kind in ["ring", "amulet", "head", "shoulders", "torso", "arm", "pants", "legs"]:
		var n2 := {}
		for id in RelicsData.all():
			var d: Dictionary = RelicsData.get_def(id)
			if (d.kind as String).trim_suffix("_l") == kind and d.rarity != "set": n2[d.rarity] = (n2.get(d.rarity, 0) as int) + 1
		var many: int = {"ring": 14, "shoulders": 10, "arm": 9, "amulet": 9, "legs": 9}.get(kind, 8)
		check(n2 == {"legendary": many}, "%s: %d legendaries" % [kind, many])
	check(bad == 0, "rewards never offer another class's relics")
	var worn2 := {"head": "g_waste_head", "torso": "g_waste_torso"}
	check(RewardRoller.calling(worn2) == "waste" and range(60).all(func(_i): var got := RewardRoller.roll("knight", worn2, rng, true); return RelicsData.get_def(got).set == "waste" and not worn2.values().has(got)), "a set of which two pieces are worn calls for the ones still missing")
	var dead := 0
	for id in RelicsData.all():
		var d: Dictionary = RelicsData.get_def(id)
		for k in d.mods:
			var ok: bool = (RelicsData.EFFECT_STATS.has(k) or RelicsData.SPECIAL_TEXT.has(k) or (k in ["pierce", "proj_count"] and d.weapon in ["bow", "gun"])) and RelicsData.describe({k: 1.0}) != ""
			if not ok: dead += 1
		if (d.mods as Dictionary).is_empty(): dead += 1
	check(dead == 0, "every relic changes a stat the game knows")
	check(RelicsData.describe({"lifesteal": 0.015}) == "heal 1.5% of damage dealt", "relic text keeps half percents")
	# power ceiling: the best relic in every slot plus the best set bonus, per stat (the old boons stacked well past this)
	for wid in ClassData.ORDER:
		var best := {}
		for sl in RelicsData.SLOTS:
			var top := {}
			for id in RelicsData.pool(wid):
				var d: Dictionary = RelicsData.get_def(id)
				if d.kind == RelicsData.SLOT_KIND[sl]:
					for k in d.mods: top[k] = maxf(top.get(k, 0.0) as float, d.mods[k] as float)
			for k in top: best[k] = (best.get(k, 0.0) as float) + (top[k] as float)
		var set_best := {}   # one full set at a time: six pieces fill six of the ten slots, so the strongest set's bonus, per stat
		for sid in RelicsData.SETS:   # only this class's sets (and the pairs) can drop
			if not RelicsData.pool(wid).any(func(i): return RelicsData.get_def(i).set == sid):
				continue
			var tot := {}
			for tier in ["two", "four", "six"]:
				for k in RelicsData.SETS[sid][tier]: tot[k] = (tot.get(k, 0.0) as float) + (RelicsData.SETS[sid][tier][k] as float)
			for k in tot: set_best[k] = maxf(set_best.get(k, 0.0) as float, tot[k] as float)
		for k in set_best: best[k] = (best.get(k, 0.0) as float) + (set_best[k] as float)
		# damage and attack speed sit higher since every item is legendary or of a set; Modifiers.CAPS still bounds them
		var ceil := {"damage": 1.25, "crit": 0.72, "lifesteal": 0.15, "armor": 0.5, "attack_speed": 0.65, "max_health": 1.1, "move_speed": 0.45}
		var over := []
		for k in ceil:
			if (best.get(k, 0.0) as float) > (ceil[k] as float): over.append("%s %.2f" % [k, best[k]])
		check(over.is_empty(), "%s: even a perfect relic build stays under the power ceiling %s" % [wid, over])
	# --- relic effects land real damage (thunder, echo, nova, set spirit)
	var fx := p.effects
	fx.rng.seed = 7
	var d1 := TrainingDummy.new(); d1.position = Vector2(200, 600); room.add_child(d1)
	var d2 := TrainingDummy.new(); d2.position = Vector2(330, 600); room.add_child(d2)
	p.global_position = Vector2(1100, 100)
	var pm := p.mods
	p.mods = Modifiers.new()
	p.mods.add("thunder", 0.5)
	for i in 20: fx._on_hit(d1, 20.0, false)
	check(d2.total_damage > 0.0 and d1.total_damage == 0.0, "thunder: hits leap as lightning to a nearby foe")
	p.mods = Modifiers.new()
	p.mods.add("echo", 0.4)
	for i in 20: fx._on_hit(d1, 20.0, false)
	for i in 20: await physics_frame
	check(d1.total_damage > 0.0, "echo: hits strike again")
	p.mods = Modifiers.new()
	p.mods.add("nova", 30.0)
	var foe := Enemy.new(); foe.setup("spawnling"); foe.position = Vector2(270, 600); room.add_child(foe)
	await physics_frame
	var before2 := d2.total_damage
	foe.health.take_damage(9999.0)   # by fire, say: a death is a death
	check(d2.total_damage - before2 >= 30.0, "nova: a slain foe bursts and hurts foes around it")
	p.mods = Modifiers.new()
	p.mods.add("ghost", 1.0)
	p.global_position = Vector2(200, 480)
	var before3 := d1.total_damage + d2.total_damage
	for i in 150: await physics_frame
	check(d1.total_damage + d2.total_damage > before3 and fx.ghosts() == 1, "set spirit: floats beside the hero and shoots foes")
	# --- every weapon's own three powers
	var w0: String = p.weapons.weapon_id
	var c0: String = p.weapons.cls
	check(RelicsData.describe({"sp_execute": 1.5}) == "hits on foes below 25% health deal +150% damage", "special text reads right")
	var tot := func() -> float: return d1.total_damage + d2.total_damage
	var cases := {"sp_windcut": ["sword", 0.7], "sp_riposte": ["sword", 1.0], "sp_radiance": ["sword", 0.6], "sp_barbs": ["spear", 4.0],
		"sp_reach": ["spear", 0.35], "sp_gungnir": ["spear", 0.8], "sp_quake": ["hammer", 0.5], "sp_sunder": ["hammer", 0.08],
		"sp_storm": ["hammer", 3.0], "sp_split": ["bow", 0.4], "sp_mark": ["bow", 0.4], "sp_plague": ["bow", 5.0], "sp_bolt": ["gun", 1.2],
		"sp_static": ["gun", 1.5], "sp_chakra": ["gun", 14.0], "sp_execute": ["daggers", 1.5], "sp_mistletoe": ["daggers", 2.0],
		"sp_answer": ["daggers", 1.5], "sp_maul": ["claws", 0.6],
		"pair_thought": ["sword", 0.6], "pair_sunmoon": ["sword", 0.5], "pair_twins": ["sword", 1.0]}
	for k in cases:
		p.weapons.equip(cases[k][0], ClassData.ARMS[cases[k][0]])
		p.mods = Modifiers.new()
		p.mods.add(k, cases[k][1])
		p.global_position = Vector2(60, 600)
		p.facing = Vector2.RIGHT
		p.dash_since = 99.0
		fx._riposte_t = -1.0
		d1.health.reset(); d2.health.reset()
		var before: float = tot.call()
		match k:
			"sp_windcut", "sp_quake":
				p.weapons.anim_step = 2
				fx._on_hit(d1, 20.0, false)
			"sp_riposte":
				fx._riposte_t = fx._t
				fx._on_hit(d1, 20.0, false)
			"sp_radiance":
				fx._on_hit(d1, 20.0, true)
			"sp_storm":
				fx.on_ability({"tag": "power"})
			"pair_thought":
				fx.on_ability({"tag": "power"})
				fx._on_hit(d1, 20.0, false)
			"sp_mark":
				fx._on_hit(d1, 20.0, true); fx._on_hit(d1, 20.0, false)
			"sp_chakra":
				p.global_position = d1.global_position + Vector2(-72, 20)
			"sp_execute":
				d1.health.take_damage(170.0)
				before = tot.call()
				fx._on_hit(d1, 20.0, false)
			"sp_answer":
				p.dash_since = 0.0
				fx._on_hit(d1, 20.0, false)
			_:
				for i in 6: fx._on_hit(d1, 20.0, false)
		for i in 75: await physics_frame
		check(tot.call() > before, "%s: the power lands damage" % k)
	p.mods = Modifiers.new()
	p.mods.add("sp_frenzy", 0.06)
	p.weapons.equip("claws", "monk")
	var cd0: float = p.weapons._basic_cd()
	for i in 5: fx._on_hit(d1, 20.0, false)
	check(absf(fx.haste() - 0.30) < 0.001 and p.weapons._basic_cd() < cd0, "sp_frenzy: hits speed up attacks (5 stacks)")
	p.mods = Modifiers.new()
	p.mods.add("sp_chimera", 8.0)
	var foe2 := Enemy.new(); foe2.setup("spawnling"); foe2.position = Vector2(260, 600); room.add_child(foe2)
	var foe3 := Enemy.new(); foe3.setup("spawnling"); foe3.position = Vector2(300, 600); room.add_child(foe3)
	await physics_frame
	foe2.health.take_damage(9999.0)
	fx._on_hit(foe2, 10.0, false)
	check(foe3._burn_dps > 0.0, "sp_chimera: a slain foe breathes fire on those near")
	foe3.health.max_health = 5000.0; foe3.health.reset()
	foe3._burn_t = 0.0   # still alight from the Chimera check above
	p.health.reset()
	foe3.queue_free()
	# painted attacks: every melee combo is painted, its strike frame shown when the hit lands
	for id in ["sword", "daggers", "claws", "spear", "hammer"]:
		p.weapons.equip(id, ClassData.ARMS[id])
		var pw := p.weapons
		pw.anim_dash = false
		pw.anim_move = ""
		pw.anim_step = 1
		pw.anim_dur = clampf(float(pw.def.cooldown), 0.12, 0.4)
		var ct := clampf(float(pw.def.get("windup", 0.0)) / pw.anim_dur, 0.12, 0.6)
		pw.anim = 1.0 - ct - 0.001
		var pf := p.painted_frame(id)
		check(not pf.is_empty() and pf[1] == int((pf[0] as Dictionary).hit) and pf[2] == ((Player.MELEE_RIG[id] as Dictionary).combo if Player.MELEE_RIG.has(id) else Player.PAINT_COMBO[id])[1], "%s: painted combo, its strike frame on the hit" % id)
	for id in ["bow", "gun", "hammer"]:   # a shot leaves from the aimed pose, a special's strike shows as it deals damage
		p.weapons.equip(id, ClassData.ARMS[id])
		p.weapons.anim_move = "special" if id == "hammer" else ""
		p.weapons.anim_dur = 0.35
		p.weapons.anim = 0.87 if id == "hammer" else 1.0
		var sf := p.painted_frame(id)
		check(not sf.is_empty() and sf[1] >= int((sf[0] as Dictionary).hit), "%s: on its strike pose as the damage goes out" % id)
	p.weapons.anim_move = ""
	p.weapons.anim = 0.0
	# planted swings: he barely moves until the blow lands, then moving cuts the follow-through; a tap in the cooldown is kept
	p.weapons.equip("sword", "knight")
	p.weapons._cd = 0.0
	p.velocity = Vector2.ZERO
	await physics_frame
	var x0 := p.global_position.x
	p.weapons.press_primary(Vector2.RIGHT)
	Input.action_press("move_right")
	for i in 3: await physics_frame
	var planted := absf(p.global_position.x - x0)
	check(p.weapons.anim > 0.0 and planted < 4.0, "a swing plants him until it lands (moved %.1f px)" % planted)
	for i in 60:   # the swing times on render frames, so wait for the blow itself, not for a number of frames
		if p.weapons.swing_landed(): break
		await process_frame
	check(p.weapons.swing_landed() and p.weapons.swing_t < p.weapons.anim_dur, "the blow lands before the swing would run out by itself")
	for i in 12: await physics_frame   # planted he would cover about 7 px in this time
	check(p.weapons.anim == 0.0 and absf(p.global_position.x - x0) > 20.0, "after the blow lands, moving ends the follow-through and he runs (%.0f px)" % absf(p.global_position.x - x0))
	Input.action_release("move_right")
	p.weapons._cd = 0.1
	p.weapons.press_primary(Vector2.RIGHT)
	var step0 := p.weapons.anim_step
	for i in 20: await physics_frame
	check(p.weapons.anim > 0.0 or p.weapons.anim_step != step0, "a tap during the cooldown is buffered and swings when it ends")
	p.weapons.anim = 0.0
	p.weapons.equip(w0, c0)
	p.mods = pm
	d1.queue_free(); d2.queue_free()
	# --- save
	var s := SaveService.defaults()
	s.shards = 77
	s["class"] = "mage"
	SaveService.save_data(s)
	var l := SaveService.load_data()
	check(l.shards == 77 and l["class"] == "mage", "save round-trips")
	var v := SaveService.validate({"version": 6, "shards": -5, "class": "bogus"})
	check(v.shards == 0 and v["class"] == "knight", "save validation sanitizes")
	check(SaveService.validate("garbage").shards == 0 and SaveService.validate({"version": 99}).shards == 0, "invalid/newer save falls back to defaults")
	SaveService.reset()
	# --- death
	var died := [false]
	p.health.died.connect(func() -> void: died[0] = true)
	p.health.reset()
	for i in 60: await physics_frame
	p.health.take_damage(500.0)
	check(died[0] and p.health.is_dead(), "player dies at 0 health")
	# --- dash input is not swallowed by an attack lunge (spacebar dash bug) and the claws dash is nerfed
	p.equip("monk")
	p.health.reset()
	p.dash_cooldown_left = 0.0
	p.lunge(Vector2.RIGHT, 200.0)
	await physics_frame
	var ev := InputEventAction.new()
	ev.action = "dash"
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await process_frame
	var saw := false
	for i in 4:
		await physics_frame
		saw = saw or p.is_dashing()
	check(saw, "dash during a lunge starts and cancels it")
	ev.pressed = false
	Input.parse_input_event(ev)
	var no_dash_lunge := true
	for wid in WeaponsData.ORDER:
		if (WeaponsData.get_def(wid).dash as Dictionary).has("lunge"): no_dash_lunge = false
	check(no_dash_lunge, "dash attacks never lunge the hero (no flying after a dash)")
	p.health.reset()
	p._dash_left = 0.0
	p.dash_cooldown_left = 0.0
	p.try_dash(Vector2.RIGHT)
	p.lunge(Vector2.LEFT, 300.0)
	check(p._lunge_left == 0.0, "a lunge requested during a dash is ignored")
	for i in 20: await physics_frame
	# space dash: short burst (Hades style) that ends at walking speed, no long slide afterwards
	p.health.reset()
	p.dash_cooldown_left = 0.0
	p.velocity = Vector2.ZERO
	await physics_frame
	Input.action_release("dash")
	p.position = Vector2(400, 330)
	p.velocity = Vector2.ZERO
	p._dash_left = 0.0
	p.dash_cooldown_left = 0.0
	var dash_from := p.global_position
	var dashed := p.try_dash(Vector2.RIGHT)
	for i in 40: await physics_frame
	var dash_len := p.global_position.x - dash_from.x
	check(dashed and dash_len > 70.0 and dash_len < 170.0, "space dash is short (%.0f px incl. stop)" % dash_len)
	var bb := Boss.new()
	bb.knockback(Vector2(900, 0))
	bb.pull_to(Vector2(500, 500))
	check(bb._kb == Vector2.ZERO, "bosses cannot be knocked back or pulled")
	bb.free()
	check(Boss.CADENCE_K < 0.7 and Boss.SPEED_K > 1.5 and BossesData.get_def("gate_warden").hp >= 5000.0, "bosses attack faster, move faster and are tankier")
	check(absf(p._run_rate(340.0) - 340.0 / 16.0) < 0.01 and p._run_rate(0.0) == 8.0 and p._run_rate(9999.0) == 26.0, "run cycle rate follows speed within bounds")
	var b0: Array = Player.rig_hold(Player.BOW_RIG, "draw_00")
	var b5: Array = Player.rig_hold(Player.BOW_RIG, "draw_05")
	check(not b0.is_empty() and (b5[2][0] as float) < (b0[2][0] as float) - 10.0, "bow: the draw hand pulls the string back as the charge builds")
	var g0: Array = Player.rig_hold(Player.GUN_RIG, "shot_00")
	var g1: Array = Player.rig_hold(Player.GUN_RIG, "special_00")
	check(not g0.is_empty() and (g1[1] as float) < (g0[1] as float) and (g0[1] as float) < 0.0 and absf(Player.rig_hold(Player.GUN_RIG, "shot_%02d" % (Player.SPEAR_FRAMES - 1))[1] as float) < 1.0, "gun: a shot kicks the muzzle up, the burst harder, and both settle level")
	check(WeaponArt._load(Player.BOW_RIG + "shoot_00.png") != null and WeaponArt._load(Player.GUN_RIG + "special_%02d.png" % (Player.SPEAR_FRAMES - 1)) != null and WeaponArt._load(Player.GUN_TEX) != null, "bow and gun rig frames and the painted gun load")
	var rsz := WeaponArt._load(Player.SPEAR_RIG + "thrust1_00.png").get_size()
	var peak := 0.0
	for fi in Player.SPEAR_FRAMES:
		peak = maxf(peak, Player.spear_tip("thrust1_%02d" % fi, rsz).x)
	check(absf(peak - (WeaponsData.WEAPONS.spear.range as float)) < 15.0, "spear tip reaches the spear's range at full thrust (%.0f)" % peak)
	check(Player.spear_tip(Player.spear_key(false, false, 0, 0.21), rsz).x > peak - 25.0, "the thrust is near full extension when the hit lands")
	check(Player.spear_key(false, false, 2, 0.5).begins_with("sweep") and Player.spear_key(true, false, 0, 0.99) == "dash_%02d" % (Player.SPEAR_FRAMES - 1), "spear frames: combo step and dash pick their moves")
	var r0: Array = Player.spear_hold("thrust1_00")[0]
	var r1: Array = Player.spear_hold("sweep_%02d" % (Player.SPEAR_FRAMES - 1))[0]
	check(Vector2(r0[0], r0[1]).distance_to(Vector2(r1[0], r1[1])) < 12.0, "spear combo returns to the ready pose it started from (one motion)")
	for id in Player.MELEE_RIG:   # sword, hammer, daggers, claws: their own rigged moves, each weapon's reach matching where it hits
		var spec: Dictionary = Player.MELEE_RIG[id]
		var d: Dictionary = WeaponsData.get_def(id)
		var msz := WeaponArt._load("res://art/hero/%s_rig/%s_00.png" % [id, spec.combo[0]]).get_size()
		var hits := float(d.get("offset", d.range))   # the hammer slams a circle centred `offset` ahead
		for mv in (spec.combo as Array) + ["dash", "special"]:
			var far := -999.0
			for fi in Player.SPEAR_FRAMES:
				far = maxf(far, Player.melee_tip(id, "%s_%02d" % [mv, fi], msz).x)
				if spec.dual:
					far = maxf(far, Player.melee_tip(id, "%s_%02d" % [mv, fi], msz, true).x)
			check(far > hits * 0.8 and far < hits * 1.25, "%s %s: the weapon reaches its hit range (%.0f of %.0f)" % [id, mv, far, hits])
	check(Player.rig_key(["cut1", "cut2", "cut3"], false, false, 4, 0.2) == "cut2_%02d" % int(0.2 * Player.SPEAR_FRAMES) and Player.rig_key(["slam"], true, false, 0, 1.0) == "dash_%02d" % (Player.SPEAR_FRAMES - 1), "melee frames: combo step and dash pick their moves")
	for id in Player.MELEE_RIG:   # every combo step has its own move, and every move a damage step
		check((Player.MELEE_RIG[id].combo as Array).size() == (WeaponsData.get_def(id).combo as Array).size(), "%s: one rigged move per combo step" % id)
	for id in Player.MELEE_RIG.keys() + ["spear"]:   # every melee weapon is a 3-hit combo, but the daggers strike a fourth time, from behind
		var blows := 4 if id == "daggers" else 3
		check((WeaponsData.get_def(id).combo as Array).size() == blows, "%s: %d-hit combo" % [id, blows])
	for c in ClassData.ORDER:   # altar: every class has its words
		check(str(ClassData.get_def(c).blurb).length() > 40 and str(ClassData.get_def(c).lore).length() > 20, "altar data for " + c)
	# --- NPC story: beats unlock from run history, play once, and some grant a lasting gift
	var sv := SaveService.defaults()
	check(StoryData.has_new(sv, "ferryman"), "story: first conversation available on a fresh save")
	var first := StoryData.talk(sv, "ferryman")
	check(first.size() >= 2 and int(sv.story.ferryman) == 1 and not StoryData.has_new(sv, "ferryman"), "story: a beat plays once, then waits for more runs")
	check(StoryData.talk(sv, "ferryman").size() == 1, "story: with nothing new the NPC gives one idle line")
	sv.stats.runs = 1
	sv.stats.deaths = 2
	StoryData.talk(sv, "ferryman")
	var gifted := StoryData.talk(sv, "ferryman")
	check((sv.gifts as Array).has("obol") and str(gifted[-1]).begins_with("Received:"), "story: a milestone beat grants its gift")
	check(absf(float(StoryData.gift_mods(sv).get("max_health", 0.0)) - 0.10) < 0.001, "story: gifts become run modifiers")
	var round_trip := SaveService.validate(JSON.parse_string(JSON.stringify(sv)))
	check(int(round_trip.story.ferryman) == 3 and (round_trip.gifts as Array) == ["obol"], "story: save keeps progress and gifts")
	var forged := sv.duplicate(true)
	forged.gifts = ["obol", "fake_gift"]
	forged.story = {"ferryman": 999, "nobody": 3}
	var clean := SaveService.validate(forged)
	check((clean.gifts as Array) == ["obol"] and int(clean.story.ferryman) == StoryData.CONVOS.ferryman.size() and not (clean.story as Dictionary).has("nobody"), "story: save validation drops forged gifts and clamps progress")
	# --- pictures: of the things that lie side by side in a menu, no two look alike
	var rows: Dictionary = {}
	for id in RelicsData.all(): rows.get_or_add(RelicsData.get_def(id).kind, []).append("relics/" + (id as String))
	for c in ClassData.ORDER: rows[c] = SkillsData.of(c).map(func(s): return "skills/" + (s.id as String))
	for sl in ArmorData.SLOTS: rows[sl] = range(4).map(func(t: int) -> String: return "armor/" + ArmorData.piece_id(sl, t))
	var twins: Array = []
	for k in rows:
		var small: Dictionary = {}
		for n in (rows[k].keys() if rows[k] is Dictionary else rows[k]):
			var tex := WeaponArt._load("res://art/icons/%s.png" % n)
			if tex == null:
				twins.append("no picture of %s" % n)
				continue
			var im := tex.get_image()
			im.clear_mipmaps()
			im.convert(Image.FORMAT_RGB8)
			im.resize(6, 6, Image.INTERPOLATE_TRILINEAR)
			var d := im.get_data()
			for o in small:
				var off := 0
				for i in d.size(): off += absi(d[i] - (small[o] as PackedByteArray)[i])
				if off < d.size() * ALIKE: twins.append("%s = %s" % [n, o])
			small[n] = d
	check(twins.is_empty(), "every picture is its own %s" % [twins.slice(0, 12)])
	for w in ClassData.ARMS: check(WeaponArt.skill_icon("blow_" + (w as String)) != null, "%s: its blow has a picture" % w)
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
