class_name ClassData
extends RefCounted
## The five who may go down. A class has twelve spells (SkillsData), items made for it, a body, and a way of its own; what he holds is an
## arm (WeaponsData), given by the weapon he wears, else his class's own.
## dps: what a second of his plain blows deals before items: the measure of his spells, the same with every arm. mods: what he is made of.
## bar: the four spells he begins with. start: the three relics he is given, so that nobody goes down with nothing.

const ORDER: Array[String] = ["knight", "hunter", "monk", "mage", "druid"]
const CLASSES: Dictionary = {
	"knight": {"name": "Knight", "title": "The Oathbound", "color": Color(1.0, 0.82, 0.42), "body": "hero", "arm": "sword", "shield": true, "dps": 66.0, "pace": 0.86,
		"mods": {"max_health": 0.3, "guard": 0.12, "move_speed": -0.08},
		"lore": "He swore to a god who did not listen, and kept the oath anyway.",
		"blurb": "Slow, heavy, hard to kill. He walks into the middle of them, pulls the rest in, and rings bells of light.",
		"bar": ["circling_bells", "falling_star", "iron_vow", "day_of_stones"], "start": ["w_hammer_sucellus", "s_atlas", "r_tyr"]},
	"hunter": {"name": "Demon Hunter", "title": "The Last of the Watch", "color": Color(0.95, 0.3, 0.25), "body": "hunter", "arm": "bow", "dps": 60.0, "pace": 1.0,
		"mods": {"max_health": -0.08, "move_speed": 0.06, "crit": 0.05},
		"lore": "They burned her village. She has been collecting the debt ever since.",
		"blurb": "Kills from afar: arrows by the dozen, traps, powder, and iron eyes that watch her back.",
		"bar": ["splinter_volley", "tumble", "watcher", "arrow_storm"], "start": ["w_bow_odysseus", "m_arachne", "l_perseus"]},
	"monk": {"name": "Monk", "title": "The Open Hand", "color": Color(1.0, 0.72, 0.3), "body": "monk", "arm": "claws", "dps": 58.0, "pace": 1.0,
		"mods": {"move_speed": 0.05, "power_gain": 0.15, "lifesteal": 0.005},
		"lore": "He spent thirty years learning to be still. This is what it was for.",
		"blurb": "Fists, heels and breath: he kicks his way in, strikes faster than the eye, and the old masters of his temple fight at his side.",
		"bar": ["hundred_fists", "flying_kick", "spirit_host", "seven_gates"], "start": ["w_claws_sphinx", "l_league", "h_laurel"]},
	"mage": {"name": "Mage", "title": "The Burned Page", "color": Color(0.45, 0.65, 1.0), "body": "mage", "arm": "staff", "dps": 60.0, "pace": 1.0,
		"mods": {"max_health": -0.12, "skill_dmg": 0.12, "power_gain": 0.1},
		"lore": "Every spell he knows was struck out of the book it came from.",
		"blurb": "Fire, ice, thunder and the arcane, and a spirit of them that fights at his back. Fragile, and gone before the blow lands.",
		"bar": ["fireball", "thunderstep", "elemental", "spell_boost"], "start": ["w_staff_circe", "s_surt", "t_karna"]},
	"druid": {"name": "Druid", "title": "The Many-Shaped", "color": Color(0.5, 0.95, 0.5), "body": "druid", "arm": "axe", "dps": 62.0, "pace": 0.95,
		"mods": {"max_health": 0.15, "lifesteal": 0.004},
		"lore": "Four hearts beat in him. Only one of them was ever human.",
		"blurb": "Bear, wolf and stag: he changes his shape in the middle of a fight, and the storm, the stones and the pack come with him.",
		"bar": ["cutting_gale", "bear_shape", "great_hunt", "the_uprooting"], "start": ["w_axe_parashu", "s_veles", "l_talaria"]},
}
const ARMS: Dictionary = {"sword": "knight", "hammer": "knight", "bow": "hunter", "gun": "hunter", "claws": "monk", "daggers": "monk", "staff": "mage", "orb": "mage", "spear": "druid", "axe": "druid"}   ## whose a weapon without a set is

## The druid's shapes: how he strikes in them. body: whose; the rest as in WeaponsData, damage from the class's dps.
const FORMS: Dictionary = {
	"bear": {"name": "the bear", "body": "bear", "arm": "claws", "kind": "arc", "dps": 1.15, "cooldown": 0.62, "range": 118.0, "arc": 170.0, "windup": 0.15, "combo": [1.0, 1.1, 1.6], "color": Color(0.85, 0.66, 0.42), "feel": {"shake": 7.0, "kb": 240.0}, "dash": {"mult": 1.5}, "quake": true},
	"wolf": {"name": "the wolf", "body": "wolf", "arm": "claws", "kind": "arc", "dps": 1.0, "cooldown": 0.17, "range": 88.0, "arc": 140.0, "windup": 0.03, "combo": [1.0, 1.1, 1.7], "step": 16.0, "color": Color(0.7, 0.85, 1.0), "feel": {"shake": 2.5, "kb": 70.0}, "dash": {"mult": 1.8}},
	"stag": {"name": "the stag", "body": "stag", "arm": "none", "kind": "projectile", "dps": 0.95, "cooldown": 0.42, "speed": 1250.0, "pierce": 1, "count": 1, "spread": 0.0, "windup": 0.0, "look": "bolt", "color": Color(0.5, 1.0, 0.55), "feel": {"shake": 3.0, "kb": 90.0}, "dash": {"mult": 1.0, "extra_count": 2}},
}

static func get_def(id: String) -> Dictionary:
	return CLASSES.get(id, CLASSES.knight) as Dictionary
