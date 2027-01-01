class_name EnemiesData
extends RefCounted
## Enemy archetypes (data-driven). behavior: melee | ranged | charger | lobber, and those of FoeMoves.
## 3 normals + 1 elite per floor. Elite flag = stronger, larger, gold-outlined; no extra copy-paste logic.

const ENEMIES: Dictionary = {
	# Floor 1 - Ashen Threshold
	"ash_thrall": {"name": "Ash Thrall", "hp": 110.0, "speed": 85.0, "behavior": "melee", "damage": 10.0, "range": 48.0, "tele": 0.5, "cd": 1.2, "radius": 15.0, "color": Color(0.55, 0.4, 0.35)},
	"cinder_archer": {"name": "Cinder Archer", "hp": 80.0, "speed": 70.0, "behavior": "ranged", "damage": 9.0, "range": 420.0, "pref": 280.0, "tele": 0.55, "cd": 2.0, "proj_speed": 300.0, "radius": 13.0, "color": Color(1.0, 0.5, 0.2), "spell": "cinder"},
	"gate_hound": {"name": "Gate Hound", "hp": 125.0, "speed": 95.0, "behavior": "charger", "damage": 14.0, "range": 320.0, "tele": 0.6, "cd": 2.5, "radius": 16.0, "color": Color(0.9, 0.25, 0.2)},
	"chain_warden": {"name": "Abyssal Brute", "hp": 380.0, "speed": 70.0, "behavior": "melee", "damage": 18.0, "range": 62.0, "tele": 0.6, "cd": 1.4, "radius": 20.0, "color": Color(0.5, 0.5, 0.6)},
	"soul_wraith": {"name": "Soul Wraith", "hp": 90.0, "speed": 60.0, "behavior": "lobber", "damage": 11.0, "range": 480.0, "pref": 330.0, "tele": 0.85, "cd": 2.4, "aoe": 60.0, "radius": 14.0, "color": Color(0.4, 0.4, 1.0), "spell": "soul"},
	"cursed_sentinel": {"name": "Cursed Sentinel", "hp": 210.0, "speed": 55.0, "behavior": "melee", "damage": 14.0, "range": 58.0, "tele": 0.65, "cd": 1.6, "radius": 18.0, "color": Color(0.8, 0.3, 0.2)},
	"spawnling": {"name": "Spawnling", "hp": 40.0, "speed": 125.0, "behavior": "charger", "damage": 7.0, "range": 220.0, "tele": 0.35, "cd": 1.8, "radius": 10.0, "color": Color(0.6, 0.3, 0.9)},
	"soul_leaper": {"name": "Soul Leaper", "hp": 100.0, "speed": 105.0, "behavior": "charger", "damage": 12.0, "range": 360.0, "tele": 0.5, "cd": 2.2, "radius": 14.0, "color": Color(0.5, 0.35, 1.0)},
	"infernal_slime": {"name": "Infernal Slime", "hp": 160.0, "speed": 45.0, "behavior": "melee", "damage": 11.0, "range": 44.0, "tele": 0.55, "cd": 1.4, "radius": 17.0, "color": Color(1.0, 0.3, 0.15)},
	"voidbeast": {"name": "Voidbeast", "hp": 170.0, "speed": 90.0, "behavior": "charger", "damage": 16.0, "range": 340.0, "tele": 0.55, "cd": 2.4, "radius": 17.0, "color": Color(0.55, 0.2, 0.9)},
	"cinder_hulk": {"name": "Cinder Hulk", "hp": 390.0, "speed": 62.0, "behavior": "quake", "damage": 17.0, "range": 105.0, "tele": 0.85, "cd": 2.3, "aoe": 90.0, "radius": 22.0, "color": Color(1.0, 0.45, 0.12)},
	# Floor 2 - The Eternal Forge
	"forge_cultist": {"name": "Forge Cultist", "hp": 100.0, "speed": 80.0, "behavior": "melee", "damage": 12.0, "range": 50.0, "tele": 0.5, "cd": 1.2, "radius": 15.0, "color": Color(0.8, 0.2, 0.25)},
	"soulforge_mage": {"name": "Soulforge Mage", "hp": 75.0, "speed": 60.0, "behavior": "lobber", "damage": 14.0, "range": 480.0, "pref": 320.0, "tele": 0.9, "cd": 2.6, "aoe": 70.0, "radius": 14.0, "color": Color(0.6, 0.3, 0.9)},
	"lava_hound": {"name": "Lava Hound", "hp": 110.0, "speed": 100.0, "behavior": "charger", "damage": 16.0, "range": 340.0, "tele": 0.55, "cd": 2.3, "radius": 16.0, "color": Color(1.0, 0.45, 0.15)},
	"ash_archer": {"name": "Ash Archer", "hp": 80.0, "speed": 70.0, "behavior": "ranged", "damage": 11.0, "range": 480.0, "pref": 340.0, "tele": 0.7, "cd": 1.7, "proj_speed": 420.0, "radius": 14.0, "color": Color(0.9, 0.35, 0.25)},
	"forge_sentinel": {"name": "Forge Sentinel", "hp": 370.0, "speed": 65.0, "behavior": "ranged", "damage": 14.0, "range": 440.0, "pref": 300.0, "tele": 0.6, "cd": 1.6, "proj_speed": 340.0, "radius": 20.0, "color": Color(0.8, 0.6, 0.3)},
	# Floor 3 - Thornwild Expanse
	"thorn_crawler": {"name": "Thorn Crawler", "hp": 120.0, "speed": 105.0, "behavior": "charger", "damage": 17.0, "range": 320.0, "tele": 0.5, "cd": 2.2, "radius": 15.0, "color": Color(0.4, 0.7, 0.2)},
	"spore_shaman": {"name": "Spore Shaman", "hp": 100.0, "speed": 60.0, "behavior": "lobber", "damage": 16.0, "range": 500.0, "pref": 340.0, "tele": 0.85, "cd": 2.3, "aoe": 80.0, "radius": 14.0, "color": Color(0.7, 0.9, 0.3)},
	"root_stalker": {"name": "Root Stalker", "hp": 145.0, "speed": 90.0, "behavior": "melee", "damage": 15.0, "range": 52.0, "tele": 0.45, "cd": 1.1, "radius": 17.0, "color": Color(0.45, 0.3, 0.2)},
	"bramble_brute": {"name": "Bramble Brute", "hp": 490.0, "speed": 75.0, "behavior": "melee", "damage": 24.0, "range": 68.0, "tele": 0.6, "cd": 1.3, "radius": 24.0, "color": Color(0.3, 0.55, 0.25)},
	# Floor 4 - Astral Citadel
	"astral_sentinel": {"name": "Astral Sentinel", "hp": 125.0, "speed": 70.0, "behavior": "ranged", "damage": 15.0, "range": 460.0, "pref": 300.0, "tele": 0.5, "cd": 1.6, "proj_speed": 340.0, "radius": 15.0, "color": Color(0.9, 0.85, 0.5)},
	"storm_wisp": {"name": "Storm Wisp", "hp": 100.0, "speed": 75.0, "behavior": "lobber", "damage": 18.0, "range": 520.0, "pref": 330.0, "tele": 0.7, "cd": 2.0, "aoe": 65.0, "radius": 12.0, "color": Color(0.4, 0.6, 1.0)},
	"gilded_lancer": {"name": "Gilded Lancer", "hp": 170.0, "speed": 110.0, "behavior": "charger", "damage": 18.0, "range": 360.0, "tele": 0.5, "cd": 2.0, "radius": 17.0, "color": Color(1.0, 0.85, 0.3)},
	"seraph_knight": {"name": "Seraph Knight", "hp": 460.0, "speed": 80.0, "behavior": "melee", "damage": 26.0, "range": 66.0, "tele": 0.55, "cd": 1.2, "radius": 22.0, "color": Color(0.95, 0.95, 1.0)},
	# Floor 5 - Blackened Throne
	"void_acolyte": {"name": "Void Acolyte", "hp": 155.0, "speed": 70.0, "behavior": "ranged", "damage": 18.0, "range": 480.0, "pref": 320.0, "tele": 0.5, "cd": 1.5, "proj_speed": 400.0, "radius": 15.0, "color": Color(0.6, 0.2, 0.8)},
	"throne_guard": {"name": "Throne Guard", "hp": 210.0, "speed": 85.0, "behavior": "melee", "damage": 22.0, "range": 56.0, "tele": 0.45, "cd": 1.0, "radius": 18.0, "color": Color(0.7, 0.1, 0.2)},
	"shade_stalker": {"name": "Shade Stalker", "hp": 170.0, "speed": 120.0, "behavior": "charger", "damage": 22.0, "range": 380.0, "tele": 0.45, "cd": 1.8, "radius": 15.0, "color": Color(0.3, 0.1, 0.4)},
	# The Plague Quarter. From here on all are measured for a first floor (RiftData.home_of)
	"plague_doctor": {"name": "Plague Doctor", "hp": 95.0, "speed": 62.0, "behavior": "lobber", "damage": 11.0, "range": 480.0, "pref": 310.0, "tele": 0.8, "cd": 2.6, "aoe": 62.0, "pool": 3.0, "radius": 14.0, "color": Color(0.65, 0.95, 0.25)},
	"lantern_ghoul": {"name": "Lantern Ghoul", "hp": 85.0, "speed": 118.0, "behavior": "burst", "damage": 20.0, "range": 74.0, "tele": 0.75, "cd": 0.6, "aoe": 88.0, "last": 0.8, "radius": 15.0, "color": Color(0.85, 0.95, 0.3)},
	"carrion_rat": {"name": "Carrion Rat", "hp": 70.0, "speed": 115.0, "behavior": "charger", "damage": 9.0, "range": 260.0, "tele": 0.45, "cd": 1.6, "radius": 13.0, "color": Color(0.7, 0.65, 0.35)},
	"toll_warden": {"name": "Tollkeeper", "hp": 380.0, "speed": 62.0, "behavior": "quake", "damage": 18.0, "range": 105.0, "tele": 0.85, "cd": 2.2, "aoe": 92.0, "radius": 21.0, "color": Color(0.75, 0.85, 0.45)},
	# The Shattered Isles
	"prism_watcher": {"name": "Prism Watcher", "hp": 90.0, "speed": 60.0, "behavior": "beam", "damage": 13.0, "range": 480.0, "pref": 300.0, "tele": 1.15, "cd": 2.4, "radius": 14.0, "color": Color(0.75, 0.45, 1.0)},
	"rift_walker": {"name": "Rift Walker", "hp": 105.0, "speed": 95.0, "behavior": "blink", "damage": 13.0, "range": 420.0, "reach": 58.0, "tele": 0.5, "cd": 2.6, "radius": 14.0, "color": Color(0.6, 0.35, 1.0)},
	"gale_gargoyle": {"name": "Gale Gargoyle", "hp": 150.0, "speed": 85.0, "behavior": "leap", "damage": 14.0, "range": 380.0, "tele": 0.5, "cd": 2.4, "aoe": 66.0, "radius": 17.0, "color": Color(0.7, 0.7, 0.9)},
	"geode_golem": {"name": "Geode Golem", "hp": 400.0, "speed": 55.0, "behavior": "quake", "spikes": true, "damage": 17.0, "range": 110.0, "tele": 0.85, "cd": 2.4, "aoe": 78.0, "radius": 22.0, "color": Color(0.75, 0.45, 1.0)},
	# The Flesh Warrens
	"spine_spitter": {"name": "Spine Spitter", "hp": 90.0, "speed": 72.0, "behavior": "ranged", "shots": 5, "spread": 56.0, "damage": 9.0, "range": 400.0, "pref": 260.0, "tele": 0.65, "cd": 2.1, "proj_speed": 300.0, "radius": 14.0, "color": Color(1.0, 0.85, 0.7)},
	"brood_bearer": {"name": "Brood Bearer", "hp": 160.0, "speed": 55.0, "behavior": "call", "brood": "spawnling", "most": 3, "damage": 11.0, "range": 460.0, "pref": 320.0, "tele": 0.9, "cd": 2.8, "aoe": 58.0, "radius": 17.0, "color": Color(1.0, 0.3, 0.35)},
	"blood_leech": {"name": "Blood Leech", "hp": 120.0, "speed": 80.0, "behavior": "leap", "damage": 13.0, "range": 340.0, "tele": 0.55, "cd": 2.0, "aoe": 56.0, "radius": 15.0, "color": Color(0.85, 0.12, 0.2)},
	"stitched_ogre": {"name": "Stitched Ogre", "hp": 420.0, "speed": 72.0, "behavior": "melee", "damage": 19.0, "range": 78.0, "tele": 0.65, "cd": 1.5, "radius": 23.0, "color": Color(0.8, 0.45, 0.4)},
	# The Endless Library
	"candle_monk": {"name": "Candle Monk", "hp": 95.0, "speed": 58.0, "behavior": "mend", "damage": 11.0, "range": 480.0, "pref": 330.0, "tele": 0.85, "cd": 2.4, "aoe": 60.0, "radius": 14.0, "color": Color(1.0, 0.75, 0.35)},
	"ink_wraith": {"name": "Ink Wraith", "hp": 95.0, "speed": 88.0, "behavior": "blink", "pool": 2.6, "damage": 12.0, "range": 420.0, "reach": 56.0, "tele": 0.5, "cd": 2.8, "radius": 14.0, "color": Color(0.3, 0.4, 0.75)},
	"tome_mimic": {"name": "Tome Mimic", "hp": 130.0, "speed": 92.0, "behavior": "leap", "damage": 13.0, "range": 330.0, "tele": 0.45, "cd": 2.0, "aoe": 58.0, "radius": 16.0, "color": Color(1.0, 0.6, 0.25)},
	"iron_scribe": {"name": "Iron Scribe", "hp": 360.0, "speed": 58.0, "behavior": "ranged", "shots": 7, "spread": 80.0, "damage": 13.0, "range": 440.0, "pref": 260.0, "tele": 0.75, "cd": 1.9, "proj_speed": 320.0, "radius": 20.0, "color": Color(1.0, 0.65, 0.3)},
	# The Wreckers' Shore
	"drowned_mate": {"name": "Drowned Mate", "hp": 120.0, "speed": 82.0, "behavior": "melee", "damage": 11.0, "range": 50.0, "tele": 0.5, "cd": 1.2, "radius": 15.0, "color": Color(0.5, 0.8, 0.85)},
	"reef_crab": {"name": "Reef Crab", "hp": 260.0, "speed": 78.0, "behavior": "charger", "damage": 15.0, "range": 300.0, "tele": 0.6, "cd": 2.4, "radius": 21.0, "color": Color(1.0, 0.55, 0.35)},
	"net_hag": {"name": "Net Hag", "hp": 95.0, "speed": 62.0, "behavior": "lobber", "damage": 11.0, "range": 480.0, "pref": 320.0, "tele": 0.85, "cd": 2.3, "aoe": 66.0, "radius": 14.0, "color": Color(0.5, 0.9, 0.75)},
	# The Weeping Mire
	"bog_toad": {"name": "Bog Toad", "hp": 190.0, "speed": 74.0, "behavior": "leap", "damage": 14.0, "range": 340.0, "tele": 0.55, "cd": 2.3, "aoe": 72.0, "radius": 20.0, "color": Color(0.7, 0.85, 0.35)},
	"reed_wicker": {"name": "Wicker Man", "hp": 85.0, "speed": 92.0, "behavior": "burst", "damage": 17.0, "range": 76.0, "tele": 0.55, "cd": 1.0, "aoe": 88.0, "last": 0.9, "radius": 16.0, "color": Color(1.0, 0.7, 0.3)},
	"peat_hulk": {"name": "Peat Hulk", "hp": 360.0, "speed": 52.0, "behavior": "quake", "damage": 17.0, "range": 150.0, "tele": 0.85, "cd": 2.6, "aoe": 110.0, "radius": 22.0, "color": Color(0.8, 0.65, 0.35)},
	# The Black Caldera
	"ash_drake": {"name": "Ash Drake", "hp": 150.0, "speed": 96.0, "behavior": "charger", "damage": 14.0, "range": 330.0, "tele": 0.55, "cd": 2.3, "radius": 18.0, "color": Color(1.0, 0.45, 0.2)},
	"cinder_shaman": {"name": "Ash Speaker", "hp": 95.0, "speed": 60.0, "behavior": "mend", "damage": 12.0, "range": 480.0, "pref": 330.0, "tele": 0.85, "cd": 2.4, "aoe": 64.0, "radius": 14.0, "color": Color(1.0, 0.6, 0.25)},
	"obsidian_guard": {"name": "Obsidian Guard", "hp": 340.0, "speed": 56.0, "behavior": "melee", "damage": 18.0, "range": 64.0, "tele": 0.65, "cd": 1.5, "radius": 21.0, "color": Color(0.85, 0.3, 0.2)},
	# The Field of the Last War
	"trench_dead": {"name": "Trench Dead", "hp": 115.0, "speed": 88.0, "behavior": "melee", "damage": 11.0, "range": 50.0, "tele": 0.48, "cd": 1.15, "radius": 15.0, "color": Color(0.85, 0.65, 0.45)},
	"dead_bowman": {"name": "Dead Bowman", "hp": 80.0, "speed": 72.0, "behavior": "ranged", "shots": 3, "spread": 16.0, "damage": 8.0, "range": 460.0, "pref": 320.0, "tele": 0.6, "cd": 2.1, "proj_speed": 380.0, "radius": 13.0, "color": Color(0.95, 0.75, 0.5)},
	"war_boar": {"name": "War Boar", "hp": 290.0, "speed": 98.0, "behavior": "charger", "damage": 17.0, "range": 360.0, "tele": 0.65, "cd": 2.6, "radius": 22.0, "color": Color(0.9, 0.5, 0.3)},
	# The Thousand Steps
	"stone_lion": {"name": "Step Lion", "hp": 240.0, "speed": 90.0, "behavior": "leap", "damage": 15.0, "range": 340.0, "tele": 0.5, "cd": 2.2, "aoe": 70.0, "radius": 20.0, "color": Color(0.95, 0.85, 0.6)},
	"step_pilgrim": {"name": "Bell Pilgrim", "hp": 130.0, "speed": 64.0, "behavior": "quake", "damage": 12.0, "range": 130.0, "tele": 0.7, "cd": 2.4, "aoe": 88.0, "radius": 15.0, "color": Color(1.0, 0.75, 0.4)},
	"sky_monk": {"name": "Sky Monk", "hp": 110.0, "speed": 92.0, "behavior": "blink", "damage": 13.0, "range": 420.0, "reach": 58.0, "tele": 0.45, "cd": 2.7, "radius": 14.0, "color": Color(1.0, 0.85, 0.55)},
	# The Clockwork Deep
	"brass_soldier": {"name": "Brass Soldier", "hp": 140.0, "speed": 76.0, "behavior": "melee", "damage": 12.0, "range": 54.0, "tele": 0.5, "cd": 1.2, "radius": 15.0, "color": Color(1.0, 0.78, 0.4)},
	"spring_spider": {"name": "Spring Spider", "hp": 75.0, "speed": 118.0, "behavior": "leap", "damage": 10.0, "range": 320.0, "tele": 0.4, "cd": 1.9, "aoe": 52.0, "radius": 13.0, "color": Color(1.0, 0.65, 0.3)},
	"boiler_brute": {"name": "Boiler Brute", "hp": 380.0, "speed": 50.0, "behavior": "beam", "damage": 16.0, "range": 440.0, "pref": 220.0, "tele": 0.95, "cd": 2.4, "radius": 22.0, "color": Color(1.0, 0.6, 0.25)},
	"fallen_champion": {"name": "Fallen Champion", "hp": 590.0, "speed": 65.0, "behavior": "lobber", "damage": 24.0, "range": 520.0, "pref": 300.0, "tele": 0.8, "cd": 1.8, "aoe": 95.0, "radius": 24.0, "color": Color(1.0, 0.7, 0.2)},
}

static func get_def(id: String) -> Dictionary:
	return ENEMIES.get(id, {}) as Dictionary

## Its painting is in the game.
static func ready(id: String) -> bool:
	return WeaponArt.enemy(id, 0) != null
