class_name AffixData
extends RefCounted
## The powers elites carry (and bosses of enhanced rifts). Each is telegraphed by EliteKit, which runs them.

## name, colour, seconds between uses (0 = passive), what it does (shown nowhere yet but here), who may not have it
const POWERS: Dictionary = {
	"molten": {"name": "Molten", "color": Color(1.0, 0.42, 0.1), "every": 0.7, "text": "leaves burning ground and bursts when slain"},
	"frozen": {"name": "Frozen", "color": Color(0.55, 0.85, 1.0), "every": 5.5, "text": "ice orbs that burst and chill"},
	"vortex": {"name": "Vortex", "color": Color(0.7, 0.4, 1.0), "every": 6.5, "text": "drags you in"},
	"jailer": {"name": "Jailer", "color": Color(0.85, 0.7, 0.35), "every": 7.5, "text": "chains the ground you stand on"},
	"teleporter": {"name": "Blinking", "color": Color(0.85, 0.5, 1.0), "every": 5.0, "text": "vanishes and appears beside you", "no_boss": true},
	"shielding": {"name": "Shielding", "color": Color(0.6, 0.8, 1.0), "every": 8.0, "text": "for a moment nothing hurts it"},
	"vampiric": {"name": "Vampiric", "color": Color(0.9, 0.1, 0.25), "every": 0.0, "text": "drinks the wounds you take"},
	"swift": {"name": "Swift", "color": Color(1.0, 0.95, 0.5), "every": 0.0, "text": "moves and strikes faster"},
	"electrified": {"name": "Electrified", "color": Color(0.45, 0.75, 1.0), "every": 0.0, "text": "sparks fly when it is struck"},
	"mortar": {"name": "Mortar", "color": Color(1.0, 0.6, 0.25), "every": 4.0, "text": "lobs fire at those who keep away"},
	"blighted": {"name": "Blighted", "color": Color(0.6, 0.9, 0.2), "every": 6.0, "text": "poisons the ground under you"},
	"arcane": {"name": "Arcane", "color": Color(0.9, 0.45, 1.0), "every": 8.0, "text": "a turning wheel of bolts"},
	"thunder": {"name": "Thunderstorm", "color": Color(0.62, 0.8, 1.0), "every": 6.0, "text": "lightning falls on you, again and again, and stuns"},
	"orbiter": {"name": "Orbiting", "color": Color(0.5, 0.72, 1.0), "every": 8.0, "text": "electric orbs circle where you stood"},
	"erupting": {"name": "Erupting", "color": Color(1.0, 0.4, 0.08), "every": 6.5, "text": "plumes of lava run along the ground"},
	"firechain": {"name": "Fire Chains", "color": Color(1.0, 0.5, 0.12), "every": 5.0, "text": "burning chains between it and its pack"},
	"walling": {"name": "Walling", "color": Color(0.72, 0.66, 0.6), "every": 7.5, "text": "raises a wall at your back"},
	"pulsing": {"name": "Frost Pulse", "color": Color(0.6, 0.9, 1.0), "every": 7.0, "text": "a slow heart of ice follows you"},
	"toxic": {"name": "Toxic", "color": Color(0.55, 0.95, 0.25), "every": 6.0, "text": "four streams of poison"},
	"illusion": {"name": "Illusionist", "color": Color(0.8, 0.7, 1.0), "every": 11.0, "text": "false likenesses fight beside it", "no_boss": true},
	"thorned": {"name": "Thorned", "color": Color(0.85, 0.3, 0.3), "every": 8.0, "text": "for a moment what strikes it is struck back"},
	"unstoppable": {"name": "Unstoppable", "color": Color(0.85, 0.75, 0.5), "every": 0.0, "text": "nothing stuns, chills or moves it", "no_boss": true},
	"avenger": {"name": "Avenger", "color": Color(1.0, 0.2, 0.2), "every": 0.0, "text": "grows stronger for each of its pack that falls", "no_boss": true},
}

## n different powers from rng. who: "boss" leaves out those a boss may not have.
static func roll(rng: RandomNumberGenerator, n: int, who: String = "") -> Array[String]:
	var pool: Array[String] = []
	for k in POWERS:
		if who != "boss" or not (POWERS[k] as Dictionary).get("no_boss", false):
			pool.append(k as String)
	var out: Array[String] = []
	while out.size() < n and not pool.is_empty():
		var i := rng.randi() % pool.size()
		out.append(pool[i])
		pool.remove_at(i)
	return out

static func names(powers: Array) -> String:
	return ", ".join(powers.map(func(p: String) -> String: return (POWERS[p] as Dictionary).name as String))
