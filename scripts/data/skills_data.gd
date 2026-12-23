class_name SkillsData
extends RefCounted
## Four abilities per weapon, on Q W E R, his from the start: Q often and cheap, W movement, E control, R the great one.
## Each weapon follows a class of the great action RPGs: sword barbarian, spear necromancer, hammer crusader, bow demon hunter,
## gun wizard, daggers monk, claws witch doctor. SkillRunner plays them from a few shapes.
## mult: damage of one hit in SECONDS OF PLAIN BLOWS, so every weapon's abilities are measured alike. cost: Power. cd: seconds.
## coef: how much one hit counts for things that happen "on hit" (1 for a great blow, little for a tick). heavy: counts as a heavy attack.
## sway: what a hit leaves (burn, chill, poison, stun, doom). move: the painted attack he does. rune: what the notable gem of the
## web's arm with the same number changes (merged over the ability), and says.

const BAR := 4
const RUNE_BONUS := 0.06          ## ability damage per rank of its rune gem past the first
const GREAT_BONUS := 0.08         ## and per rank of the great gem at the end of that arm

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
			"rune": {"r": 160.0, "sway": "burn", "say": "a wider circle that sets them alight"}},
		{"id": "crimson_rush", "el": "shadow", "name": "Crimson Rush", "shape": "rush", "cost": 10, "cd": 3.0, "mult": 1.7, "heavy": true, "dist": 320.0, "w": 80.0, "col": BLOOD, "move": "dash", "text": "Cut a straight line through the horde.",
			"rune": {"dist": 400.0, "cd": 2.2, "say": "farther and sooner again"}},
		{"id": "oath_wave", "el": "storm", "name": "Oath Wave", "shape": "wave", "cost": 25, "cd": 5.0, "mult": 2.8, "heavy": true, "w": 120.0, "len": 640.0, "speed": 820.0, "sway": "stun", "col": HOLY, "move": "cut3", "text": "Break the ground with an oath: a wall of light stuns all it passes.",
			"rune": {"n": 3, "spread": 40.0, "mult": 2.1, "say": "three walls instead of one"}},
		{"id": "oathbreakers_cry", "name": "Wrath of the Oathbreaker", "shape": "cry", "cost": 0, "cd": 40.0, "r": 240.0, "dur": 12.0, "mods": {"damage": 0.7, "attack_speed": 0.35, "move_speed": 0.2, "lifesteal": 0.03}, "sway": "stun", "col": BLOOD, "move": "cut2", "text": "Every broken vow at once: stronger, faster, drinking blood.",
			"rune": {"dur": 16.0, "heal": 0.3, "say": "longer, and it heals 30% of your life"}}],
	"spear": [
		{"id": "skewering_line", "el": "shadow", "name": "Skewering Line", "shape": "wave", "cost": 20, "cd": 0.3, "mult": 1.5, "coef": 0.6, "w": 64.0, "len": 780.0, "speed": 1250.0, "col": STEEL, "move": "thrust1", "text": "A spear of bone through everything in a long line.",
			"rune": {"n": 3, "spread": 22.0, "mult": 0.95, "say": "three spears instead of one"}},
		{"id": "vaulting_thrust", "el": "storm", "name": "Vaulting Thrust", "shape": "leap", "cost": 10, "cd": 3.5, "mult": 1.4, "heavy": true, "dist": 400.0, "r": 115.0, "sway": "stun", "col": STEEL, "move": "dash", "text": "Vault over the horde and drive the point into the ground.",
			"rune": {"heal": 0.06, "cd": 2.6, "say": "sooner again, and it heals 6% of your life"}},
		{"id": "grave_bloom", "el": "fire", "name": "Grave Bloom", "shape": "corpse", "cost": 20, "cd": 3.0, "mult": 1.5, "coef": 0.5, "n": 5, "reach": 300.0, "r": 130.0, "col": VENOM, "move": "thrust2", "text": "The bodies near the cursor burst. With none there, bones break from the floor.",
			"rune": {"n": 9, "sway": "poison", "say": "nine bodies, and the burst poisons"}},
		{"id": "host_below", "el": "frost", "name": "The Host Below", "shape": "rain", "cost": 0, "cd": 38.0, "mult": 0.9, "coef": 0.3, "r": 230.0, "n": 30, "dur": 3.0, "hit_r": 75.0, "below": true, "sway": "chill", "col": SHADE, "move": "sweep", "text": "The dead under this floor strike up through it, again and again.",
			"rune": {"n": 42, "dur": 4.0, "sway": "stun", "say": "more of them, and their blows stun"}}],
	"hammer": [
		{"id": "circling_bells", "el": "storm", "name": "Circling Bells", "shape": "spiral", "cost": 18, "cd": 0.35, "mult": 1.2, "coef": 0.4, "n": 1, "r": 300.0, "dur": 1.7, "size": 34.0, "col": HOLY, "move": "swing", "text": "A ringing hammer of light winds outward around you.",
			"rune": {"n": 2, "mult": 0.95, "say": "two hammers at a time"}},
		{"id": "falling_star", "el": "fire", "name": "Falling Star", "shape": "leap", "cost": 15, "cd": 5.0, "mult": 2.6, "heavy": true, "dist": 420.0, "r": 180.0, "sway": "burn", "col": FIRE, "move": "quake", "text": "Leap and strike like a burning stone from the sky.",
			"rune": {"r": 230.0, "sway": "stun", "say": "a wider crash that stuns"}},
		{"id": "deep_pull", "el": "shadow", "name": "The Deep Pull", "shape": "pull", "cost": 20, "cd": 6.0, "mult": 2.3, "heavy": true, "r": 330.0, "sway": "stun", "col": SHADE, "move": "slam", "text": "The hammer's weight drags every foe around to your feet, then falls on them.",
			"rune": {"cd": 4.2, "r": 400.0, "say": "farther and sooner again"}},
		{"id": "day_of_stones", "el": "fire", "name": "Day of Stones", "shape": "rain", "cost": 0, "cd": 38.0, "mult": 3.2, "heavy": true, "r": 210.0, "n": 6, "dur": 2.4, "hit_r": 135.0, "sway": "burn", "col": FIRE, "move": "quake", "text": "Six great burning stones, called down one after another.",
			"rune": {"n": 9, "dur": 3.0, "say": "nine stones"}}],
	"bow": [
		{"id": "splinter_volley", "el": "frost", "name": "Splinter Volley", "shape": "volley", "cost": 20, "cd": 0.3, "mult": 0.55, "coef": 0.3, "n": 9, "spread": 56.0, "speed": 980.0, "pierce": 1, "col": STEEL, "move": "shoot", "text": "Loose a fan of nine arrows.",
			"rune": {"n": 13, "pierce": 3, "say": "thirteen arrows that pass through more"}},
		{"id": "vault_back", "el": "fire", "name": "Vault and Loose", "shape": "blink", "cost": 10, "cd": 2.5, "mult": 1.2, "dist": 260.0, "leave": true, "r": 125.0, "sway": "stun", "col": STEEL, "move": "shoot", "text": "Tumble to where you point, leaving a burst where you stood.",
			"rune": {"cd": 1.6, "sway": "burn", "say": "sooner again, and the burst burns"}},
		{"id": "watcher", "el": "shadow", "name": "The Watcher", "shape": "sentry", "cost": 25, "cd": 7.0, "mult": 0.42, "coef": 0.2, "dur": 12.0, "rate": 0.4, "r": 460.0, "speed": 1100.0, "max": 1, "col": SHADE, "move": "shoot", "text": "Set down an iron eye that shoots whatever it sees.",
			"rune": {"rate": 0.28, "sway": "chill", "say": "it shoots faster and chills"}},
		{"id": "arrow_storm", "el": "storm", "name": "Arrow Storm", "shape": "rain", "cost": 0, "cd": 35.0, "mult": 0.8, "coef": 0.2, "r": 230.0, "n": 40, "dur": 3.4, "hit_r": 62.0, "col": STORM, "move": "shoot", "text": "Darken the sky over a place and let it fall.",
			"rune": {"n": 56, "r": 260.0, "say": "a wider, denser storm"}}],
	"gun": [
		{"id": "ricochet", "el": "storm", "name": "Dead Man's Ricochet", "shape": "chain", "cost": 18, "cd": 0.3, "mult": 1.1, "coef": 0.5, "n": 6, "r": 300.0, "col": STORM, "move": "shot", "text": "A spell in a bullet: it leaps from skull to skull, six times.",
			"rune": {"n": 10, "say": "ten skulls"}},
		{"id": "smoke_step", "el": "frost", "name": "Smoke Step", "shape": "blink", "cost": 10, "cd": 3.0, "mult": 1.2, "dist": 340.0, "r": 130.0, "sway": "chill", "col": SHADE, "move": "shot", "text": "Vanish in smoke and appear where you point, choking those nearby.",
			"rune": {"cd": 2.0, "dist": 420.0, "say": "farther and sooner again"}},
		{"id": "hungry_dark", "el": "shadow", "name": "The Hungry Dark", "shape": "field", "cost": 25, "cd": 8.0, "mult": 0.45, "coef": 0.2, "r": 200.0, "dur": 2.8, "tick": 0.3, "pull": 260.0, "col": SHADE, "move": "shot", "text": "Shoot a hole in the world. It drags them in and chews.",
			"rune": {"r": 260.0, "dur": 3.8, "say": "a larger hole that stays longer"}},
		{"id": "falling_sun", "el": "fire", "name": "Falling Sun", "shape": "rain", "cost": 0, "cd": 36.0, "mult": 9.0, "heavy": true, "r": 10.0, "n": 1, "dur": 0.7, "hit_r": 210.0, "sway": "burn", "col": FIRE, "move": "shot", "text": "Shoot down a sun. The ground burns long after.",
			"leaves": {"shape": "field", "mult": 0.4, "coef": 0.1, "r": 190.0, "dur": 5.0, "tick": 0.5}, "rune": {"mult": 13.0, "hit_r": 250.0, "say": "a greater sun"}}],
	"daggers": [
		{"id": "bursting_wound", "el": "fire", "name": "Bursting Wound", "shape": "cone", "cost": 18, "cd": 0.3, "mult": 1.1, "coef": 0.6, "r": 125.0, "arc": 150.0, "sway": "doom", "col": BLOOD, "move": "stab3", "text": "Cut where it will not close. Those who die of it burst.",
			"rune": {"r": 160.0, "arc": 360.0, "say": "it cuts all around you"}},
		{"id": "shadow_step", "el": "shadow", "name": "Shadow Step", "shape": "blink", "cost": 8, "cd": 1.8, "mult": 2.0, "heavy": true, "dist": 380.0, "r": 90.0, "seek": true, "col": SHADE, "move": "stab2", "text": "Step out of the shadow behind a foe, blades first.",
			"rune": {"r": 150.0, "cd": 1.2, "say": "sooner again, and it cuts wider"}},
		{"id": "drawn_breath", "el": "frost", "name": "Drawn Breath", "shape": "pull", "cost": 20, "cd": 5.0, "mult": 1.8, "r": 300.0, "sway": "chill", "col": FROST, "move": "special", "text": "Breathe in, and they come with it. Breathe out, and they bleed.",
			"rune": {"sway": "doom", "mult": 2.4, "say": "it leaves Bursting Wounds"}},
		{"id": "seven_names", "el": "storm", "name": "Seven Unspoken Names", "shape": "strikes", "cost": 0, "cd": 32.0, "mult": 2.0, "heavy": true, "n": 7, "r": 420.0, "hit_r": 80.0, "col": SHADE, "move": "stab1", "text": "Seven strikes from seven shadows. Nothing touches you until the last.",
			"rune": {"n": 11, "say": "eleven names"}}],
	"claws": [
		{"id": "rending_gale", "el": "frost", "name": "Rending Gale", "shape": "wave", "cost": 18, "cd": 0.3, "mult": 1.2, "coef": 0.6, "w": 115.0, "len": 520.0, "speed": 900.0, "col": FROST, "move": "rake1", "text": "The beasts behind you strike too: claws of wind that go on without you.",
			"rune": {"n": 2, "spread": 24.0, "sway": "chill", "say": "two gales, and they chill"}},
		{"id": "savage_leap", "el": "storm", "name": "Savage Leap", "shape": "leap", "cost": 8, "cd": 2.4, "mult": 1.5, "heavy": true, "dist": 380.0, "r": 120.0, "col": BLOOD, "move": "dash", "text": "Spring onto them from across the room.",
			"rune": {"cd": 1.6, "sway": "stun", "say": "sooner again, and it stuns"}},
		{"id": "locust_crown", "el": "shadow", "name": "Locust Crown", "shape": "orbit", "cost": 25, "cd": 9.0, "mult": 0.32, "coef": 0.15, "n": 26, "r": 150.0, "dur": 7.0, "tick": 0.4, "sway": "plague", "swarm": true, "col": VENOM, "move": "rake2", "text": "A plague walks with you, and passes from the dying to the living.",
			"rune": {"r": 200.0, "dur": 9.0, "say": "a wider swarm that stays longer"}},
		{"id": "great_hunt", "name": "The Great Hunt", "shape": "hunt", "cost": 0, "cd": 38.0, "n": 4, "dur": 13.0, "mult": 0.0, "mods": {"attack_speed": 0.3, "move_speed": 0.15}, "col": FROST, "move": "rake3", "text": "Four spirit wolves hunt at your side, and you hunt faster with them.",
			"rune": {"n": 6, "dur": 16.0, "say": "six wolves, longer"}}],
}

static func of(weapon: String) -> Array:
	return SKILLS.get(weapon, []) as Array

static func rune_on(i: int, gems: Dictionary) -> bool:
	return gems.has("a%d_3" % i)

## Ability i of a weapon as these gems leave it: its rune merged in, its damage raised by the gems of its arm.
static func with_gems(weapon: String, i: int, gems: Dictionary) -> Dictionary:
	var s: Dictionary = (of(weapon)[i] as Dictionary).duplicate()
	if rune_on(i, gems):
		s.merge(s.rune as Dictionary, true)
	s["mult"] = (s.get("mult", 0.0) as float) * (1.0 + RUNE_BONUS * maxi(int(gems.get("a%d_3" % i, 0)) - 1, 0) + GREAT_BONUS * int(gems.get("a%d_6" % i, 0)))
	s["slot"] = i
	return s
