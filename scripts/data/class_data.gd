class_name ClassData
extends RefCounted
## The five who may go down. A class has twelve spells (SkillsData), items made for it, a body, and a way of its own; what he holds is an
## arm (WeaponsData), given by the weapon he wears, else his class's own.
## dps: what a second of his plain blows deals before items: the measure of his spells, the same with every arm. mods: what he is made of.
## bar: the four spells he begins with. He has no things then: those he wins.

const ORDER: Array[String] = ["knight", "hunter", "monk", "mage", "druid"]
const CLASSES: Dictionary = {
	"knight": {"name": "Knight", "title": "The Oathbound", "color": Color(1.0, 0.82, 0.42), "body": "hero", "arm": "sword", "dps": 71.0, "pace": 0.86,
		"mods": {"max_health": 0.2, "guard": 0.08, "move_speed": -0.08},
		"lore": "He swore to a god who did not listen, and kept the oath anyway.",
		"blurb": "Slow, heavy, hard to kill. A shield, a flail and hammers of light, a war horse and the law he speaks: he walks into the middle of them and stays there.",
		"bar": ["righteous_blow", "circling_bells", "heaven_fist", "oath_kept"]},
	"hunter": {"name": "Demon Hunter", "title": "The Last of the Watch", "color": Color(0.95, 0.3, 0.25), "body": "hunter", "arm": "bow", "dps": 60.0, "pace": 1.0,
		"mods": {"max_health": -0.08, "move_speed": 0.06, "crit": 0.05},
		"lore": "They burned her village and left her alive. That was the mistake.",
		"blurb": "Kills from afar: arrows by the dozen, knives, a beast at heel and a cloak of shadow. Fury pays for it, and comes back fast.",
		"bar": ["splinter_volley", "triple_shot", "night_companions", "thrown_knife"]},
	"monk": {"name": "Monk", "title": "The Open Hand", "color": Color(1.0, 0.72, 0.3), "body": "monk", "arm": "claws", "dps": 58.0, "pace": 1.0,
		"mods": {"move_speed": 0.05, "power_gain": 0.15, "lifesteal": 0.005},
		"lore": "She spent twenty years learning to be still. This is what it was for.",
		"blurb": "Fists, heels and breath: she kicks her way in, strikes faster than the eye, and the old masters of her temple fight at her side.",
		"bar": ["hundred_fists", "crane_kick", "spirit_host", "seven_gates"]},
	"mage": {"name": "Mage", "title": "The Burned Page", "color": Color(0.45, 0.65, 1.0), "body": "mage", "arm": "staff", "dps": 60.0, "pace": 1.0,
		"mods": {"max_health": -0.12, "skill_dmg": 0.12, "power_gain": 0.1},
		"lore": "Every spell he knows was struck out of the book it came from.",
		"blurb": "Fire, ice, thunder and the arcane, and a spirit of them that fights at his back. Fragile, and gone before the blow lands.",
		"bar": ["fireball", "ring_of_frost", "elemental", "spell_boost"]},
	"druid": {"name": "Druid", "title": "The Many-Shaped", "color": Color(0.5, 0.95, 0.5), "body": "druid", "arm": "trident", "dps": 62.0, "pace": 0.95,
		"mods": {"max_health": 0.1, "lifesteal": 0.004},
		"lore": "Four hearts beat in him. Only one of them was ever human.",
		"blurb": "Storm and stone answer him as a man; a blow of the bear or the wolf, and he is the beast. The pack comes with him.",
		"bar": ["cutting_gale", "crushing_paws", "rending_claws", "great_bear"]},
}
## What his spells are paid with. regen: so much a second by itself; blows: how much of it a plain blow brings, beside the others'.
const FUEL: Dictionary = {
	"": {"name": "Power", "col": Color(0.55, 0.75, 1.0), "regen": 5.0, "blows": 1.0},
	"hunter": {"name": "Fury", "col": Color(1.0, 0.36, 0.1), "regen": 8.0, "blows": 0.65},
	"druid": {"name": "Spirit", "col": Color(0.4, 0.95, 0.75), "regen": 5.0, "blows": 1.0},
	"knight": {"name": "Wrath", "col": Color(1.0, 0.78, 0.25), "regen": 5.0, "blows": 1.0}}
static var fuel: Dictionary = FUEL[""]      ## of the hero now played: what the cards and the bar call it
static func fuel_of(cls: String) -> Dictionary: return FUEL.get(cls, FUEL[""])

## What each may hold: a knight sword, hammer and shield; a hunter bow, crossbow and one knife; a monk claws, daggers and sword; a mage staff, orb and spell book; a druid trident, staff and claws.
## Whose a weapon without a set is, if LegendData.MADE_FOR does not say another. (gun, spear, axe: only in saves from before the classes.)
const ARMS: Dictionary = {"sword": "knight", "hammer": "knight", "shield": "knight", "bow": "hunter", "crossbow": "hunter", "knife": "hunter", "claws": "monk", "daggers": "monk", "staff": "mage", "orb": "mage", "book": "mage", "trident": "druid",
	"gun": "hunter", "spear": "druid", "axe": "druid"}

## The druid's shapes: how he strikes in them, and what they lend him (mods). body: whose; the rest as in WeaponsData, damage from the class's dps.
const FORMS: Dictionary = {
	"bear": {"name": "the bear", "body": "bear", "arm": "claws", "kind": "arc", "dps": 1.15, "cooldown": 0.62, "range": 118.0, "arc": 170.0, "windup": 0.15, "combo": [1.0, 1.1, 1.6], "mods": {"max_health": 0.1, "guard": 0.12}, "color": Color(0.85, 0.66, 0.42), "feel": {"shake": 7.0, "kb": 240.0}, "dash": {"mult": 1.5}, "quake": true},
	"wolf": {"name": "the wolf", "body": "wolf", "arm": "claws", "kind": "arc", "dps": 1.0, "cooldown": 0.17, "range": 88.0, "arc": 140.0, "windup": 0.03, "combo": [1.0, 1.1, 1.7], "step": 16.0, "mods": {"move_speed": 0.2, "lifesteal": 0.012}, "color": Color(0.7, 0.85, 1.0), "feel": {"shake": 2.5, "kb": 70.0}, "dash": {"mult": 1.8}},
	"stag": {"name": "the stag", "body": "stag", "arm": "none", "kind": "projectile", "dps": 0.95, "cooldown": 0.42, "speed": 1250.0, "pierce": 1, "count": 1, "spread": 0.0, "windup": 0.0, "look": "bolt", "mods": {"skill_dmg": 0.2, "power_gain": 0.3}, "color": Color(0.5, 1.0, 0.55), "feel": {"shake": 3.0, "kb": 90.0}, "dash": {"mult": 1.0, "extra_count": 2}},
}

static func get_def(id: String) -> Dictionary:
	return CLASSES.get(id, CLASSES.knight) as Dictionary
