class_name CloseData
extends RefCounted
## The mage's spells as the battle mage strikes them (the Phoenix Ledger, "close" in LegendData): two chains instead of what flies, at arm's length. Whole spells, written
## like those in SkillsData, under the same ids, with the same four enhancements by name: each still makes something else of it. What is not here he has as ever
## (Elemental, Spell Boost, Frost Armor are at his side or upon him anyway).

const FIRE := SkillsData.FIRE
const FROST := SkillsData.FROST
const THUNDER := SkillsData.THUNDER
const ARCANE := SkillsData.ARCANE

const SPELLS: Dictionary = {
	"fireball": {"id": "fireball", "close": true, "tag": "strike", "el": "fire", "name": "Fireball", "shape": "cone", "cost": 20, "cd": 0.35, "mult": 3.6, "coef": 0.5, "times": 1, "gap": 0.1, "r": 205.0, "arc": 160.0, "look": "chains", "sway": "burn", "heavy": true, "col": FIRE, "move": "swing",
		"runes": [
			{"name": "The Great Fireball", "r": 275.0, "arc": 210.0, "mult": 5.2, "cost": 24},
			{"name": "Explosion", "mult": 3.2, "leaves": {"shape": "nova", "mult": 1.5, "coef": 0.2, "r": 165.0}},
			{"name": "Three of Them", "times": 3, "mult": 1.7},
			{"name": "Ring of Fire", "r": 235.0, "arc": 360.0, "mult": 3.3}]},
	"ice_teeth": {"id": "ice_teeth", "close": true, "tag": "strike", "el": "frost", "name": "Ice Lance", "shape": "cone", "cost": 20, "cd": 0.35, "mult": 6.4, "coef": 0.6, "times": 1, "gap": 0.12, "r": 215.0, "arc": 50.0, "step": 46.0, "look": "icespear", "sway": "chill", "heavy": true, "col": FROST, "move": "swing",
		"runes": [
			{"name": "Black Ice", "mult": 9.4},
			{"name": "Glacier Lance", "r": 300.0, "arc": 64.0, "mult": 6.0},
			{"name": "Breaking Ice", "mult": 5.4, "leaves": {"shape": "nova", "mult": 2.6, "coef": 0.2, "r": 150.0}},
			{"name": "Light Lance", "cost": 13}]},
	"leaping_light": {"id": "leaping_light", "close": true, "tag": "strike", "el": "storm", "name": "Chain Lightning", "shape": "cone", "cost": 18, "cd": 0.3, "mult": 2.7, "coef": 0.45, "times": 1, "gap": 0.1, "r": 190.0, "arc": 360.0, "look": "chains", "leaves": {"shape": "chain", "mult": 0.9, "coef": 0.15, "n": 3, "r": 200.0}, "col": THUNDER, "move": "swing",
		"runes": [
			{"name": "Far Leaps", "leaves": {"shape": "chain", "mult": 1.0, "coef": 0.15, "n": 10, "r": 240.0}},
			{"name": "Ball Lightning", "shape": "orbit", "n": 3, "r": 125.0, "dur": 6.0, "tick": 0.3, "mult": 0.95, "coef": 0.12, "cost": 26, "cd": 3.0},
			{"name": "Forked", "times": 3, "mult": 1.35, "leaves": {"shape": "chain", "mult": 0.5, "coef": 0.1, "n": 3, "r": 200.0}},
			{"name": "The Open Current", "shape": "whirl", "r": 180.0, "dur": 0.55, "tick": 0.11, "mult": 0.95, "coef": 0.15, "sway": "stun"}]},
	"unmaking_ray": {"id": "unmaking_ray", "close": true, "tag": "strike", "el": "arcane", "name": "Arcane Ray", "shape": "ray", "n": 1, "spread": 0.0, "cost": 22, "cd": 0.4, "mult": 1.35, "coef": 0.2, "w": 92.0, "len": 235.0, "dur": 0.65, "tick": 0.11, "col": ARCANE, "move": "swing",
		"runes": [
			{"name": "Three Rays", "n": 3, "spread": 70.0, "mult": 0.62},
			{"name": "Arcane Bolts", "shape": "strikes", "n": 7, "r": 270.0, "hit_r": 95.0, "free": true, "mult": 1.7, "coef": 0.3},
			{"name": "Black Star", "shape": "pull", "r": 330.0, "look": "chains", "mult": 7.0, "cost": 30, "cd": 1.2},
			{"name": "The Wide Ray", "w": 185.0, "mult": 1.45, "cost": 30}]},
	"ring_of_frost": {"id": "ring_of_frost", "close": true, "tag": "power", "el": "frost", "name": "Frost Nova", "shape": "pull", "cost": 12, "cd": 7.0, "mult": 10.0, "r": 330.0, "look": "chains", "sway": "chill", "col": FROST, "move": "swing",
		"runes": [
			{"name": "Great Nova", "r": 460.0},
			{"name": "Quick Frost", "cd": 3.2},
			{"name": "Frozen Solid", "sway": "stun", "mult": 11.0},
			{"name": "Bitter Cold", "sway": "chill weak"}]},
	"thunderstep": {"id": "thunderstep", "close": true, "tag": "move", "el": "arcane", "name": "Teleport", "shape": "rush", "cost": 10, "cd": 3.0, "mult": 3.4, "dist": 360.0, "w": 120.0, "look": "hook", "col": ARCANE, "move": "swing",
		"runes": [
			{"name": "Frost Dash", "el": "frost", "col": FROST, "leaves": {"shape": "nova", "mult": 3.4, "r": 190.0, "kb": 0.0, "sway": "chill"}},
			{"name": "Thunder Dash", "el": "storm", "col": THUNDER, "leaves": {"shape": "nova", "mult": 3.4, "r": 190.0, "kb": 0.0, "sway": "stun"}},
			{"name": "Twice", "charges": 2},
			{"name": "Burning Farewell", "el": "fire", "sway": "burn", "col": FIRE, "trail": {"shape": "field", "mult": 0.3, "coef": 0.08, "r": 80.0, "dur": 5.0, "tick": 0.5}}]},
	"thunder_strike": {"id": "thunder_strike", "close": true, "tag": "power", "el": "storm", "name": "Thunder Strike", "shape": "cone", "cost": 22, "cd": 2.5, "mult": 9.5, "coef": 0.8, "heavy": true, "times": 1, "gap": 0.11, "r": 180.0, "arc": 110.0, "step": 30.0, "look": "thunderfist", "sway": "stun", "col": THUNDER, "move": "swing",
		"runes": [
			{"name": "Thunderstorm", "times": 9, "arc": 170.0, "mult": 1.7, "coef": 0.25},
			{"name": "It Leaps On", "leaves": {"shape": "chain", "mult": 2.6, "n": 6, "r": 260.0, "coef": 0.3}},
			{"name": "The Hammer of Heaven", "shape": "nova", "wait": 0.45, "r": 250.0, "kb": 0.0, "look": "charge", "mult": 16.5, "cd": 5.0},
			{"name": "The Cloud over You", "shape": "rain", "round": true, "hunts": true, "n": 14, "r": 230.0, "dur": 7.0, "hit_r": 70.0, "mult": 1.7, "coef": 0.25, "cd": 8.0, "look": "sky"}]},
	"falling_sun": {"id": "falling_sun", "close": true, "tag": "power", "el": "fire", "name": "Meteor", "shape": "leap", "cost": 30, "cd": 8.0, "mult": 19.0, "heavy": true, "dist": 340.0, "r": 200.0, "air": 0.42, "look": "meteor", "sway": "burn", "col": FIRE, "move": "swing",
		"runes": [
			{"name": "Meteor Shower", "mult": 11.0, "leaves": {"shape": "rain", "n": 8, "r": 190.0, "dur": 1.6, "hit_r": 105.0, "mult": 3.6, "coef": 0.35}},
			{"name": "Molten Ground", "leaves": {"shape": "field", "mult": 0.7, "coef": 0.08, "r": 190.0, "dur": 7.0, "tick": 0.5}},
			{"name": "The Rolling Meteor", "shape": "whirl", "r": 185.0, "dur": 2.6, "tick": 0.3, "mult": 4.2, "coef": 0.2, "pull": 120.0, "look": "chains"},
			{"name": "Two Meteors", "charges": 2, "mult": 16.5}]},
	"magic_circle": {"id": "magic_circle", "close": true, "tag": "power", "el": "arcane", "name": "Magic Circle", "shape": "field", "cost": 20, "cd": 10.0, "mult": 0.3, "coef": 0.08, "r": 175.0, "dur": 9.0, "tick": 0.5, "round": true, "shelter": {"skill_dmg": 0.4}, "look": "circle", "col": Color(0.85, 0.88, 1.0), "move": "swing",
		"runes": [
			{"name": "Circle of Ice", "el": "frost", "sway": "chill", "shelter": {"skill_dmg": 0.1, "el_frost": 0.7}, "col": FROST},
			{"name": "Circle of Fire", "el": "fire", "sway": "burn", "shelter": {"skill_dmg": 0.1, "el_fire": 0.7}, "col": FIRE},
			{"name": "Circle of Thunder", "el": "storm", "shelter": {"skill_dmg": 0.1, "el_storm": 0.7}, "mult": 0.4, "col": THUNDER},
			{"name": "Arcane Circle", "shelter": {"skill_dmg": 0.1, "el_arcane": 0.7}, "mult": 0.35, "col": ARCANE}]},
}

## What an item changes about the spell as it flies, and what that is with a chain: more balls are more lashes, a bigger lance a longer one.
const INSTEAD: Dictionary = {"n": "times", "size": "r", "hit_r": "r", "r": "w"}

## The spell as he strikes it hand to hand; one that has no such form as it is.
static func of(s: Dictionary) -> Dictionary: return SPELLS.get(s.get("id", ""), s) as Dictionary
