class_name SkillsData
extends RefCounted
## Four abilities per weapon, on Q W E R, his from the start: Q often and cheap, W movement, E control, R the great one.
## Each weapon follows a class of the great action RPGs: sword barbarian, spear necromancer, hammer crusader, bow demon hunter,
## gun wizard, daggers monk, claws witch doctor. SkillRunner plays them from a few shapes.
## mult: damage of one hit in SECONDS OF PLAIN BLOWS, so every weapon's abilities are measured alike. cost: Power. cd: seconds.
## coef: how much one hit counts for things that happen "on hit" (1 for a great blow, little for a tick). heavy: counts as a heavy attack.
## sway: what a hit leaves (burn, chill, poison, stun, doom). move: the painted attack he does. runes: three
## changes to choose from in the skill tree (merged over the ability), and what each says.

const BAR := 4
const MASTERY := 0.064            ## ability damage per rank of its own node in the skill tree

const FIRE := Color(1.0, 0.45, 0.12)
const FROST := Color(0.55, 0.85, 1.0)
const STORM := Color(0.5, 0.7, 1.0)
const BLOOD := Color(0.95, 0.12, 0.16)
const SHADE := Color(0.65, 0.35, 1.0)
const HOLY := Color(1.0, 0.86, 0.45)
const STONE := Color(0.85, 0.66, 0.42)
const VENOM := Color(0.5, 0.9, 0.2)
const STEEL := Color(0.9, 0.93, 1.0)

## The four elements, in the order the Mantle of Empedocles turns through them. Every blow is of one: the abilities' and procs' "el",
## and what plain blows with each weapon are. Burning is fire, poison and helpers are shadow.
const ELEMENTS: Array[String] = ["fire", "frost", "storm", "shadow"]
const EL_COL: Dictionary = {"fire": FIRE, "frost": FROST, "storm": Color(1.0, 0.92, 0.35), "shadow": SHADE}
const PLAIN_EL: Dictionary = {"sword": "frost", "spear": "shadow", "hammer": "frost", "bow": "storm", "gun": "fire", "daggers": "shadow", "claws": "fire"}

const SKILLS: Dictionary = {
	"sword": [
		{"id": "reaping_circle", "el": "fire", "name": "Reaping Circle", "shape": "whirl", "cost": 20, "cd": 0.2, "mult": 0.32, "coef": 0.2, "r": 125.0, "dur": 1.1, "tick": 0.14, "col": STEEL, "move": "special", "text": "Spin with the blade out and walk through them. Hold to keep turning.",
			"runes": [
				{"name": "Red Harvest", "r": 160.0, "sway": "burn", "say": "a wider circle that sets them alight"},
				{"name": "Cold Steel", "el": "frost", "sway": "chill", "mult": 0.38, "col": FROST, "say": "it freezes what it cuts, and cuts deeper"},
				{"name": "Endless Turn", "cost": 11, "dur": 1.6, "say": "half the cost, and it turns longer"}]},
		{"id": "crimson_rush", "el": "shadow", "name": "Crimson Rush", "shape": "rush", "cost": 10, "cd": 3.0, "mult": 1.7, "heavy": true, "dist": 320.0, "w": 80.0, "col": BLOOD, "move": "dash", "text": "Cut a straight line through the horde.",
			"runes": [
				{"name": "The Longer Road", "dist": 400.0, "cd": 2.2, "say": "farther and sooner again"},
				{"name": "Wake of Fire", "el": "fire", "sway": "burn", "mult": 2.2, "col": FIRE, "say": "it burns, and strikes harder"},
				{"name": "Broad Stroke", "w": 135.0, "mult": 1.9, "sway": "stun", "say": "a much wider cut that stuns"}]},
		{"id": "oath_wave", "el": "storm", "name": "Oath Wave", "shape": "wave", "cost": 25, "cd": 5.0, "mult": 2.8, "heavy": true, "w": 120.0, "len": 640.0, "speed": 820.0, "sway": "stun", "col": HOLY, "move": "cut3", "text": "Break the ground with an oath: a wall of light stuns all it passes.",
			"runes": [
				{"name": "Three Oaths", "n": 3, "spread": 40.0, "mult": 2.1, "say": "three walls instead of one"},
				{"name": "The Long Word", "len": 1050.0, "w": 175.0, "say": "a wider wall that crosses the whole room"},
				{"name": "Burning Word", "el": "fire", "sway": "burn", "mult": 3.9, "col": FIRE, "say": "a wall of fire instead: far more damage, no stun"}]},
		{"id": "oathbreakers_cry", "name": "Wrath of the Oathbreaker", "shape": "cry", "cost": 0, "cd": 40.0, "r": 240.0, "dur": 12.0, "mods": {"damage": 0.7, "attack_speed": 0.35, "move_speed": 0.2, "lifesteal": 0.03}, "sway": "stun", "col": BLOOD, "move": "cut2", "text": "Every broken vow at once: stronger, faster, drinking blood.",
			"runes": [
				{"name": "Long Fury", "dur": 16.0, "heal": 0.3, "say": "longer, and it heals 30% of your life"},
				{"name": "Iron Fury", "mods": {"damage": 0.55, "attack_speed": 0.25, "move_speed": 0.15, "lifesteal": 0.03, "armor": 0.3}, "say": "30% less damage taken while it lasts, a little less fury"},
				{"name": "Swift Fury", "cd": 31.0, "mods": {"damage": 0.5, "attack_speed": 0.6, "move_speed": 0.35, "lifesteal": 0.02}, "say": "far faster hands and feet, and ready sooner"}]}],
	"spear": [
		{"id": "skewering_line", "el": "shadow", "name": "Skewering Line", "shape": "wave", "cost": 20, "cd": 0.3, "mult": 1.5, "coef": 0.6, "w": 64.0, "len": 780.0, "speed": 1250.0, "col": STEEL, "move": "thrust1", "text": "A spear of bone through everything in a long line.",
			"runes": [
				{"name": "Three Spears", "n": 3, "spread": 22.0, "mult": 0.95, "say": "three spears instead of one"},
				{"name": "Frozen Bone", "el": "frost", "sway": "chill", "mult": 1.9, "col": FROST, "say": "a spear of ice that chills and strikes harder"},
				{"name": "Giant's Spear", "w": 135.0, "mult": 1.75, "cost": 24, "say": "a spear twice as wide"}]},
		{"id": "vaulting_thrust", "el": "storm", "name": "Vaulting Thrust", "shape": "leap", "cost": 10, "cd": 3.5, "mult": 1.4, "heavy": true, "dist": 400.0, "r": 115.0, "sway": "stun", "col": STEEL, "move": "dash", "text": "Vault over the horde and drive the point into the ground.",
			"runes": [
				{"name": "Second Wind", "heal": 0.06, "cd": 2.6, "say": "sooner again, and it heals 6% of your life"},
				{"name": "Thunderfall", "r": 175.0, "mult": 1.9, "say": "it lands like thunder: a wider, harder blow"},
				{"name": "Burning Leap", "dist": 560.0, "cd": 2.8, "el": "fire", "sway": "burn", "col": FIRE, "say": "a much longer leap that lands in flames"}]},
		{"id": "grave_bloom", "el": "fire", "name": "Grave Bloom", "shape": "corpse", "cost": 20, "cd": 3.0, "mult": 1.5, "coef": 0.5, "n": 5, "reach": 300.0, "r": 130.0, "col": VENOM, "move": "thrust2", "text": "The bodies near the cursor burst. With none there, bones break from the floor.",
			"runes": [
				{"name": "Nine Graves", "n": 9, "sway": "poison", "say": "nine bodies, and the burst poisons"},
				{"name": "Cold Graves", "el": "frost", "sway": "chill", "mult": 2.0, "col": FROST, "say": "the bodies burst into ice and strike harder"},
				{"name": "Wide Bloom", "r": 190.0, "reach": 390.0, "say": "far larger bursts, from farther bodies"}]},
		{"id": "host_below", "el": "frost", "name": "The Host Below", "shape": "rain", "cost": 0, "cd": 38.0, "mult": 0.9, "coef": 0.3, "r": 230.0, "n": 30, "dur": 3.0, "hit_r": 75.0, "below": true, "sway": "chill", "col": SHADE, "move": "sweep", "text": "The dead under this floor strike up through it, again and again.",
			"runes": [
				{"name": "Grasping Host", "n": 42, "dur": 4.0, "sway": "stun", "say": "more of them, and their blows stun"},
				{"name": "Burning Host", "el": "fire", "sway": "burn", "mult": 1.3, "col": FIRE, "say": "they rise burning, and strike harder"},
				{"name": "The Host Marches", "r": 330.0, "n": 46, "hit_r": 85.0, "say": "they rise over a far larger ground"}]}],
	"hammer": [
		{"id": "circling_bells", "el": "storm", "name": "Circling Bells", "shape": "spiral", "cost": 18, "cd": 0.35, "mult": 1.2, "coef": 0.4, "n": 1, "r": 300.0, "dur": 1.7, "size": 34.0, "col": HOLY, "move": "swing", "text": "A ringing hammer of light winds outward around you.",
			"runes": [
				{"name": "Twin Bells", "n": 2, "mult": 0.95, "say": "two hammers at a time"},
				{"name": "The Great Bell", "size": 58.0, "mult": 1.7, "say": "one huge hammer that hits harder"},
				{"name": "Frozen Bell", "el": "frost", "sway": "chill", "r": 390.0, "dur": 2.2, "col": FROST, "say": "it chills, and winds out farther"}]},
		{"id": "falling_star", "el": "fire", "name": "Falling Star", "shape": "leap", "cost": 15, "cd": 5.0, "mult": 2.6, "heavy": true, "dist": 420.0, "r": 180.0, "sway": "burn", "col": FIRE, "move": "quake", "text": "Leap and strike like a burning stone from the sky.",
			"runes": [
				{"name": "Crater", "r": 230.0, "sway": "stun", "say": "a wider crash that stuns"},
				{"name": "Quick Star", "cd": 2.9, "cost": 9, "say": "far sooner again, for less"},
				{"name": "Heavy Star", "mult": 4.2, "cd": 6.5, "say": "a crushing blow, a little slower to come back"}]},
		{"id": "deep_pull", "el": "shadow", "name": "The Deep Pull", "shape": "pull", "cost": 20, "cd": 6.0, "mult": 2.3, "heavy": true, "r": 330.0, "sway": "stun", "col": SHADE, "move": "slam", "text": "The hammer's weight drags every foe around to your feet, then falls on them.",
			"runes": [
				{"name": "The Deeper Pull", "cd": 4.2, "r": 400.0, "say": "farther and sooner again"},
				{"name": "Crushing Weight", "mult": 3.8, "say": "it falls on them far harder"},
				{"name": "Frozen Depth", "el": "frost", "sway": "chill", "cost": 8, "mult": 2.6, "col": FROST, "say": "it chills instead of stunning, for less than half the cost"}]},
		{"id": "day_of_stones", "el": "fire", "name": "Day of Stones", "shape": "rain", "cost": 0, "cd": 38.0, "mult": 3.2, "heavy": true, "r": 210.0, "n": 6, "dur": 2.4, "hit_r": 135.0, "sway": "burn", "col": FIRE, "move": "quake", "text": "Six great burning stones, called down one after another.",
			"runes": [
				{"name": "Nine Stones", "n": 9, "dur": 3.0, "say": "nine stones"},
				{"name": "One Mountain", "n": 3, "mult": 8.0, "hit_r": 215.0, "say": "three mountains instead of six stones"},
				{"name": "Hail of Stones", "n": 17, "mult": 1.6, "hit_r": 100.0, "r": 290.0, "dur": 3.0, "say": "seventeen smaller stones over a wide ground"}]}],
	"bow": [
		{"id": "splinter_volley", "el": "frost", "name": "Splinter Volley", "shape": "volley", "cost": 20, "cd": 0.3, "mult": 0.55, "coef": 0.3, "n": 9, "spread": 56.0, "speed": 980.0, "pierce": 1, "col": STEEL, "move": "shoot", "text": "Loose a fan of nine arrows.",
			"runes": [
				{"name": "Thirteen", "n": 13, "pierce": 3, "say": "thirteen arrows that pass through more"},
				{"name": "Tight Fan", "spread": 18.0, "mult": 0.85, "n": 7, "say": "seven arrows close together, each far harder"},
				{"name": "Burning Splinters", "el": "fire", "sway": "burn", "mult": 0.66, "col": FIRE, "say": "every arrow burns"}]},
		{"id": "vault_back", "el": "fire", "name": "Vault and Loose", "shape": "blink", "cost": 10, "cd": 2.5, "mult": 1.2, "dist": 260.0, "leave": true, "r": 125.0, "sway": "stun", "col": STEEL, "move": "shoot", "text": "Tumble to where you point, leaving a burst where you stood.",
			"runes": [
				{"name": "Light Feet", "cd": 1.6, "sway": "burn", "say": "sooner again, and the burst burns"},
				{"name": "Frozen Step", "el": "frost", "sway": "chill", "r": 195.0, "mult": 1.9, "col": FROST, "say": "a large burst of ice where you stood"},
				{"name": "The Long Vault", "dist": 430.0, "mult": 2.2, "say": "a much longer tumble, a harder burst"}]},
		{"id": "watcher", "el": "shadow", "name": "The Watcher", "shape": "sentry", "cost": 25, "cd": 7.0, "mult": 0.42, "coef": 0.2, "dur": 12.0, "rate": 0.4, "r": 460.0, "speed": 1100.0, "max": 1, "col": SHADE, "move": "shoot", "text": "Set down an iron eye that shoots whatever it sees.",
			"runes": [
				{"name": "Cold Watcher", "rate": 0.28, "sway": "chill", "say": "it shoots faster and chills"},
				{"name": "Twin Watchers", "max": 2, "cd": 5.0, "say": "two may stand at once"},
				{"name": "Far Watcher", "r": 690.0, "mult": 0.75, "rate": 0.5, "say": "it sees half again as far and shoots harder, slower"}]},
		{"id": "arrow_storm", "el": "storm", "name": "Arrow Storm", "shape": "rain", "cost": 0, "cd": 35.0, "mult": 0.8, "coef": 0.2, "r": 230.0, "n": 40, "dur": 3.4, "hit_r": 62.0, "col": STORM, "move": "shoot", "text": "Darken the sky over a place and let it fall.",
			"runes": [
				{"name": "Black Sky", "n": 56, "r": 260.0, "say": "a wider, denser storm"},
				{"name": "Rain of Fire", "el": "fire", "sway": "burn", "mult": 1.1, "col": FIRE, "say": "burning arrows that strike harder"},
				{"name": "Quick Storm", "dur": 1.6, "cd": 24.0, "say": "it falls in half the time and comes back far sooner"}]}],
	"gun": [
		{"id": "ricochet", "el": "storm", "name": "Dead Man's Ricochet", "shape": "chain", "cost": 18, "cd": 0.3, "mult": 1.1, "coef": 0.5, "n": 6, "r": 300.0, "col": STORM, "move": "shot", "text": "A spell in a bullet: it leaps from skull to skull, six times.",
			"runes": [
				{"name": "Ten Skulls", "n": 10, "say": "ten skulls"},
				{"name": "Heavy Bullet", "n": 4, "mult": 2.3, "say": "four skulls, each struck twice as hard"},
				{"name": "Cold Bullet", "el": "frost", "sway": "chill", "mult": 1.4, "col": FROST, "say": "it chills every skull it finds"}]},
		{"id": "smoke_step", "el": "frost", "name": "Smoke Step", "shape": "blink", "cost": 10, "cd": 3.0, "mult": 1.2, "dist": 340.0, "r": 130.0, "sway": "chill", "col": SHADE, "move": "shot", "text": "Vanish in smoke and appear where you point, choking those nearby.",
			"runes": [
				{"name": "The Farther Step", "cd": 2.0, "dist": 420.0, "say": "farther and sooner again"},
				{"name": "Burning Smoke", "el": "fire", "sway": "burn", "mult": 2.4, "r": 175.0, "col": FIRE, "say": "you arrive in a burst of fire"},
				{"name": "Thunderstep", "el": "storm", "sway": "stun", "mult": 1.7, "col": STORM, "say": "you arrive with a clap that stuns"}]},
		{"id": "hungry_dark", "el": "shadow", "name": "The Hungry Dark", "shape": "field", "cost": 25, "cd": 8.0, "mult": 0.45, "coef": 0.2, "r": 200.0, "dur": 2.8, "tick": 0.3, "pull": 260.0, "col": SHADE, "move": "shot", "text": "Shoot a hole in the world. It drags them in and chews.",
			"runes": [
				{"name": "The Larger Hole", "r": 260.0, "dur": 3.8, "say": "a larger hole that stays longer"},
				{"name": "Starving Dark", "mult": 0.78, "tick": 0.26, "say": "it chews far harder and faster"},
				{"name": "Small Hunger", "cd": 4.0, "cost": 14, "say": "twice as often, for little"}]},
		{"id": "falling_sun", "el": "fire", "name": "Falling Sun", "shape": "rain", "cost": 0, "cd": 36.0, "mult": 9.0, "heavy": true, "r": 10.0, "n": 1, "dur": 0.7, "hit_r": 210.0, "sway": "burn", "col": FIRE, "move": "shot", "text": "Shoot down a sun. The ground burns long after.",
			"leaves": {"shape": "field", "mult": 0.4, "coef": 0.1, "r": 190.0, "dur": 5.0, "tick": 0.5}, "runes": [
				{"name": "The Greater Sun", "mult": 13.0, "hit_r": 250.0, "say": "a greater sun"},
				{"name": "Three Suns", "n": 3, "mult": 4.3, "r": 160.0, "dur": 1.5, "say": "three smaller suns, one after another"},
				{"name": "Quick Dawn", "cd": 22.0, "say": "far sooner again"}]}],
	"daggers": [
		{"id": "bursting_wound", "el": "fire", "name": "Fan of Knives", "shape": "volley", "cost": 18, "cd": 0.3, "mult": 0.45, "coef": 0.25, "n": 9, "spread": 84.0, "speed": 1050.0, "pierce": 1, "life": 0.42, "look": "knife", "sway": "doom", "col": BLOOD, "move": "stab3", "text": "Nine knives out of nowhere. Those who die of the wounds burst.",
			"runes": [
				{"name": "The Whole Circle", "n": 18, "spread": 360.0, "say": "eighteen knives, all around you"},
				{"name": "Three for the Heart", "n": 3, "spread": 12.0, "mult": 1.5, "pierce": 4, "life": 0.6, "say": "three heavy knives that go through everyone"},
				{"name": "Poisoned Knives", "el": "shadow", "sway": "plague", "mult": 0.55, "col": VENOM, "say": "they leave a plague that spreads instead"}]},
		{"id": "shadow_step", "el": "shadow", "name": "Shadow Step", "shape": "blink", "cost": 8, "cd": 1.8, "mult": 2.0, "heavy": true, "dist": 380.0, "r": 90.0, "seek": true, "open": 2.0, "col": SHADE, "move": "stab2", "text": "Step out of a foe's shadow, blades first. For 2 s it stands open: every blow on it is a backstab.",
			"runes": [
				{"name": "Many Shadows", "r": 150.0, "cd": 1.2, "say": "sooner again, and it cuts wider"},
				{"name": "The Executioner's Step", "mult": 3.5, "cd": 2.4, "say": "far more damage, a little slower"},
				{"name": "Silent Step", "cost": 0, "dist": 530.0, "say": "free, and much farther"}]},
		{"id": "drawn_breath", "el": "frost", "name": "Smoke Bomb", "shape": "smoke", "cost": 20, "cd": 5.0, "mult": 1.5, "r": 200.0, "dur": 3.0, "hide": 2.5, "sway": "chill", "col": Color(0.55, 0.6, 0.72), "move": "special", "text": "It breaks at your feet and you are gone. For 2.5 s nothing finds you, you run faster, and the blow you come back with strikes for 2.5 times as much.",
			"runes": [
				{"name": "Choking Smoke", "sway": "plague", "mult": 2.2, "col": VENOM, "say": "it carries a plague"},
				{"name": "The Longer Night", "r": 270.0, "dur": 4.0, "hide": 4.0, "cd": 4.0, "say": "a wider cloud, you stay unseen for 4 s, and sooner again"},
				{"name": "Flash Powder", "el": "storm", "sway": "stun", "mult": 2.1, "col": STORM, "say": "it stuns, and strikes harder"}]},
		{"id": "seven_names", "el": "storm", "name": "Seven Unspoken Names", "shape": "strikes", "cost": 0, "cd": 32.0, "mult": 2.0, "heavy": true, "n": 7, "r": 420.0, "hit_r": 80.0, "col": SHADE, "move": "stab1", "text": "From one back to the next, seven times, before the first has fallen. Nothing touches you until the last.",
			"runes": [
				{"name": "Eleven Names", "n": 11, "say": "eleven names"},
				{"name": "Louder Names", "hit_r": 135.0, "mult": 2.5, "say": "each strike is wider and harder"},
				{"name": "Whispered Names", "cd": 20.0, "n": 6, "say": "six names, but far sooner again"}]}],
	"claws": [
		{"id": "rending_gale", "el": "frost", "name": "Rending Gale", "shape": "wave", "cost": 18, "cd": 0.3, "mult": 1.2, "coef": 0.6, "w": 115.0, "len": 520.0, "speed": 900.0, "col": FROST, "move": "rake1", "text": "The beasts behind you strike too: claws of wind that go on without you.",
			"runes": [
				{"name": "Two Gales", "n": 2, "spread": 24.0, "sway": "chill", "say": "two gales, and they chill"},
				{"name": "The Long Gale", "len": 880.0, "w": 165.0, "mult": 1.35, "say": "wider, and across the whole room"},
				{"name": "Burning Gale", "el": "fire", "sway": "burn", "mult": 1.55, "col": FIRE, "say": "claws of flame that burn"}]},
		{"id": "savage_leap", "el": "storm", "name": "Savage Leap", "shape": "leap", "cost": 8, "cd": 2.4, "mult": 1.5, "heavy": true, "dist": 380.0, "r": 120.0, "col": BLOOD, "move": "dash", "text": "Spring onto them from across the room.",
			"runes": [
				{"name": "Sudden Leap", "cd": 1.6, "sway": "stun", "say": "sooner again, and it stuns"},
				{"name": "Crushing Leap", "r": 190.0, "mult": 2.4, "say": "you land much wider and harder"},
				{"name": "The Drinking Leap", "heal": 0.07, "say": "it heals 7% of your life"}]},
		{"id": "locust_crown", "el": "shadow", "name": "Locust Crown", "shape": "orbit", "cost": 25, "cd": 9.0, "mult": 0.32, "coef": 0.15, "n": 26, "r": 150.0, "dur": 7.0, "tick": 0.4, "sway": "plague", "swarm": true, "col": VENOM, "move": "rake2", "text": "A plague walks with you, and passes from the dying to the living.",
			"runes": [
				{"name": "The Wider Crown", "r": 200.0, "dur": 9.0, "say": "a wider swarm that stays longer"},
				{"name": "Ravenous Crown", "mult": 0.54, "say": "they bite far harder"},
				{"name": "Quick Swarm", "tick": 0.22, "dur": 5.0, "cost": 15, "say": "they bite twice as often, for a shorter while"}]},
		{"id": "great_hunt", "name": "The Great Hunt", "shape": "hunt", "cost": 0, "cd": 38.0, "n": 4, "dur": 13.0, "mult": 0.0, "mods": {"attack_speed": 0.3, "move_speed": 0.15}, "col": FROST, "move": "rake3", "text": "Four spirit wolves hunt at your side, and you hunt faster with them.",
			"runes": [
				{"name": "Six Wolves", "n": 6, "dur": 16.0, "say": "six wolves, longer"},
				{"name": "The Dire Pack", "n": 3, "mods": {"attack_speed": 0.3, "move_speed": 0.15, "minion_dmg": 1.1}, "say": "three wolves, each more than twice as strong"},
				{"name": "The Hunter Himself", "n": 2, "mods": {"attack_speed": 0.5, "move_speed": 0.3, "damage": 0.5}, "say": "two wolves, and you become the third"}]}],
}

static func of(weapon: String) -> Array:
	return SKILLS.get(weapon, []) as Array

## Which of ability i's three runes is in use (-1: none learned). tree: the skill tree as saved for this weapon (GemData).
static func rune_of(i: int, tree: Dictionary) -> int:
	var pick := int(tree.get("pick%d" % i, -1))
	if tree.has("u%d_%d" % [i, pick]):
		return pick
	for k in 3:
		if tree.has("u%d_%d" % [i, k]):
			return k
	return -1

## Ability i of a weapon as the skill tree leaves it: its rune merged in, its damage raised by its mastery.
static func with_gems(weapon: String, i: int, tree: Dictionary) -> Dictionary:
	var s: Dictionary = (of(weapon)[i] as Dictionary).duplicate()
	var r := rune_of(i, tree)
	if r >= 0:
		s.merge((s.runes as Array)[r] as Dictionary, true)
		s["name"] = of(weapon)[i].name
	s["mult"] = (s.get("mult", 0.0) as float) * (1.0 + MASTERY * int(tree.get("s%d" % i, 0)))
	s["slot"] = i
	return s
