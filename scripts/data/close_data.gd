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
		"text": "No ball: a burning chain sweeps before you and sets alight whoever it strikes.",
		"runes": [
			{"name": "The Great Fireball", "r": 275.0, "arc": 210.0, "mult": 5.2, "cost": 24, "say": "a chain half as long again, that strikes half as hard again"},
			{"name": "Explosion", "mult": 3.2, "leaves": {"shape": "nova", "mult": 1.5, "coef": 0.2, "r": 165.0}, "say": "where the chain ends it blows up, and strikes everyone around once more"},
			{"name": "Three of Them", "times": 3, "mult": 1.7, "say": "three quick lashes, one after another"},
			{"name": "Ring of Fire", "r": 235.0, "arc": 360.0, "mult": 3.3, "say": "both chains go all the way round you"}]},
	"ice_teeth": {"id": "ice_teeth", "close": true, "tag": "strike", "el": "frost", "name": "Ice Lance", "shape": "cone", "cost": 20, "cd": 0.35, "mult": 6.4, "coef": 0.6, "times": 1, "gap": 0.12, "r": 215.0, "arc": 50.0, "step": 46.0, "look": "icespear", "sway": "chill", "heavy": true, "col": FROST, "move": "swing",
		"text": "The lance stays in your hand: you step in and drive it through everyone close before you.",
		"runes": [
			{"name": "Black Ice", "mult": 9.4, "say": "half again as much damage"},
			{"name": "Glacier Lance", "r": 300.0, "arc": 64.0, "mult": 6.0, "say": "a far longer and broader lance"},
			{"name": "Breaking Ice", "mult": 5.4, "leaves": {"shape": "nova", "mult": 2.6, "coef": 0.2, "r": 150.0}, "say": "it breaks in the first foe, and the splinters cut everyone around"},
			{"name": "Light Lance", "cost": 13, "say": "it costs a third less"}]},
	"leaping_light": {"id": "leaping_light", "close": true, "tag": "strike", "el": "storm", "name": "Chain Lightning", "shape": "cone", "cost": 18, "cd": 0.3, "mult": 2.7, "coef": 0.45, "times": 1, "gap": 0.1, "r": 190.0, "arc": 360.0, "look": "chains", "leaves": {"shape": "chain", "mult": 0.9, "coef": 0.15, "n": 3, "r": 200.0}, "col": THUNDER, "move": "swing",
		"text": "Both chains, full of lightning, whirl once about you, and it leaps on through three more.",
		"runes": [
			{"name": "Far Leaps", "leaves": {"shape": "chain", "mult": 1.0, "coef": 0.15, "n": 10, "r": 240.0}, "say": "it leaps on through ten"},
			{"name": "Ball Lightning", "shape": "orbit", "n": 3, "r": 125.0, "dur": 6.0, "tick": 0.3, "mult": 0.95, "coef": 0.12, "cost": 26, "cd": 3.0, "say": "three balls of lightning on your chains circle you for 6 s and strike whoever is near"},
			{"name": "Forked", "times": 3, "mult": 1.35, "leaves": {"shape": "chain", "mult": 0.5, "coef": 0.1, "n": 3, "r": 200.0}, "say": "three whirls, one after another"},
			{"name": "The Open Current", "shape": "whirl", "r": 180.0, "dur": 0.55, "tick": 0.11, "mult": 0.95, "coef": 0.15, "sway": "stun", "say": "the chains go on whirling as long as you hold it, and stun"}]},
	"unmaking_ray": {"id": "unmaking_ray", "close": true, "tag": "strike", "el": "arcane", "name": "Arcane Ray", "shape": "ray", "n": 1, "spread": 0.0, "cost": 22, "cd": 0.4, "mult": 1.35, "coef": 0.2, "w": 92.0, "len": 235.0, "dur": 0.65, "tick": 0.11, "col": ARCANE, "move": "swing",
		"text": "The ray becomes a blade of arcane light in your hand. Hold it, and turn.",
		"runes": [
			{"name": "Three Rays", "n": 3, "spread": 70.0, "mult": 0.62, "say": "three blades"},
			{"name": "Arcane Bolts", "shape": "strikes", "n": 7, "r": 270.0, "hit_r": 95.0, "free": true, "mult": 1.7, "coef": 0.3, "say": "seven blows of arcane light, each on somebody near you"},
			{"name": "Black Star", "shape": "pull", "r": 330.0, "look": "chains", "mult": 7.0, "cost": 30, "cd": 1.2, "say": "a small star in your fist: it drags everyone near to you and bursts"},
			{"name": "The Wide Ray", "w": 185.0, "mult": 1.45, "cost": 30, "say": "a blade twice as broad"}]},
	"ring_of_frost": {"id": "ring_of_frost", "close": true, "tag": "power", "el": "frost", "name": "Frost Nova", "shape": "pull", "cost": 12, "cd": 7.0, "mult": 10.0, "r": 330.0, "look": "chains", "sway": "chill", "col": FROST, "move": "swing",
		"text": "Chains of ice catch everyone around you and drag them in; then the cold breaks out of you.",
		"runes": [
			{"name": "Great Nova", "r": 460.0, "say": "the chains reach far wider"},
			{"name": "Quick Frost", "cd": 3.2, "say": "ready again in less than half the time"},
			{"name": "Frozen Solid", "sway": "stun", "mult": 11.0, "say": "it freezes them where they stand: they are stunned instead of slowed"},
			{"name": "Bitter Cold", "sway": "chill weak", "say": "and for 4 s they are weak: they deal a third less damage and take a fifth more"}]},
	"thunderstep": {"id": "thunderstep", "close": true, "tag": "move", "el": "arcane", "name": "Teleport", "shape": "rush", "cost": 10, "cd": 3.0, "mult": 3.4, "dist": 360.0, "w": 120.0, "look": "hook", "col": ARCANE, "move": "swing",
		"text": "You throw a chain at the first foe that way, and it pulls you to it.",
		"runes": [
			{"name": "Frost Dash", "el": "frost", "col": FROST, "leaves": {"shape": "nova", "mult": 3.4, "r": 190.0, "kb": 0.0, "sway": "chill"}, "say": "and where you land a frost nova slows everyone"},
			{"name": "Thunder Dash", "el": "storm", "col": THUNDER, "leaves": {"shape": "nova", "mult": 3.4, "r": 190.0, "kb": 0.0, "sway": "stun"}, "say": "and where you land a burst of lightning stuns everyone"},
			{"name": "Twice", "charges": 2, "say": "two throws, one after the other"},
			{"name": "Burning Farewell", "el": "fire", "sway": "burn", "col": FIRE, "trail": {"shape": "field", "mult": 0.3, "coef": 0.08, "r": 80.0, "dur": 5.0, "tick": 0.5}, "say": "the way you came burns on"}]},
	"thunder_strike": {"id": "thunder_strike", "close": true, "tag": "power", "el": "storm", "name": "Thunder Strike", "shape": "cone", "cost": 22, "cd": 2.5, "mult": 9.5, "coef": 0.8, "heavy": true, "times": 1, "gap": 0.11, "r": 180.0, "arc": 110.0, "step": 30.0, "look": "thunderfist", "sway": "stun", "col": THUNDER, "move": "swing",
		"text": "Your fist comes down on those before you, and the lightning with it. It stuns.",
		"runes": [
			{"name": "Thunderstorm", "times": 9, "arc": 170.0, "mult": 1.7, "coef": 0.25, "say": "nine blows, one after another"},
			{"name": "It Leaps On", "leaves": {"shape": "chain", "mult": 2.6, "n": 6, "r": 260.0, "coef": 0.3}, "say": "from where it strikes it leaps on through six more foes"},
			{"name": "The Hammer of Heaven", "shape": "nova", "wait": 0.45, "r": 250.0, "kb": 0.0, "look": "charge", "mult": 16.5, "cd": 5.0, "say": "a moment later both fists at once, and everyone around you is struck"},
			{"name": "The Cloud over You", "shape": "rain", "round": true, "hunts": true, "n": 14, "r": 230.0, "dur": 7.0, "hit_r": 70.0, "mult": 1.7, "coef": 0.25, "cd": 8.0, "look": "sky", "say": "a storm goes with you for 7 s and strikes whoever is near"}]},
	"falling_sun": {"id": "falling_sun", "close": true, "tag": "power", "el": "fire", "name": "Meteor", "shape": "leap", "cost": 30, "cd": 8.0, "mult": 19.0, "heavy": true, "dist": 340.0, "r": 200.0, "air": 0.42, "look": "meteor", "sway": "burn", "col": FIRE, "move": "swing",
		"text": "You leap, burning, and are the meteor yourself.",
		"runes": [
			{"name": "Meteor Shower", "mult": 11.0, "leaves": {"shape": "rain", "n": 8, "r": 190.0, "dur": 1.6, "hit_r": 105.0, "mult": 3.6, "coef": 0.35}, "say": "eight smaller ones come down around you after you have landed"},
			{"name": "Molten Ground", "leaves": {"shape": "field", "mult": 0.7, "coef": 0.08, "r": 190.0, "dur": 7.0, "tick": 0.5}, "say": "the floor you land on burns for 7 s"},
			{"name": "The Rolling Meteor", "shape": "whirl", "r": 185.0, "dur": 2.6, "tick": 0.3, "mult": 4.2, "coef": 0.2, "pull": 120.0, "look": "chains", "say": "no leap: for 2.6 s you turn like a burning wheel, dragging them in"},
			{"name": "Two Meteors", "charges": 2, "mult": 16.5, "say": "two leaps, whenever you like"}]},
	"magic_circle": {"id": "magic_circle", "close": true, "tag": "power", "el": "arcane", "name": "Magic Circle", "shape": "field", "cost": 20, "cd": 10.0, "mult": 0.3, "coef": 0.08, "r": 175.0, "dur": 9.0, "tick": 0.5, "round": true, "shelter": {"skill_dmg": 0.4}, "look": "circle", "col": Color(0.85, 0.88, 1.0), "move": "swing",
		"text": "The circle goes where you go. As long as it burns your spells deal 40% more damage.",
		"runes": [
			{"name": "Circle of Ice", "el": "frost", "sway": "chill", "shelter": {"skill_dmg": 0.1, "el_frost": 0.7}, "col": FROST, "say": "in it your ice deals 70% more damage, everything else 10%"},
			{"name": "Circle of Fire", "el": "fire", "sway": "burn", "shelter": {"skill_dmg": 0.1, "el_fire": 0.7}, "col": FIRE, "say": "in it your fire deals 70% more damage, everything else 10%"},
			{"name": "Circle of Thunder", "el": "storm", "shelter": {"skill_dmg": 0.1, "el_storm": 0.7}, "mult": 0.4, "col": THUNDER, "say": "in it your thunder deals 70% more damage, everything else 10%"},
			{"name": "Arcane Circle", "shelter": {"skill_dmg": 0.1, "el_arcane": 0.7}, "mult": 0.35, "col": ARCANE, "say": "in it your arcane spells deal 70% more damage, everything else 10%"}]},
}

## What an item changes about the spell as it flies, and what that is with a chain: more balls are more lashes, a bigger lance a longer one.
const INSTEAD: Dictionary = {"n": "times", "size": "r", "hit_r": "r", "r": "w"}

## The spell as he strikes it hand to hand; one that has no such form as it is.
static func of(s: Dictionary) -> Dictionary: return SPELLS.get(s.get("id", ""), s) as Dictionary
