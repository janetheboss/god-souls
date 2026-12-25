class_name SkillsData
extends RefCounted
## Twelve spells for each class, his from the start; any four lie on Q W E R. SkillRunner plays them from a few shapes.
## tag: strike (cheap, again and again), move, power (every few seconds), guard, summon, great (rare and huge): what items speak of.
## mult: damage of one hit in SECONDS OF PLAIN BLOWS, so every class is measured alike. cost: Power. cd: seconds.
## coef: how much one hit counts for things that happen "on hit" (1 for a great blow, little for a tick). heavy: counts as a heavy attack.
## sway: what a hit leaves (burn, chill, poison, plague, stun, doom, weak, brand; more than one with a space between). move: the painted attack he does. runes: four enhancements, bought at the
## altar, one in use (merged over the spell, so it may even give it another shape), and what each says. Which keys a shape reads: READS (tests hold every enhancement and item to it).
## charges: how many casts can wait. gift, gift_s: stats he has for so many seconds after it. aura: stats he has while it lies on the bar. grace: seconds nothing hurts him.
## also / leaves: another shape that comes with it / where it ends, with its own mult.

const BAR := 4
const RUNES := 4

const FIRE := Color(1.0, 0.45, 0.12)
const FROST := Color(0.55, 0.85, 1.0)
const STORM := Color(0.5, 0.7, 1.0)
const BLOOD := Color(0.95, 0.12, 0.16)
const SHADE := Color(0.65, 0.35, 1.0)
const HOLY := Color(1.0, 0.86, 0.45)
const STONE := Color(0.85, 0.66, 0.42)
const VENOM := Color(0.5, 0.9, 0.2)
const STEEL := Color(0.9, 0.93, 1.0)
const LEAF := Color(0.45, 0.95, 0.5)
const AIR := Color(0.75, 0.93, 0.98)
const THUNDER := Color(1.0, 0.9, 0.35)
const ARCANE := Color(0.56, 0.36, 1.0)      ## a colder violet than the elites' "arcane", or he could not tell their bolts from his

## The four elements, in the order the Mantle of Empedocles turns through them. Every blow is of one: the spells' and procs' "el",
## and what plain blows with each arm are. Burning is fire, poison and helpers are shadow. The mage's fourth is the arcane, and what would be
## shadow with others (a poison, an item's void) is arcane with him: KIN.
const ELEMENTS: Array[String] = ["fire", "frost", "storm", "shadow"]
const MAGIC: Array[String] = ["fire", "frost", "storm", "arcane"]
const KIN: Dictionary = {"shadow": "arcane"}
const EL_COL: Dictionary = {"fire": FIRE, "frost": FROST, "storm": THUNDER, "shadow": SHADE, "arcane": ARCANE}
static func elements(cls: String) -> Array[String]: return MAGIC if cls == "mage" else ELEMENTS
const PLAIN_EL: Dictionary = {"sword": "frost", "spear": "shadow", "hammer": "frost", "bow": "storm", "gun": "fire", "daggers": "shadow", "claws": "fire", "staff": "arcane", "orb": "fire", "axe": "frost"}
const TAG_SAY: Dictionary = {"strike": "strike", "move": "movement spell", "power": "power spell", "guard": "guard spell", "summon": "summoning spell", "great": "great spell"}

const ALL_READ: Array[String] = ["mult", "cost", "cd", "coef", "sway", "el", "col", "heavy", "name", "say", "tag", "shape", "charges", "gift", "gift_s", "aura", "grace", "also", "brand"]
const READS: Dictionary = {
	"whirl": ["r", "dur", "tick", "pull"], "wave": ["n", "spread", "w", "len", "speed", "look", "kb", "times"], "ray": ["n", "spread", "w", "len", "dur", "tick"], "volley": ["n", "spread", "speed", "pierce", "life", "look", "seek", "size", "shards"],
	"leap": ["dist", "r", "heal", "leaves"], "rush": ["dist", "w", "look", "leaves", "trail"], "blink": ["dist", "r", "leave", "leaves"], "nova": ["r", "kb", "heal", "wait", "times", "leaves"], "ring": ["r", "dur", "kb", "look"],
	"cone": ["r", "arc", "kb", "look", "times", "gap", "leaves"], "pull": ["r", "heal", "look"], "smoke": ["r", "dur", "hide"], "chain": ["n", "r", "forks", "look"], "orbit": ["n", "r", "dur", "tick", "swarm", "look"],
	"cry": ["r", "dur", "mods", "heal", "ward", "look", "leaves"], "spiral": ["n", "r", "dur", "size"], "strikes": ["n", "r", "hit_r", "free", "leaves"], "hunt": ["n", "dur", "kind", "mods", "heal"],
	"field": ["r", "dur", "tick", "n", "kb", "pull", "row", "shelter", "mend", "round", "look"], "rain": ["r", "n", "dur", "hit_r", "below", "leaves", "round", "look", "hunts"], "sentry": ["dur", "rate", "r", "speed", "max", "heads", "round"],
	"strafe": ["dur", "rate", "n", "r", "pierce"], "bomb": ["n", "spread", "speed", "r", "life", "size", "leaves"],
	"orb": ["n", "spread", "speed", "dur", "r", "tick", "pull", "kb", "end", "end_r", "look", "round"], "form": ["form", "r", "mods", "leaves"]}

const SKILLS: Dictionary = {
	"hunter": [
		{"id": "splinter_volley", "tag": "strike", "el": "frost", "name": "Splinter Volley", "shape": "volley", "cost": 20, "cd": 0.3, "mult": 0.55, "coef": 0.3, "n": 9, "spread": 56.0, "speed": 980.0, "pierce": 1, "col": STEEL, "move": "shoot", "text": "Loose a fan of nine arrows.",
			"runes": [
				{"name": "Fifteen", "n": 15, "pierce": 3, "spread": 80.0, "say": "fifteen arrows that pass through more"},
				{"name": "One Great Arrow", "n": 1, "spread": 0.0, "size": 3.0, "pierce": 99, "mult": 3.4, "coef": 0.7, "say": "one arrow as long as a spear, through everyone"},
				{"name": "They Find You", "seek": 7.0, "mult": 0.62, "say": "every arrow turns and finds somebody"},
				{"name": "Burning Splinters", "el": "fire", "sway": "burn", "mult": 0.7, "col": FIRE, "say": "every arrow burns"}]},
		{"id": "skewer", "tag": "strike", "el": "storm", "name": "Skewering Shot", "shape": "wave", "n": 1, "cost": 20, "cd": 0.35, "mult": 1.5, "coef": 0.6, "w": 60.0, "len": 820.0, "speed": 1350.0, "look": "spear", "col": STEEL, "move": "shoot", "text": "One great bolt through everything in a long line.",
			"runes": [
				{"name": "Three Bolts", "n": 3, "spread": 22.0, "mult": 0.95, "say": "three bolts instead of one"},
				{"name": "Barbed Chain", "kb": -460.0, "mult": 1.65, "say": "it drags everyone it goes through back to you"},
				{"name": "Powder Head", "el": "fire", "shape": "bomb", "speed": 1000.0, "r": 150.0, "life": 0.8, "size": 1.0, "sway": "burn", "mult": 1.7, "col": FIRE, "say": "it blows up in the first foe it meets"},
				{"name": "Frozen Head", "el": "frost", "sway": "stun", "mult": 1.7, "col": FROST, "say": "a bolt of ice that freezes all in its way: they are stunned"}]},
		{"id": "skipping_bolt", "tag": "strike", "el": "storm", "name": "Skipping Bolt", "shape": "chain", "cost": 18, "cd": 0.3, "mult": 1.1, "coef": 0.5, "n": 6, "r": 300.0, "col": STORM, "move": "shoot", "text": "A bolt that will not lie down: it leaps from foe to foe, six times.",
			"runes": [
				{"name": "Eleven Skulls", "n": 11, "say": "eleven leaps"},
				{"name": "It Splits", "forks": 3, "n": 4, "mult": 0.95, "say": "three bolts at once, four leaps each"},
				{"name": "The Marked", "sway": "brand", "col": BLOOD, "say": "whoever it finds is marked for 6 s: everything strikes them 40% harder"},
				{"name": "Cold Bolt", "el": "frost", "sway": "chill weak", "mult": 1.2, "col": FROST, "say": "it chills them and leaves them weak: they deal less and take more"}]},
		{"id": "knife_fan", "tag": "strike", "el": "fire", "name": "Fan of Knives", "shape": "volley", "cost": 18, "cd": 0.3, "mult": 0.45, "coef": 0.25, "n": 9, "spread": 84.0, "speed": 1050.0, "pierce": 1, "life": 0.42, "look": "knife", "sway": "doom", "col": BLOOD, "move": "shoot", "text": "Nine knives out of nowhere. Those who die of the wounds burst.",
			"runes": [
				{"name": "The Whole Circle", "n": 18, "spread": 360.0, "say": "eighteen knives, all around you"},
				{"name": "Three for the Heart", "n": 3, "spread": 12.0, "mult": 1.55, "pierce": 4, "life": 0.6, "size": 1.8, "say": "three heavy knives that go through everyone"},
				{"name": "Dancing Knives", "shape": "orbit", "n": 7, "r": 115.0, "dur": 6.0, "tick": 0.35, "mult": 0.5, "coef": 0.12, "cost": 24, "cd": 3.0, "say": "they do not fly off: seven knives circle you for 6 s"},
				{"name": "Poisoned Knives", "el": "shadow", "sway": "plague", "mult": 0.55, "col": VENOM, "say": "they leave a plague that spreads instead"}]},
		{"id": "black_powder", "tag": "power", "el": "fire", "name": "Black Powder", "shape": "rain", "cost": 25, "cd": 5.0, "mult": 1.35, "coef": 0.4, "r": 120.0, "n": 5, "dur": 0.7, "hit_r": 92.0, "sway": "burn", "col": FIRE, "move": "shoot", "text": "Scatter five charges that go off one after another.",
			"runes": [
				{"name": "The Whole Keg", "n": 9, "r": 180.0, "dur": 1.1, "say": "nine charges over a wider ground"},
				{"name": "One Great Charge", "n": 1, "r": 4.0, "mult": 6.4, "hit_r": 200.0, "heavy": true, "say": "one charge that shakes the hall"},
				{"name": "Flash Charges", "el": "storm", "sway": "stun", "col": THUNDER, "say": "they stun instead of burning"},
				{"name": "Burning Oil", "n": 3, "leaves": {"shape": "field", "mult": 0.5, "coef": 0.06, "r": 100.0, "dur": 4.0, "tick": 0.5}, "say": "three charges, and wherever one goes off the floor burns on"}]},
		{"id": "running_fire", "tag": "strike", "el": "storm", "name": "Running Fire", "shape": "strafe", "cost": 24, "cd": 0.4, "mult": 0.62, "coef": 0.3, "dur": 1.3, "rate": 0.11, "n": 1, "r": 430.0, "pierce": 0, "col": STEEL, "move": "shoot", "text": "Shoot as you run, at whoever is nearest. Hold to keep on.",
			"runes": [
				{"name": "Two at a Time", "n": 2, "mult": 0.44, "say": "two arrows to the two nearest foes"},
				{"name": "Burning Heads", "el": "fire", "sway": "burn", "mult": 0.72, "col": FIRE, "say": "every arrow burns"},
				{"name": "Straight Through", "pierce": 4, "say": "the arrows go through four foes"},
				{"name": "Like a Shadow", "gift": {"dodge": 0.35, "move_speed": 0.25}, "gift_s": 2.5, "say": "while you shoot you dodge 35% of all blows and run faster"}]},
		{"id": "tumble", "tag": "move", "el": "fire", "name": "Tumble and Loose", "shape": "blink", "cost": 10, "cd": 2.5, "mult": 1.2, "dist": 260.0, "leave": true, "r": 125.0, "sway": "stun", "col": STEEL, "move": "shoot", "text": "Tumble to where you point, leaving a burst where you stood.",
			"runes": [
				{"name": "Twice", "charges": 2, "say": "two tumbles, one after the other"},
				{"name": "Frozen Step", "el": "frost", "sway": "chill", "r": 200.0, "mult": 1.9, "col": FROST, "say": "a large burst of ice where you stood, that slows everyone"},
				{"name": "Spilled Thorns", "el": "frost", "sway": "chill", "leaves": {"shape": "field", "mult": 0.4, "coef": 0.06, "r": 130.0, "dur": 5.0, "tick": 0.5}, "say": "iron thorns lie where you stood, and slow whoever follows"},
				{"name": "Into the Thick", "leave": false, "mult": 2.9, "say": "the burst comes with you, and is far harder"}]},
		{"id": "smoke_bomb", "tag": "guard", "el": "frost", "name": "Smoke Bomb", "shape": "smoke", "cost": 20, "cd": 7.0, "mult": 1.5, "r": 200.0, "dur": 3.0, "hide": 2.5, "sway": "chill", "col": Color(0.55, 0.6, 0.72), "move": "shoot", "text": "It breaks at your feet and you are gone. For 2.5 s nothing finds you, you run faster, and the blow you come back with strikes for 2.5 times as much.",
			"runes": [
				{"name": "Choking Smoke", "el": "shadow", "sway": "plague", "mult": 2.2, "col": VENOM, "say": "it carries a plague"},
				{"name": "The Longer Night", "r": 270.0, "dur": 4.0, "hide": 4.0, "say": "a wider cloud, and you stay unseen for 4 s"},
				{"name": "Flash Powder", "el": "storm", "sway": "stun", "mult": 2.1, "col": THUNDER, "say": "it stuns, and strikes harder"},
				{"name": "Out of the Dark", "gift": {"crit": 0.35, "crit_dmg": 0.5}, "gift_s": 6.0, "say": "for 6 s you strike critically far more often, and harder"}]},
		{"id": "iron_thorns", "tag": "power", "el": "frost", "name": "Iron Thorns", "shape": "field", "cost": 18, "cd": 6.0, "mult": 0.34, "coef": 0.12, "r": 150.0, "dur": 7.0, "tick": 0.5, "sway": "chill", "col": STEEL, "move": "shoot", "text": "Strew the floor with iron thorns. Whoever walks there is slowed and bleeds.",
			"runes": [
				{"name": "Two Handfuls", "r": 225.0, "say": "a far wider ground"},
				{"name": "Iron Jaws", "el": "storm", "sway": "stun", "r": 120.0, "mult": 0.5, "say": "they snap shut: whoever steps in is stunned"},
				{"name": "Rusted Thorns", "el": "shadow", "sway": "poison", "mult": 0.5, "col": VENOM, "say": "they poison instead of slowing"},
				{"name": "Out of Every Pocket", "round": true, "r": 140.0, "say": "they fall around you wherever you go"}]},
		{"id": "watcher", "tag": "summon", "el": "shadow", "name": "The Watcher", "shape": "sentry", "heads": 1, "cost": 25, "cd": 7.0, "mult": 0.42, "coef": 0.2, "dur": 12.0, "rate": 0.4, "r": 460.0, "speed": 1100.0, "max": 1, "col": SHADE, "move": "shoot", "text": "Set down an iron eye that shoots whatever it sees.",
			"runes": [
				{"name": "Three-Eyed Watcher", "heads": 3, "mult": 0.27, "say": "it shoots at three foes at once"},
				{"name": "Twin Watchers", "max": 2, "charges": 2, "say": "two may stand at once, and two can be set down at once"},
				{"name": "Cold Watcher", "el": "frost", "rate": 0.3, "sway": "chill", "col": FROST, "say": "it shoots faster and chills"},
				{"name": "It Follows You", "round": true, "rate": 0.34, "say": "it rides along with you, and shoots faster"}]},
		{"id": "night_companions", "tag": "summon", "el": "shadow", "name": "Night Companions", "shape": "hunt", "cost": 20, "cd": 14.0, "mult": 0.0, "n": 2, "dur": 16.0, "kind": "crow", "col": SHADE, "move": "shoot", "text": "Two spirit crows fly with you and shoot feathers that mark their prey.",
			"runes": [
				{"name": "Four Crows", "n": 4, "say": "four crows"},
				{"name": "The Hounds", "kind": "hound", "col": STONE, "say": "two hounds instead, that charge and bite"},
				{"name": "The Emerald Fox", "kind": "fox", "mods": {"crit": 0.15}, "col": LEAF, "say": "two foxes that curse, and +15% critical chance for you"},
				{"name": "The Night Itself", "n": 5, "kind": "bat", "mods": {"dodge": 0.12}, "col": SHADE, "say": "five bats, and while they fly you dodge 12% of all blows"}]},
		{"id": "arrow_storm", "tag": "great", "el": "storm", "name": "Arrow Storm", "shape": "rain", "cost": 0, "cd": 35.0, "mult": 0.8, "coef": 0.2, "r": 230.0, "n": 40, "dur": 3.4, "hit_r": 62.0, "col": STORM, "move": "shoot", "text": "Darken the sky over a place and let it fall.",
			"runes": [
				{"name": "Black Sky", "n": 60, "r": 280.0, "say": "a wider, denser storm"},
				{"name": "Rain of Fire", "el": "fire", "sway": "burn", "mult": 1.15, "col": FIRE, "say": "burning arrows that strike harder"},
				{"name": "Nailed Down", "el": "frost", "sway": "stun", "mult": 0.85, "say": "the arrows hold them where they stand: they are stunned"},
				{"name": "It Follows", "round": true, "r": 210.0, "dur": 4.5, "n": 50, "say": "it falls around you, wherever you go"}]}],
	"druid": [
		{"id": "bear_shape", "tag": "guard", "el": "frost", "name": "Shape of the Bear", "shape": "form", "cost": 0, "cd": 4.0, "mult": 2.4, "heavy": true, "form": "bear", "r": 170.0, "sway": "stun", "mods": {"max_health": 0.35, "guard": 0.2}, "col": STONE, "move": "special", "text": "Become the bear: slow, enormous blows that shake the ground, a third more life, a fifth less harm. Again: yourself.",
			"runes": [
				{"name": "Old Hide", "mods": {"max_health": 0.55, "guard": 0.3}, "say": "more than half again your life, and 30% less harm"},
				{"name": "Mauler", "mods": {"max_health": 0.35, "guard": 0.1, "damage": 0.45}, "say": "+45% damage as the bear, a little less hide"},
				{"name": "Winter Bear", "mods": {"max_health": 0.35, "guard": 0.2, "thorn_chill": 1.0, "thorns": 1.2}, "col": FROST, "say": "whoever strikes the bear is struck back and chilled"},
				{"name": "Earthshaker", "r": 200.0, "leaves": {"shape": "ring", "mult": 3.0, "r": 380.0, "dur": 0.6}, "say": "the change shakes the whole hall and stuns everyone in it"}]},
		{"id": "wolf_shape", "tag": "move", "el": "shadow", "name": "Shape of the Wolf", "shape": "form", "cost": 0, "cd": 4.0, "mult": 1.4, "form": "wolf", "r": 130.0, "sway": "chill", "mods": {"move_speed": 0.25, "lifesteal": 0.02}, "col": FROST, "move": "special", "text": "Become the wolf: fast claws, fast feet, and every wound feeds you. Again: yourself.",
			"runes": [
				{"name": "Blood Scent", "mods": {"move_speed": 0.25, "lifesteal": 0.045}, "say": "you drink more than twice as much"},
				{"name": "Lone Wolf", "mods": {"move_speed": 0.25, "lifesteal": 0.02, "attack_speed": 0.3}, "say": "+30% attack speed as the wolf"},
				{"name": "Shadow Wolf", "mods": {"move_speed": 0.35, "lifesteal": 0.02, "crit": 0.12, "dodge": 0.15}, "col": SHADE, "say": "+12% critical chance, and 15% of all blows miss you"},
				{"name": "The Howl", "r": 280.0, "sway": "stun weak", "say": "the change is a howl that stuns all around and leaves them weak"}]},
		{"id": "stag_shape", "tag": "guard", "el": "storm", "name": "Shape of the Stag", "shape": "form", "cost": 0, "cd": 4.0, "mult": 1.6, "form": "stag", "r": 150.0, "sway": "burn", "mods": {"skill_dmg": 0.2, "power_gain": 0.3}, "col": LEAF, "move": "special", "text": "Become the stag: lightning leaps from your antlers, spells strike harder and Power comes faster. Again: yourself.",
			"runes": [
				{"name": "Crowned", "mods": {"skill_dmg": 0.45, "power_gain": 0.3}, "say": "spells strike 45% harder"},
				{"name": "Spring in Him", "mods": {"skill_dmg": 0.2, "power_gain": 0.3, "regen": 0.015}, "say": "1.5% of your life comes back every second"},
				{"name": "Storm in His Antlers", "mods": {"skill_dmg": 0.2, "power_gain": 0.3, "splash": 0.3}, "col": THUNDER, "say": "30% of every spell's damage leaps on to those beside"},
				{"name": "Evergreen", "mods": {"skill_dmg": 0.2, "power_gain": 0.6, "special_cd": 0.2, "cost_red": 0.1}, "say": "all your spells are ready 20% sooner, cost less, and Power comes faster"}]},
		{"id": "cutting_gale", "tag": "strike", "el": "frost", "name": "Cutting Gale", "shape": "wave", "n": 1, "cost": 18, "cd": 0.3, "mult": 1.2, "coef": 0.6, "w": 115.0, "len": 520.0, "speed": 900.0, "col": FROST, "move": "special", "text": "Claws of wind that go on without you.",
			"runes": [
				{"name": "Three Gales", "n": 3, "spread": 40.0, "mult": 0.85, "say": "three gales instead of one"},
				{"name": "The Ring of Wind", "shape": "ring", "r": 260.0, "dur": 0.5, "kb": 260.0, "mult": 1.25, "look": "wind", "col": AIR, "say": "it breaks out to every side and throws them back"},
				{"name": "Winter Gale", "sway": "chill", "w": 170.0, "len": 820.0, "col": FROST, "say": "wider, across the whole room, and it chills"},
				{"name": "Burning Gale", "el": "fire", "sway": "burn", "mult": 1.6, "col": FIRE, "say": "a wind of flame that burns"}]},
		{"id": "thorns_below", "tag": "strike", "el": "shadow", "name": "Thorns Below", "shape": "rain", "cost": 22, "cd": 0.8, "mult": 0.75, "coef": 0.3, "r": 95.0, "n": 5, "dur": 0.45, "hit_r": 66.0, "below": true, "sway": "poison", "col": VENOM, "move": "special", "text": "Thorns as thick as spears burst up where you point.",
			"runes": [
				{"name": "Thicket", "n": 9, "r": 150.0, "dur": 0.7, "say": "nine, over a wider ground"},
				{"name": "Stone Thorns", "el": "frost", "sway": "stun", "mult": 0.85, "col": STONE, "say": "thorns of stone that stun"},
				{"name": "Heartwood", "n": 1, "r": 4.0, "mult": 3.6, "hit_r": 105.0, "heavy": true, "say": "one trunk that goes through anything"},
				{"name": "Walking Thorns", "round": true, "n": 8, "r": 140.0, "say": "eight, all around you"}]},
		{"id": "whirlwind_child", "tag": "strike", "el": "storm", "name": "Child of the Whirlwind", "shape": "orb", "n": 1, "cost": 24, "cd": 0.7, "mult": 0.36, "coef": 0.15, "speed": 170.0, "dur": 3.2, "r": 84.0, "tick": 0.25, "pull": 120.0, "look": "wind", "col": FROST, "move": "special", "text": "A small storm that wanders off and drags them along.",
			"runes": [
				{"name": "Triplets", "n": 3, "spread": 60.0, "mult": 0.27, "say": "three of them"},
				{"name": "Elder Storm", "r": 140.0, "mult": 0.44, "pull": 190.0, "cost": 30, "say": "a far wider storm that drags harder"},
				{"name": "Firestorm", "el": "fire", "sway": "burn", "mult": 0.46, "col": FIRE, "say": "it burns all it touches"},
				{"name": "The Eye", "round": true, "r": 120.0, "dur": 5.0, "cd": 3.0, "say": "it stays with you: you walk in the eye of it"}]},
		{"id": "savage_leap", "tag": "move", "el": "storm", "name": "Savage Leap", "shape": "leap", "cost": 8, "cd": 2.6, "mult": 1.5, "heavy": true, "dist": 380.0, "r": 120.0, "col": BLOOD, "move": "dash", "text": "Spring onto them from across the room.",
			"runes": [
				{"name": "Twice", "charges": 2, "say": "two leaps, one after the other"},
				{"name": "Where You Land", "el": "shadow", "sway": "poison", "leaves": {"shape": "rain", "mult": 0.9, "coef": 0.2, "n": 8, "r": 130.0, "dur": 0.35, "hit_r": 64.0, "below": true}, "say": "thorns burst out of the floor where you land"},
				{"name": "The Drinking Leap", "heal": 0.08, "sway": "stun", "say": "it stuns, and heals 8% of your life"},
				{"name": "Fever", "gift": {"attack_speed": 0.35, "move_speed": 0.15}, "gift_s": 4.0, "say": "for 4 s afterwards you strike 35% faster"}]},
		{"id": "storm_call", "tag": "power", "el": "storm", "name": "Storm Call", "shape": "rain", "cost": 25, "cd": 7.0, "mult": 1.3, "coef": 0.3, "r": 190.0, "n": 9, "dur": 2.2, "hit_r": 74.0, "look": "sky", "col": STORM, "move": "special", "text": "Nine bolts of lightning where you point.",
			"runes": [
				{"name": "Eye of the Storm", "round": true, "r": 230.0, "dur": 4.0, "n": 14, "say": "it breaks around you and goes where you go"},
				{"name": "It Hunts", "hunts": true, "r": 260.0, "say": "every bolt falls on somebody"},
				{"name": "One Bolt", "n": 1, "r": 4.0, "dur": 0.5, "hit_r": 190.0, "mult": 7.5, "heavy": true, "sway": "stun", "say": "a single bolt as thick as an oak"},
				{"name": "Stunning Bolts", "sway": "stun", "mult": 1.35, "say": "they stun"}]},
		{"id": "rolling_stone", "tag": "power", "el": "frost", "name": "Rolling Stone", "shape": "orb", "n": 1, "cost": 25, "cd": 4.5, "mult": 1.1, "heavy": true, "coef": 0.5, "speed": 330.0, "dur": 2.2, "r": 78.0, "tick": 0.4, "kb": 260.0, "look": "stone", "sway": "stun", "col": STONE, "move": "special", "text": "A boulder that rolls over everything and pushes the rest before it.",
			"runes": [
				{"name": "Mountain Child", "r": 132.0, "mult": 1.55, "say": "a far greater stone"},
				{"name": "Three Stones", "n": 3, "spread": 46.0, "mult": 0.75, "say": "three smaller stones"},
				{"name": "Burning Stone", "el": "fire", "sway": "burn", "mult": 1.35, "end": 2.6, "end_r": 165.0, "col": FIRE, "say": "it burns, and bursts at the end of its way"},
				{"name": "Loose Scree", "charges": 3, "mult": 0.95, "say": "three of them, whenever you like"}]},
		{"id": "great_hunt", "tag": "summon", "el": "shadow", "name": "The Great Hunt", "shape": "hunt", "cost": 0, "cd": 26.0, "n": 3, "dur": 16.0, "mult": 0.0, "kind": "hound", "mods": {"attack_speed": 0.15}, "col": FROST, "move": "special", "text": "Three spirit wolves hunt at your side, and you hunt faster with them.",
			"runes": [
				{"name": "Six Wolves", "n": 6, "say": "six wolves"},
				{"name": "The Dire Pack", "n": 2, "mods": {"attack_speed": 0.15, "minion_dmg": 1.4}, "say": "two wolves, each far stronger"},
				{"name": "The Hunter Himself", "n": 2, "mods": {"attack_speed": 0.3, "move_speed": 0.15, "damage": 0.35}, "say": "two wolves, and you become the third"},
				{"name": "Birds of the Wood", "n": 5, "kind": "crow", "col": FROST, "say": "five spirit crows instead, that shoot from the air and mark their prey"}]},
		{"id": "locust_crown", "tag": "power", "el": "shadow", "name": "Locust Crown", "shape": "orbit", "cost": 25, "cd": 9.0, "mult": 0.32, "coef": 0.15, "n": 26, "r": 150.0, "dur": 7.0, "tick": 0.4, "sway": "plague", "swarm": true, "col": VENOM, "move": "special", "text": "A plague walks with you, and passes from the dying to the living.",
			"runes": [
				{"name": "The Wider Crown", "r": 210.0, "dur": 9.0, "say": "a wider swarm that stays longer"},
				{"name": "Ravenous Crown", "mult": 0.42, "tick": 0.25, "say": "they bite far harder and far more often"},
				{"name": "Send Them Out", "shape": "orb", "n": 1, "spread": 0.0, "speed": 120.0, "dur": 5.0, "r": 130.0, "tick": 0.35, "mult": 0.42, "look": "wind", "say": "the swarm flies out and wanders among them instead"},
				{"name": "Winter Flies", "el": "frost", "sway": "chill weak", "mult": 0.36, "col": FROST, "say": "a swarm of ice that slows and leaves them weak"}]},
		{"id": "the_uprooting", "tag": "great", "el": "storm", "name": "The Uprooting", "shape": "rain", "cost": 0, "cd": 38.0, "mult": 1.15, "coef": 0.2, "r": 270.0, "n": 34, "dur": 6.0, "hit_r": 84.0, "round": true, "sway": "stun", "col": LEAF, "move": "special", "text": "Everything that grows and storms breaks loose around you, and walks with you.",
			"runes": [
				{"name": "Longer Fury", "dur": 9.0, "n": 50, "say": "half again as long"},
				{"name": "Wildfire", "el": "fire", "sway": "burn", "mult": 1.6, "col": FIRE, "say": "it burns, and strikes harder"},
				{"name": "It Knows Them", "hunts": true, "mult": 1.05, "say": "everything that falls, falls on somebody"},
				{"name": "The Forest Holds You", "gift": {"guard": 0.35, "regen": 0.02}, "gift_s": 6.0, "say": "while it lasts you take 35% less harm and your life comes back"}]}],
	"monk": [
		{"id": "open_palm", "tag": "strike", "el": "frost", "name": "Pushing Palm", "shape": "wave", "n": 1, "spread": 0.0, "cost": 16, "cd": 0.6, "mult": 1.7, "coef": 0.6, "w": 130.0, "len": 430.0, "speed": 900.0, "kb": 480.0, "look": "palm", "col": HOLY, "move": "palm", "text": "You push the air. It arrives as a hand, and throws back everyone it meets.",
			"runes": [
				{"name": "The Drawing Hand", "shape": "pull", "r": 340.0, "mult": 2.0, "cd": 0.9, "look": "breath", "col": AIR, "say": "it pulls them in to your feet instead of pushing them away"},
				{"name": "Eight Directions", "n": 8, "spread": 315.0, "len": 260.0, "mult": 1.3, "say": "eight hands, one to every side: nobody stays near you"},
				{"name": "Three Palms", "times": 3, "mult": 0.85, "say": "three hands, one after another"},
				{"name": "Palm of Thunder", "el": "storm", "sway": "stun", "mult": 1.5, "col": THUNDER, "say": "whoever it throws lies stunned"}]},
		{"id": "hundred_fists", "tag": "strike", "el": "fire", "name": "Thousand Punches", "shape": "cone", "cost": 20, "cd": 0.5, "mult": 0.32, "coef": 0.15, "r": 150.0, "arc": 105.0, "kb": 0.0, "times": 8, "gap": 0.045, "gift": {"attack_speed": 0.4}, "gift_s": 6.0, "look": "fists", "col": HOLY, "move": "flurry", "text": "Eight blows before they feel the first. For 6 s afterwards your own blows come 40% faster.",
			"runes": [
				{"name": "Faster Still", "gift": {"attack_speed": 0.9}, "say": "your blows come 90% faster afterwards"},
				{"name": "Burning Fists", "sway": "burn", "mult": 0.45, "col": FIRE, "say": "every blow burns, and strikes harder"},
				{"name": "Fists of Light", "shape": "volley", "n": 9, "spread": 46.0, "speed": 900.0, "pierce": 2, "life": 0.55, "look": "fist", "mult": 0.55, "coef": 0.25, "say": "the blows fly: nine fists of light across the room"},
				{"name": "They Feed You", "gift": {"attack_speed": 0.4, "lifesteal": 0.03, "power_gain": 0.7}, "say": "afterwards every blow also heals you and brings more Power"}]},
		{"id": "flying_kick", "tag": "move", "el": "storm", "name": "Flying Kick", "shape": "rush", "cost": 8, "cd": 2.2, "mult": 2.1, "heavy": true, "dist": 380.0, "w": 95.0, "look": "kick", "col": AIR, "move": "flykick", "text": "A dash, heel first, straight through all of them.",
			"runes": [
				{"name": "Twice", "charges": 2, "say": "two dashes, one after the other"},
				{"name": "Burning Trail", "el": "fire", "sway": "burn", "col": FIRE, "trail": {"shape": "field", "mult": 0.5, "coef": 0.06, "r": 62.0, "dur": 4.0, "tick": 0.5}, "say": "the floor burns behind you"},
				{"name": "Like the Wind", "gift": {"dodge": 0.4, "move_speed": 0.3}, "gift_s": 4.0, "say": "for 4 s afterwards you dodge 40% of all blows and run faster"},
				{"name": "Dragon's Landing", "sway": "stun", "leaves": {"shape": "nova", "mult": 2.8, "r": 190.0, "kb": 260.0}, "say": "the floor breaks where you land, and everyone there is stunned"}]},
		{"id": "temple_aura", "tag": "guard", "el": "shadow", "name": "Aura of the Temple", "shape": "cry", "cost": 10, "cd": 12.0, "mult": 0.0, "r": 0.0, "dur": 6.0, "aura": {"damage": 0.12}, "mods": {"damage": 0.3}, "look": "lotus", "col": HOLY, "move": "lotus", "text": "It is about you as long as it lies on your bar: 12% more damage. Sit down in it, on nothing, and for 6 s it is far stronger.",
			"runes": [
				{"name": "Aura of the Reed", "el": "frost", "aura": {"guard": 0.12, "dodge": 0.15}, "mods": {"guard": 0.25, "dodge": 0.35}, "ward": 0.2, "col": LEAF, "say": "you take 12% less harm and dodge 15% of all blows; called on, far more, and a ward"},
				{"name": "Aura of Flame", "el": "fire", "sway": "burn", "aura": {"damage": 0.08, "dmg_burning": 0.25}, "also": {"shape": "field", "mult": 0.8, "coef": 0.06, "r": 175.0, "dur": 6.0, "tick": 0.5, "round": true, "look": "hoop"}, "col": FIRE, "say": "you strike burning foes 25% harder; called on, a ring of fire goes with you and burns whoever is near"},
				{"name": "Aura of Breath", "aura": {"regen": 0.007, "power_gain": 0.25}, "mods": {"regen": 0.035, "power_gain": 1.0}, "col": AIR, "say": "your life comes back by itself and Power 25% faster; called on, both many times over"},
				{"name": "Aura of Thunder", "el": "storm", "aura": {"attack_speed": 0.14, "crit": 0.06}, "mods": {"attack_speed": 0.45, "crit": 0.2}, "col": THUNDER, "say": "14% attack speed and 6% critical chance; called on, 45% and 20% more"}]},
		{"id": "bursting_palm", "tag": "power", "el": "fire", "name": "Marked Strike", "shape": "cone", "cost": 14, "cd": 1.5, "mult": 1.7, "r": 155.0, "arc": 115.0, "kb": 0.0, "sway": "brand", "look": "touch", "col": HOLY, "move": "palm", "text": "A blow that leaves its mark for 6 s. Whatever else strikes the marked foe strikes 40% harder.",
			"runes": [
				{"name": "The Mark Bursts", "brand": "burst", "col": FIRE, "say": "strike the marked foe three times more, or kill it, and the mark explodes"},
				{"name": "The Mark Spreads", "brand": "spread", "col": VENOM, "say": "when a marked foe dies, its mark passes to four others"},
				{"name": "The Mark Weakens", "brand": "weak", "col": FROST, "say": "marked foes deal a third less damage to you"},
				{"name": "The Mark Feeds", "brand": "feed", "col": BLOOD, "say": "every blow on a marked foe heals you and brings Power"}]},
		{"id": "seven_gates", "tag": "great", "el": "storm", "name": "Strike of Seven Sides", "shape": "strikes", "cost": 0, "cd": 32.0, "mult": 2.2, "heavy": true, "n": 7, "r": 420.0, "hit_r": 105.0, "col": HOLY, "move": "flurry", "text": "Seven strikes from seven sides, from one foe to the next, before the first has fallen. Nothing touches you until the last.",
			"runes": [
				{"name": "Eleven Sides", "n": 11, "say": "eleven strikes"},
				{"name": "The Last Blow", "leaves": {"shape": "nova", "mult": 10.0, "r": 260.0, "kb": 260.0}, "say": "the last one breaks the floor open: an enormous blast"},
				{"name": "Out of Time", "el": "frost", "sway": "stun", "mult": 2.5, "col": FROST, "say": "whoever it strikes stands still, stunned"},
				{"name": "Seven Shadows", "free": true, "cd": 22.0, "col": SHADE, "say": "your shadows do it for you while you go on fighting, and it is ready sooner"}]},
		{"id": "spirit_host", "tag": "summon", "el": "shadow", "name": "Masters of the Temple", "shape": "hunt", "cost": 20, "cd": 16.0, "mult": 0.0, "n": 2, "dur": 18.0, "kind": "spirit", "mods": {"damage": 0.08}, "col": HOLY, "move": "pray", "text": "You bow, and two old masters answer. They fight beside you, and under their eyes you grow stronger.",
			"runes": [
				{"name": "Four Masters", "n": 4, "say": "four masters"},
				{"name": "Masters of Iron", "mods": {"damage": 0.08, "guard": 0.22}, "say": "while they stand, you take 22% less harm"},
				{"name": "Masters of Breath", "mods": {"damage": 0.08, "power_gain": 0.8, "regen": 0.008}, "say": "while they stand, your life comes back and Power 80% faster"},
				{"name": "Masters of the Fist", "mods": {"damage": 0.35}, "say": "while they stand, you deal 35% more damage"}]},
		{"id": "crane_kick", "tag": "strike", "el": "storm", "name": "Roundhouse Kick", "shape": "cone", "cost": 18, "cd": 0.45, "mult": 2.1, "heavy": true, "coef": 0.7, "r": 160.0, "arc": 150.0, "kb": 260.0, "look": "kick", "col": AIR, "move": "kick", "text": "He turns on one heel, and the other clears the space before him.",
			"runes": [
				{"name": "Whirlwind Kick", "shape": "whirl", "r": 150.0, "dur": 1.2, "tick": 0.15, "mult": 0.42, "coef": 0.2, "heavy": false, "say": "round and round as you walk, for as long as you hold it"},
				{"name": "Cutting Heel", "shape": "wave", "n": 1, "w": 150.0, "len": 520.0, "speed": 950.0, "look": "crest", "mult": 1.8, "kb": 160.0, "say": "the wind of it flies on across the room"},
				{"name": "Heel of Thunder", "el": "storm", "sway": "stun", "leaves": {"shape": "chain", "mult": 1.0, "coef": 0.25, "n": 5, "r": 260.0}, "col": THUNDER, "say": "it stuns, and lightning leaps on through five more"},
				{"name": "Full Turn", "arc": 360.0, "r": 185.0, "mult": 2.2, "say": "all the way round"}]},
		{"id": "great_bell", "tag": "power", "el": "storm", "name": "Law of the Bell", "shape": "field", "cost": 28, "cd": 9.0, "mult": 2.3, "coef": 0.5, "heavy": true, "r": 200.0, "dur": 2.6, "tick": 0.8, "kb": 120.0, "sway": "stun", "look": "bell", "col": HOLY, "move": "pray", "text": "A temple bell on a pillar of stone falls where you point, and rings three times.",
			"runes": [
				{"name": "Dragon Pillar", "el": "fire", "sway": "burn", "look": "dragon", "r": 235.0, "dur": 6.0, "tick": 0.3, "mult": 1.05, "coef": 0.12, "kb": 0.0, "col": FIRE, "say": "a dragon winds round it and breathes fire on everyone near: enormous damage"},
				{"name": "Tiger Pillar", "look": "tiger", "n": 4, "r": 400.0, "dur": 6.0, "tick": 0.35, "mult": 1.35, "coef": 0.2, "kb": 0.0, "col": THUNDER, "say": "lightning leaps from the tiger into four foes at a time, and stuns them"},
				{"name": "The Tortoise", "el": "frost", "sway": "chill weak", "look": "turtle", "r": 215.0, "dur": 9.0, "tick": 0.9, "mult": 1.2, "coef": 0.2, "kb": 0.0, "shelter": {"guard": 0.4}, "mend": 0.015, "col": STONE, "say": "the ground shakes: they are slow and weak on it, and you take 40% less harm there and heal"},
				{"name": "Wind Dragon", "el": "frost", "sway": "", "look": "wind", "r": 250.0, "dur": 6.0, "tick": 0.25, "mult": 0.62, "coef": 0.1, "pull": 280.0, "kb": 0.0, "col": LEAF, "say": "a dragon of wind drags everyone to the pillar and will not let them go"}]},
		{"id": "ground_strike", "tag": "power", "el": "frost", "name": "Ground Strike", "shape": "nova", "cost": 20, "cd": 4.0, "mult": 3.2, "heavy": true, "r": 195.0, "kb": 120.0, "col": STONE, "move": "quake", "text": "Your fist goes into the floor, and the floor goes into them.",
			"runes": [
				{"name": "Fissure", "shape": "wave", "n": 1, "w": 120.0, "len": 700.0, "speed": 1000.0, "sway": "stun", "look": "fissure", "mult": 3.4, "kb": 0.0, "say": "the floor tears open in a long line and stuns all along it"},
				{"name": "Stone Teeth", "shape": "rain", "n": 12, "r": 200.0, "dur": 0.6, "hit_r": 80.0, "below": true, "round": true, "mult": 1.05, "coef": 0.25, "say": "spikes of stone break out of the floor all around you"},
				{"name": "Three Tremors", "times": 3, "mult": 1.75, "say": "it shakes three times"},
				{"name": "Out of the Sky", "shape": "leap", "dist": 420.0, "r": 215.0, "mult": 3.6, "say": "you leap, and strike the ground where you land"}]},
		{"id": "waking_hour", "tag": "great", "el": "fire", "name": "The Awakening", "shape": "cry", "cost": 0, "cd": 40.0, "mult": 0.0, "r": 220.0, "dur": 14.0, "heal": 0.2, "sway": "stun", "look": "halo", "mods": {"attack_speed": 0.3, "power_gain": 0.5, "damage": 0.4, "move_speed": 0.15}, "col": HOLY, "move": "pray", "text": "For 14 s you are awake and all else dreams: faster, stronger, full of Power.",
			"runes": [
				{"name": "Stance of the Earth", "el": "frost", "mods": {"damage": 0.4, "guard": 0.5, "max_health": 0.6}, "ward": 0.5, "col": STONE, "say": "like a mountain: half the harm, 60% more life and a great ward"},
				{"name": "Stance of the Spring", "el": "shadow", "mods": {"damage": 0.4, "power_gain": 1.5, "cost_red": 0.4, "regen": 0.02}, "col": LEAF, "say": "Power pours in: 150% faster, and spells cost 40% less"},
				{"name": "Stance of Fire", "mods": {"attack_speed": 0.3, "damage": 1.7}, "col": FIRE, "say": "+170% damage, and nothing else matters"},
				{"name": "Stance of the Wind", "el": "storm", "mods": {"damage": 0.4, "attack_speed": 0.5, "move_speed": 0.45, "special_cd": 0.45, "dodge": 0.15}, "col": AIR, "say": "wings: 45% faster on your feet, and all your spells are ready 45% sooner"}]},
		{"id": "five_beasts", "tag": "strike", "el": "shadow", "name": "Fist of the Five Beasts", "shape": "cone", "cost": 18, "cd": 0.5, "mult": 0.95, "coef": 0.35, "r": 145.0, "arc": 115.0, "kb": 0.0, "times": 3, "gap": 0.12, "look": "fists", "col": Color(1.0, 0.7, 0.4), "move": "flurry", "text": "The Monkey: three quick blows from three sides. The other four beasts are its enhancements.",
			"runes": [
				{"name": "The Tiger", "el": "fire", "sway": "doom", "times": 2, "gap": 0.16, "mult": 1.7, "r": 190.0, "arc": 210.0, "look": "", "col": BLOOD, "say": "two raking blows as wide as a tiger's paws, and those who die of the wounds burst"},
				{"name": "The Snake", "shape": "wave", "n": 1, "w": 60.0, "len": 520.0, "speed": 1300.0, "look": "spear", "sway": "poison", "times": 2, "mult": 1.55, "col": VENOM, "say": "two thrusts that reach across the room and leave venom"},
				{"name": "The Dragon", "el": "fire", "shape": "volley", "n": 1, "spread": 0.0, "speed": 760.0, "pierce": 99, "life": 0.9, "size": 3.0, "look": "fist", "sway": "burn", "mult": 2.6, "coef": 0.6, "col": FIRE, "say": "one huge fist of fire that flies through everyone"},
				{"name": "The Bear", "times": 1, "mult": 3.5, "coef": 0.8, "heavy": true, "kb": 280.0, "sway": "stun", "look": "touch", "col": STONE, "say": "one blow as heavy as a bear's: it stuns and throws them back"}]}],
	"mage": [
		{"id": "fireball", "tag": "strike", "el": "fire", "name": "Fireball", "shape": "bomb", "cost": 20, "cd": 0.35, "mult": 3.0, "coef": 0.5, "n": 1, "spread": 0.0, "speed": 780.0, "r": 78.0, "life": 0.95, "size": 1.15, "sway": "burn", "heavy": true, "col": FIRE, "move": "shot", "text": "A ball of fire that strikes very hard where it lands.",
			"runes": [
				{"name": "The Great Fireball", "size": 3.0, "r": 135.0, "mult": 3.7, "speed": 560.0, "cost": 24, "say": "a very big fireball, slow, that nobody gets round"},
				{"name": "Explosion", "r": 200.0, "mult": 2.7, "say": "it blows up: everything far around it is caught"},
				{"name": "Three of Them", "n": 3, "spread": 30.0, "size": 0.75, "r": 62.0, "mult": 1.35, "say": "three smaller fireballs"},
				{"name": "Ring of Fire", "shape": "ring", "r": 260.0, "dur": 0.55, "mult": 2.2, "say": "no ball at all: a ring of fire that runs outward from you"}]},
		{"id": "elemental", "tag": "summon", "el": "arcane", "name": "Elemental", "shape": "hunt", "cost": 20, "cd": 14.0, "mult": 0.0, "n": 1, "dur": 20.0, "kind": "elemental", "mods": {"damage": 0.08}, "col": Color(0.85, 0.88, 1.0), "move": "shot", "text": "A spirit steps out of you and stands behind your shoulder. Whoever comes near, it is upon them with its fists, and nothing can hurt it.",
			"runes": [
				{"name": "Fire Elemental", "el": "fire", "kind": "elemental_fire", "col": FIRE, "say": "a spirit of fire: a storm of burning fists"},
				{"name": "Ice Elemental", "el": "frost", "kind": "elemental_frost", "mods": {"damage": 0.08, "guard": 0.15}, "col": FROST, "say": "a spirit of ice: slow, crushing blows that stun and chill all around, and you take 15% less harm"},
				{"name": "Arcane Elemental", "kind": "elemental_arcane", "mods": {"damage": 0.08, "power_gain": 0.4}, "col": ARCANE, "say": "an arcane spirit: it stays with you and throws seeking bolts, and Power comes 40% faster"},
				{"name": "Thunder Elemental", "el": "storm", "kind": "elemental_storm", "col": THUNDER, "say": "a spirit of thunder: fists too fast to see, and lightning leaps from every blow"}]},
		{"id": "magic_circle", "tag": "power", "el": "arcane", "name": "Magic Circle", "shape": "field", "cost": 20, "cd": 10.0, "mult": 0.22, "coef": 0.08, "r": 165.0, "dur": 9.0, "tick": 0.5, "shelter": {"skill_dmg": 0.25}, "look": "circle", "col": Color(0.85, 0.88, 1.0), "move": "shot", "text": "A circle on the floor. While you stand in it your spells deal 25% more damage.",
			"runes": [
				{"name": "Circle of Ice", "el": "frost", "sway": "chill", "shelter": {"skill_dmg": 0.1, "el_frost": 0.7}, "col": FROST, "say": "in it your ice deals 70% more damage, everything else 10%"},
				{"name": "Circle of Fire", "el": "fire", "sway": "burn", "shelter": {"skill_dmg": 0.1, "el_fire": 0.7}, "col": FIRE, "say": "in it your fire deals 70% more damage, everything else 10%"},
				{"name": "Circle of Thunder", "el": "storm", "shelter": {"skill_dmg": 0.1, "el_storm": 0.7}, "mult": 0.3, "col": THUNDER, "say": "in it your thunder deals 70% more damage, everything else 10%"},
				{"name": "Arcane Circle", "shelter": {"skill_dmg": 0.1, "el_arcane": 0.7}, "mult": 0.26, "col": ARCANE, "say": "in it your arcane spells deal 70% more damage, everything else 10%"}]},
		{"id": "ice_teeth", "tag": "strike", "el": "frost", "name": "Ice Lance", "shape": "volley", "cost": 20, "cd": 0.35, "mult": 3.1, "coef": 0.6, "n": 1, "spread": 0.0, "speed": 1250.0, "pierce": 0, "life": 0.7, "size": 1.0, "look": "lance", "sway": "chill", "heavy": true, "col": FROST, "move": "shot", "text": "A lance of ice into the first foe in its way.",
			"runes": [
				{"name": "Black Ice", "mult": 4.6, "say": "half again as much damage"},
				{"name": "Glacier Lance", "size": 2.8, "pierce": 5, "mult": 2.6, "speed": 950.0, "say": "a far bigger lance, that goes through everyone"},
				{"name": "Breaking Ice", "shards": 7, "mult": 2.6, "say": "it breaks on the first foe, and the pieces fly on through all behind"},
				{"name": "Light Lance", "cost": 9, "say": "it costs less than half"}]},
		{"id": "ring_of_frost", "tag": "power", "el": "frost", "name": "Frost Nova", "shape": "nova", "cost": 18, "cd": 7.0, "mult": 2.0, "r": 200.0, "kb": 0.0, "sway": "chill", "col": FROST, "move": "shot", "text": "Ice breaks out of the floor all around you and slows everyone it touches.",
			"runes": [
				{"name": "Great Nova", "r": 330.0, "say": "a far bigger nova"},
				{"name": "Quick Frost", "cd": 3.2, "say": "ready again in less than half the time"},
				{"name": "Frozen Solid", "sway": "stun", "mult": 2.3, "say": "it freezes them where they stand: they are stunned instead of slowed"},
				{"name": "Bitter Cold", "sway": "chill weak", "say": "and for 4 s they are weak: they deal a third less damage and take a fifth more"}]},
		{"id": "thunderstep", "tag": "move", "el": "arcane", "name": "Teleport", "shape": "blink", "cost": 10, "cd": 3.0, "mult": 1.4, "dist": 380.0, "r": 120.0, "col": ARCANE, "move": "shot", "text": "You are here, and then you are there.",
			"runes": [
				{"name": "Frost Dash", "shape": "rush", "el": "frost", "w": 80.0, "look": "air", "col": FROST, "leaves": {"shape": "nova", "mult": 1.8, "r": 190.0, "kb": 0.0, "sway": "chill"}, "say": "a dash instead, and a frost nova where you land that slows everyone"},
				{"name": "Thunder Dash", "shape": "rush", "el": "storm", "w": 80.0, "look": "air", "col": THUNDER, "leaves": {"shape": "nova", "mult": 1.8, "r": 190.0, "kb": 0.0, "sway": "stun"}, "say": "a dash instead, and a burst of lightning where you land that stuns everyone"},
				{"name": "Twice", "charges": 2, "say": "two teleports, one after the other"},
				{"name": "Burning Farewell", "el": "fire", "sway": "burn", "col": FIRE, "leaves": {"shape": "field", "mult": 0.5, "coef": 0.08, "r": 125.0, "dur": 5.0, "tick": 0.5, "look": "hoop"}, "say": "a ring of fire burns on where you left"}]},
		{"id": "spell_boost", "tag": "great", "el": "arcane", "name": "Spell Boost", "shape": "cry", "cost": 0, "cd": 45.0, "mult": 0.0, "r": 200.0, "dur": 12.0, "mods": {"skill_dmg": 0.9}, "look": "surge", "col": Color(0.85, 0.88, 1.0), "move": "shot", "text": "For 12 s far more magic runs through you than anyone should hold: your spells deal 90% more damage.",
			"runes": [
				{"name": "Become Fire", "el": "fire", "sway": "burn", "mods": {"skill_dmg": 0.9, "special_cd": 0.45, "cost_red": 0.45}, "col": FIRE, "say": "you stand in flames: all your spells also cost 45% less and are ready 45% sooner"},
				{"name": "Become Ice", "el": "frost", "sway": "chill", "mods": {"skill_dmg": 0.9, "guard": 0.5, "max_health": 0.4}, "ward": 0.4, "col": FROST, "say": "you turn to ice: also half the harm, 40% more life and a ward"},
				{"name": "Become Light", "mods": {"skill_dmg": 2.0}, "col": ARCANE, "say": "nothing but power: your spells deal 200% more damage instead"},
				{"name": "Become Thunder", "el": "storm", "sway": "stun", "mods": {"skill_dmg": 0.8, "splash": 0.45}, "col": THUNDER, "say": "every spell leaps on: 45% of its damage strikes those beside whom it hits"}]},
		{"id": "mail_of_frost", "tag": "guard", "el": "frost", "name": "Frost Armor", "shape": "cry", "cost": 15, "cd": 14.0, "mult": 0.0, "r": 150.0, "dur": 9.0, "ward": 0.2, "sway": "chill", "mods": {"guard": 0.35}, "look": "icemail", "col": FROST, "move": "shot", "text": "Plates of ice close around you. For 9 s you take 35% less harm.",
			"runes": [
				{"name": "Thorns of Ice", "mods": {"guard": 0.35, "thorn_chill": 1.0, "thorns": 1.6}, "say": "whoever strikes you is cut by the ice and chilled"},
				{"name": "Shattering Armor", "dur": 5.0, "cd": 9.0, "leaves": {"shape": "nova", "mult": 5.0, "r": 230.0, "kb": 160.0, "sway": "stun"}, "say": "after 5 s it bursts, and the pieces strike and stun everyone around"},
				{"name": "Tomb of Ice", "dur": 3.0, "cd": 18.0, "grace": 3.0, "heal": 0.35, "say": "for 3 s nothing at all can hurt you, and it heals 35% of your life"},
				{"name": "Turning Ice", "also": {"shape": "orbit", "mult": 0.5, "coef": 0.12, "n": 6, "r": 115.0, "dur": 9.0, "tick": 0.4}, "say": "blades of ice circle you as well, and cut whoever comes near"}]},
		{"id": "thunder_strike", "tag": "power", "el": "storm", "name": "Thunder Strike", "shape": "rain", "cost": 22, "cd": 2.5, "mult": 4.2, "coef": 0.8, "heavy": true, "r": 4.0, "n": 1, "dur": 0.25, "hit_r": 105.0, "sway": "stun", "look": "sky", "col": THUNDER, "move": "shot", "text": "Lightning out of the open sky, where you point. It stuns.",
			"runes": [
				{"name": "Thunderstorm", "n": 9, "r": 200.0, "dur": 2.0, "hit_r": 80.0, "mult": 1.1, "coef": 0.3, "hunts": true, "say": "nine bolts, one after another, each on somebody's head"},
				{"name": "It Leaps On", "leaves": {"shape": "chain", "mult": 1.7, "n": 6, "r": 300.0, "coef": 0.3}, "say": "from where it strikes it leaps on through six more foes"},
				{"name": "The Hammer of Heaven", "hit_r": 215.0, "dur": 0.7, "mult": 8.5, "cd": 5.0, "say": "a moment later, one bolt as thick as a tower"},
				{"name": "The Cloud over You", "round": true, "hunts": true, "n": 14, "r": 260.0, "dur": 7.0, "hit_r": 70.0, "mult": 0.95, "coef": 0.25, "cd": 8.0, "say": "a storm goes with you for 7 s and strikes whoever is near"}]},
		{"id": "falling_sun", "tag": "power", "el": "fire", "name": "Meteor", "shape": "rain", "cost": 30, "cd": 8.0, "mult": 8.0, "heavy": true, "r": 10.0, "n": 1, "dur": 0.75, "hit_r": 185.0, "sway": "burn", "col": FIRE, "move": "shot", "text": "A burning stone out of the sky.",
			"runes": [
				{"name": "Meteor Shower", "n": 8, "r": 240.0, "dur": 2.2, "hit_r": 105.0, "mult": 2.1, "coef": 0.35, "say": "eight smaller ones over a wide ground"},
				{"name": "Molten Ground", "leaves": {"shape": "field", "mult": 0.75, "coef": 0.08, "r": 190.0, "dur": 7.0, "tick": 0.5}, "say": "the floor it lands on burns for 7 s"},
				{"name": "The Rolling Sun", "shape": "orb", "speed": 300.0, "dur": 2.6, "r": 92.0, "tick": 0.3, "mult": 1.5, "coef": 0.2, "end": 3.0, "end_r": 170.0, "look": "sun", "say": "it rolls on over everyone in its way, and bursts at the end"},
				{"name": "Two Suns", "charges": 2, "mult": 6.5, "say": "two of them, whenever you like"}]},
		{"id": "leaping_light", "tag": "strike", "el": "storm", "name": "Chain Lightning", "shape": "chain", "cost": 18, "cd": 0.3, "mult": 2.0, "coef": 0.45, "n": 5, "r": 300.0, "col": THUNDER, "move": "shot", "text": "Lightning from your hand that leaps through five foes.",
			"runes": [
				{"name": "Without End", "n": 11, "mult": 1.7, "say": "it leaps through eleven"},
				{"name": "Ball Lightning", "shape": "orb", "n": 1, "speed": 170.0, "dur": 3.4, "r": 165.0, "tick": 0.25, "mult": 0.62, "coef": 0.12, "cost": 26, "look": "spark", "say": "a slow ball of lightning that lashes out at everyone near it"},
				{"name": "Forked", "forks": 3, "n": 4, "mult": 1.5, "say": "three bolts at once, each through four foes"},
				{"name": "The Open Current", "shape": "ray", "n": 1, "spread": 0.0, "w": 60.0, "len": 430.0, "dur": 0.55, "tick": 0.11, "mult": 0.62, "coef": 0.15, "sway": "stun", "say": "lightning that pours from your hand as long as you hold it, and stuns"}]},
		{"id": "unmaking_ray", "tag": "strike", "el": "arcane", "name": "Arcane Ray", "shape": "ray", "n": 1, "spread": 0.0, "cost": 22, "cd": 0.4, "mult": 0.62, "coef": 0.2, "w": 44.0, "len": 640.0, "dur": 0.65, "tick": 0.11, "col": ARCANE, "move": "shot", "text": "A ray that goes through everything. Hold it, and turn.",
			"runes": [
				{"name": "Three Rays", "n": 3, "spread": 44.0, "mult": 0.42, "say": "three rays"},
				{"name": "Arcane Bolts", "shape": "volley", "n": 7, "spread": 130.0, "speed": 620.0, "pierce": 0, "life": 1.5, "seek": 7.0, "look": "letter", "mult": 1.0, "coef": 0.3, "say": "seven bolts that each find somebody by themselves"},
				{"name": "Black Star", "shape": "orb", "speed": 190.0, "dur": 2.6, "r": 140.0, "tick": 0.22, "pull": 230.0, "mult": 0.55, "coef": 0.12, "end": 2.6, "end_r": 190.0, "look": "star", "cost": 30, "cd": 1.2, "say": "a small star that drags everyone in and bursts"},
				{"name": "Pillar of Light", "w": 125.0, "mult": 0.75, "cost": 30, "say": "a ray three times as wide"}]}],
	"knight": [
		{"id": "shield_bash", "tag": "strike", "el": "storm", "name": "Shield Bash", "shape": "cone", "cost": 18, "cd": 0.5, "mult": 1.9, "heavy": true, "coef": 0.7, "r": 140.0, "arc": 110.0, "kb": 300.0, "col": HOLY, "move": "swing", "text": "The whole shield, in all their faces.",
			"runes": [
				{"name": "The Thrown Shield", "shape": "chain", "n": 6, "r": 320.0, "mult": 1.55, "coef": 0.4, "look": "shield", "say": "you throw it: it flies through six foes and back to your arm"},
				{"name": "Ringing Skulls", "sway": "stun weak", "say": "it stuns them, and for 4 s they strike a third softer"},
				{"name": "Wall of Iron", "shape": "wave", "n": 1, "w": 230.0, "len": 380.0, "speed": 760.0, "kb": 420.0, "mult": 1.8, "say": "the blow goes on without you, a wall that pushes everyone before it"},
				{"name": "Burning Crest", "el": "fire", "sway": "burn", "mult": 1.9, "col": FIRE, "leaves": {"shape": "field", "mult": 0.45, "coef": 0.06, "r": 105.0, "dur": 3.0, "tick": 0.5}, "say": "it sets them alight, and the floor under them"}]},
		{"id": "circling_bells", "tag": "strike", "el": "storm", "name": "Circling Bells", "shape": "spiral", "cost": 18, "cd": 0.35, "mult": 1.2, "coef": 0.4, "n": 1, "r": 300.0, "dur": 1.7, "size": 34.0, "col": HOLY, "move": "swing", "text": "A ringing hammer of light winds outward around you.",
			"runes": [
				{"name": "Three Bells", "n": 3, "mult": 0.8, "say": "three hammers at a time"},
				{"name": "The Great Bell", "size": 62.0, "mult": 1.8, "heavy": true, "say": "one huge hammer that hits far harder"},
				{"name": "Burning Bells", "el": "fire", "sway": "burn", "mult": 1.35, "r": 380.0, "dur": 2.2, "col": FIRE, "say": "it burns, and winds out much farther"},
				{"name": "They Stay with You", "shape": "orbit", "n": 4, "r": 125.0, "dur": 7.0, "tick": 0.4, "mult": 0.7, "coef": 0.2, "cost": 24, "cd": 4.0, "look": "hammers", "say": "four hammers circle you for 7 s"}]},
		{"id": "oath_wave", "tag": "power", "el": "storm", "name": "Oath Wave", "shape": "wave", "n": 1, "cost": 25, "cd": 5.0, "mult": 2.8, "heavy": true, "w": 120.0, "len": 640.0, "speed": 820.0, "sway": "stun", "col": HOLY, "move": "cut3", "text": "Break the ground with an oath: a wall of light stuns all it passes.",
			"runes": [
				{"name": "Three Oaths", "n": 3, "spread": 44.0, "mult": 2.1, "say": "three walls instead of one"},
				{"name": "Said Again", "times": 3, "mult": 1.6, "say": "three walls, one after another"},
				{"name": "Heard by All", "shape": "ring", "r": 340.0, "dur": 0.6, "mult": 2.6, "say": "it runs outward from you to every side at once"},
				{"name": "Burning Word", "el": "fire", "sway": "burn", "mult": 4.2, "col": FIRE, "say": "a wall of fire instead: far more damage, no stun"}]},
		{"id": "reaping_circle", "tag": "strike", "el": "fire", "name": "Reaping Circle", "shape": "whirl", "cost": 20, "cd": 0.2, "mult": 0.32, "coef": 0.2, "r": 125.0, "dur": 1.1, "tick": 0.14, "col": STEEL, "move": "special", "text": "Spin with the blade out and walk through them. Hold to keep turning.",
			"runes": [
				{"name": "Red Harvest", "r": 165.0, "sway": "burn", "say": "a wider circle that sets them alight"},
				{"name": "The Drawing Blade", "pull": 230.0, "say": "it drags everyone near into the blade"},
				{"name": "Thrown Blade", "shape": "orb", "n": 1, "speed": 230.0, "dur": 2.2, "r": 92.0, "tick": 0.16, "mult": 0.42, "coef": 0.12, "cd": 0.8, "cost": 26, "look": "sword", "say": "the blade goes on turning without you, straight through them"},
				{"name": "Heavy Blade", "tick": 0.24, "mult": 0.85, "heavy": true, "sway": "stun", "say": "slower turns, each a heavy blow that stuns"}]},
		{"id": "iron_charge", "tag": "move", "el": "shadow", "name": "Iron Charge", "shape": "rush", "cost": 10, "cd": 4.0, "mult": 1.9, "heavy": true, "dist": 340.0, "w": 90.0, "col": HOLY, "move": "dash", "text": "Shield up and straight through the middle of them.",
			"runes": [
				{"name": "Twice", "charges": 2, "say": "two charges, one after the other"},
				{"name": "Wake of Fire", "el": "fire", "sway": "burn", "col": FIRE, "trail": {"shape": "field", "mult": 0.5, "coef": 0.06, "r": 62.0, "dur": 4.0, "tick": 0.5}, "say": "the floor burns behind you"},
				{"name": "Broad Shoulders", "w": 160.0, "sway": "stun", "say": "much wider, and it stuns"},
				{"name": "Behind the Shield", "gift": {"guard": 0.4}, "gift_s": 5.0, "say": "for 5 s afterwards you take 40% less harm"}]},
		{"id": "falling_star", "tag": "move", "el": "fire", "name": "Falling Star", "shape": "leap", "cost": 15, "cd": 5.5, "mult": 2.6, "heavy": true, "dist": 420.0, "r": 180.0, "sway": "burn", "col": FIRE, "move": "quake", "text": "Leap and strike like a burning stone from the sky.",
			"runes": [
				{"name": "Crater", "leaves": {"shape": "field", "mult": 0.6, "coef": 0.06, "r": 175.0, "dur": 5.0, "tick": 0.5}, "say": "the floor you land on burns for 5 s"},
				{"name": "The Shock", "sway": "stun", "leaves": {"shape": "ring", "mult": 1.6, "r": 340.0, "dur": 0.55, "sway": "stun"}, "say": "a shock runs out from where you land and stuns all it passes"},
				{"name": "Two Stars", "charges": 2, "say": "two leaps, one after the other"},
				{"name": "Star of Mercy", "heal": 0.15, "gift": {"regen": 0.02}, "gift_s": 5.0, "say": "it heals 15% of your life, and 2% more every second for 5 s"}]},
		{"id": "deep_pull", "tag": "power", "el": "shadow", "name": "The Deep Pull", "shape": "pull", "cost": 20, "cd": 6.0, "mult": 2.3, "heavy": true, "r": 330.0, "sway": "stun", "col": SHADE, "move": "slam", "text": "Your weight drags every foe around to your feet, then falls on them.",
			"runes": [
				{"name": "A Hole in the World", "shape": "field", "r": 210.0, "dur": 3.0, "tick": 0.3, "pull": 270.0, "mult": 0.62, "coef": 0.15, "sway": "", "say": "it opens where you point, and goes on dragging them in for 3 s"},
				{"name": "Crushing Weight", "mult": 4.2, "say": "it falls on them far harder"},
				{"name": "Frozen Depth", "el": "frost", "sway": "chill weak", "mult": 2.6, "col": FROST, "say": "it chills instead of stunning, and leaves them weak: they deal less and take more"},
				{"name": "It Feeds You", "heal": 0.12, "gift": {"damage": 0.25}, "gift_s": 6.0, "say": "it heals 12% of your life, and for 6 s you strike 25% harder"}]},
		{"id": "hallowed_ground", "tag": "power", "el": "fire", "name": "Hallowed Ground", "shape": "field", "cost": 24, "cd": 9.0, "mult": 0.42, "coef": 0.12, "r": 175.0, "dur": 7.0, "tick": 0.5, "shelter": {"guard": 0.2}, "sway": "burn", "col": HOLY, "move": "slam", "text": "This floor is yours now. It burns them, and on it you take a fifth less harm.",
			"runes": [
				{"name": "Sanctuary", "shelter": {"guard": 0.45}, "say": "on it you take 45% less harm"},
				{"name": "Altar", "mend": 0.018, "say": "on it 1.8% of your life comes back every half second"},
				{"name": "Pyre", "mult": 0.85, "sway": "burn weak", "say": "it burns them twice as hot, and leaves them weak"},
				{"name": "The Church Walks", "round": true, "r": 160.0, "cd": 11.0, "say": "it goes where you go"}]},
		{"id": "iron_vow", "tag": "guard", "el": "frost", "name": "Iron Vow", "shape": "cry", "cost": 15, "cd": 16.0, "mult": 0.0, "r": 0.0, "dur": 6.0, "ward": 0.35, "aura": {"guard": 0.08}, "mods": {"guard": 0.45}, "col": STEEL, "move": "swing", "text": "As long as it lies on your bar you take 8% less harm. Say it aloud: a ward worth 35% of your life, and for 6 s nearly half the harm.",
			"runes": [
				{"name": "Vow of Blood", "aura": {"regen": 0.006}, "heal": 0.3, "col": BLOOD, "say": "your life comes back slowly all the time; sworn aloud, it also heals 30% at once"},
				{"name": "Vow of Wrath", "aura": {"damage": 0.12}, "mods": {"guard": 0.35, "damage": 0.6}, "col": FIRE, "say": "12% more damage all the time; sworn aloud, 60%"},
				{"name": "Vow of Thorns", "aura": {"thorns": 0.8}, "mods": {"guard": 0.45, "thorns": 2.4}, "col": STEEL, "say": "whoever strikes you is struck back; sworn aloud, four times as hard"},
				{"name": "Vow of Haste", "aura": {"attack_speed": 0.1, "move_speed": 0.05}, "mods": {"guard": 0.35, "attack_speed": 0.4, "move_speed": 0.2}, "col": STORM, "say": "10% attack speed all the time; sworn aloud, 40%, and you run faster"}]},
		{"id": "old_guard", "tag": "summon", "el": "shadow", "name": "The Old Guard", "shape": "hunt", "cost": 20, "cd": 18.0, "mult": 0.0, "n": 3, "dur": 16.0, "kind": "soldier", "mods": {"guard": 0.08}, "col": HOLY, "move": "swing", "text": "Three who died for this cause get up again and stand before you.",
			"runes": [
				{"name": "Six Shields", "n": 6, "say": "six of them"},
				{"name": "The Captain", "n": 1, "kind": "guardian", "say": "their captain alone, worth all of them"},
				{"name": "Shield Wall", "mods": {"guard": 0.28}, "say": "while they stand you take 28% less harm"},
				{"name": "For the Banner", "mods": {"guard": 0.08, "damage": 0.3}, "say": "while they stand you deal 30% more damage"}]},
		{"id": "day_of_stones", "tag": "great", "el": "fire", "name": "Day of Stones", "shape": "rain", "cost": 0, "cd": 38.0, "mult": 3.2, "heavy": true, "r": 210.0, "n": 6, "dur": 2.4, "hit_r": 135.0, "sway": "burn", "col": FIRE, "move": "quake", "text": "Six great burning stones, called down one after another.",
			"runes": [
				{"name": "One Mountain", "n": 3, "mult": 8.0, "hit_r": 215.0, "say": "three mountains instead of six stones"},
				{"name": "Hail of Stones", "n": 18, "mult": 1.6, "hit_r": 101.0, "r": 290.0, "dur": 3.0, "say": "eighteen smaller stones over a wide ground"},
				{"name": "Stones of the North", "el": "frost", "sway": "stun", "mult": 3.6, "col": FROST, "say": "stones of ice that stun"},
				{"name": "It Walks with You", "round": true, "hunts": true, "n": 12, "mult": 2.0, "dur": 6.0, "r": 300.0, "hit_r": 110.0, "say": "for 6 s twelve stones fall around you, each on somebody"}]},
		{"id": "oath_kept", "tag": "great", "el": "storm", "name": "The Oath Kept", "shape": "cry", "cost": 0, "cd": 40.0, "mult": 0.0, "r": 240.0, "dur": 13.0, "mods": {"damage": 0.7, "attack_speed": 0.3, "guard": 0.15}, "look": "halo", "sway": "stun", "col": HOLY, "move": "cut2", "text": "Every vow at once: for 13 s you strike harder and faster, and little touches you.",
			"runes": [
				{"name": "Fury of Light", "mods": {"damage": 0.55, "attack_speed": 0.3, "guard": 0.15, "splash": 0.4}, "say": "40% of every spell's damage leaps on to those beside"},
				{"name": "Iron Fury", "mods": {"damage": 0.55, "attack_speed": 0.2, "guard": 0.45, "max_health": 0.3}, "ward": 0.4, "say": "45% less harm, 30% more life and a ward while it lasts, a little less fury"},
				{"name": "Swift Fury", "mods": {"damage": 0.5, "attack_speed": 0.6, "guard": 0.1, "move_speed": 0.3, "special_cd": 0.3}, "say": "far faster hands and feet, and all spells ready 30% sooner"},
				{"name": "Red Fury", "mods": {"damage": 1.2, "attack_speed": 0.3, "lifesteal": 0.02}, "say": "+120% damage, and every blow heals you"}]}],
}

## Spells that made way for others (25 December 2026): what was learned for one is learned for the other, on the bar, in a build, wherever it stands
## in a save. One for one, so that no shard is lost.
const NOW: Dictionary = {"three_heads": "elemental", "burning_wall": "magic_circle", "winters_heart": "thunder_strike", "white_silence": "spell_boost", "hungry_dark": "unmaking_ray",
	"shadow_step": "flying_kick", "drawn_circle": "ground_strike", "walking_storm": "five_beasts", "seven_names": "seven_gates", "breath_of_dawn": "hundred_fists", "stillness": "temple_aura"}
static func now_called(id: String) -> String: return NOW.get(id, id)

static func of(cls: String) -> Array:
	return SKILLS.get(cls, []) as Array

static var _by_id: Dictionary = {}      ## spell id -> it (ids are one of a kind across the classes)
static func find(id: String) -> Dictionary:
	if _by_id.is_empty():
		for c in SKILLS:
			for s in SKILLS[c]: _by_id[s.id] = s
	return _by_id.get(id, {}) as Dictionary

static func spell(cls: String, id: String) -> Dictionary:
	for s in of(cls):
		if s.id == id: return s
	return {}

## Which of a spell's four enhancements is in use (-1: none). tree: what is learned for this class (GemData).
static func rune_of(id: String, tree: Dictionary) -> int:
	var k := int((tree.get("pick", {}) as Dictionary).get(id, -1))
	return k if (tree.get("own", {}) as Dictionary).has("%s:%d" % [id, k]) else -1

## A spell as its enhancement leaves it.
static func with_rune(s: Dictionary, k: int) -> Dictionary:
	var out := s.duplicate()
	if k >= 0:
		out.merge((s.runes as Array)[k] as Dictionary, true)
		out["name"] = s.name
	return out

## Is this spell meant by `who`: its id, "tag:<its tag>" or "*"?
static func meant(who: String, s: Dictionary) -> bool:
	return who == "*" or who == s.get("id", "") or (who.begins_with("tag:") and who.substr(4) == s.get("tag", ""))
