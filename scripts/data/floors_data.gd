class_name FloorsData
extends RefCounted
## Seven floor themes. Layout (RiftMap), art index (5 is the lobby's; "ground" and "wall" where they differ; "plate" scales the ground, "second" picks its second painting), palette, props, hazard, floor strike, enemies, elite and boss of each. Floor 1 follows the supplied Floor_1 boards
## (basalt, cracked marble, red fissures, braziers, chained gate, blue soul-fire); 2-5 are original.

const FLOORS: Array = [
	{"name": "The Ashen Threshold", "layout": "cave", "art": 0, "ground": 8, "wall": 8, "plate": 0.62, "tag": "Ruined underworld halls", "boss": "gate_warden", "elite": "chain_warden",
		"enemies": ["ash_thrall", "cinder_archer", "gate_hound", "soul_wraith", "cursed_sentinel", "spawnling", "soul_leaper", "infernal_slime", "voidbeast"],
		"accent": Color(1.0, 0.4, 0.15), "tint": Color(1.0, 0.9, 0.85), "particle": Color(1.0, 0.45, 0.15), "gravity": -20.0,
		"hazard": {"name": "Magma fissure", "dps": 10.0, "slow": 1.0, "color": Color(1.0, 0.35, 0.1)},
		"strike": {"name": "Magma vents", "interval": 8.0, "count": 2, "radius": 62.0, "dmg": 10.0, "delay": 1.3, "aim": 0.4, "art": "magma"},
		"props": ["column", "brazier", "statue", "candelabra", "rune", "banner"]},
	{"name": "The Eternal Forge", "layout": "dungeon", "art": 1, "tag": "Molten forge halls", "boss": "forge_titan", "elite": "forge_sentinel",
		"enemies": ["forge_cultist", "ash_archer", "soulforge_mage", "lava_hound"],
		"accent": Color(1.0, 0.5, 0.15), "tint": Color(1.0, 0.9, 0.82), "particle": Color(1.0, 0.55, 0.2), "gravity": -12.0,
		"hazard": {"name": "Molten slag", "dps": 0.0, "slow": 0.5, "color": Color(1.0, 0.45, 0.1)},
		"strike": {"name": "Forge hammers", "interval": 7.5, "count": 2, "radius": 66.0, "dmg": 12.0, "delay": 1.3, "aim": 0.5},
		"props": ["column", "brazier", "statue", "candelabra", "pot", "banner"]},
	{"name": "The Thornwild Expanse", "layout": "open", "art": 2, "wall": 9, "second": 0, "tag": "Corrupted mythic forest", "boss": "heart_tree", "elite": "bramble_brute",
		"enemies": ["thorn_crawler", "spore_shaman", "root_stalker"],
		"accent": Color(0.6, 1.0, 0.3), "tint": Color(0.9, 1.0, 0.85), "particle": Color(0.7, 1.0, 0.4), "gravity": -6.0,
		"hazard": {"name": "Poison thorns", "dps": 6.0, "slow": 0.8, "color": Color(0.5, 0.9, 0.2)},
		"strike": {"name": "Thorn eruptions", "interval": 7.0, "count": 3, "radius": 56.0, "dmg": 13.0, "delay": 1.2, "aim": 0.5},
		"props": ["tree", "crystal", "column", "root", "pot", "rune"]},
	{"name": "The Astral Citadel", "chasm": true, "layout": "open", "art": 3, "tag": "Divine fortress in the storm", "boss": "storm_archon", "elite": "seraph_knight",
		"enemies": ["astral_sentinel", "storm_wisp", "gilded_lancer"],
		"accent": Color(0.5, 0.7, 1.0), "tint": Color(0.9, 0.95, 1.0), "particle": Color(0.8, 0.9, 1.0), "gravity": 10.0,
		"hazard": {"name": "Charged plates", "dps": 8.0, "slow": 1.0, "color": Color(0.4, 0.6, 1.0)},
		"strike": {"name": "Lightning strikes", "interval": 6.0, "count": 3, "radius": 52.0, "dmg": 15.0, "delay": 1.0, "aim": 0.7},
		"props": ["column", "statue", "crystal", "banner", "brazier", "rune"]},
	{"name": "The Blackened Throne", "layout": "dungeon", "art": 4, "tag": "Corrupted divine palace", "boss": "god_king", "elite": "fallen_champion",
		"enemies": ["void_acolyte", "throne_guard", "shade_stalker"],
		"accent": Color(1.0, 0.2, 0.3), "tint": Color(1.0, 0.85, 0.9), "particle": Color(0.8, 0.2, 0.5), "gravity": -8.0,
		"hazard": {"name": "Void rift", "dps": 12.0, "slow": 0.7, "color": Color(0.5, 0.1, 0.7)},
		"strike": {"name": "Void rifts", "interval": 5.5, "count": 3, "radius": 64.0, "dmg": 17.0, "delay": 1.1, "aim": 0.7},
		"props": ["column", "statue", "banner", "brazier", "candelabra", "rune"]},
	{"name": "The Drowned Catacombs", "layout": "dungeon", "art": 6, "tag": "Flooded crypts under the river", "boss": "gate_warden", "elite": "cursed_sentinel",
		"enemies": ["soul_wraith", "cursed_sentinel", "ash_thrall", "spawnling", "infernal_slime", "shade_stalker"],
		"accent": Color(0.35, 0.95, 0.7), "tint": Color(0.82, 1.0, 0.94), "particle": Color(0.5, 1.0, 0.8), "gravity": -5.0,
		"hazard": {"name": "Black water", "dps": 5.0, "slow": 0.6, "color": Color(0.2, 0.75, 0.6)},
		"strike": {"name": "Grasping dead", "interval": 7.0, "count": 3, "radius": 54.0, "dmg": 12.0, "delay": 1.2, "aim": 0.6},
		"props": ["column", "candelabra", "statue", "pot", "rune", "brazier"]},
	{"name": "The Frostbound Hollow", "layout": "cave", "art": 7, "tag": "Ice caves of the forgotten dead", "boss": "storm_archon", "elite": "seraph_knight",
		"enemies": ["storm_wisp", "voidbeast", "soul_leaper", "astral_sentinel", "gate_hound", "cursed_sentinel"],
		"accent": Color(0.55, 0.85, 1.0), "tint": Color(0.86, 0.95, 1.0), "particle": Color(0.9, 0.97, 1.0), "gravity": 14.0,
		"hazard": {"name": "Thin ice", "dps": 4.0, "slow": 0.5, "color": Color(0.5, 0.85, 1.0)},
		"strike": {"name": "Falling icicles", "interval": 6.5, "count": 3, "radius": 54.0, "dmg": 13.0, "delay": 1.1, "aim": 0.6},
		"props": ["crystal", "column", "statue", "rune", "brazier", "banner"]},
]

static func get_floor(i: int) -> Dictionary:
	return FLOORS[clampi(i, 0, FLOORS.size() - 1)] as Dictionary
