class_name WeaponsData
extends RefCounted
## The arms: how a plain blow goes with each (data, not logic), whoever holds it. Kinds: arc, thrust, slam, projectile. Damage is only how one
## blow stands to the next: a second of blows is worth what the class says (ClassData.dps), whatever he holds (get_def).
## forms[0..7]: Common x2, Rare x2, Epic x2, Legendary x2. Claws/Whip names come from the
## reference boards; the other families use PLACEHOLDER form names (see ASSET_MANIFEST.md).

const ORDER: Array[String] = ["sword", "hammer", "shield", "bow", "crossbow", "knife", "claws", "daggers", "staff", "orb", "book", "trident"]
const TIER_COLORS: Array[Color] = [Color(0.85, 0.85, 0.9), Color(0.3, 0.6, 1.0), Color(0.7, 0.3, 1.0), Color(1.0, 0.75, 0.2)]

const WEAPONS: Dictionary = {
	"sword": {"name": "Oathbreaker", "family": "Sword", "lore": "Forged to hold a vow no god would keep. Every oath it breaks leaves the edge a little sharper.", "blurb": "Balanced blade. A barbarian's blade: spin, charge, break the ground, lose your temper.",
		"kind": "arc", "damage": 20.0, "cooldown": 0.32, "range": 95.0, "arc": 110.0, "windup": 0.09, "combo": [1.0, 1.1, 1.7], "color": Color(0.9, 0.9, 1.0), "unlock": 0, "feel": {"shake": 5.0, "kb": 170.0},
		"dash": {"mult": 1.5},
		"forms": ["Oathbreaker", "Ironbrand", "Frostbrand", "Sunblade", "Bloodedge", "Voidcleaver", "Dawnrender", "Apex Oath"]},
	"trident": {"name": "Fatepiercer", "family": "Trident", "lore": "It never misses what fate has already marked. Hold the charge and let destiny finish the thought.", "blurb": "Three points, and a long arm behind them.",
		"kind": "thrust", "damage": 23.0, "cooldown": 0.38, "range": 150.0, "width": 54.0, "windup": 0.1, "combo": [1.0, 1.1, 1.5], "color": Color(0.8, 0.9, 1.0), "unlock": 0,
		"finisher": {"range": 140.0, "arc": 200.0}, "feel": {"shake": 3.5, "kb": 130.0},
		"dash": {"mult": 1.4},
		"forms": ["Fatepiercer", "Ashpoint", "Tidefork", "Thornlance", "Stormreach", "Voidpike", "Sunlance", "Apex Fate"]},
	"hammer": {"name": "Worldender", "family": "Hammer", "lore": "Dropped once, it cracked the floor of the underworld. It has been waiting to do it again.", "blurb": "A crusader's hammer: ringing light, falling stars, and the weight that drags them in.",
		"kind": "slam", "damage": 46.0, "cooldown": 0.85, "range": 135.0, "offset": 105.0, "windup": 0.25, "combo": [1.0, 1.15, 1.6], "color": Color(1.0, 0.7, 0.4), "unlock": 150,
		"dash": {"mult": 1.3},
		"forms": ["Worldender", "Ironfall", "Glacial Maul", "Sunforge", "Bloodmaul", "Voidhammer", "Titan's Wrath", "Apex Quake"]},
	"bow": {"name": "Starpiercer", "family": "Bow", "lore": "Its string hums with starlight. Every arrow finds the gap in a god's armour.", "blurb": "A hunter's bow: volleys, a tumble out of reach, an iron eye, a sky full of arrows.",
		"kind": "projectile", "damage": 26.0, "cooldown": 0.5, "speed": 820.0, "pierce": 0, "count": 1, "spread": 0.0, "windup": 0.0, "recoil": 8.0, "color": Color(0.7, 0.9, 1.0), "unlock": 0, "feel": {"shake": 4.0, "kb": 150.0},
		"dash": {"mult": 1.0, "extra_count": 2},
		"forms": ["Starpiercer", "Yew Vow", "Frostbow", "Sunstring", "Bloodbow", "Voidbow", "Skyfall", "Apex Star"]},
	"crossbow": {"name": "Godslayer", "family": "Crossbow", "lore": "Made by mortals to kill what cannot die. Six bolts, one verdict.", "blurb": "A repeating crossbow: six bolts in the box, each through the first who stands in its way. X loads it again.",
		"kind": "projectile", "damage": 24.0, "cooldown": 0.2, "speed": 1500.0, "pierce": 1, "count": 1, "spread": 1.5, "windup": 0.0, "recoil": 6.0, "mag": 6, "reload": 1.0, "color": Color(1.0, 0.85, 0.4), "unlock": 300, "feel": {"shake": 3.0, "kb": 110.0},
		"dash": {"mult": 1.0, "reload": true},
		"forms": ["Godslayer", "Iron Vow", "Deadeye", "Sunforged", "Bloodletter", "Voidrepeater", "Executioner's Verdict", "Worldbreaker"]},
	"knife": {"name": "The Short Answer", "family": "Knife", "lore": "She carries one. She has never needed the second.", "blurb": "One blade, quick and close. The third blow goes deep.",
		"kind": "arc", "damage": 12.0, "cooldown": 0.22, "range": 80.0, "arc": 110.0, "windup": 0.04, "combo": [1.0, 1.0, 1.9], "step": 14.0, "color": Color(0.92, 0.3, 0.25), "unlock": 0, "feel": {"shake": 3.0, "kb": 60.0},
		"dash": {"mult": 2.0},
		"forms": ["The Short Answer", "Ironthorn", "Frostthorn", "Sunthorn", "Bloodthorn", "Voidthorn", "Worldthorn", "Apex Thorn"]},
	"shield": {"name": "The Closed Door", "family": "Shield", "lore": "It has been knocked on by worse than you.", "blurb": "It strikes with its rim and its boss, and throws back whatever it meets.",
		"kind": "arc", "damage": 26.0, "cooldown": 0.44, "range": 92.0, "arc": 150.0, "windup": 0.1, "combo": [1.0, 1.1, 1.6], "step": 12.0, "color": Color(1.0, 0.86, 0.5), "unlock": 0, "feel": {"shake": 6.0, "kb": 320.0},
		"dash": {"mult": 1.6},
		"forms": ["The Closed Door", "Ironwall", "Frostwall", "Sunwall", "Bloodwall", "Voidwall", "Worldwall", "Apex Wall"]},
	"book": {"name": "The Unread", "family": "Spell Book", "lore": "It opens by itself, at the page it wants you to see.", "blurb": "Letters of light that turn as they fly, and pass through the first they strike.",
		"kind": "projectile", "damage": 22.0, "cooldown": 0.38, "speed": 780.0, "pierce": 1, "count": 1, "spread": 0.0, "windup": 0.0, "recoil": 0.0, "look": "letter", "color": Color(1.0, 0.82, 0.4), "unlock": 0, "feel": {"shake": 2.5, "kb": 90.0},
		"dash": {"mult": 1.0, "extra_count": 2},
		"forms": ["The Unread", "Iron Page", "Frost Page", "Sun Page", "Blood Page", "Void Page", "World Page", "Apex Page"]},
	"daggers": {"name": "Soulreapers", "family": "Daggers", "lore": "Twin blades that drink the last breath of the unwary. Strike from behind and they sing.", "blurb": "An assassin's twin blades. Every fourth blow slips past the foe and into its back; thrown knives, a cloud of smoke, seven names.",
		"kind": "arc", "damage": 8.0, "cooldown": 0.17, "range": 62.0, "arc": 95.0, "arcs": [95.0, 80.0, 360.0, 110.0], "slip": 34.0, "windup": 0.03, "combo": [0.9, 1.0, 0.9, 1.8], "color": Color(0.92, 0.17, 0.2), "unlock": 200,
		"dash": {"mult": 2.2},
		"forms": ["Soulreapers", "Night Fangs", "Frostbites", "Sunshards", "Bloodthorns", "Voidslicers", "Reaper's Kiss", "Apex Reap"]},
	"claws": {"name": "Wildshaper", "family": "Elemental Claws", "lore": "Tear free of the flesh and the elements answer. Each swipe leaves fire in the air.", "blurb": "A witch doctor's claws: beasts of wind, a crown of locusts, wolves at your side. Every hit builds Frenzy: faster, tougher.",
		"kind": "arc", "damage": 8.0, "cooldown": 0.15, "range": 80.0, "arc": 140.0, "windup": 0.03, "combo": [1.0, 1.1, 1.8], "color": Color(0.92, 0.94, 1.0), "unlock": 250,
		"step": 16.0, "frenzy": {"max": 8, "speed": 0.06, "heal": 0.4, "guard": 0.025, "decay": 1.6}, "feel": {"shake": 2.5, "kb": 70.0},
		"dash": {"mult": 1.5},
		"forms": ["Wildshaper", "Beastfang", "Stormclaw", "Infernclaw", "Bloodwing", "Shadowclaw", "Dragonfang", "Apex Talon"]},
	"staff": {"name": "Ashwood", "family": "Staff", "lore": "It was a branch of the tree the first fire was stolen from.", "blurb": "Bolts of arcane light from its crystal.",
		"kind": "projectile", "damage": 26.0, "cooldown": 0.45, "speed": 950.0, "pierce": 0, "count": 1, "spread": 0.0, "windup": 0.0, "recoil": 0.0, "look": "orb", "color": Color(0.6, 0.45, 1.0), "unlock": 0, "feel": {"shake": 3.0, "kb": 120.0},
		"dash": {"mult": 1.0, "extra_count": 2},
		"forms": ["Ashwood", "Ironwood", "Frostwood", "Sunwood", "Bloodwood", "Voidwood", "Worldwood", "Apex Branch"]},
	"orb": {"name": "The Unblinking", "family": "Orb", "lore": "It does not shine. It looks.", "blurb": "Quick sparks from a stone that hangs in the air.",
		"kind": "projectile", "damage": 16.0, "cooldown": 0.28, "speed": 1050.0, "pierce": 0, "count": 1, "spread": 2.0, "windup": 0.0, "recoil": 0.0, "look": "orb", "color": Color(1.0, 0.62, 0.35), "unlock": 0, "feel": {"shake": 2.5, "kb": 80.0},
		"dash": {"mult": 1.0, "extra_count": 2},
		"forms": ["The Unblinking", "Iron Eye", "Frost Eye", "Sun Eye", "Blood Eye", "Void Eye", "World Eye", "Apex Eye"]},
}

## A mage's plain blows once he fights hand to hand: a blade of fire out of whatever he holds.
const BLADE: Dictionary = {"kind": "arc", "damage": 20.0, "cooldown": 0.3, "range": 150.0, "arc": 150.0, "windup": 0.08, "combo": [1.0, 1.1, 1.7], "step": 14.0, "color": Color(1.0, 0.5, 0.15), "feel": {"shake": 5.0, "kb": 110.0}, "dash": {"mult": 1.5}, "el": "fire", "hand": true}
static func hand_to_hand(d: Dictionary, cls: String) -> Dictionary:
	var out := {}
	for k in ["name", "family", "lore", "blurb", "forms", "unlock"]: if d.has(k): out[k] = d[k]
	out.merge(BLADE)
	var c := ClassData.get_def(cls)
	var combo: Array = BLADE.combo
	out["cooldown"] = (BLADE.cooldown as float) / (c.pace as float)
	out["damage"] = (c.dps as float) * (out.cooldown as float) * combo.size() / combo.reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	return out

## An arm in the hands of a class: its blows worth the class's second, at the class's pace. form: "" or one of the druid's shapes.
static func get_def(id: String, cls: String = "", form: String = "") -> Dictionary:
	var raw: Dictionary = WEAPONS.get(id, {}) if form == "" else ClassData.FORMS[form]
	if raw.is_empty() or cls == "": return raw
	var d := raw.duplicate()
	var c := ClassData.get_def(cls)
	d["cooldown"] = (d.cooldown as float) / (c.pace as float)
	d["windup"] = (d.windup as float) / (c.pace as float)
	var combo: Array = d.get("combo", [1.0])
	d["damage"] = (c.dps as float) * (d.cooldown as float) * combo.size() / combo.reduce(func(a: float, b: float) -> float: return a + b, 0.0) * ((d.get("dps", 1.0) as float) if form != "" else (1.7 if d.has("mag") else 1.0))      # a revolver stands empty nearly half the time
	return d
