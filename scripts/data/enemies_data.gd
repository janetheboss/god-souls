class_name EnemiesData
extends RefCounted
## Enemy archetypes (data-driven). behavior: melee | ranged | charger | lobber.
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
	"fallen_champion": {"name": "Fallen Champion", "hp": 590.0, "speed": 65.0, "behavior": "lobber", "damage": 24.0, "range": 520.0, "pref": 300.0, "tele": 0.8, "cd": 1.8, "aoe": 95.0, "radius": 24.0, "color": Color(1.0, 0.7, 0.2)},
}

static func get_def(id: String) -> Dictionary:
	return ENEMIES.get(id, {}) as Dictionary
