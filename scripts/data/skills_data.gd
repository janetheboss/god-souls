class_name SkillsData
extends RefCounted
## Twelve or thirteen spells for each class (the knight has seventeen), his from the start; any four lie on Q W E R. SkillRunner plays them from a few shapes.
## tag: strike (cheap, again and again), move, power (every few seconds), guard, summon, great (rare and huge): what items speak of.
## mult: damage of one hit in SECONDS OF PLAIN BLOWS, so every class is measured alike. cost: Power. cd: seconds.
## coef: how much one hit counts for things that happen "on hit" (1 for a great blow, little for a tick). heavy: counts as a heavy attack.
## sway: what a hit leaves (burn, chill, poison, plague, stun, doom, weak, brand; more than one with a space between). move: the painted attack he does. runes: four enhancements, bought at the
## altar, one in use (merged over the spell, so it may even give it another shape), and what each says. Which keys a shape reads: READS (tests hold every enhancement and item to it).
## charges: how many casts can wait. gift, gift_s: stats he has for so many seconds after it. aura: stats he has while it lies on the bar. grace: seconds nothing hurts him.
## also / leaves: another shape that comes with it / where it ends, with its own mult.
## What pays for the rest (FUEL in ClassData): gain: so much of it at once. next: his next spell that deals damage strikes so much harder. cools: seconds off all others.
## frees: a hit makes that spell ready, and for nothing, once. fixed: nothing shortens its cooldown. turns (turns_s): struck as that beast, who he then stays (at least so long).
## hold, venom: its stun and chill last, its poison bites, so many times as much. While a cry is upon him: answer: every blow that lands also sets this off (rest: seconds
## between); salvo: this goes off by itself (every); grows: its mods grow by this each second; saves: death is refused once (life, grace; then mods for s, burst, all ready).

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

const ALL_READ: Array[String] = ["mult", "cost", "cd", "coef", "sway", "el", "col", "heavy", "name", "say", "tag", "shape", "charges", "gift", "gift_s", "aura", "grace", "also", "brand", "gain", "next", "cools", "frees", "fixed", "turns", "turns_s", "hold", "venom", "close"]
const READS: Dictionary = {
	"whirl": ["r", "dur", "tick", "pull", "look"], "wave": ["n", "spread", "w", "len", "speed", "look", "kb", "times", "once"], "ray": ["n", "spread", "w", "len", "dur", "tick"], "volley": ["n", "spread", "speed", "pierce", "life", "look", "seek", "size", "shards", "leaves", "back", "once"],
	"leap": ["dist", "r", "heal", "leaves", "look", "air"], "rush": ["dist", "w", "look", "leaves", "trail", "haul"], "blink": ["dist", "r", "leave", "leaves"], "nova": ["r", "kb", "heal", "wait", "times", "leaves", "look"], "ring": ["r", "dur", "kb", "look"],
	"cone": ["r", "arc", "kb", "look", "times", "gap", "leaves", "step"], "pull": ["r", "heal", "look"], "smoke": ["r", "dur", "hide"], "chain": ["n", "r", "forks", "look", "leaves"], "orbit": ["n", "r", "dur", "tick", "swarm", "look"],
	"cry": ["r", "dur", "mods", "heal", "ward", "look", "leaves", "hide", "answer", "salvo", "grows", "saves"], "spiral": ["n", "r", "dur", "size"], "strikes": ["n", "r", "hit_r", "free", "leaves"], "hunt": ["n", "dur", "kind", "mods", "heal"],
	"field": ["r", "dur", "tick", "n", "kb", "pull", "row", "shelter", "mend", "round", "look"], "rain": ["r", "n", "dur", "hit_r", "below", "leaves", "round", "look", "hunts"], "sentry": ["dur", "rate", "r", "speed", "max", "heads", "round"],
	"strafe": ["dur", "rate", "n", "r", "pierce"], "bomb": ["n", "spread", "speed", "r", "life", "size", "leaves", "look", "seek", "aimed"], "flip": ["dist", "leaves"], "vow": ["mods", "saves"], "ride": ["dur", "speed", "r", "tick", "kb", "pull", "trail", "leaves"],
	"orb": ["n", "spread", "speed", "dur", "r", "tick", "pull", "kb", "end", "end_r", "look", "round", "hunts"]}

const SKILLS: Dictionary = {
	"hunter": [
		{"id": "splinter_volley", "tag": "strike", "el": "storm", "name": "Multishot", "shape": "volley", "cost": 20, "cd": 0.3, "mult": 1.3, "coef": 0.5, "n": 11, "spread": 62.0, "speed": 1050.0, "pierce": 1, "once": true, "col": STEEL, "move": "shoot", "text": "A whole volley at once: eleven arrows in a wide fan, and nobody in it is missed.",
			"runes": [
				{"name": "Arrows of Fire", "el": "fire", "sway": "burn", "mult": 1.5, "col": FIRE, "say": "they deal fire damage, and whoever they hit burns"},
				{"name": "Arrows of Frost", "el": "frost", "sway": "chill", "mult": 1.45, "col": FROST, "say": "they deal frost damage, and whoever they hit is slowed"},
				{"name": "Arrows of Powder", "el": "fire", "pierce": 0, "mult": 0.9, "col": Color(1.0, 0.72, 0.3), "leaves": {"shape": "nova", "mult": 0.4, "coef": 0.05, "r": 78.0}, "say": "every arrow explodes where it hits"},
				{"name": "Arrows of Lightning", "mult": 1.25, "col": THUNDER, "leaves": {"shape": "chain", "mult": 0.45, "coef": 0.05, "n": 2, "r": 210.0}, "say": "lightning leaps from whoever they hit to two foes close by"}]},
		{"id": "tumble", "tag": "move", "el": "fire", "name": "Back Flip", "shape": "flip", "cost": 24, "cd": 0.8, "mult": 0.0, "coef": 0.4, "dist": 270.0, "col": STEEL, "move": "shoot", "text": "Head over heels, the way you walk, or backwards out of reach if you stand. Nothing touches you in the air.",
			"runes": [
				{"name": "Iron Landing", "cost": 0, "cd": 6.0, "gift": {"guard": 0.4}, "gift_s": 4.0, "col": HOLY, "say": "it costs no Fury and is ready every 6 s; for 4 s afterwards you take 40% less harm"},
				{"name": "Light Feet", "cost": 9, "say": "it costs barely a third of the Fury"},
				{"name": "Parting Gift", "sway": "stun", "col": FIRE, "leaves": {"shape": "nova", "look": "charge", "wait": 0.35, "mult": 3.0, "r": 155.0, "kb": 160.0}, "say": "you leave a charge where you stood: it blows up and stuns whoever came after you"},
				{"name": "Arrows in the Air", "el": "storm", "also": {"shape": "volley", "mult": 0.35, "coef": 0.2, "n": 8, "spread": 360.0, "speed": 900.0, "pierce": 0, "life": 0.8, "seek": 7.0, "look": "arrow"}, "say": "eight arrows as you turn over, and each finds somebody"}]},
		{"id": "night_companions", "tag": "summon", "el": "shadow", "name": "Companion", "shape": "hunt", "cost": 15, "cd": 18.0, "mult": 0.0, "n": 1, "dur": 60.0, "kind": "fox", "col": LEAF, "move": "special", "text": "You whistle, and a fox comes out of the dark. It fights at your side for a minute, and whoever it bites takes more harm.",
			"runes": [
				{"name": "The Crow", "kind": "pet_crow", "mods": {"crit": 0.12}, "col": SHADE, "say": "a crow: its feathers mark their prey, and you strike critically 12% more often"},
				{"name": "The Wolf", "kind": "pet_wolf", "mods": {"damage": 0.15}, "col": STEEL, "say": "a wolf: it throws itself at them and bites hard, and you deal 15% more damage"},
				{"name": "The Bat", "kind": "pet_bat", "mods": {"lifesteal": 0.02, "power_regen": 6.0}, "col": BLOOD, "say": "a bat: your blows heal you, and 6 Fury more comes back every second"},
				{"name": "The Cat", "kind": "pet_cat", "mods": {"dodge": 0.15, "move_speed": 0.12}, "col": THUNDER, "say": "a black cat with quick claws: you dodge 15% of all blows and run 12% faster"}]},
		{"id": "thrown_knife", "tag": "power", "el": "shadow", "name": "Knife Throw", "shape": "volley", "cost": 14, "cd": 4.0, "mult": 8.0, "coef": 0.8, "heavy": true, "n": 1, "spread": 0.0, "speed": 1250.0, "pierce": 0, "life": 0.75, "size": 2.0, "look": "knife", "col": STEEL, "move": "throw", "text": "One heavy knife, thrown hard.",
			"runes": [
				{"name": "Quick Hands", "cd": 2.0, "say": "ready again in half the time"},
				{"name": "Always Moving", "gift": {"move_speed": 0.45}, "gift_s": 4.0, "col": AIR, "say": "for 4 s after the throw you run 45% faster"},
				{"name": "Between the Ribs", "mult": 15.0, "col": BLOOD, "say": "it strikes nearly twice as hard"},
				{"name": "And Away", "frees": "tumble", "col": LEAF, "say": "when it hits somebody your next Back Flip is ready at once and costs nothing"}]},
		{"id": "avatar_of_vengeance", "tag": "great", "el": "fire", "name": "Avatar of Vengeance", "shape": "cry", "cost": 0, "cd": 45.0, "mult": 0.0, "r": 220.0, "dur": 15.0, "sway": "stun", "look": "wings", "mods": {"damage": 0.5, "attack_speed": 0.15, "power_regen": 14.0}, "col": BLOOD, "move": "special", "text": "Black wings open on your back. For 15 s you are vengeance itself: faster, stronger, and Fury pours in.",
			"runes": [
				{"name": "Grenades", "answer": {"rest": 0.4, "shape": "bomb", "el": "fire", "sway": "burn", "mult": 0.55, "coef": 0.0, "n": 1, "spread": 0.0, "speed": 720.0, "r": 95.0, "life": 0.85, "size": 0.9, "look": "grenade"}, "col": FIRE, "say": "when you deal damage you also throw a grenade at them, again and again"},
				{"name": "Rockets", "salvo": {"every": 0.8, "shape": "bomb", "el": "fire", "mult": 0.45, "coef": 0.0, "n": 3, "spread": 80.0, "speed": 660.0, "r": 82.0, "life": 1.4, "seek": 7.0, "size": 0.9, "look": "rocket"}, "col": Color(1.0, 0.6, 0.25), "say": "rockets fly from your wings all the while, three at a time, and find somebody"},
				{"name": "Wings of Iron", "mods": {"damage": 0.5, "attack_speed": 0.15, "power_regen": 14.0, "guard": 0.45, "max_health": 0.4}, "ward": 0.4, "col": STEEL, "say": "you also take 45% less harm, have 40% more life and a ward"},
				{"name": "No Mercy", "mods": {"damage": 1.3, "attack_speed": 0.15, "power_regen": 14.0}, "say": "you deal 130% more damage instead of 50%"}]},
		{"id": "laden_arrow", "tag": "power", "el": "storm", "name": "Laden Arrow", "shape": "bomb", "cost": 24, "cd": 3.0, "mult": 3.6, "coef": 0.4, "n": 1, "spread": 0.0, "speed": 1050.0, "r": 150.0, "life": 0.9, "size": 2.0, "aimed": true, "look": "arrow", "col": STEEL, "move": "shoot", "text": "An arrow with something heavy at its tip. It bursts where you point, over everyone there.",
			"runes": [
				{"name": "A Head of Venom", "el": "shadow", "sway": "poison", "mult": 2.9, "col": VENOM, "leaves": {"shape": "field", "mult": 0.15, "coef": 0.05, "r": 150.0, "dur": 5.0, "tick": 0.5}, "say": "it poisons them, and a cloud of venom stays for 5 s"},
				{"name": "A Head of Ice", "el": "frost", "sway": "stun chill", "mult": 3.8, "col": FROST, "say": "it freezes them where they stand, and they are slow when they thaw"},
				{"name": "A Head of Fire", "el": "fire", "sway": "burn", "mult": 3.3, "col": FIRE, "leaves": {"shape": "field", "mult": 0.15, "coef": 0.05, "r": 145.0, "dur": 5.0, "tick": 0.5}, "say": "it sets them alight, and the floor burns on for 5 s"},
				{"name": "A Head of Thunder", "sway": "stun", "hold": 2.0, "mult": 3.4, "col": THUNDER, "say": "it stuns them, for twice as long as anything else does"}]},
		{"id": "shadow_cloak", "tag": "guard", "el": "shadow", "name": "Shadow Cloak", "shape": "cry", "cost": 15, "cd": 18.0, "mult": 0.0, "r": 0.0, "dur": 10.0, "mods": {"guard": 0.3, "move_speed": 0.1}, "look": "cloak", "col": Color(0.45, 0.52, 0.85), "move": "special", "text": "A cloak of shadow falls about you. For 10 s you take 30% less harm and run 10% faster.",
			"runes": [
				{"name": "Cloak of Mist", "mods": {"guard": 0.3, "move_speed": 0.1, "dodge": 0.4}, "col": AIR, "say": "you also dodge 40% of all blows"},
				{"name": "Cloak of Plenty", "mods": {"guard": 0.3, "move_speed": 0.1, "cost_red": 0.35, "power_regen": 9.0}, "col": FIRE, "say": "your spells also cost 35% less, and 9 Fury more comes back every second"},
				{"name": "Cloak of the Bat", "mods": {"guard": 0.3, "move_speed": 0.35, "lifesteal": 0.03}, "col": BLOOD, "say": "you run 35% faster, and your blows heal you"},
				{"name": "The Headsman's Cloak", "mods": {"guard": 0.3, "move_speed": 0.1, "damage": 0.7}, "col": SHADE, "say": "you also deal 70% more damage"}]},
		{"id": "triple_shot", "tag": "strike", "el": "storm", "name": "Triple Shot", "shape": "volley", "cost": 0, "cd": 0.6, "gain": 10.0, "mult": 0.33, "coef": 0.2, "n": 3, "spread": 13.0, "speed": 1200.0, "pierce": 0, "life": 0.28, "look": "arrow", "col": STEEL, "move": "shoot", "text": "Three arrows into whoever stands close. It costs nothing and brings 10 Fury.",
			"runes": [
				{"name": "Blood Up", "gain": 18.0, "col": BLOOD, "say": "it brings 18 Fury"},
				{"name": "The One After", "next": 0.6, "col": FIRE, "say": "the next spell of yours that deals damage deals 60% more"},
				{"name": "Steady Breath", "cools": 0.5, "col": AIR, "say": "each takes half a second off the cooldowns of all your other spells"},
				{"name": "Burning Points", "el": "fire", "sway": "burn", "mult": 0.4, "col": FIRE, "say": "they burn"}]},
		{"id": "undying_rage", "tag": "guard", "el": "shadow", "name": "Undying Rage", "shape": "vow", "cost": 0, "cd": 90.0, "fixed": true, "mult": 0.0, "saves": {"life": 0.25, "grace": 4.0}, "col": BLOOD, "move": "special", "text": "You refuse to die. It lies upon you until death comes: then you stand again with a quarter of your life, and nothing can hurt you for 4 s. Then 90 s must pass, and quicker spells do not shorten them.",
			"runes": [
				{"name": "Blood for Blood", "mods": {"damage": 0.4}, "saves": {"life": 0.25, "grace": 4.0, "mods": {"damage": 2.0}, "s": 8.0}, "say": "you deal 40% more damage while it lies upon you, and 200% more for 8 s when it saves you"},
				{"name": "The Debt Falls Due", "mods": {"guard": 0.12}, "col": SHADE, "saves": {"life": 0.25, "grace": 4.0, "burst": {"shape": "nova", "mult": 32.0, "r": 430.0, "kb": 320.0, "sway": "stun", "heavy": true}}, "say": "you take 12% less harm while it lies upon you, and the death you refuse breaks out of you: an enormous blast that few outlive"},
				{"name": "Drink Them Dry", "mods": {"lifesteal": 0.015}, "col": Color(1.0, 0.4, 0.45), "saves": {"life": 1.0, "grace": 4.0, "mods": {"lifesteal": 0.06, "attack_speed": 0.3}, "s": 10.0}, "say": "your blows heal you while it lies upon you, and you rise with all your life, drinking four times as deep for 10 s"},
				{"name": "Never Again", "mods": {"power_regen": 8.0}, "col": FIRE, "saves": {"life": 0.25, "grace": 4.0, "all": true, "mods": {"power_regen": 45.0, "move_speed": 0.3, "attack_speed": 0.4}, "s": 10.0}, "say": "8 Fury more every second while it lies upon you, and when it saves you every spell is ready, your Fury is full, and for 10 s it hardly runs out"}]},
		{"id": "cover_of_night", "tag": "guard", "el": "shadow", "name": "Cover of Night", "shape": "cry", "cost": 0, "cd": 16.0, "gain": 45.0, "mult": 0.0, "r": 0.0, "dur": 3.0, "hide": 1.5, "mods": {"move_speed": 0.15}, "look": "dark", "col": SHADE, "move": "special", "text": "The dark closes over you and gives you back 45 Fury. For a moment nobody sees you, and the blow you come back with strikes for 2.5 times as much.",
			"runes": [
				{"name": "Full Fury", "gain": 100.0, "cd": 20.0, "col": FIRE, "say": "it gives you all of your Fury back"},
				{"name": "The Longer Night", "dur": 4.5, "hide": 4.5, "say": "nobody sees you for 4.5 s"},
				{"name": "The Kind Dark", "heal": 0.25, "mods": {"move_speed": 0.15, "regen": 0.03}, "col": LEAF, "say": "it also heals a quarter of your life, and goes on healing while it lasts"},
				{"name": "Night Breaks Out", "sway": "chill weak", "also": {"shape": "nova", "mult": 3.4, "r": 270.0}, "say": "it bursts out of you: whoever stands near is struck, slowed and left weak"}]},
		{"id": "knife_fan", "tag": "power", "el": "frost", "name": "Fan of Knives", "shape": "volley", "cost": 20, "cd": 2.5, "mult": 1.1, "coef": 0.25, "n": 16, "spread": 360.0, "speed": 1000.0, "pierce": 2, "life": 0.36, "look": "knife", "col": STEEL, "move": "throw", "text": "Sixteen knives out of your sleeves, one to every side.",
			"runes": [
				{"name": "They Come Back", "back": true, "say": "they turn round in the air, fly back to you, and cut everyone a second time"},
				{"name": "Dancing Knives", "shape": "orbit", "n": 7, "r": 115.0, "dur": 7.0, "tick": 0.35, "mult": 0.55, "coef": 0.12, "cd": 6.0, "look": "dagger", "say": "they do not fly off: seven knives circle you for 7 s"},
				{"name": "Every Knife Knows a Name", "seek": 8.0, "life": 0.85, "pierce": 0, "mult": 0.6, "sway": "doom", "col": BLOOD, "say": "each knife finds somebody, and those who die of it burst"},
				{"name": "Coat of Knives", "gift": {"guard": 0.2, "thorns": 0.6}, "gift_s": 6.0, "col": Color(0.6, 0.7, 0.85), "say": "for 6 s you wear the rest of them: 20% less harm, and whoever strikes you is cut"}]},
		{"id": "watcher", "tag": "summon", "el": "shadow", "name": "Turret", "shape": "sentry", "heads": 1, "cost": 25, "cd": 7.0, "mult": 0.55, "coef": 0.2, "dur": 12.0, "rate": 0.4, "r": 460.0, "speed": 1100.0, "max": 1, "col": SHADE, "move": "shoot", "text": "Set down a little turret. It shoots whatever it sees.",
			"runes": [
				{"name": "Three Barrels", "heads": 3, "mult": 0.3, "say": "it shoots at three foes at once"},
				{"name": "Twin Turrets", "max": 2, "charges": 2, "say": "two may stand at once, and two can be set down at once"},
				{"name": "Cold Turret", "el": "frost", "rate": 0.3, "sway": "chill", "col": FROST, "say": "it shoots faster and chills"},
				{"name": "It Follows You", "round": true, "rate": 0.34, "say": "it rides along with you, and shoots faster"}]},
		{"id": "running_fire", "tag": "strike", "el": "storm", "name": "Running Fire", "shape": "strafe", "cost": 24, "cd": 0.4, "mult": 0.62, "coef": 0.3, "dur": 1.3, "rate": 0.11, "n": 1, "r": 430.0, "pierce": 0, "col": STEEL, "move": "shoot", "text": "Shoot as you run, at whoever is nearest. Hold to keep on.",
			"runes": [
				{"name": "Two at a Time", "n": 2, "mult": 0.44, "say": "two arrows to the two nearest foes"},
				{"name": "Burning Heads", "el": "fire", "sway": "burn", "mult": 0.72, "col": FIRE, "say": "every arrow burns"},
				{"name": "Straight Through", "pierce": 4, "mult": 0.72, "say": "harder arrows that go through four foes"},
				{"name": "Like a Shadow", "gift": {"dodge": 0.35, "move_speed": 0.25}, "gift_s": 2.5, "say": "while you shoot you dodge 35% of all blows and run faster"}]}],
	"druid": [
		{"id": "cutting_gale", "tag": "strike", "el": "storm", "name": "Cutting Gale", "shape": "wave", "n": 1, "cost": 0, "cd": 0.6, "gain": 9.0, "mult": 0.85, "coef": 0.45, "w": 105.0, "len": 500.0, "speed": 900.0, "col": AIR, "move": "special", "text": "A blade of wind that cuts through all in its way. It costs nothing and brings 9 Spirit.",
			"runes": [
				{"name": "Three Gales", "n": 3, "spread": 40.0, "mult": 0.65, "say": "three gales instead of one"},
				{"name": "The Ring of Wind", "shape": "ring", "r": 240.0, "dur": 0.5, "kb": 260.0, "mult": 0.85, "look": "wind", "say": "it breaks out to every side and throws them back"},
				{"name": "Winter Gale", "el": "frost", "sway": "chill", "w": 165.0, "len": 820.0, "col": FROST, "say": "wider, across the whole room, and it chills"},
				{"name": "Following Wind", "gain": 15.0, "gift": {"move_speed": 0.2}, "gift_s": 3.0, "col": LEAF, "say": "it brings 15 Spirit, and carries you: you run 20% faster"}]},
		{"id": "rending_claws", "tag": "strike", "el": "shadow", "name": "Rending Claws", "shape": "cone", "turns": "wolf", "cost": 20, "cd": 0.4, "mult": 1.25, "coef": 0.3, "r": 140.0, "arc": 120.0, "kb": 0.0, "times": 3, "gap": 0.1, "step": 70.0, "look": "claws", "col": Color(0.8, 0.88, 1.0), "move": "special", "text": "You are the wolf: you throw yourself at them and tear three times before they can turn.",
			"runes": [
				{"name": "They Feed You", "gift": {"lifesteal": 0.035, "attack_speed": 0.2}, "gift_s": 4.0, "col": BLOOD, "say": "for 4 s afterwards every wound heals you, and you strike 20% faster"},
				{"name": "Rotten Claws", "sway": "poison", "venom": 1.8, "col": VENOM, "say": "the wounds fester: a strong poison"},
				{"name": "Storm in the Claws", "el": "storm", "col": THUNDER, "leaves": {"shape": "chain", "mult": 1.5, "coef": 0.2, "n": 4, "r": 240.0}, "say": "lightning leaps on from them through four more"},
				{"name": "The Pounce", "shape": "leap", "dist": 400.0, "r": 145.0, "mult": 3.4, "coef": 0.5, "say": "you spring on them from across the room"}]},
		{"id": "crushing_paws", "tag": "strike", "el": "frost", "name": "Crushing Paws", "shape": "cone", "turns": "bear", "cost": 22, "cd": 0.7, "mult": 2.7, "coef": 0.6, "heavy": true, "r": 190.0, "arc": 165.0, "kb": 170.0, "step": 40.0, "look": "paw", "col": STONE, "move": "paw", "text": "You are the bear. One paw, as wide as a cart, goes through all of them, and teeth of rock stand up out of the floor behind it.",
			"runes": [
				{"name": "The Floor Rises", "shape": "wave", "n": 1, "w": 165.0, "len": 600.0, "speed": 950.0, "kb": 120.0, "look": "teeth", "mult": 2.6, "say": "the blow runs on through the floor: rows of rock teeth across the whole room"},
				{"name": "Both Paws", "shape": "nova", "r": 215.0, "kb": 60.0, "sway": "stun", "look": "slam", "mult": 3.2, "move": "quake", "say": "you rear up and both paws come down: everyone around you is struck and stunned"},
				{"name": "Bear Hug", "shape": "pull", "r": 340.0, "look": "stone", "heal": 0.03, "mult": 5.4, "cd": 1.0, "move": "quake", "col": Color(0.95, 0.55, 0.4), "say": "you rake them all in from far around and crush them against your chest, and it heals 3% of your life"},
				{"name": "Left, Right, Left", "times": 3, "gap": 0.17, "mult": 1.25, "gift": {"lifesteal": 0.03}, "gift_s": 3.0, "col": BLOOD, "say": "three blows, one paw after the other, and for 3 s your blows heal you"}]},
		{"id": "clashing_earth", "tag": "strike", "el": "frost", "name": "Clashing Earth", "shape": "rain", "cost": 20, "cd": 0.5, "mult": 2.2, "coef": 0.6, "heavy": true, "r": 4.0, "n": 1, "dur": 0.24, "hit_r": 98.0, "look": "slabs", "col": STONE, "move": "special", "text": "Two walls of earth stand up on either side of them, and clap shut.",
			"runes": [
				{"name": "It Goes on Shaking", "sway": "chill", "leaves": {"shape": "field", "mult": 0.12, "coef": 0.06, "r": 120.0, "dur": 3.5, "tick": 0.5, "look": "earth"}, "say": "the floor there heaves for 3.5 s more, and slows them"},
				{"name": "Five Graves", "n": 5, "r": 190.0, "dur": 0.9, "hunts": true, "hit_r": 85.0, "mult": 0.75, "coef": 0.3, "say": "five times over, each on somebody"},
				{"name": "Buried to the Knee", "sway": "stun", "say": "whoever stood there is stunned"},
				{"name": "The Rift", "shape": "wave", "n": 1, "w": 120.0, "len": 700.0, "speed": 950.0, "look": "fissure", "mult": 3.0, "say": "the earth tears open in a long line instead"}]},
		{"id": "whirlwind_child", "tag": "strike", "el": "storm", "name": "Child of the Whirlwind", "shape": "orb", "n": 1, "cost": 24, "cd": 0.7, "mult": 0.75, "coef": 0.15, "speed": 170.0, "dur": 3.2, "r": 84.0, "tick": 0.25, "pull": 120.0, "look": "wind", "col": FROST, "move": "special", "text": "A small storm that wanders off and drags them along.",
			"runes": [
				{"name": "Triplets", "n": 3, "spread": 60.0, "mult": 0.36, "say": "three of them"},
				{"name": "Elder Storm", "r": 140.0, "mult": 0.75, "pull": 190.0, "cost": 30, "say": "a far wider storm that drags harder"},
				{"name": "It Goes After Them", "hunts": true, "speed": 240.0, "dur": 3.2, "mult": 0.38, "say": "it follows whoever is nearest and does not let go"},
				{"name": "The Eye", "round": true, "r": 120.0, "dur": 5.0, "cd": 3.0, "mult": 0.6, "say": "it stays with you: you walk in the eye of it"}]},
		{"id": "storm_call", "tag": "power", "el": "storm", "name": "Storm Call", "shape": "rain", "cost": 25, "cd": 7.0, "mult": 2.6, "coef": 0.3, "r": 190.0, "n": 9, "dur": 2.2, "hit_r": 74.0, "look": "sky", "col": STORM, "move": "special", "text": "Nine bolts of lightning where you point.",
			"runes": [
				{"name": "Hurricane", "round": true, "r": 230.0, "dur": 6.0, "n": 19, "say": "it breaks around you for 6 s and goes where you go"},
				{"name": "It Hunts", "hunts": true, "r": 260.0, "mult": 1.9, "say": "every bolt falls on somebody"},
				{"name": "One Bolt", "n": 1, "r": 4.0, "dur": 0.5, "hit_r": 190.0, "mult": 16.0, "heavy": true, "sway": "stun", "say": "a single bolt as thick as an oak"},
				{"name": "Stunning Bolts", "sway": "stun", "mult": 2.7, "say": "they stun"}]},
		{"id": "rolling_stone", "tag": "power", "el": "frost", "name": "Rolling Stone", "shape": "orb", "n": 1, "cost": 25, "cd": 4.5, "mult": 4.0, "heavy": true, "coef": 0.5, "speed": 330.0, "dur": 2.2, "r": 78.0, "tick": 0.4, "kb": 160.0, "look": "stone", "sway": "stun", "col": STONE, "move": "special", "text": "A boulder that rolls over everything and pushes the rest before it.",
			"runes": [
				{"name": "Mountain Child", "r": 132.0, "mult": 5.0, "say": "a far greater stone"},
				{"name": "Three Stones", "n": 3, "spread": 46.0, "mult": 2.3, "say": "three smaller stones"},
				{"name": "Burning Stone", "el": "fire", "sway": "burn", "mult": 4.4, "end": 5.0, "end_r": 165.0, "col": FIRE, "say": "it burns, and bursts at the end of its way"},
				{"name": "Loose Scree", "charges": 3, "mult": 3.6, "say": "three of them, whenever you like"}]},
		{"id": "rabid_bite", "tag": "power", "el": "shadow", "name": "Rabid Bite", "shape": "cone", "turns": "wolf", "cost": 20, "cd": 3.5, "mult": 2.5, "coef": 0.5, "r": 140.0, "arc": 115.0, "kb": 0.0, "step": 60.0, "sway": "plague", "venom": 4.0, "look": "claws", "col": VENOM, "move": "special", "text": "The wolf bites, and the bite is sick: a poison that passes from the dying to the living.",
			"runes": [
				{"name": "Black Fever", "venom": 8.0, "say": "the poison bites twice as hard"},
				{"name": "Everyone Is Bitten", "shape": "nova", "r": 255.0, "mult": 2.4, "say": "you are among all of them at once: everyone around you is sick"},
				{"name": "It Eats at Them", "sway": "plague weak chill", "say": "the sick are slow, weak, and take more harm"},
				{"name": "Mad with It", "gift": {"attack_speed": 0.25, "damage": 0.1}, "gift_s": 6.0, "col": BLOOD, "say": "it is in you as well: for 6 s you strike 25% faster and 10% harder"}]},
		{"id": "trample", "tag": "move", "el": "frost", "name": "Trampling Bear", "shape": "rush", "turns": "bear", "cost": 12, "cd": 4.0, "mult": 3.4, "coef": 0.5, "heavy": true, "dist": 430.0, "w": 135.0, "sway": "stun", "look": "stampede", "col": STONE, "move": "dash", "text": "You are the bear, and you do not go round them. The floor breaks up on both sides of your way, and whoever you run over is stunned.",
			"runes": [
				{"name": "Avalanche", "also": {"shape": "orb", "look": "stone", "n": 3, "spread": 44.0, "speed": 430.0, "dur": 1.5, "r": 62.0, "tick": 0.3, "mult": 1.0, "coef": 0.1, "kb": 160.0}, "say": "three boulders break loose and roll on ahead of you"},
				{"name": "Dragged Along", "haul": true, "leaves": {"shape": "nova", "look": "slam", "mult": 4.6, "r": 205.0}, "say": "whoever you run into goes with you to the end, and there you smash them all into the floor"},
				{"name": "Torn Floor", "trail": {"shape": "field", "mult": 0.32, "coef": 0.06, "r": 74.0, "dur": 4.0, "tick": 0.5, "look": "earth"}, "say": "the floor goes on breaking behind you for 4 s"},
				{"name": "Nothing Stops You", "charges": 2, "gift": {"guard": 0.3, "free": 1.0}, "gift_s": 4.0, "say": "two charges, one after the other; for 4 s after each you take 30% less harm and nothing holds or stuns you"}]},
		{"id": "stone_bulwark", "tag": "guard", "el": "frost", "name": "Living Stone", "shape": "cry", "cost": 15, "cd": 14.0, "mult": 0.0, "r": 0.0, "dur": 6.0, "ward": 0.35, "mods": {"guard": 0.35}, "look": "rocks", "col": STONE, "move": "special", "text": "Stones get up out of the floor and turn about you: a ward worth 35% of your life, and for 6 s a third less harm.",
			"runes": [
				{"name": "It Bursts", "leaves": {"shape": "nova", "mult": 4.5, "r": 235.0, "kb": 220.0, "sway": "stun"}, "say": "when it is over the stones fly out: they strike and stun everyone around"},
				{"name": "Howl of Blood", "el": "shadow", "turns": "wolf", "look": "", "heal": 0.3, "dur": 8.0, "ward": 0.1, "mods": {"attack_speed": 0.4, "crit": 0.12}, "col": BLOOD, "say": "you howl as the wolf instead: it heals 30% of your life, and for 8 s you strike 40% faster and critically more often"},
				{"name": "Roar of the Old Bear", "turns": "bear", "look": "", "sway": "weak chill", "also": {"shape": "nova", "mult": 1.0, "r": 300.0}, "mods": {"guard": 0.45}, "col": Color(1.0, 0.8, 0.5), "say": "you roar as the bear instead: all around are slow and weak, and you take 45% less harm"},
				{"name": "Cloak of Winds", "el": "storm", "look": "", "mods": {"guard": 0.4, "dodge": 0.15}, "also": {"shape": "field", "mult": 0.3, "coef": 0.04, "r": 165.0, "dur": 6.0, "tick": 0.4, "kb": 190.0, "round": true, "look": "gale"}, "col": AIR, "say": "winds turn about you instead: they throw back whoever comes near, and you take 40% less harm"}]},
		{"id": "great_hunt", "tag": "summon", "el": "shadow", "name": "The Great Hunt", "shape": "hunt", "cost": 0, "cd": 26.0, "n": 3, "dur": 16.0, "mult": 0.0, "kind": "hound", "mods": {"attack_speed": 0.15}, "col": FROST, "move": "special", "text": "Three spirit wolves hunt at your side, and you hunt faster with them.",
			"runes": [
				{"name": "Six Wolves", "n": 6, "say": "six wolves"},
				{"name": "The Dire Pack", "n": 2, "mods": {"attack_speed": 0.15, "minion_dmg": 1.4}, "say": "two wolves, each far stronger"},
				{"name": "Ravens of the Wood", "n": 5, "kind": "crow", "mods": {"crit": 0.08}, "say": "five spirit ravens instead: they mark their prey from the air, and you strike critically 8% more often"},
				{"name": "The Strangling Vine", "shape": "rain", "cd": 12.0, "mult": 1.7, "coef": 0.2, "n": 14, "r": 330.0, "dur": 1.0, "hit_r": 72.0, "round": true, "hunts": true, "below": true, "sway": "stun poison", "venom": 2.0, "col": VENOM, "say": "the wood itself comes instead: vines break out under everyone near, hold them and poison them"}]},
		{"id": "great_bear", "tag": "great", "el": "frost", "name": "The Great Bear", "shape": "cry", "turns": "bear", "turns_s": 12.0, "cost": 0, "cd": 45.0, "mult": 0.0, "r": 220.0, "dur": 12.0, "sway": "stun", "mods": {"damage": 0.7, "guard": 0.2, "attack_speed": 0.15}, "answer": {"rest": 0.5, "shape": "nova", "look": "slam", "mult": 1.1, "coef": 0.0, "r": 165.0}, "col": Color(1.0, 0.45, 0.25), "move": "special", "text": "For 12 s you are the oldest bear there is, a head taller than any other, and the ground breaks under every blow you land.",
			"runes": [
				{"name": "It Grows", "grows": {"damage": 0.13}, "say": "with every second you grow, and deal 13% more damage"},
				{"name": "Too Old to Die", "mods": {"damage": 0.5, "guard": 0.45, "attack_speed": 0.15}, "saves": {"life": 0.4, "grace": 2.0}, "col": STONE, "say": "you take 45% less harm, and once in that time death is refused: you rise with 40% of your life"},
				{"name": "The Mountain Comes Along", "salvo": {"every": 0.9, "shape": "rain", "look": "boulder", "n": 1, "r": 420.0, "hunts": true, "dur": 0.5, "hit_r": 125.0, "mult": 3.2, "coef": 0.0, "sway": "stun"}, "col": STONE, "say": "all the while boulders come down, one after another, each on somebody near you, and stun"},
				{"name": "Moon-Mad", "shape": "strikes", "turns": "wolf", "turns_s": 6.0, "cd": 34.0, "mult": 5.0, "heavy": true, "n": 11, "r": 460.0, "hit_r": 105.0, "col": Color(0.75, 0.85, 1.0), "say": "the wolf instead: you are gone, and eleven times you tear at them out of nowhere"}]},
		{"id": "the_uprooting", "tag": "great", "el": "storm", "name": "The Uprooting", "shape": "rain", "cost": 0, "cd": 38.0, "mult": 4.0, "coef": 0.2, "r": 270.0, "n": 34, "dur": 6.0, "hit_r": 105.0, "round": true, "sway": "stun", "col": LEAF, "move": "special", "text": "Everything that grows and storms breaks loose around you, and walks with you.",
			"runes": [
				{"name": "Longer Fury", "dur": 9.0, "n": 50, "say": "half again as long"},
				{"name": "The Crowned Stag", "turns": "stag", "turns_s": 10.0, "gift": {"skill_dmg": 0.5}, "gift_s": 10.0, "col": THUNDER, "say": "for 10 s you are the stag: lightning leaps from your antlers and your spells deal 50% more damage"},
				{"name": "It Knows Them", "hunts": true, "mult": 1.9, "say": "everything that falls, falls on somebody"},
				{"name": "All Turned to Stone", "el": "frost", "shape": "nova", "r": 620.0, "mult": 60.0, "hold": 3.5, "gift": {"crit_dmg": 0.8}, "gift_s": 6.0, "col": STONE, "say": "everyone in sight turns to stone for more than 4 s instead, and your critical blows strike far harder"}]}],
	"monk": [
		{"id": "open_palm", "tag": "strike", "el": "frost", "name": "Pushing Palm", "shape": "wave", "n": 1, "spread": 0.0, "cost": 16, "cd": 0.6, "mult": 2.5, "coef": 0.6, "w": 130.0, "len": 430.0, "speed": 900.0, "kb": 480.0, "look": "palm", "col": HOLY, "move": "palm", "text": "You push the air. It arrives as a hand, and throws back everyone it meets.",
			"runes": [
				{"name": "The Drawing Hand", "shape": "pull", "r": 340.0, "mult": 3.0, "cd": 0.9, "look": "breath", "col": AIR, "say": "it pulls them in to your feet instead of pushing them away"},
				{"name": "Eight Directions", "n": 8, "spread": 315.0, "len": 260.0, "mult": 2.2, "once": true, "say": "eight hands, one to every side: nobody stays near you"},
				{"name": "Three Palms", "times": 3, "mult": 1.25, "say": "three hands, one after another"},
				{"name": "Palm of Thunder", "el": "storm", "sway": "stun", "mult": 2.6, "col": THUNDER, "say": "whoever it throws lies stunned"}]},
		{"id": "hundred_fists", "tag": "strike", "el": "fire", "name": "Thousand Punches", "shape": "cone", "cost": 20, "cd": 0.5, "mult": 0.32, "coef": 0.15, "r": 150.0, "arc": 105.0, "kb": 0.0, "times": 8, "gap": 0.045, "gift": {"attack_speed": 0.4}, "gift_s": 6.0, "look": "fists", "col": HOLY, "move": "flurry", "text": "Eight blows before they feel the first. For 6 s afterwards your own blows come 40% faster.",
			"runes": [
				{"name": "Faster Still", "gift": {"attack_speed": 0.9}, "say": "your blows come 90% faster afterwards"},
				{"name": "Burning Fists", "sway": "burn", "mult": 0.38, "col": FIRE, "say": "every blow burns, and strikes harder"},
				{"name": "Fists of Light", "shape": "volley", "n": 9, "spread": 46.0, "speed": 900.0, "pierce": 2, "life": 0.55, "look": "fist", "mult": 0.7, "coef": 0.25, "say": "the blows fly: nine fists of light across the room"},
				{"name": "They Feed You", "gift": {"attack_speed": 0.4, "lifesteal": 0.03, "power_gain": 0.7}, "say": "afterwards every blow also heals you and brings more Power"}]},
		{"id": "flying_kick", "tag": "move", "el": "storm", "name": "Flying Kick", "shape": "rush", "cost": 8, "cd": 2.2, "mult": 2.8, "heavy": true, "dist": 380.0, "w": 95.0, "look": "kick", "col": AIR, "move": "flykick", "text": "A dash, heel first, straight through all of them.",
			"runes": [
				{"name": "Twice", "charges": 2, "say": "two dashes, one after the other"},
				{"name": "Burning Trail", "el": "fire", "sway": "burn", "col": FIRE, "trail": {"shape": "field", "mult": 0.25, "coef": 0.06, "r": 62.0, "dur": 4.0, "tick": 0.5}, "say": "the floor burns behind you"},
				{"name": "Like the Wind", "gift": {"dodge": 0.4, "move_speed": 0.3}, "gift_s": 4.0, "say": "for 4 s afterwards you dodge 40% of all blows and run faster"},
				{"name": "Dragon's Landing", "sway": "stun", "leaves": {"shape": "nova", "mult": 4.0, "r": 190.0, "kb": 260.0}, "say": "the floor breaks where you land, and everyone there is stunned"}]},
		{"id": "temple_aura", "tag": "guard", "el": "shadow", "name": "Aura of the Temple", "shape": "cry", "cost": 10, "cd": 12.0, "mult": 0.0, "r": 0.0, "dur": 6.0, "aura": {"damage": 0.15}, "mods": {"damage": 0.5}, "look": "lotus", "col": HOLY, "move": "lotus", "text": "It is about you as long as it lies on your bar: 15% more damage. Sit down in it, on nothing, and for 6 s it is far stronger.",
			"runes": [
				{"name": "Aura of the Reed", "el": "frost", "aura": {"guard": 0.12, "dodge": 0.15}, "mods": {"guard": 0.25, "dodge": 0.35}, "ward": 0.2, "col": LEAF, "say": "you take 12% less harm and dodge 15% of all blows; called on, far more, and a ward"},
				{"name": "Aura of Flame", "el": "fire", "sway": "burn", "aura": {"damage": 0.08, "dmg_burning": 0.2}, "also": {"shape": "field", "mult": 0.45, "coef": 0.06, "r": 175.0, "dur": 6.0, "tick": 0.5, "round": true, "look": "hoop"}, "col": FIRE, "mods": {"damage": 0.15}, "say": "you strike burning foes 20% harder; called on, a ring of fire goes with you and burns whoever is near"},
				{"name": "Aura of Breath", "aura": {"regen": 0.007, "power_gain": 0.35}, "mods": {"regen": 0.035, "power_gain": 1.0}, "col": AIR, "say": "your life comes back by itself and Power 35% faster; called on, both many times over"},
				{"name": "Aura of Thunder", "el": "storm", "aura": {"attack_speed": 0.14, "crit": 0.06}, "mods": {"attack_speed": 0.45, "crit": 0.2}, "col": THUNDER, "say": "14% attack speed and 6% critical chance; called on, 45% and 20% more"}]},
		{"id": "bursting_palm", "tag": "power", "el": "fire", "name": "Marked Strike", "shape": "cone", "cost": 14, "cd": 1.5, "mult": 1.2, "r": 155.0, "arc": 115.0, "kb": 0.0, "sway": "brand", "look": "touch", "col": HOLY, "move": "palm", "text": "A blow that leaves its mark for 6 s. Whatever else strikes the marked foe strikes 40% harder.",
			"runes": [
				{"name": "The Mark Bursts", "brand": "burst", "col": FIRE, "say": "strike the marked foe three times more, or kill it, and the mark explodes"},
				{"name": "The Mark Spreads", "brand": "spread", "col": VENOM, "say": "when a marked foe dies, its mark passes to four others"},
				{"name": "The Mark Weakens", "brand": "weak", "col": FROST, "say": "marked foes deal a third less damage to you"},
				{"name": "The Mark Feeds", "brand": "feed", "col": BLOOD, "say": "every blow on a marked foe heals you and brings Power"}]},
		{"id": "seven_gates", "tag": "great", "el": "storm", "name": "Strike of Seven Sides", "shape": "strikes", "cost": 0, "cd": 32.0, "mult": 9.0, "heavy": true, "n": 7, "r": 420.0, "hit_r": 105.0, "col": HOLY, "move": "flurry", "text": "Seven strikes from seven sides, from one foe to the next, before the first has fallen. Nothing touches you until the last.",
			"runes": [
				{"name": "Eleven Sides", "n": 11, "say": "eleven strikes"},
				{"name": "The Last Blow", "leaves": {"shape": "nova", "mult": 40.0, "r": 260.0, "kb": 260.0}, "say": "the last one breaks the floor open: an enormous blast"},
				{"name": "Out of Time", "el": "frost", "sway": "stun", "mult": 10.0, "col": FROST, "say": "whoever it strikes stands still, stunned"},
				{"name": "Seven Shadows", "free": true, "cd": 22.0, "col": SHADE, "say": "your shadows do it for you while you go on fighting, and it is ready sooner"}]},
		{"id": "spirit_host", "tag": "summon", "el": "shadow", "name": "Masters of the Temple", "shape": "hunt", "cost": 20, "cd": 16.0, "mult": 0.0, "n": 1, "dur": 18.0, "kind": "spirit", "mods": {"damage": 0.08}, "col": HOLY, "move": "pray", "text": "You bow, and an old master answers. He fights beside you, and under his eyes you grow stronger.",
			"runes": [
				{"name": "The First Master", "kind": "abbot", "say": "the founder of the temple himself: taller, his fists strike everyone around, and stun"},
				{"name": "Master of Iron", "mods": {"damage": 0.08, "guard": 0.22}, "say": "while he stands, you take 22% less harm"},
				{"name": "Master of Breath", "mods": {"damage": 0.08, "power_gain": 0.8, "regen": 0.008}, "say": "while he stands, your life comes back and Power 80% faster"},
				{"name": "Master of the Fist", "mods": {"damage": 0.28}, "say": "while he stands, you deal 28% more damage"}]},
		{"id": "crane_kick", "tag": "strike", "el": "storm", "name": "Roundhouse Kick", "shape": "cone", "cost": 18, "cd": 0.45, "mult": 2.4, "heavy": true, "coef": 0.7, "r": 160.0, "arc": 150.0, "kb": 260.0, "look": "kick", "col": AIR, "move": "kick", "text": "You turn on one heel, and the other clears the space before you.",
			"runes": [
				{"name": "Whirlwind Kick", "shape": "whirl", "r": 150.0, "dur": 1.2, "tick": 0.15, "mult": 0.85, "coef": 0.2, "heavy": false, "say": "round and round as you walk, for as long as you hold it"},
				{"name": "Cutting Heel", "shape": "wave", "n": 1, "w": 150.0, "len": 520.0, "speed": 950.0, "look": "crest", "mult": 2.6, "kb": 160.0, "say": "the wind of it flies on across the room"},
				{"name": "Heel of Thunder", "el": "storm", "sway": "stun", "leaves": {"shape": "chain", "mult": 0.8, "coef": 0.25, "n": 5, "r": 260.0}, "col": THUNDER, "say": "it stuns, and lightning leaps on through five more"},
				{"name": "Full Turn", "arc": 360.0, "r": 185.0, "mult": 2.5, "say": "all the way round"}]},
		{"id": "great_bell", "tag": "power", "el": "storm", "name": "Law of the Bell", "shape": "field", "cost": 28, "cd": 9.0, "mult": 2.3, "coef": 0.5, "heavy": true, "r": 200.0, "dur": 2.6, "tick": 0.8, "kb": 120.0, "sway": "stun", "look": "bell", "col": HOLY, "move": "pray", "text": "A temple bell on a pillar of stone falls where you point, and rings three times.",
			"runes": [
				{"name": "Dragon Pillar", "el": "fire", "sway": "burn", "look": "dragon", "r": 235.0, "dur": 6.0, "tick": 0.3, "mult": 0.85, "coef": 0.12, "kb": 0.0, "col": FIRE, "say": "a dragon winds round it and breathes fire on everyone near: enormous damage"},
				{"name": "Tiger Pillar", "look": "tiger", "n": 4, "r": 400.0, "dur": 6.0, "tick": 0.35, "mult": 1.35, "coef": 0.2, "kb": 0.0, "col": THUNDER, "say": "lightning leaps from the tiger into four foes at a time, and stuns them"},
				{"name": "Turtle Pillar", "el": "frost", "sway": "chill weak", "look": "turtle", "r": 215.0, "dur": 9.0, "tick": 0.9, "mult": 0.9, "coef": 0.2, "kb": 0.0, "shelter": {"guard": 0.4}, "mend": 0.015, "col": STONE, "say": "the ground shakes: they are slow and weak on it, and you take 40% less harm there and heal"},
				{"name": "Wind Dragon Pillar", "el": "frost", "sway": "", "look": "wind", "r": 250.0, "dur": 6.0, "tick": 0.25, "mult": 0.62, "coef": 0.1, "pull": 280.0, "kb": 0.0, "col": LEAF, "say": "a dragon of wind drags everyone to the pillar and will not let them go"}]},
		{"id": "ground_strike", "tag": "power", "el": "frost", "name": "Ground Strike", "shape": "nova", "cost": 20, "cd": 4.0, "mult": 3.5, "heavy": true, "r": 195.0, "kb": 120.0, "col": STONE, "move": "quake", "text": "Your fist goes into the floor, and the floor goes into them.",
			"runes": [
				{"name": "Fissure", "shape": "wave", "n": 1, "w": 120.0, "len": 700.0, "speed": 1000.0, "sway": "stun", "look": "fissure", "mult": 5.5, "kb": 0.0, "say": "the floor tears open in a long line and stuns all along it"},
				{"name": "Stone Teeth", "shape": "rain", "n": 12, "r": 200.0, "dur": 0.6, "hit_r": 80.0, "below": true, "round": true, "mult": 1.4, "coef": 0.25, "say": "spikes of stone break out of the floor all around you"},
				{"name": "Three Tremors", "times": 3, "mult": 2.2, "say": "it shakes three times"},
				{"name": "Out of the Sky", "shape": "leap", "dist": 420.0, "r": 215.0, "mult": 5.2, "say": "you leap, and strike the ground where you land"}]},
		{"id": "waking_hour", "tag": "great", "el": "fire", "name": "The Awakening", "shape": "cry", "cost": 0, "cd": 40.0, "mult": 0.0, "r": 220.0, "dur": 14.0, "heal": 0.2, "sway": "stun", "look": "halo", "mods": {"attack_speed": 0.3, "power_gain": 0.5, "damage": 0.9, "move_speed": 0.15}, "col": HOLY, "move": "pray", "text": "For 14 s you are awake and all else dreams: faster, stronger, full of Power.",
			"runes": [
				{"name": "Stance of the Earth", "el": "frost", "mods": {"damage": 0.9, "guard": 0.5, "max_health": 0.6}, "ward": 0.5, "col": STONE, "say": "like a mountain: half the harm, 60% more life and a great ward"},
				{"name": "Stance of the Spring", "el": "shadow", "mods": {"damage": 0.9, "power_gain": 1.5, "cost_red": 0.4, "regen": 0.02}, "col": LEAF, "say": "Power pours in: 150% faster, and spells cost 40% less"},
				{"name": "Stance of Fire", "mods": {"attack_speed": 0.3, "damage": 2.3}, "col": FIRE, "say": "+230% damage, and nothing else matters"},
				{"name": "Stance of the Wind", "el": "storm", "mods": {"damage": 0.7, "attack_speed": 0.5, "move_speed": 0.45, "special_cd": 0.45, "dodge": 0.15}, "col": AIR, "say": "wings: 45% faster on your feet, and all your spells are ready 45% sooner"}]},
		{"id": "five_beasts", "tag": "strike", "el": "shadow", "name": "Fist of the Five Beasts", "shape": "cone", "cost": 18, "cd": 0.5, "mult": 0.95, "coef": 0.35, "r": 145.0, "arc": 115.0, "kb": 0.0, "times": 3, "gap": 0.12, "look": "fists", "col": Color(1.0, 0.7, 0.4), "move": "flurry", "text": "The Monkey: three quick blows from three sides. The other four beasts are its enhancements.",
			"runes": [
				{"name": "The Tiger", "el": "fire", "sway": "doom", "times": 2, "gap": 0.16, "mult": 1.4, "r": 190.0, "arc": 210.0, "look": "", "col": BLOOD, "say": "two raking blows as wide as a tiger's paws, and those who die of the wounds burst"},
				{"name": "The Snake", "shape": "wave", "n": 1, "w": 60.0, "len": 520.0, "speed": 1300.0, "look": "spear", "sway": "poison", "times": 2, "mult": 2.4, "col": VENOM, "say": "two thrusts that reach across the room and leave venom"},
				{"name": "The Dragon", "el": "fire", "shape": "volley", "n": 1, "spread": 0.0, "speed": 760.0, "pierce": 99, "life": 0.9, "size": 3.0, "look": "fist", "sway": "burn", "mult": 3.2, "coef": 0.6, "col": FIRE, "say": "one huge fist of fire that flies through everyone"},
				{"name": "The Bear", "times": 1, "mult": 3.5, "coef": 0.8, "heavy": true, "kb": 280.0, "sway": "stun", "look": "touch", "col": STONE, "say": "one blow as heavy as a bear's: it stuns and throws them back"}]}],
	"mage": [
		{"id": "fireball", "tag": "strike", "el": "fire", "name": "Fireball", "shape": "bomb", "cost": 20, "cd": 0.35, "mult": 3.0, "coef": 0.5, "n": 1, "spread": 0.0, "speed": 780.0, "r": 78.0, "life": 0.95, "size": 1.15, "sway": "burn", "heavy": true, "col": FIRE, "move": "shot", "text": "A ball of fire that strikes very hard where it lands.",
			"runes": [
				{"name": "The Great Fireball", "size": 3.0, "r": 135.0, "mult": 4.6, "speed": 560.0, "cost": 24, "say": "a very big fireball, slow, that nobody gets round"},
				{"name": "Explosion", "r": 200.0, "mult": 3.4, "say": "it blows up: everything far around it is caught"},
				{"name": "Three of Them", "n": 3, "spread": 30.0, "size": 0.75, "r": 62.0, "mult": 1.7, "say": "three smaller fireballs"},
				{"name": "Ring of Fire", "shape": "ring", "r": 260.0, "dur": 0.55, "mult": 2.7, "say": "no ball at all: a ring of fire that runs outward from you"}]},
		{"id": "elemental", "tag": "summon", "el": "arcane", "name": "Elemental", "shape": "hunt", "cost": 20, "cd": 14.0, "mult": 0.0, "n": 1, "dur": 20.0, "kind": "elemental", "mods": {"damage": 0.08}, "col": Color(0.38, 0.5, 1.0), "move": "shot", "text": "A spirit steps out of you and stands behind your shoulder. Whoever comes near, it is upon them with its fists, and nothing can hurt it.",
			"runes": [
				{"name": "Fire Elemental", "el": "fire", "kind": "elemental_fire", "col": FIRE, "say": "a spirit of fire: a storm of burning fists"},
				{"name": "Ice Elemental", "el": "frost", "kind": "elemental_frost", "mods": {"damage": 0.08, "guard": 0.15}, "col": FROST, "say": "a spirit of ice: slow, crushing blows that stun and chill all around, and you take 15% less harm"},
				{"name": "Arcane Elemental", "kind": "elemental_arcane", "mods": {"damage": 0.08, "power_gain": 0.4}, "col": ARCANE, "say": "an arcane spirit: it stays with you and throws seeking bolts, and Power comes 40% faster"},
				{"name": "Thunder Elemental", "el": "storm", "kind": "elemental_storm", "col": THUNDER, "say": "a spirit of thunder: fists too fast to see, and lightning leaps from every blow"}]},
		{"id": "magic_circle", "tag": "power", "el": "arcane", "name": "Magic Circle", "shape": "field", "cost": 20, "cd": 10.0, "mult": 0.22, "coef": 0.08, "r": 165.0, "dur": 9.0, "tick": 0.5, "shelter": {"skill_dmg": 0.4}, "look": "circle", "col": Color(0.38, 0.5, 1.0), "move": "shot", "text": "A circle on the floor. While you stand in it your spells deal 40% more damage.",
			"runes": [
				{"name": "Circle of Ice", "el": "frost", "sway": "chill", "shelter": {"skill_dmg": 0.1, "el_frost": 0.7}, "col": FROST, "say": "in it your ice deals 70% more damage, everything else 10%"},
				{"name": "Circle of Fire", "el": "fire", "sway": "burn", "shelter": {"skill_dmg": 0.1, "el_fire": 0.7}, "col": FIRE, "say": "in it your fire deals 70% more damage, everything else 10%"},
				{"name": "Circle of Thunder", "el": "storm", "shelter": {"skill_dmg": 0.1, "el_storm": 0.7}, "mult": 0.3, "col": THUNDER, "say": "in it your thunder deals 70% more damage, everything else 10%"},
				{"name": "Arcane Circle", "shelter": {"skill_dmg": 0.1, "el_arcane": 0.7}, "mult": 0.26, "col": ARCANE, "say": "in it your arcane spells deal 70% more damage, everything else 10%"}]},
		{"id": "ice_teeth", "tag": "strike", "el": "frost", "name": "Ice Lance", "shape": "volley", "cost": 20, "cd": 0.35, "mult": 5.0, "coef": 0.6, "n": 1, "spread": 0.0, "speed": 1250.0, "pierce": 0, "life": 0.7, "size": 1.0, "look": "lance", "sway": "chill", "heavy": true, "col": FROST, "move": "shot", "text": "A lance of ice into the first foe in its way. It slows whoever it strikes.",
			"runes": [
				{"name": "Black Ice", "mult": 7.5, "say": "half again as much damage"},
				{"name": "Glacier Lance", "size": 2.8, "pierce": 5, "mult": 4.6, "speed": 950.0, "say": "a far bigger lance, that goes through everyone"},
				{"name": "Breaking Ice", "shards": 7, "mult": 4.4, "say": "it breaks on the first foe, and the pieces fly on through all behind"},
				{"name": "Light Lance", "cost": 13, "say": "it costs a third less"}]},
		{"id": "ring_of_frost", "tag": "power", "el": "frost", "name": "Frost Nova", "shape": "nova", "cost": 12, "cd": 7.0, "mult": 8.5, "r": 200.0, "kb": 0.0, "sway": "chill", "col": FROST, "move": "shot", "text": "Ice breaks out of the floor all around you and slows everyone it touches.",
			"runes": [
				{"name": "Great Nova", "r": 330.0, "say": "a far bigger nova"},
				{"name": "Quick Frost", "cd": 3.2, "say": "ready again in less than half the time"},
				{"name": "Frozen Solid", "sway": "stun", "mult": 9.5, "say": "it freezes them where they stand: they are stunned instead of slowed"},
				{"name": "Bitter Cold", "sway": "chill weak", "say": "and for 4 s they are weak: they deal a third less damage and take a fifth more"}]},
		{"id": "thunderstep", "tag": "move", "el": "arcane", "name": "Teleport", "shape": "blink", "cost": 10, "cd": 3.0, "mult": 2.4, "dist": 380.0, "r": 120.0, "col": ARCANE, "move": "shot", "text": "You are here, and then you are there, and whoever stands there is struck.",
			"runes": [
				{"name": "Frost Dash", "shape": "rush", "el": "frost", "w": 80.0, "look": "air", "col": FROST, "leaves": {"shape": "nova", "mult": 2.6, "r": 190.0, "kb": 0.0, "sway": "chill"}, "say": "a dash instead, and a frost nova where you land that slows everyone"},
				{"name": "Thunder Dash", "shape": "rush", "el": "storm", "w": 80.0, "look": "air", "col": THUNDER, "leaves": {"shape": "nova", "mult": 2.6, "r": 190.0, "kb": 0.0, "sway": "stun"}, "say": "a dash instead, and a burst of lightning where you land that stuns everyone"},
				{"name": "Twice", "charges": 2, "say": "two teleports, one after the other"},
				{"name": "Burning Farewell", "el": "fire", "sway": "burn", "col": FIRE, "leaves": {"shape": "field", "mult": 0.25, "coef": 0.08, "r": 125.0, "dur": 5.0, "tick": 0.5, "look": "hoop"}, "say": "a ring of fire burns on where you left"}]},
		{"id": "spell_boost", "tag": "great", "el": "arcane", "name": "Spell Boost", "shape": "cry", "cost": 0, "cd": 45.0, "mult": 0.0, "r": 200.0, "dur": 15.0, "mods": {"skill_dmg": 1.5}, "look": "surge", "col": Color(0.38, 0.5, 1.0), "move": "shot", "text": "For 15 s far more magic runs through you than anyone should hold: your spells deal 150% more damage.",
			"runes": [
				{"name": "Become Fire", "el": "fire", "sway": "burn", "mods": {"skill_dmg": 1.5, "special_cd": 0.45, "cost_red": 0.45}, "col": FIRE, "say": "you stand in flames: all your spells also cost 45% less and are ready 45% sooner"},
				{"name": "Become Ice", "el": "frost", "sway": "chill", "mods": {"skill_dmg": 1.5, "guard": 0.5, "max_health": 0.4}, "ward": 0.4, "col": FROST, "say": "you turn to ice: also half the harm, 40% more life and a ward"},
				{"name": "Become Arcane", "mods": {"skill_dmg": 3.4}, "col": ARCANE, "say": "nothing but power: your spells deal 340% more damage instead"},
				{"name": "Become Thunder", "el": "storm", "sway": "stun", "mods": {"skill_dmg": 1.4, "splash": 0.7}, "col": THUNDER, "say": "every spell leaps on: 70% of its damage strikes those beside whom it hits"}]},
		{"id": "mail_of_frost", "tag": "guard", "el": "frost", "name": "Frost Armor", "shape": "cry", "cost": 15, "cd": 14.0, "mult": 0.0, "r": 150.0, "dur": 9.0, "ward": 0.2, "sway": "chill", "mods": {"guard": 0.35}, "look": "icemail", "col": FROST, "move": "shot", "text": "Plates of ice close around you: a ward worth 20% of your life, and for 9 s you take 35% less harm.",
			"runes": [
				{"name": "Thorns of Ice", "mods": {"guard": 0.35, "thorn_chill": 1.0, "thorns": 1.6}, "say": "whoever strikes you is cut by the ice and chilled"},
				{"name": "Shattering Armor", "dur": 5.0, "cd": 9.0, "leaves": {"shape": "nova", "mult": 5.0, "r": 230.0, "kb": 160.0, "sway": "stun"}, "say": "after 5 s it bursts, and the pieces strike and stun everyone around"},
				{"name": "Tomb of Ice", "dur": 3.0, "cd": 18.0, "grace": 3.0, "heal": 0.35, "say": "for 3 s nothing at all can hurt you, and it heals 35% of your life"},
				{"name": "Turning Ice", "also": {"shape": "orbit", "mult": 0.5, "coef": 0.12, "n": 6, "r": 115.0, "dur": 9.0, "tick": 0.4}, "say": "blades of ice circle you as well, and cut whoever comes near"}]},
		{"id": "thunder_strike", "tag": "power", "el": "storm", "name": "Thunder Strike", "shape": "rain", "cost": 22, "cd": 2.5, "mult": 7.5, "coef": 0.8, "heavy": true, "r": 4.0, "n": 1, "dur": 0.25, "hit_r": 105.0, "sway": "stun", "look": "sky", "col": THUNDER, "move": "shot", "text": "Lightning out of the open sky, where you point. It stuns.",
			"runes": [
				{"name": "Thunderstorm", "n": 9, "r": 200.0, "dur": 2.0, "hit_r": 80.0, "mult": 1.2, "coef": 0.3, "hunts": true, "say": "nine bolts, one after another, each on somebody's head"},
				{"name": "It Leaps On", "leaves": {"shape": "chain", "mult": 2.2, "n": 6, "r": 300.0, "coef": 0.3}, "say": "from where it strikes it leaps on through six more foes"},
				{"name": "The Hammer of Heaven", "hit_r": 215.0, "dur": 0.7, "mult": 13.0, "cd": 5.0, "say": "a moment later, one bolt as thick as a tower"},
				{"name": "The Cloud over You", "round": true, "hunts": true, "n": 14, "r": 260.0, "dur": 7.0, "hit_r": 70.0, "mult": 1.4, "coef": 0.25, "cd": 8.0, "say": "a storm goes with you for 7 s and strikes whoever is near"}]},
		{"id": "falling_sun", "tag": "power", "el": "fire", "name": "Meteor", "shape": "rain", "cost": 30, "cd": 8.0, "mult": 16.0, "heavy": true, "r": 10.0, "n": 1, "dur": 0.75, "hit_r": 185.0, "sway": "burn", "col": FIRE, "move": "shot", "text": "A burning stone out of the sky.",
			"runes": [
				{"name": "Meteor Shower", "n": 8, "r": 240.0, "dur": 2.2, "hit_r": 105.0, "mult": 4.4, "coef": 0.35, "say": "eight smaller ones over a wide ground"},
				{"name": "Molten Ground", "leaves": {"shape": "field", "mult": 0.6, "coef": 0.08, "r": 190.0, "dur": 7.0, "tick": 0.5}, "say": "the floor it lands on burns for 7 s"},
				{"name": "The Rolling Meteor", "shape": "orb", "speed": 300.0, "dur": 2.6, "r": 92.0, "tick": 0.3, "mult": 4.0, "coef": 0.2, "end": 14.0, "end_r": 170.0, "look": "sun", "say": "it rolls on over everyone in its way, and bursts at the end"},
				{"name": "Two Meteors", "charges": 2, "mult": 14.0, "say": "two of them, whenever you like"}]},
		{"id": "leaping_light", "tag": "strike", "el": "storm", "name": "Chain Lightning", "shape": "chain", "cost": 18, "cd": 0.3, "mult": 2.6, "coef": 0.45, "n": 5, "r": 300.0, "col": THUNDER, "move": "shot", "text": "Lightning from your hand that leaps through five foes.",
			"runes": [
				{"name": "Far Leaps", "n": 11, "say": "it leaps through eleven"},
				{"name": "Ball Lightning", "shape": "orb", "n": 1, "speed": 170.0, "dur": 3.4, "r": 165.0, "tick": 0.25, "mult": 0.68, "coef": 0.12, "cost": 26, "look": "spark", "say": "a slow ball of lightning that lashes out at everyone near it"},
				{"name": "Forked", "forks": 3, "n": 4, "mult": 2.4, "say": "three bolts at once, each through four foes"},
				{"name": "The Open Current", "shape": "ray", "n": 1, "spread": 0.0, "w": 60.0, "len": 430.0, "dur": 0.55, "tick": 0.11, "mult": 0.9, "coef": 0.15, "sway": "stun", "say": "lightning that pours from your hand as long as you hold it, and stuns"}]},
		{"id": "unmaking_ray", "tag": "strike", "el": "arcane", "name": "Arcane Ray", "shape": "ray", "n": 1, "spread": 0.0, "cost": 22, "cd": 0.4, "mult": 1.0, "coef": 0.2, "w": 44.0, "len": 640.0, "dur": 0.65, "tick": 0.11, "col": ARCANE, "move": "shot", "text": "A ray that goes through everything. Hold it, and turn.",
			"runes": [
				{"name": "Three Rays", "n": 3, "spread": 44.0, "mult": 0.45, "say": "three rays"},
				{"name": "Arcane Bolts", "shape": "volley", "n": 7, "spread": 130.0, "speed": 620.0, "pierce": 0, "life": 1.5, "seek": 7.0, "look": "letter", "mult": 1.25, "coef": 0.3, "say": "seven bolts that each find somebody by themselves"},
				{"name": "Black Star", "shape": "orb", "speed": 190.0, "dur": 2.6, "r": 140.0, "tick": 0.22, "pull": 230.0, "mult": 0.72, "coef": 0.12, "end": 3.2, "end_r": 190.0, "look": "star", "cost": 30, "cd": 1.2, "say": "a small star that drags everyone in and bursts"},
				{"name": "The Wide Ray", "w": 125.0, "mult": 1.1, "cost": 30, "say": "a ray three times as wide"}]}],
	"knight": [
		{"id": "righteous_blow", "tag": "strike", "el": "storm", "name": "Punish", "shape": "cone", "cost": 0, "cd": 0.55, "gain": 10.0, "mult": 0.9, "coef": 0.5, "r": 145.0, "arc": 125.0, "kb": 0.0, "look": "hammerfall", "gift": {"guard": 0.12}, "gift_s": 4.0, "col": HOLY, "move": "swing", "text": "A hammer of light falls where you strike. It costs nothing and brings 10 Wrath, and for 4 s you take 12% less harm.",
			"runes": [
				{"name": "Burning Slash", "el": "fire", "sway": "burn", "r": 170.0, "arc": 210.0, "mult": 1.0, "look": "arc", "col": FIRE, "say": "a wide arc of fire instead: whoever it reaches burns"},
				{"name": "Chains of Light", "leaves": {"shape": "chain", "mult": 0.7, "coef": 0.15, "n": 3, "r": 260.0}, "say": "light leaps on from them through three more"},
				{"name": "The Thrown Hammer", "shape": "volley", "n": 1, "spread": 0.0, "speed": 850.0, "pierce": 0, "life": 0.8, "size": 1.8, "look": "hammer", "mult": 1.0, "leaves": {"shape": "nova", "mult": 0.55, "coef": 0.08, "r": 85.0}, "say": "you throw the hammer instead, and it bursts where it strikes"},
				{"name": "An Eye for an Eye", "gain": 13.0, "gift": {"guard": 0.12, "thorns": 1.2}, "col": STEEL, "say": "it brings 13 Wrath, and for 4 s whoever strikes you is struck back"}]},
		{"id": "reaping_circle", "tag": "strike", "el": "storm", "name": "Sweeping Flail", "shape": "cone", "cost": 16, "cd": 0.42, "mult": 1.6, "coef": 0.45, "r": 190.0, "arc": 220.0, "kb": 0.0, "look": "flail", "col": HOLY, "move": "cut2", "text": "A flail of light on a long chain, swung all the way round before you.",
			"runes": [
				{"name": "Blazing Flail", "el": "fire", "sway": "burn", "mult": 1.9, "col": FIRE, "say": "it burns, and strikes harder"},
				{"name": "Hooked Chain", "kb": -1.0, "mult": 1.7, "say": "it hooks them, and drags them to your feet"},
				{"name": "The Healing Flail", "gift": {"lifesteal": 0.03}, "gift_s": 3.0, "col": LEAF, "say": "for 3 s afterwards your blows heal you"},
				{"name": "The Reaping Circle", "shape": "whirl", "cost": 20, "cd": 0.2, "r": 150.0, "dur": 1.1, "tick": 0.14, "mult": 0.58, "coef": 0.2, "pull": 120.0, "col": STEEL, "say": "you do not stop: round and round through them, for as long as you hold it"}]},
		{"id": "shield_bash", "tag": "strike", "el": "storm", "name": "Shield Bash", "shape": "cone", "cost": 18, "cd": 0.5, "mult": 2.6, "heavy": true, "coef": 0.7, "r": 155.0, "arc": 105.0, "kb": 280.0, "step": 110.0, "look": "bash", "col": HOLY, "move": "swing", "text": "You run at them behind a shield of light as tall as a door, and throw them back.",
			"runes": [
				{"name": "It Breaks on Them", "leaves": {"shape": "volley", "mult": 0.6, "coef": 0.08, "n": 7, "spread": 100.0, "speed": 850.0, "pierce": 2, "life": 0.45, "look": "bolt"}, "say": "the shield breaks on them, and seven splinters fly on through everyone behind"},
				{"name": "Ringing Skulls", "sway": "stun weak", "say": "it stuns them, and for 4 s they strike a third softer"},
				{"name": "Wall of Iron", "shape": "wave", "n": 1, "w": 230.0, "len": 420.0, "speed": 760.0, "kb": 420.0, "mult": 2.1, "look": "shields", "say": "the blow goes on without you: a wall of shields that pushes everyone before it"},
				{"name": "Burning Crest", "el": "fire", "sway": "burn", "col": FIRE, "leaves": {"shape": "field", "mult": 0.15, "coef": 0.06, "r": 105.0, "dur": 3.0, "tick": 0.5}, "say": "it sets them alight, and the floor under them"}]},
		{"id": "shield_throw", "tag": "strike", "el": "storm", "name": "Shield Throw", "shape": "chain", "cost": 20, "cd": 0.45, "mult": 1.9, "coef": 0.4, "n": 5, "r": 320.0, "look": "shield", "col": HOLY, "move": "swing", "text": "You throw your shield: it flies from one to the next, through five of them, and back to your arm.",
			"runes": [
				{"name": "Thunder on the Rim", "sway": "stun", "mult": 1.8, "say": "it stuns whoever it strikes"},
				{"name": "Sparks at Every Blow", "mult": 1.5, "leaves": {"shape": "nova", "mult": 0.3, "coef": 0.06, "r": 95.0}, "say": "it bursts on each of them, and strikes those beside"},
				{"name": "Three Shields", "forks": 3, "n": 3, "mult": 1.55, "say": "three shields at once, each through three of them"},
				{"name": "There and Back", "shape": "volley", "n": 1, "spread": 0.0, "speed": 950.0, "pierce": 99, "life": 0.45, "size": 6.0, "back": true, "mult": 1.6, "say": "it flies straight on through everyone, and through all of them again on its way back"}]},
		{"id": "circling_bells", "tag": "strike", "el": "storm", "name": "Hammers of Light", "shape": "spiral", "cost": 18, "cd": 0.35, "mult": 1.05, "coef": 0.4, "n": 1, "r": 320.0, "dur": 1.7, "size": 42.0, "col": HOLY, "move": "swing", "text": "A great hammer of light whirls away from you in an ever wider circle, and strikes everyone it meets.",
			"runes": [
				{"name": "Three Hammers", "n": 3, "mult": 0.5, "say": "three hammers at a time"},
				{"name": "The Great Hammer", "size": 72.0, "mult": 1.05, "heavy": true, "say": "one huge hammer that nobody steps aside from, as heavy as a great blow"},
				{"name": "Burning Hammers", "el": "fire", "sway": "burn", "mult": 1.15, "r": 400.0, "dur": 2.2, "col": FIRE, "say": "it burns, and flies much farther out"},
				{"name": "They Stay with You", "shape": "orbit", "n": 4, "r": 125.0, "dur": 7.0, "tick": 0.4, "mult": 0.95, "coef": 0.2, "cost": 24, "cd": 4.0, "look": "hammer", "say": "four hammers circle you for 7 s"}]},
		{"id": "heaven_fist", "tag": "power", "el": "storm", "name": "Fist of Heaven", "shape": "rain", "cost": 22, "cd": 1.4, "mult": 2.6, "coef": 0.6, "heavy": true, "r": 4.0, "n": 1, "dur": 0.2, "hit_r": 105.0, "look": "sky", "leaves": {"shape": "volley", "mult": 0.5, "coef": 0.1, "n": 6, "spread": 360.0, "speed": 720.0, "pierce": 1, "life": 0.5, "look": "bolt"}, "col": HOLY, "move": "cut3", "text": "Heaven strikes where you point, and six bolts of light fly on from there.",
			"runes": [
				{"name": "The Leaping Light", "leaves": {"shape": "chain", "mult": 1.7, "coef": 0.2, "n": 6, "r": 300.0}, "say": "it leaps on from foe to foe instead, six times"},
				{"name": "The Storm Stays", "leaves": {"shape": "field", "mult": 0.2, "coef": 0.06, "r": 135.0, "dur": 5.0, "tick": 0.4, "look": "spark"}, "say": "a storm of light stays there for 5 s instead"},
				{"name": "The Floor Splits", "shape": "wave", "n": 1, "w": 130.0, "len": 700.0, "speed": 1000.0, "look": "fissure", "sway": "stun", "mult": 4.2, "say": "it runs along the floor in a long line and stuns all along it"},
				{"name": "Three Fists", "n": 3, "r": 130.0, "dur": 0.75, "mult": 1.5, "leaves": {"shape": "volley", "mult": 0.3, "coef": 0.05, "n": 4, "spread": 360.0, "speed": 720.0, "pierce": 1, "life": 0.5, "look": "bolt"}, "say": "three fists, one after another, over a wider ground"}]},
		{"id": "heaven_ray", "tag": "power", "el": "storm", "name": "Pillar of Heaven", "shape": "orb", "cost": 26, "cd": 8.0, "mult": 0.62, "coef": 0.08, "n": 1, "spread": 0.0, "hunts": true, "speed": 230.0, "dur": 6.0, "r": 95.0, "tick": 0.25, "look": "heaven", "col": HOLY, "move": "cut3", "text": "A shaft of light as wide as a gate comes down out of the sky. For 6 s it goes from one of them to the next, and burns them.",
			"runes": [
				{"name": "Three Pillars", "n": 3, "spread": 360.0, "r": 72.0, "mult": 0.34, "say": "three smaller ones, and each goes its own way"},
				{"name": "The Last Word", "dur": 4.0, "mult": 0.68, "end": 8.0, "end_r": 200.0, "say": "it stays only 4 s, and then it bursts over everyone near"},
				{"name": "No Way Past", "kb": 260.0, "sway": "stun", "mult": 0.58, "say": "it stuns whoever it touches and pushes them before it"},
				{"name": "It Stays at Your Side", "round": true, "hunts": false, "r": 125.0, "mult": 0.62, "say": "it goes where you go, and burns whoever comes near you"}]},
		{"id": "deep_pull", "tag": "power", "el": "storm", "name": "Condemn", "shape": "nova", "cost": 22, "cd": 7.0, "mult": 9.0, "heavy": true, "wait": 1.4, "r": 235.0, "kb": 0.0, "col": HOLY, "move": "slam", "text": "You condemn them. A breath later light tears up out of the floor under everyone around you.",
			"runes": [
				{"name": "Dragged to Judgment", "shape": "pull", "r": 345.0, "sway": "stun", "mult": 8.5, "col": SHADE, "say": "it drags every foe around to your feet at once, and falls on them there"},
				{"name": "No Delay", "wait": 0.0, "mult": 8.5, "say": "it is carried out at once"},
				{"name": "Mercy for One", "heal": 0.15, "gift": {"damage": 0.18}, "gift_s": 6.0, "col": LEAF, "say": "it heals 15% of your life, and for 6 s you strike 18% harder"},
				{"name": "Shattering Blast", "r": 290.0, "kb": 420.0, "sway": "stun weak", "say": "farther, and whoever it throws back is stunned and weak"}]},
		{"id": "hallowed_ground", "tag": "power", "el": "fire", "name": "Consecration", "shape": "field", "cost": 24, "cd": 9.0, "mult": 0.36, "coef": 0.12, "r": 185.0, "dur": 7.0, "tick": 0.5, "shelter": {"guard": 0.2}, "look": "holy", "sway": "burn", "col": HOLY, "move": "slam", "text": "Golden light breaks out of the floor and stays for 7 s. It burns them, and on it you take a fifth less harm.",
			"runes": [
				{"name": "Sanctuary", "shelter": {"guard": 0.45}, "say": "on it you take 45% less harm"},
				{"name": "Altar", "mend": 0.018, "say": "on it 1.8% of your life comes back every half second"},
				{"name": "Pyre", "mult": 0.56, "sway": "burn weak", "say": "it burns them half again as hot, and leaves them weak"},
				{"name": "It Walks with You", "round": true, "r": 170.0, "cd": 11.0, "mult": 0.45, "say": "it goes where you go"}]},
		{"id": "iron_vow", "tag": "guard", "el": "frost", "name": "Law of Iron", "shape": "cry", "cost": 15, "cd": 16.0, "mult": 0.0, "r": 0.0, "dur": 6.0, "ward": 0.35, "aura": {"guard": 0.08}, "mods": {"guard": 0.45}, "look": "seal", "col": STEEL, "move": "swing", "text": "As long as it lies on your bar you take 8% less harm. Speak it aloud: a ward worth 35% of your life, and for 6 s nearly half the harm.",
			"runes": [
				{"name": "Law of Hope", "aura": {"regen": 0.006}, "heal": 0.3, "col": BLOOD, "say": "your life comes back slowly all the time; spoken aloud, it also heals 30% at once"},
				{"name": "Law of Valor", "aura": {"attack_speed": 0.1, "crit": 0.05}, "mods": {"guard": 0.3, "attack_speed": 0.3, "crit": 0.12, "damage": 0.1}, "col": FIRE, "say": "10% attack speed all the time, and more critical blows; spoken aloud, 30%, you strike a tenth harder and take 30% less harm"},
				{"name": "Law of Thorns", "aura": {"thorns": 0.5}, "mods": {"guard": 0.45, "thorns": 1.5}, "col": STEEL, "say": "whoever strikes you is struck back; spoken aloud, four times as hard"},
				{"name": "Law of Justice", "aura": {"guard": 0.15}, "mods": {"guard": 0.6, "max_health": 0.25}, "ward": 0.5, "col": STORM, "say": "15% less harm all the time; spoken aloud, 60%, a quarter more life and a greater ward"}]},
		{"id": "iron_skin", "tag": "guard", "el": "frost", "name": "Iron Skin", "shape": "cry", "cost": 12, "cd": 13.0, "mult": 0.0, "r": 0.0, "dur": 5.0, "mods": {"guard": 0.6}, "look": "steel", "col": STEEL, "move": "swing", "text": "Your skin turns to steel: for 5 s you take 60% less harm.",
			"runes": [
				{"name": "Thorns of Steel", "mods": {"guard": 0.6, "thorns": 2.5}, "say": "whoever strikes you is badly cut by it"},
				{"name": "Well Tempered", "dur": 8.0, "say": "it holds for 8 s"},
				{"name": "Bursting Skin", "leaves": {"shape": "nova", "mult": 7.0, "r": 230.0, "kb": 200.0, "sway": "stun"}, "say": "when it is over it flies apart, strikes everyone around you and stuns them"},
				{"name": "Quicksilver", "mods": {"guard": 0.6, "move_speed": 0.5, "free": 1.0}, "say": "you run half again as fast, and nothing holds, stuns or frightens you"}]},
		{"id": "blinding_shield", "tag": "guard", "el": "storm", "name": "Blinding Shield", "shape": "cone", "cost": 10, "cd": 9.0, "mult": 2.0, "coef": 0.2, "r": 310.0, "arc": 110.0, "kb": 0.0, "sway": "stun weak", "hold": 2.0, "look": "glare", "col": HOLY, "move": "cut3", "text": "Light leaps from your shield. Whoever stands before you is blind: stunned twice as long as by a blow, and weak for 4 s.",
			"runes": [
				{"name": "The Challenge", "arc": 360.0, "r": 330.0, "sway": "weak", "hold": 1.0, "gain": 35.0, "cost": 0, "gift": {"guard": 0.25}, "gift_s": 5.0, "col": BLOOD, "say": "you call out everyone around instead: it brings 35 Wrath, they are weak, and for 5 s you take a quarter less harm"},
				{"name": "The Verdict", "gift": {"damage": 0.25}, "gift_s": 5.0, "say": "and for 5 s you strike a quarter harder"},
				{"name": "Burning Eyes", "el": "fire", "sway": "stun weak burn", "mult": 4.5, "col": FIRE, "say": "it burns them as well, and strikes twice as hard"},
				{"name": "A Long Night", "arc": 200.0, "hold": 4.0, "say": "it reaches far to both sides, and they are blind for twice as long"}]},
		{"id": "iron_charge", "tag": "move", "el": "storm", "name": "War Horse", "shape": "ride", "cost": 10, "cd": 9.0, "mult": 0.42, "coef": 0.12, "heavy": true, "dur": 2.2, "speed": 1.15, "r": 74.0, "tick": 0.12, "col": HOLY, "move": "swing", "text": "A horse of light comes up under you. For 2.2 s you ride twice as fast as you run, through all of them.",
			"runes": [
				{"name": "A Longer Ride", "cost": 0, "dur": 3.8, "say": "3.8 s, and it costs nothing"},
				{"name": "Nightmare", "el": "fire", "sway": "burn", "col": FIRE, "trail": {"shape": "field", "mult": 0.15, "coef": 0.05, "r": 62.0, "dur": 3.0, "tick": 0.5}, "say": "its hooves set the floor alight"},
				{"name": "Dragged Behind", "pull": 420.0, "mult": 0.5, "say": "chains at your saddle: whoever you pass is dragged along"},
				{"name": "Spiked Barding", "mult": 1.1, "kb": 320.0, "sway": "stun", "col": STEEL, "say": "iron on its breast: it strikes far harder, stuns and throws them aside"}]},
		{"id": "falling_star", "tag": "move", "el": "storm", "name": "Sword from Heaven", "shape": "leap", "cost": 15, "cd": 5.5, "mult": 2.8, "heavy": true, "dist": 440.0, "r": 190.0, "air": 0.5, "look": "sword", "col": HOLY, "move": "quake", "text": "You rise out of sight, and come down with a sword as tall as a tower.",
			"runes": [
				{"name": "Crater", "el": "fire", "sway": "burn", "col": FIRE, "leaves": {"shape": "field", "mult": 0.27, "coef": 0.06, "r": 175.0, "dur": 5.0, "tick": 0.5}, "say": "a burning sword: the floor it strikes burns for 5 s"},
				{"name": "The Shock", "sway": "stun", "leaves": {"shape": "ring", "mult": 1.6, "r": 340.0, "dur": 0.55, "sway": "stun"}, "say": "a shock runs out from where you land and stuns all it passes"},
				{"name": "Two Swords", "charges": 2, "say": "twice, one after the other"},
				{"name": "Sword of Mercy", "heal": 0.15, "gift": {"regen": 0.02}, "gift_s": 5.0, "say": "it heals 15% of your life, and 2% more every second for 5 s"}]},
		{"id": "old_guard", "tag": "summon", "el": "storm", "name": "Phalanx", "shape": "hunt", "cost": 20, "cd": 18.0, "mult": 0.0, "n": 3, "dur": 16.0, "kind": "templar", "mods": {"guard": 0.08}, "also": {"shape": "wave", "mult": 3.0, "coef": 0.3, "n": 1, "w": 240.0, "len": 440.0, "speed": 640.0, "kb": 320.0, "look": "shields"}, "col": HOLY, "move": "swing", "text": "Three knights of light stand up beside you. Their shields run the enemy down in one long line, and for 16 s they fight at your side.",
			"runes": [
				{"name": "Six Shields", "n": 6, "mods": {"guard": 0.08, "minion_dmg": -0.3}, "say": "six of them, each a little weaker"},
				{"name": "The Captain", "n": 1, "kind": "captain", "say": "their captain alone, worth all of them"},
				{"name": "Shield Wall", "mods": {"guard": 0.28}, "say": "while they stand you take 28% less harm"},
				{"name": "For the Banner", "mods": {"guard": 0.08, "damage": 0.2}, "say": "while they stand you deal 20% more damage"}]},
		{"id": "day_of_stones", "tag": "great", "el": "fire", "name": "Bombardment", "shape": "rain", "cost": 0, "cd": 38.0, "mult": 16.0, "heavy": true, "r": 210.0, "n": 6, "dur": 2.4, "hit_r": 135.0, "sway": "burn", "col": FIRE, "move": "quake", "text": "Six great burning stones out of the sky, one after another.",
			"runes": [
				{"name": "Three Mountains", "n": 3, "mult": 38.0, "hit_r": 215.0, "say": "three mountains instead of six stones"},
				{"name": "Hail of Stones", "n": 18, "mult": 10.5, "hit_r": 101.0, "r": 290.0, "dur": 3.0, "say": "eighteen smaller stones over a wide ground"},
				{"name": "Stones of the North", "el": "frost", "sway": "stun", "mult": 17.0, "col": FROST, "say": "stones of ice that stun"},
				{"name": "The Stones Follow", "round": true, "hunts": true, "n": 12, "mult": 9.0, "dur": 6.0, "r": 300.0, "hit_r": 110.0, "say": "for 6 s twelve stones fall around you, each on somebody"}]},
		{"id": "oath_kept", "tag": "great", "el": "storm", "name": "Champion of Light", "shape": "cry", "cost": 0, "cd": 40.0, "mult": 0.0, "r": 240.0, "dur": 13.0, "mods": {"damage": 0.9, "attack_speed": 0.3, "guard": 0.15, "power_regen": 8.0}, "answer": {"rest": 0.35, "shape": "chain", "mult": 0.8, "coef": 0.0, "n": 3, "r": 260.0}, "look": "champion", "sway": "stun", "col": HOLY, "move": "cut2", "text": "For 13 s you are what the oath spoke of, on wings of light: you strike harder and faster, little touches you, Wrath pours in, and light leaps from your blows through three more.",
			"runes": [
				{"name": "Fury of Light", "mods": {"damage": 0.8, "attack_speed": 0.3, "guard": 0.15, "splash": 0.35, "power_regen": 8.0}, "say": "35% of every spell's damage leaps on to those beside"},
				{"name": "Iron Fury", "mods": {"damage": 0.75, "attack_speed": 0.2, "guard": 0.45, "power_regen": 8.0}, "ward": 0.4, "saves": {"life": 0.4, "grace": 2.0}, "say": "45% less harm and a ward, and once in that time death is refused: you rise with 40% of your life"},
				{"name": "Swift Fury", "mods": {"damage": 0.6, "attack_speed": 0.6, "guard": 0.1, "move_speed": 0.3, "special_cd": 0.3, "power_regen": 8.0}, "say": "far faster hands and feet, and all spells ready 30% sooner"},
				{"name": "Red Fury", "col": BLOOD, "mods": {"damage": 1.6, "attack_speed": 0.3, "lifesteal": 0.02, "power_regen": 8.0}, "say": "+160% damage, and every blow heals you"}]}],
}

## Spells that made way for others (25 and 26 December 2026): what was learned for one is learned for the other, on the bar, in a build, wherever it stands
## in a save. One for one, so that no shard is lost.
const NOW: Dictionary = {"three_heads": "elemental", "burning_wall": "magic_circle", "winters_heart": "thunder_strike", "white_silence": "spell_boost", "hungry_dark": "unmaking_ray",
	"shadow_step": "flying_kick", "drawn_circle": "ground_strike", "walking_storm": "five_beasts", "seven_names": "seven_gates", "breath_of_dawn": "hundred_fists", "stillness": "temple_aura",
	"skewer": "thrown_knife", "skipping_bolt": "triple_shot", "black_powder": "laden_arrow", "smoke_bomb": "cover_of_night", "iron_thorns": "shadow_cloak", "arrow_storm": "avatar_of_vengeance",      # 26 December: the hunter by the user's own list,
	"bear_shape": "great_bear", "wolf_shape": "rending_claws", "stag_shape": "stone_bulwark", "thorns_below": "clashing_earth", "savage_leap": "trample", "locust_crown": "rabid_bite", "oath_wave": "heaven_fist"}      # and what the druid and the knight became
static func now_called(id: String) -> String: return NOW.get(id, id)

static func of(cls: String) -> Array:
	return SKILLS.get(cls, []) as Array

static var _by_id: Dictionary = {}      ## spell id -> it (ids are one of a kind across the classes)
## "close:<id>": the mage's spell as the battle mage strikes it (CloseData).
static func find(id: String) -> Dictionary:
	if id.begins_with("close:"): return CloseData.SPELLS.get(id.substr(6), {}) as Dictionary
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

## A spell with all four of its enhancements at once (an item's or a set's gift): every number the best of them, all their blessings, all their
## companions. One that would make another shape of it stays out.
static func whole(s: Dictionary) -> Dictionary:
	var out := s.duplicate()
	var kinds: Array = []
	for r in s.runes:
		if r.has("shape"): continue
		for k in r:
			var v: Variant = r[k]
			if k in ["name", "say", "col", "el"]: continue
			elif k == "kind": kinds.append(v)
			elif k == "sway":
				for w in (v as String).split(" ", false):
					if not (out.get(k, "") as String).contains(w): out[k] = ("%s %s" % [out.get(k, ""), w]).strip_edges()
			elif k in ["mods", "aura", "gift"]:
				out[k] = (out.get(k, {}) as Dictionary).duplicate()
				for st in v: out[k][st] = maxf(out[k].get(st, 0.0) as float, v[st] as float)
			elif not out.has(k) or not (v is float or v is int): out[k] = v
			else: out[k] = minf(out[k], v) if k in ["cd", "cost"] else maxi(out[k], v) if out[k] is int and v is int else maxf(out[k], v)
	if s.has("kind") and not kinds.is_empty():
		if out.n as int > 1: kinds.push_front(s.kind)      # those it calls by itself come too
		out["kinds"] = kinds
		out["n"] = maxi(out.n as int, kinds.size())
	return out

## Is this spell meant by `who`: its id, "tag:<its tag>" or "*"?
## Or all the druid does as one beast ("form:wolf", "form:bear"); "form:nature": his magic, all that strikes and is done as neither of them.
const FORM_SAY: Dictionary = {"wolf": "wolf spell", "bear": "bear spell", "nature": "nature spell"}
static func meant(who: String, s: Dictionary) -> bool:
	if who.begins_with("form:"):
		var beast: String = s.get("turns", "")
		return beast == who.substr(5) if who != "form:nature" else not beast in ["wolf", "bear"] and (s.get("mult", 0.0) as float) > 0.0
	return who == "*" or who == s.get("id", "") or (who.begins_with("tag:") and who.substr(4) == s.get("tag", ""))
