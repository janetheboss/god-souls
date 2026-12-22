class_name FloorsData
extends RefCounted
## Five floors. Palette/props/hazard/templates/enemies/boss per floor. Floor 1 follows the supplied Floor_1 boards
## (basalt, cracked marble, red fissures, braziers, chained gate, blue soul-fire); 2-5 are original.

const ROOM_SIZE := Vector2(1200, 660)

## Obstacle layouts (rects in room coordinates). Spawn (600,600) and exit (600,40) stay clear.
const TEMPLATES: Dictionary = {
	"open": [],
	"pillars": [Rect2(300, 200, 60, 60), Rect2(840, 200, 60, 60), Rect2(300, 400, 60, 60), Rect2(840, 400, 60, 60)],
	"center_block": [Rect2(540, 250, 120, 120)],
	"side_walls": [Rect2(200, 140, 40, 220), Rect2(960, 140, 40, 220), Rect2(300, 420, 160, 36), Rect2(740, 420, 160, 36)],
	"ring": [Rect2(350, 220, 200, 30), Rect2(650, 220, 200, 30), Rect2(350, 400, 200, 30), Rect2(650, 400, 200, 30)],
	"corridors": [Rect2(360, 100, 40, 300), Rect2(800, 260, 40, 300)],
}

const HAZARD_LAYOUTS: Dictionary = {
	"none": [],
	"band": [Rect2(120, 300, 350, 70), Rect2(730, 300, 350, 70)],
	"pools": [Rect2(250, 130, 180, 120), Rect2(770, 380, 180, 120)],
	"center": [Rect2(470, 270, 260, 110)],
}

const FLOORS: Array = [
	{"name": "The Ashen Threshold", "tag": "Ruined underworld halls", "boss": "gate_warden", "elite": "chain_warden",
		"enemies": ["ash_thrall", "cinder_archer", "gate_hound", "soul_wraith", "cursed_sentinel", "spawnling", "soul_leaper", "infernal_slime", "voidbeast"], "templates": ["pillars", "side_walls", "ring"],
		"floor": Color(0.13, 0.1, 0.11), "floor_alt": Color(0.17, 0.12, 0.12), "line": Color(0.3, 0.1, 0.06), "wall": Color(0.22, 0.2, 0.22),
		"accent": Color(1.0, 0.4, 0.15), "tint": Color(1.0, 0.9, 0.85), "particle": Color(1.0, 0.45, 0.15), "gravity": -20.0,
		"hazard": {"name": "Magma fissure", "dps": 10.0, "slow": 1.0, "color": Color(1.0, 0.35, 0.1)},
		"strike": {"name": "Magma vents", "interval": 8.0, "count": 2, "radius": 62.0, "dmg": 10.0, "delay": 1.3, "aim": 0.4, "art": "magma"},
		"props": ["column", "brazier", "statue", "candelabra", "rune", "banner"]},
	{"name": "The Eternal Forge", "tag": "Molten forge halls", "boss": "forge_titan", "elite": "forge_sentinel",
		"enemies": ["forge_cultist", "ash_archer", "soulforge_mage", "lava_hound"], "templates": ["center_block", "corridors", "pillars"],
		"floor": Color(0.1, 0.07, 0.06), "floor_alt": Color(0.13, 0.08, 0.07), "line": Color(0.3, 0.12, 0.04), "wall": Color(0.2, 0.14, 0.12),
		"accent": Color(1.0, 0.5, 0.15), "tint": Color(1.0, 0.9, 0.82), "particle": Color(1.0, 0.55, 0.2), "gravity": -12.0,
		"hazard": {"name": "Molten slag", "dps": 0.0, "slow": 0.5, "color": Color(1.0, 0.45, 0.1)},
		"strike": {"name": "Forge hammers", "interval": 7.5, "count": 2, "radius": 66.0, "dmg": 12.0, "delay": 1.3, "aim": 0.5},
		"props": ["column", "brazier", "statue", "candelabra", "pot", "banner"]},
	{"name": "The Thornwild Expanse", "tag": "Corrupted mythic forest", "boss": "heart_tree", "elite": "bramble_brute",
		"enemies": ["thorn_crawler", "spore_shaman", "root_stalker"], "templates": ["ring", "side_walls", "center_block"],
		"floor": Color(0.08, 0.12, 0.07), "floor_alt": Color(0.1, 0.16, 0.08), "line": Color(0.15, 0.3, 0.1), "wall": Color(0.15, 0.2, 0.12),
		"accent": Color(0.6, 1.0, 0.3), "tint": Color(0.9, 1.0, 0.85), "particle": Color(0.7, 1.0, 0.4), "gravity": -6.0,
		"hazard": {"name": "Poison thorns", "dps": 6.0, "slow": 0.8, "color": Color(0.5, 0.9, 0.2)},
		"strike": {"name": "Thorn eruptions", "interval": 7.0, "count": 3, "radius": 56.0, "dmg": 13.0, "delay": 1.2, "aim": 0.5},
		"props": ["tree", "crystal", "column", "root", "pot", "rune"]},
	{"name": "The Astral Citadel", "tag": "Divine fortress in the storm", "boss": "storm_archon", "elite": "seraph_knight",
		"enemies": ["astral_sentinel", "storm_wisp", "gilded_lancer"], "templates": ["pillars", "corridors", "ring"],
		"floor": Color(0.14, 0.15, 0.2), "floor_alt": Color(0.18, 0.19, 0.26), "line": Color(0.5, 0.5, 0.3), "wall": Color(0.28, 0.3, 0.38),
		"accent": Color(0.5, 0.7, 1.0), "tint": Color(0.9, 0.95, 1.0), "particle": Color(0.8, 0.9, 1.0), "gravity": 10.0,
		"hazard": {"name": "Charged plates", "dps": 8.0, "slow": 1.0, "color": Color(0.4, 0.6, 1.0)},
		"strike": {"name": "Lightning strikes", "interval": 6.0, "count": 3, "radius": 52.0, "dmg": 15.0, "delay": 1.0, "aim": 0.7},
		"props": ["column", "statue", "crystal", "banner", "brazier", "rune"]},
	{"name": "The Blackened Throne", "tag": "Corrupted divine palace", "boss": "god_king", "elite": "fallen_champion",
		"enemies": ["void_acolyte", "throne_guard", "shade_stalker"], "templates": ["side_walls", "ring", "pillars"],
		"floor": Color(0.06, 0.04, 0.07), "floor_alt": Color(0.1, 0.05, 0.09), "line": Color(0.5, 0.1, 0.2), "wall": Color(0.14, 0.1, 0.16),
		"accent": Color(1.0, 0.2, 0.3), "tint": Color(1.0, 0.85, 0.9), "particle": Color(0.8, 0.2, 0.5), "gravity": -8.0,
		"hazard": {"name": "Void rift", "dps": 12.0, "slow": 0.7, "color": Color(0.5, 0.1, 0.7)},
		"strike": {"name": "Void rifts", "interval": 5.5, "count": 3, "radius": 64.0, "dmg": 17.0, "delay": 1.1, "aim": 0.7},
		"props": ["column", "statue", "banner", "brazier", "candelabra", "rune"]},
]

## Room type weights for slots 2-4 (slot 1 is always combat, slot 5 always the boss).
const SLOT_POOLS: Array = [["combat"], ["combat", "combat", "traversal", "event"], ["elite", "combat", "elite"], ["reward", "event", "combat", "elite"], ["boss"]]

static func get_floor(i: int) -> Dictionary:
	return FLOORS[clampi(i, 0, FLOORS.size() - 1)] as Dictionary
