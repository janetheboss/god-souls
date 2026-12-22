class_name WeaponsData
extends RefCounted
## All weapon tuning lives here (data, not logic). Kinds: arc, thrust, slam, projectile.
## forms[0..7]: Common x2, Rare x2, Epic x2, Legendary x2. Gun/Claws/Whip names come from the
## reference boards; the other families use PLACEHOLDER form names (see ASSET_MANIFEST.md).

const ORDER: Array[String] = ["sword", "spear", "hammer", "bow", "gun", "daggers", "claws"]
const TIER_COLORS: Array[Color] = [Color(0.85, 0.85, 0.9), Color(0.3, 0.6, 1.0), Color(0.7, 0.3, 1.0), Color(1.0, 0.75, 0.2)]

const WEAPONS: Dictionary = {
	"sword": {"name": "Oathbreaker", "family": "Sword", "lore": "Forged to hold a vow no god would keep. Every oath it breaks leaves the edge a little sharper.", "blurb": "Balanced blade. 3-hit combo, spin special.",
		"kind": "arc", "damage": 20.0, "cooldown": 0.32, "range": 95.0, "arc": 110.0, "windup": 0.06, "combo": [1.0, 1.1, 1.7], "color": Color(0.9, 0.9, 1.0), "unlock": 0, "feel": {"shake": 5.0, "stop": 0.045, "kb": 170.0},
		"special": {"type": "spin", "mult": 1.5, "cooldown": 1.4, "range": 115.0, "charge": 0.0},
		"dash": {"mult": 1.5},
		"forms": ["Oathbreaker", "Ironbrand", "Frostbrand", "Sunblade", "Bloodedge", "Voidcleaver", "Dawnrender", "Apex Oath"]},
	"spear": {"name": "Fatepiercer", "family": "Spear", "lore": "It never misses what fate has already marked. Hold the charge and let destiny finish the thought.", "blurb": "Long spear, mid range. Two thrusts, then a wide sweep. Hold special for a piercing charge.",
		"kind": "thrust", "damage": 23.0, "cooldown": 0.38, "range": 150.0, "width": 38.0, "windup": 0.08, "combo": [1.0, 1.1, 1.5], "color": Color(0.8, 0.9, 1.0), "unlock": 0,
		"finisher": {"range": 140.0, "arc": 200.0}, "feel": {"shake": 3.5, "stop": 0.035, "kb": 130.0},
		"special": {"type": "charge_thrust", "mult": 2.6, "cooldown": 1.2, "range": 250.0, "charge": 0.7},
		"dash": {"mult": 1.4},
		"forms": ["Fatepiercer", "Ashpoint", "Tidespear", "Thornlance", "Stormreach", "Voidpike", "Sunlance", "Apex Fate"]},
	"hammer": {"name": "Worldender", "family": "Hammer", "lore": "Dropped once, it cracked the floor of the underworld. It has been waiting to do it again.", "blurb": "Slow, heavy 3-hit combo ending in a leaping quake. Special: ground shockwave.",
		"kind": "slam", "damage": 46.0, "cooldown": 0.85, "range": 135.0, "offset": 105.0, "windup": 0.25, "combo": [1.0, 1.15, 1.6], "color": Color(1.0, 0.7, 0.4), "unlock": 150,
		"special": {"type": "shockwave", "mult": 0.9, "cooldown": 2.6, "radius": 320.0, "charge": 0.0, "knockback": 420.0},
		"dash": {"mult": 1.3},
		"forms": ["Worldender", "Ironfall", "Glacial Maul", "Sunforge", "Bloodmaul", "Voidhammer", "Titan's Wrath", "Apex Quake"]},
	"bow": {"name": "Starpiercer", "family": "Bow", "lore": "Its string hums with starlight. Every arrow finds the gap in a god's armour.", "blurb": "Precision arrows. Hold special to charge a piercing shot.",
		"kind": "projectile", "damage": 26.0, "cooldown": 0.5, "speed": 820.0, "pierce": 0, "count": 1, "spread": 0.0, "windup": 0.0, "recoil": 8.0, "color": Color(0.7, 0.9, 1.0), "unlock": 0, "feel": {"shake": 4.0, "stop": 0.04, "kb": 150.0},
		"special": {"type": "charge_shot", "mult": 3.2, "cooldown": 0.8, "speed": 1150.0, "pierce": 3, "charge": 0.9},
		"dash": {"mult": 1.0, "extra_count": 2},
		"forms": ["Starpiercer", "Yew Vow", "Frostbow", "Sunstring", "Bloodbow", "Voidbow", "Skyfall", "Apex Star"]},
	"gun": {"name": "Godslayer", "family": "Gun", "lore": "A mortal weapon made to kill what cannot die. Six chambers, one verdict.", "blurb": "Six-shot revolver: heavy single shots, reload with R. Special: fan the hammer, emptying the cylinder.",
		"kind": "projectile", "damage": 24.0, "cooldown": 0.2, "speed": 1400.0, "pierce": 0, "count": 1, "spread": 1.5, "windup": 0.0, "recoil": 10.0, "mag": 6, "reload": 1.0, "color": Color(1.0, 0.85, 0.4), "unlock": 300, "feel": {"shake": 3.0, "stop": 0.03, "kb": 110.0},
		"special": {"type": "fan", "mult": 0.85, "cooldown": 0.6, "interval": 0.07, "spread": 9.0, "charge": 0.0},
		"dash": {"mult": 1.0, "reload": true},
		"forms": ["Godslayer", "Iron Vow", "Deadeye", "Sunforged", "Bloodletter", "Voidrepeater", "Executioner's Verdict", "Worldbreaker"]},
	"daggers": {"name": "Soulreapers", "family": "Daggers", "lore": "Twin blades that drink the last breath of the unwary. Strike from behind and they sing.", "blurb": "Fast 3-hit slashes. Dash attacks and hits from behind do heavy damage. Special: flurry.",
		"kind": "arc", "damage": 9.0, "cooldown": 0.17, "range": 62.0, "arc": 95.0, "windup": 0.03, "combo": [1.0, 1.1, 1.8], "color": Color(0.7, 1.0, 0.8), "unlock": 200,
		"special": {"type": "flurry", "mult": 0.8, "cooldown": 1.5, "hits": 4, "range": 75.0, "charge": 0.0},
		"dash": {"mult": 2.2},
		"forms": ["Soulreapers", "Night Fangs", "Frostbites", "Sunshards", "Bloodthorns", "Voidslicers", "Reaper's Kiss", "Apex Reap"]},
	"claws": {"name": "Wildshaper", "family": "Elemental Claws", "lore": "Tear free of the flesh and the elements answer. Each swipe leaves fire in the air.", "blurb": "Feral berserker claws: relentless slashes that drive you forward. Every hit builds Frenzy (faster slashes, wounds close). Special: pounce and shred.",
		"kind": "arc", "damage": 12.0, "cooldown": 0.15, "range": 80.0, "arc": 140.0, "windup": 0.03, "combo": [1.0, 1.1, 1.8], "color": Color(0.92, 0.94, 1.0), "unlock": 250,
		"step": 16.0, "frenzy": {"max": 8, "speed": 0.06, "heal": 0.4, "decay": 1.6}, "feel": {"shake": 2.5, "stop": 0.035, "kb": 70.0},
		"special": {"type": "pounce", "mult": 0.75, "cooldown": 2.0, "lunge": 110.0, "seek": 340.0, "range": 90.0, "hits": 6, "charge": 0.0},
		"dash": {"mult": 1.5},
		"forms": ["Wildshaper", "Beastfang", "Stormclaw", "Infernclaw", "Bloodwing", "Shadowclaw", "Dragonfang", "Apex Talon"]},
}

static func get_def(id: String) -> Dictionary:
	return WEAPONS.get(id, {}) as Dictionary
