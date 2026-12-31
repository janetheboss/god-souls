class_name OutfitsData
extends RefCounted
## The strongest whole outfits there are, five or six for each class: every great set with what goes best with it, and those without a set for the Dream of Morpheus. Twelve
## things, three powers of the altar, four spells, and the enhancement each of them and the class's dash have in use. Found by measuring (docs/BALANCE.md); the Veteran in the town shows them
## (GuideUi), the tests wear them (tests/test_sets.gd).

const ALL: Dictionary = {
	"knight": {
		"holy": {"set": "holy", "items": ["g_holy_head", "g_holy_arml", "g_holy_armr", "g_holy_amulet", "g_holy_pants", "g_bell_shoulders", "g_metal_weapon", "t_beowulf", "l_theseus", "r_olifant", "g_metal_ring", "w_hammer_vajra"],
			"cube": ["r_proteus", "w_sword_joyeuse", "w_sword_curtana"], "bar": ["heaven_fist", "heaven_ray", "hallowed_ground", "righteous_blow"], "runes": {"iron_charge": 0, "heaven_ray": 1, "righteous_blow": 3, "hallowed_ground": 2, "heaven_fist": 0}},
		"bell": {"set": "bell", "items": ["g_bell_head", "g_bell_torso", "g_bell_armr", "g_bell_legs", "g_bell_shoulders", "w_hammer_sharur", "a_isis", "m_hector", "p_gilgamesh", "r_draupnir", "g_metal_ring", "w_shield_teueuelli"],
			"cube": ["r_proteus", "w_hammer_bhima", "p_hippolyta"], "bar": ["circling_bells", "falling_star", "righteous_blow", "oath_kept"], "runes": {"iron_charge": 0, "righteous_blow": 3, "circling_bells": 1, "oath_kept": 0, "falling_star": 1}},
		"metal": {"set": "metal", "items": ["g_metal_head", "g_metal_amulet", "g_metal_torso", "g_metal_arml", "g_metal_ring", "w_hammer_kanabo", "l_ajax", "m_hephaestus", "p_hippolyta", "g_bell_shoulders", "r_draupnir", "w_shield_pridwen"],
			"cube": ["r_proteus", "w_hammer_vajra", "s_empedocles"], "bar": ["deep_pull", "circling_bells", "righteous_blow", "oath_kept"], "runes": {"iron_charge": 0, "deep_pull": 3, "righteous_blow": 3, "oath_kept": 0, "circling_bells": 0}},
		"flail": {"items": ["g_waste_head", "g_waste_shoulders", "g_waste_torso", "g_waste_arml", "g_holy_armr", "g_waste_ring", "r_draupnir", "g_waste_pants", "g_waste_legs", "g_waste_weapon", "g_metal_amulet", "w_hammer_yagrush"],
			"cube": ["a_morpheus", "w_sword_hrunting", "w_shield_ajax"], "bar": ["reaping_circle", "shield_bash", "iron_skin", "oath_kept"], "runes": {"iron_charge": 0, "reaping_circle": 2, "iron_skin": 0, "oath_kept": 0, "shield_bash": 2}},
		"champion": {"items": ["g_berserk_head", "g_berserk_torso", "g_berserk_arml", "g_holy_armr", "g_berserk_pants", "g_berserk_legs", "g_metal_amulet", "g_berserk_ring", "g_bell_shoulders", "w_sword_excalibur", "r_draupnir", "w_shield_ancile"],
			"cube": ["a_morpheus", "w_sword_durendal", "p_hippolyta"], "bar": ["righteous_blow", "shield_throw", "iron_skin", "oath_kept"], "runes": {"iron_skin": 0, "righteous_blow": 1, "iron_charge": 2, "oath_kept": 0, "shield_throw": 3}},
		"phalanx": {"items": ["g_rev_head", "c_graeae_eye", "g_rev_torso", "g_rev_arml", "g_rev_pants", "g_rev_weapon", "g_rev_armr", "g_rev_legs", "g_bell_shoulders", "r_olifant", "g_metal_ring", "w_hammer_perun"],
			"cube": ["a_morpheus", "w_hammer_mjolnir", "p_hippolyta"], "bar": ["old_guard", "day_of_stones", "reaping_circle", "righteous_blow"], "runes": {"iron_charge": 0, "day_of_stones": 0, "righteous_blow": 0, "reaping_circle": 1, "old_guard": 0}}
	},
	"hunter": {
		"wildhunt": {"set": "wildhunt", "items": ["g_hunt_head", "g_hunt_amulet", "g_hunt_arml", "g_hunt_torso", "g_hunt_legs", "w_bow_odysseus", "s_garuda", "r_polycrates", "r_atalanta", "p_hippolyta", "m_hephaestus", "w_bow_arawn"],
			"cube": ["r_proteus", "w_bow_gandiva", "w_crossbow_turtle"], "bar": ["night_companions", "splinter_volley", "triple_shot", "avatar_of_vengeance"], "runes": {"tumble": 1, "splinter_volley": 3, "triple_shot": 1, "night_companions": 1, "avatar_of_vengeance": 2}},
		"knives": {"set": "knives", "items": ["g_knives_head", "g_knives_shoulders", "g_knives_torso", "g_knives_armr", "g_knives_legs", "w_daggers_skadi", "a_horus", "m_arachne", "p_hippolyta", "r_atalanta", "r_draupnir", "w_knife_kila"],
			"cube": ["r_proteus", "w_daggers_meleager", "w_knife_seax"], "bar": ["cover_of_night", "thrown_knife", "knife_fan", "triple_shot"], "runes": {"tumble": 1, "cover_of_night": 3, "knife_fan": 3, "triple_shot": 0, "thrown_knife": 0}},
		"eye": {"set": "eye", "items": ["g_eye_head", "g_eye_shoulders", "g_eye_arml", "g_eye_torso", "g_eye_legs", "w_bow_failnot", "p_orion", "g_hunt_ring", "r_draupnir", "g_hunt_amulet", "g_hunt_armr", "w_bow_odysseus"],
			"cube": ["r_proteus", "w_bow_pinaka", "p_hippolyta"], "bar": ["watcher", "splinter_volley", "triple_shot", "avatar_of_vengeance"], "runes": {"tumble": 1, "watcher": 1, "triple_shot": 2, "avatar_of_vengeance": 3, "splinter_volley": 2}},
		"strafe": {"items": ["g_storm_head", "g_storm_torso", "g_storm_legs", "g_storm_weapon", "g_storm_arml", "g_storm_pants", "m_hephaestus", "s_medusa", "r_atalanta", "r_draupnir", "a_khepri", "w_crossbow_zhuge"],
			"cube": ["a_morpheus", "w_gun_keraunos", "p_hippolyta"], "bar": ["running_fire", "triple_shot", "avatar_of_vengeance", "shadow_cloak"], "runes": {"tumble": 1, "running_fire": 2, "shadow_cloak": 3, "triple_shot": 1, "avatar_of_vengeance": 3}},
		"laden": {"items": ["g_knives_head", "a_stymphalian", "r_houyi", "r_atalanta", "t_actaeon", "m_witching", "m_philoctetes", "p_chiron", "l_ceryneian", "g_eye_shoulders", "w_bow_heracles", "w_gun_agni"],
			"cube": ["a_morpheus", "w_gun_prometheus", "p_hippolyta"], "bar": ["laden_arrow", "triple_shot", "avatar_of_vengeance", "shadow_cloak"], "runes": {"tumble": 1, "triple_shot": 1, "shadow_cloak": 3, "avatar_of_vengeance": 2, "laden_arrow": 2}}
	},
	"monk": {
		"storms": {"set": "storms", "items": ["g_storms_head", "g_storms_torso", "g_storms_legs", "g_storms_pants", "g_storms_amulet", "w_claws_roc", "s_hanuman", "m_witching", "m_hermes", "r_fillet", "r_draupnir", "w_blade_muramasa"],
			"cube": ["r_proteus", "w_claws_garuda", "w_blade_qinggang"], "bar": ["crane_kick", "great_bell", "five_beasts", "waking_hour"], "runes": {"flying_kick": 0, "five_beasts": 3, "crane_kick": 2, "waking_hour": 1, "great_bell": 2}},
		"faces": {"set": "faces", "items": ["g_faces_head", "g_faces_shoulders", "g_faces_torso", "g_faces_pants", "g_faces_ring", "w_claws_fenrir", "l_league", "a_lugh", "m_witching", "g_names_armr", "r_draupnir", "w_daggers_ngmui"],
			"cube": ["r_proteus", "w_claws_sphinx", "w_daggers_harpe"], "bar": ["spirit_host", "hundred_fists", "waking_hour", "seven_gates"], "runes": {"flying_kick": 0, "spirit_host": 2, "waking_hour": 1, "seven_gates": 1, "hundred_fists": 1}},
		"names": {"set": "names", "items": ["g_names_head", "g_names_shoulders", "g_names_arml", "g_names_armr", "g_names_torso", "w_daggers_fragarach", "l_bodhidharma", "p_hippolyta", "g_storms_amulet", "r_gyges", "r_draupnir", "w_daggers_harpe"],
			"cube": ["r_proteus", "w_daggers_medea", "w_daggers_ngmui"], "bar": ["seven_gates", "hundred_fists", "bursting_palm", "waking_hour"], "runes": {"waking_hour": 1, "seven_gates": 1, "flying_kick": 2, "hundred_fists": 0, "bursting_palm": 3}},
		"kick": {"items": ["g_cyber_head", "g_cyber_torso", "g_cyber_legs", "g_cyber_weapon", "g_cyber_armr", "g_cyber_pants", "a_khepri", "r_gyges", "r_draupnir", "s_hanuman", "m_witching", "w_claws_fenrir"],
			"cube": ["a_morpheus", "w_daggers_carnwennan", "p_hippolyta"], "bar": ["spirit_host", "open_palm", "waking_hour", "temple_aura"], "runes": {"spirit_host": 2, "open_palm": 1, "temple_aura": 2, "waking_hour": 1, "flying_kick": 1}},
		"palm": {"items": ["a_wujing", "r_erlang", "r_draupnir", "t_wutugu", "m_witching", "m_jingwei", "p_zhongkui", "l_fengbo", "g_faces_head", "g_storms_shoulders", "w_claws_cerberus", "w_blade_taia"],
			"cube": ["a_morpheus", "w_claws_nemean", "p_hippolyta"], "bar": ["open_palm", "ground_strike", "waking_hour", "temple_aura"], "runes": {"flying_kick": 0, "ground_strike": 2, "temple_aura": 1, "waking_hour": 3, "open_palm": 2}}
	},
	"mage": {
		"demon": {"set": "demon", "items": ["g_demon_head", "g_demon_arml", "g_demon_armr", "g_demon_torso", "g_demon_pants", "g_verdict_weapon", "s_empedocles", "l_theseus", "a_harmonia", "g_phoenix_ring", "g_verdict_ring", "g_star_weapon"],
			"cube": ["r_proteus", "w_staff_was", "w_orb_cintamani"], "bar": ["elemental", "unmaking_ray", "spell_boost", "magic_circle"], "runes": {"thunderstep": 2, "elemental": 0, "spell_boost": 3, "magic_circle": 3, "unmaking_ray": 1}},
		"phoenix": {"set": "phoenix", "items": ["g_phoenix_head", "g_phoenix_torso", "g_phoenix_amulet", "g_phoenix_arml", "g_phoenix_pants", "s_surt", "w_orb_phanes", "l_hermod", "m_nuada", "r_apollonius", "r_draupnir", "w_book_picatrix"],
			"cube": ["r_proteus", "w_orb_urania", "w_book_monas"], "bar": ["fireball", "thunder_strike", "falling_sun", "spell_boost"], "runes": {"thunderstep": 2, "thunder_strike": 3, "spell_boost": 0, "falling_sun": 0, "fireball": 3}},
		"verdict": {"set": "verdict", "items": ["g_verdict_head", "g_verdict_amulet", "g_verdict_ring", "g_verdict_torso", "g_verdict_legs", "s_empedocles", "p_hippolyta", "g_demon_weapon", "m_witching", "m_nuada", "r_apollonius", "w_book_ogma"],
			"cube": ["r_proteus", "w_staff_was", "w_book_thoth"], "bar": ["fireball", "ice_teeth", "leaping_light", "unmaking_ray"], "runes": {"thunderstep": 2, "ice_teeth": 3, "unmaking_ray": 1, "leaping_light": 3, "fireball": 3}},
		"ray": {"items": ["g_star_head", "g_star_torso", "g_star_pants", "g_star_legs", "g_star_weapon", "g_star_ring", "a_harmonia", "r_apollonius", "s_medusa", "m_witching", "m_hephaestus", "w_book_monas"],
			"cube": ["a_morpheus", "w_staff_was", "w_staff_thyrsus"], "bar": ["unmaking_ray", "mail_of_frost", "spell_boost", "magic_circle"], "runes": {"mail_of_frost": 3, "thunderstep": 0, "magic_circle": 3, "spell_boost": 1, "unmaking_ray": 1}},
		"ice": {"items": ["a_snowqueen", "r_boreas", "r_apollonius", "m_witching", "m_yuki", "t_morozko", "h_ariadne", "s_talos", "p_megin", "l_hermod", "w_staff_ruyi", "w_book_galdrabok"],
			"cube": ["a_morpheus", "w_staff_gambanteinn", "p_hippolyta"], "bar": ["ice_teeth", "ring_of_frost", "spell_boost", "mail_of_frost"], "runes": {"thunderstep": 2, "ring_of_frost": 3, "spell_boost": 1, "ice_teeth": 1, "mail_of_frost": 3}},
		"lightning": {"items": ["m_witching", "m_nuada", "p_raijin", "l_raiju", "a_khepri", "r_apollonius", "r_draupnir", "h_tarnhelm", "s_empedocles", "t_morozko", "w_staff_caduceus", "w_book_ogma"],
			"cube": ["a_morpheus", "w_book_monas", "p_hippolyta"], "bar": ["leaping_light", "thunder_strike", "spell_boost", "mail_of_frost"], "runes": {"thunderstep": 2, "leaping_light": 1, "spell_boost": 0, "mail_of_frost": 0, "thunder_strike": 0}}
	},
	"druid": {
		"jade": {"set": "jade", "items": ["g_jade_head", "g_jade_shoulders", "g_jade_torso", "g_jade_legs", "g_jade_arml", "w_axe_pangu", "a_khepri", "p_hippolyta", "r_lycaon", "r_freyja", "m_grendel", "w_talon_onikuma"],
			"cube": ["r_proteus", "w_axe_parashu", "w_talon_callisto"], "bar": ["crushing_paws", "stone_bulwark", "great_bear", "cutting_gale"], "runes": {"stone_bulwark": 2, "trample": 1, "cutting_gale": 2, "great_bear": 2, "crushing_paws": 0}},
		"moon": {"set": "moon", "items": ["g_moon_head", "g_moon_shoulders", "g_moon_torso", "g_moon_arml", "g_moon_legs", "w_spear_lugh", "p_enkidu", "a_jormungandr", "r_freyja", "r_lycaon", "m_grendel", "w_talon_tefnut"],
			"cube": ["r_proteus", "w_axe_labrys", "w_branch_dodona"], "bar": ["rending_claws", "rabid_bite", "cutting_gale", "great_hunt"], "runes": {"trample": 3, "rabid_bite": 2, "cutting_gale": 3, "rending_claws": 2, "great_hunt": 2}},
		"dragon": {"set": "dragon", "items": ["g_dragon_head", "g_dragon_torso", "g_dragon_arml", "g_dragon_ring", "g_dragon_legs", "w_spear_areadbhar", "g_jade_shoulders", "m_jarn", "p_yaga", "g_jade_amulet", "r_draupnir", "w_trident_varuna"],
			"cube": ["r_proteus", "w_axe_ukko", "w_axe_oshe"], "bar": ["storm_call", "rolling_stone", "clashing_earth", "cutting_gale"], "runes": {"trample": 3, "storm_call": 2, "clashing_earth": 1, "cutting_gale": 1, "rolling_stone": 2}},
		"hunt": {"items": ["g_brood_head", "g_brood_shoulders", "g_brood_torso", "g_brood_arml", "g_brood_pants", "g_brood_weapon", "g_brood_legs", "g_brood_ring", "a_wadjet", "r_draupnir", "m_heracles", "w_spear_lugh"],
			"cube": ["a_morpheus", "w_axe_sagaris", "w_talon_tefnut"], "bar": ["great_hunt", "rending_claws", "the_uprooting", "stone_bulwark"], "runes": {"trample": 3, "the_uprooting": 2, "great_hunt": 0, "stone_bulwark": 1, "rending_claws": 2}},
		"bite": {"items": ["a_jormungandr", "m_witching", "m_grendel", "p_enkidu", "t_cernunnos", "l_talaria", "r_freyja", "r_lycaon", "g_moon_head", "g_jade_shoulders", "w_axe_labrys", "w_talon_loviatar"],
			"cube": ["a_morpheus", "w_spear_lugh", "w_talon_amarok"], "bar": ["rabid_bite", "rending_claws", "great_bear", "stone_bulwark"], "runes": {"trample": 3, "rabid_bite": 2, "great_bear": 2, "stone_bulwark": 2, "rending_claws": 2}},
		"whirl": {"items": ["p_yaga", "s_tlaloc", "t_cernunnos", "m_witching", "m_jarn", "r_draupnir", "r_andvari", "h_ariadne", "l_theseus", "a_khepri", "w_spear_areadbhar", "w_branch_dodona"],
			"cube": ["a_morpheus", "w_axe_hel", "w_branch_leshy"], "bar": ["whirlwind_child", "clashing_earth", "storm_call", "the_uprooting"], "runes": {"trample": 3, "whirlwind_child": 3, "the_uprooting": 1, "clashing_earth": 0, "storm_call": 2}}
	},
}

## One of them as a build of the wardrobe, and a save that holds nothing but its things, all primal: [the save, the build].
static func build(cls: String, id: String) -> Array:
	var o: Dictionary = ALL[cls][id]
	var save := {"items": {}}
	var worn := {}
	for it: String in o.items:
		save.items[it] = {"id": it, "uid": it, "rank": 2, "lines": [], "sealed": false}
		for sl in RelicsData.slots_for(RelicsData.get_def(it).kind as String):
			if not worn.has(sl) and Chest.fits(save, cls, it, sl, worn):
				worn[sl] = it
				break
	var on := {}
	for i in (o.cube as Array).size(): on[Cube.PLACES[i]] = o.cube[i]
	return [save, {"name": "", "class": cls, "worn": worn, "cube": on, "bar": o.bar, "pick": o.runes}]
