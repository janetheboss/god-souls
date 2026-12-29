class_name AffixData
extends RefCounted
## The powers elites carry (and guardians). Each is telegraphed by EliteKit, which runs them.

## name, colour, seconds between uses (0 = passive), what it does (shown nowhere yet but here), who may not have it
const POWERS: Dictionary = {
	"molten": {"name": "Molten", "color": Color(1.0, 0.42, 0.1), "every": 0.7, "text": "leaves burning ground and bursts when slain"},
	"frozen": {"name": "Frozen", "color": Color(0.55, 0.85, 1.0), "every": 5.5, "text": "ice orbs that burst and chill", "holds": true},
	"vortex": {"name": "Vortex", "color": Color(0.7, 0.4, 1.0), "every": 6.5, "text": "drags you in", "holds": true},
	"jailer": {"name": "Jailer", "color": Color(0.85, 0.7, 0.35), "every": 7.5, "text": "chains the ground you stand on", "holds": true},
	"teleporter": {"name": "Blinking", "color": Color(0.85, 0.5, 1.0), "every": 5.0, "text": "vanishes and appears beside you", "no_boss": true},
	"shielding": {"name": "Shielding", "color": Color(0.6, 0.8, 1.0), "every": 8.0, "text": "for a moment nothing hurts it"},
	"vampiric": {"name": "Vampiric", "color": Color(0.9, 0.1, 0.25), "every": 0.0, "text": "drinks the wounds you take"},
	"swift": {"name": "Swift", "color": Color(1.0, 0.95, 0.5), "every": 0.0, "text": "moves and strikes faster"},
	"electrified": {"name": "Electrified", "color": Color(0.45, 0.75, 1.0), "every": 0.0, "text": "sparks fly when it is struck"},
	"mortar": {"name": "Mortar", "color": Color(1.0, 0.6, 0.25), "every": 4.0, "text": "lobs fire at those who keep away"},
	"blighted": {"name": "Blighted", "color": Color(0.6, 0.9, 0.2), "every": 6.0, "text": "poisons the ground under you"},
	"arcane": {"name": "Arcane", "color": Color(0.9, 0.45, 1.0), "every": 7.0, "text": "a sentry beside you whose ray sweeps round"},
	"thunder": {"name": "Thunderstorm", "color": Color(0.62, 0.8, 1.0), "every": 6.0, "text": "lightning falls on you, again and again, and stuns", "holds": true},
	"orbiter": {"name": "Orbiting", "color": Color(0.5, 0.72, 1.0), "every": 8.0, "text": "electric orbs circle where you stood"},
	"erupting": {"name": "Erupting", "color": Color(1.0, 0.4, 0.08), "every": 6.5, "text": "plumes of lava run along the ground"},
	"firechain": {"name": "Fire Chains", "color": Color(1.0, 0.5, 0.12), "every": 4.4, "text": "burning chains between it and its pack"},
	"walling": {"name": "Walling", "color": Color(0.72, 0.66, 0.6), "every": 7.5, "text": "raises a wall at your back", "holds": true},
	"pulsing": {"name": "Frost Pulse", "color": Color(0.6, 0.9, 1.0), "every": 7.0, "text": "a slow heart of ice follows you"},
	"toxic": {"name": "Toxic", "color": Color(0.55, 0.95, 0.25), "every": 6.0, "text": "four streams of poison"},
	"illusion": {"name": "Illusionist", "color": Color(0.8, 0.7, 1.0), "every": 11.0, "text": "false likenesses fight beside it", "no_boss": true},
	"thorned": {"name": "Thorned", "color": Color(0.85, 0.3, 0.3), "every": 8.0, "text": "for a moment what strikes it is struck back"},
	"unstoppable": {"name": "Unstoppable", "color": Color(0.85, 0.75, 0.5), "every": 0.0, "text": "nothing stuns, chills or moves it", "no_boss": true},
	"avenger": {"name": "Avenger", "color": Color(1.0, 0.2, 0.2), "every": 0.0, "text": "grows stronger for each of its pack that falls", "no_boss": true},
	"linked": {"name": "Life Bond", "color": Color(1.0, 0.35, 0.5), "every": 0.0, "text": "its whole pack shares each wound", "no_boss": true},
	"horde": {"name": "Horde", "color": Color(0.75, 0.68, 0.55), "every": 0.0, "text": "never comes with few", "no_boss": true},
	"hardened": {"name": "Giant's Blood", "color": Color(0.8, 0.22, 0.18), "every": 0.0, "text": "nearly twice the life", "no_boss": true},
	"hurling": {"name": "Hurling", "color": Color(0.95, 0.78, 0.5), "every": 0.0, "text": "its blows throw you back"},
	"dread": {"name": "Dread", "color": Color(0.55, 0.32, 0.8), "every": 0.0, "text": "its blows make you run from it", "holds": true},
	"hushing": {"name": "Arrow Ward", "color": Color(0.45, 0.92, 0.85), "every": 0.0, "text": "your shots crawl through the air around it", "no_boss": true},
	"doors": {"name": "Rift Doors", "color": Color(0.38, 0.6, 1.0), "every": 9.0, "text": "a door opens under you, and its other side is before its teeth", "holds": true},
	"ground": {"name": "Burning Ground", "color": Color(1.0, 0.36, 0.1), "every": 6.0, "text": "fire breaks out wherever you step"},
	"gravecall": {"name": "Grave Call", "color": Color(0.5, 0.88, 0.68), "every": 0.0, "text": "whoever of its pack falls gets up once more", "no_boss": true},
	"doom": {"name": "Doom", "color": Color(0.95, 0.12, 0.14), "every": 9.0, "text": "a mark follows you, and then it falls"},
}
const HOLDS := 2      ## of those that take his feet from him ("holds") one foe has at most so many: more would be no fight

## What a leader's guard has of its powers: those of the body. What lies on the ground is the leader's alone, or nobody could stand anywhere.
const GUARD: Array[String] = ["molten", "teleporter", "shielding", "vampiric", "swift", "electrified", "firechain", "thorned", "unstoppable", "hurling"]

## A leader has a name of its own.
const FIRST: Array = ["Grave", "Bone", "Rot", "Ash", "Gloom", "Thorn", "Dusk", "Cinder", "Hollow", "Marrow", "Night", "Iron", "Blood", "Frost", "Worm", "Soot", "Raven", "Pale", "Black", "Storm", "Ember", "Gall", "Salt", "Moss"]
const LAST: Array = ["maw", "hide", "claw", "tongue", "jaw", "eater", "hand", "heart", "brow", "walker", "shriek", "fang", "tooth", "gut", "spite", "wake", "caller", "horn", "binder", "crow", "fist", "skull", "thirst", "mourn"]
const TITLE: Array = ["the Unburied", "the Patient", "the Cruel", "the Drowned", "the Nameless", "of the Ninth Gate", "the Forsworn", "the Hungry", "the Unwept", "the Last to Kneel", "the Burned", "the Faithless", "the Twice Slain", "the Grinning",
	"the Long Dead", "of No Grave", "the Oathless", "the Quiet", "the Sleepless", "of the Cold Hearth"]
static func name_of(rng: RandomNumberGenerator) -> String:
	return "%s%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()], TITLE[rng.randi() % TITLE.size()]]

## n different powers from rng. who: "boss" leaves out those a boss may not have.
static func roll(rng: RandomNumberGenerator, n: int, who: String = "") -> Array[String]:
	var pool: Array[String] = []
	for k in POWERS:
		if who != "boss" or not (POWERS[k] as Dictionary).get("no_boss", false):
			pool.append(k as String)
	var out: Array[String] = []
	var held := 0
	while out.size() < n and not pool.is_empty():
		var i := rng.randi() % pool.size()
		var p := pool[i]
		pool.remove_at(i)
		if (POWERS[p] as Dictionary).get("holds", false):
			if held >= HOLDS: continue
			held += 1
		out.append(p)
	return out

static func names(powers: Array) -> String:
	return ", ".join(powers.map(func(p: String) -> String: return (POWERS[p] as Dictionary).name as String))
