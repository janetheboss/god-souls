class_name SkillsData
extends RefCounted
## Six skills per weapon, in the order of the gem web's arms: the first is known from the start, the others are taught by the
## notable gem of their arm ("a<i>_3"). SkillRunner plays them from a few shapes. mult: share of the weapon's hit damage per
## hit; cost: Power; cd: seconds. `sway`: burn, chill, poison, stun (what a hit leaves behind).

const BAR := 4                    ## skills carried at once (keys 1-4)
const NOTABLE_BONUS := 0.05       ## damage per rank of the arm's notable gem past the first
const GREAT_BONUS := 0.08         ## and per rank of its great gem

const FIRE := Color(1.0, 0.45, 0.12)
const FROST := Color(0.55, 0.85, 1.0)
const STORM := Color(0.5, 0.7, 1.0)
const BLOOD := Color(0.95, 0.12, 0.16)
const SHADE := Color(0.65, 0.35, 1.0)
const HOLY := Color(1.0, 0.86, 0.45)
const STONE := Color(0.85, 0.66, 0.42)
const VENOM := Color(0.5, 0.9, 0.2)
const STEEL := Color(0.9, 0.93, 1.0)

const SKILLS: Dictionary = {
	"sword": [
		{"id": "reaping_circle", "name": "Reaping Circle", "shape": "whirl", "cost": 30, "cd": 1.0, "mult": 0.55, "r": 120.0, "dur": 1.5, "tick": 0.18, "col": STEEL, "text": "Spin with the blade out, cutting everything around you while you walk."},
		{"id": "oath_wave", "name": "Oath Wave", "shape": "wave", "cost": 25, "cd": 1.0, "mult": 2.2, "w": 90.0, "len": 620.0, "speed": 760.0, "col": HOLY, "text": "Send a wall of light down the room that passes through every foe."},
		{"id": "falling_judgement", "name": "Falling Judgement", "shape": "leap", "cost": 35, "cd": 4.0, "mult": 3.6, "dist": 330.0, "r": 135.0, "sway": "stun", "col": HOLY, "text": "Leap and come down sword first, stunning all you land among."},
		{"id": "crimson_rush", "name": "Crimson Rush", "shape": "rush", "cost": 30, "cd": 2.5, "mult": 2.4, "dist": 300.0, "w": 70.0, "sway": "burn", "col": BLOOD, "text": "Cut a straight line through the horde and leave it burning."},
		{"id": "ring_of_blades", "name": "Ring of Blades", "shape": "orbit", "cost": 45, "cd": 9.0, "mult": 0.6, "n": 5, "r": 95.0, "dur": 7.0, "tick": 0.45, "col": STEEL, "text": "Five spectral swords circle you and cut whoever comes close."},
		{"id": "oathbreakers_cry", "name": "Oathbreaker's Cry", "shape": "cry", "cost": 30, "cd": 16.0, "r": 220.0, "dur": 7.0, "mods": {"damage": 0.25, "lifesteal": 0.02}, "sway": "stun", "col": BLOOD, "text": "A roar that stuns those near and fills your blows with blood: more damage and life stolen."}],
	"spear": [
		{"id": "skewering_line", "name": "Skewering Line", "shape": "wave", "cost": 25, "cd": 0.9, "mult": 2.3, "w": 60.0, "len": 760.0, "speed": 1100.0, "col": STEEL, "text": "Hurl the spear's ghost through everything in a long line."},
		{"id": "spear_rain", "name": "Rain of Spears", "shape": "rain", "cost": 35, "cd": 3.0, "mult": 1.3, "r": 170.0, "n": 14, "dur": 1.3, "hit_r": 58.0, "col": HOLY, "text": "Spears fall from the dark over a wide patch of ground."},
		{"id": "vaulting_thrust", "name": "Vaulting Thrust", "shape": "leap", "cost": 30, "cd": 3.5, "mult": 3.2, "dist": 380.0, "r": 105.0, "sway": "stun", "col": STEEL, "text": "Vault over the horde and drive the point into the ground."},
		{"id": "phantom_phalanx", "name": "Phantom Phalanx", "shape": "volley", "cost": 30, "cd": 1.5, "mult": 1.2, "n": 7, "spread": 46.0, "speed": 860.0, "pierce": 3, "col": SHADE, "text": "Seven dead lancers thrust with you, once."},
		{"id": "storm_pin", "name": "Storm Pin", "shape": "field", "cost": 40, "cd": 7.0, "mult": 0.6, "r": 140.0, "dur": 5.0, "tick": 0.5, "sway": "chill", "col": STORM, "text": "Plant a lightning spear: the ground around it shocks and slows."},
		{"id": "hunters_vow", "name": "Hunter's Vow", "shape": "cry", "cost": 30, "cd": 16.0, "r": 0.0, "dur": 8.0, "mods": {"crit": 0.2, "range": 0.2}, "col": HOLY, "text": "Your thrusts reach further and find the heart more often."}],
	"hammer": [
		{"id": "earthrender", "name": "Earthrender", "shape": "wave", "cost": 30, "cd": 1.4, "mult": 1.5, "w": 120.0, "len": 560.0, "speed": 620.0, "sway": "stun", "col": STONE, "text": "Split the floor open in a line; those on it are stunned."},
		{"id": "falling_star", "name": "Falling Star", "shape": "leap", "cost": 40, "cd": 5.0, "mult": 2.6, "dist": 300.0, "r": 190.0, "sway": "burn", "col": FIRE, "text": "Leap and strike like a burning stone from the sky."},
		{"id": "deep_pull", "name": "The Deep Pull", "shape": "pull", "cost": 30, "cd": 5.0, "mult": 1.0, "r": 300.0, "col": SHADE, "text": "The hammer's weight drags every foe around to your feet."},
		{"id": "molten_ground", "name": "Molten Ground", "shape": "field", "cost": 40, "cd": 7.0, "mult": 0.35, "r": 165.0, "dur": 6.0, "tick": 0.5, "sway": "burn", "col": FIRE, "text": "Melt the floor where you point; it burns whoever stands on it."},
		{"id": "thunderclap", "name": "Thunderclap", "shape": "nova", "cost": 35, "cd": 3.0, "mult": 1.8, "r": 240.0, "kb": 380.0, "sway": "stun", "col": STORM, "text": "Clap the storm out of the hammer, throwing all back."},
		{"id": "stone_blood", "name": "Stone Blood", "shape": "cry", "cost": 30, "cd": 18.0, "r": 0.0, "dur": 8.0, "heal": 0.15, "mods": {"armor": 0.25, "damage": 0.15}, "col": STONE, "text": "Your blood turns to stone: healed, hard to hurt, heavy-handed."}],
	"bow": [
		{"id": "splinter_volley", "name": "Splinter Volley", "shape": "volley", "cost": 25, "cd": 0.8, "mult": 0.9, "n": 9, "spread": 60.0, "speed": 900.0, "pierce": 1, "col": STEEL, "text": "Loose a fan of nine arrows."},
		{"id": "arrow_storm", "name": "Arrow Storm", "shape": "rain", "cost": 40, "cd": 3.5, "mult": 1.0, "r": 200.0, "n": 22, "dur": 2.0, "hit_r": 55.0, "col": STORM, "text": "Darken the sky over a place and let it fall."},
		{"id": "winters_edge", "name": "Winter's Edge", "shape": "field", "cost": 35, "cd": 6.0, "mult": 0.45, "r": 150.0, "dur": 5.0, "tick": 0.5, "sway": "chill", "col": FROST, "text": "An arrow that freezes the ground it strikes, slowing all on it."},
		{"id": "piercing_star", "name": "Piercing Star", "shape": "wave", "cost": 35, "cd": 2.5, "mult": 3.4, "w": 54.0, "len": 1100.0, "speed": 1500.0, "col": HOLY, "text": "One arrow of light that nothing stops."},
		{"id": "vault_back", "name": "Vault and Loose", "shape": "blink", "cost": 20, "cd": 3.0, "mult": 1.6, "dist": -230.0, "r": 120.0, "sway": "stun", "col": STEEL, "text": "Spring away from danger, leaving a burst where you stood."},
		{"id": "spirit_falcon", "name": "Spirit Falcon", "shape": "orbit", "cost": 40, "cd": 10.0, "mult": 0.8, "n": 2, "r": 160.0, "dur": 9.0, "tick": 0.4, "col": FROST, "text": "Two falcons of mist wheel around you and tear at your foes."}],
	"gun": [
		{"id": "bullet_storm", "name": "Bullet Storm", "shape": "volley", "cost": 30, "cd": 1.2, "mult": 0.8, "n": 12, "spread": 360.0, "speed": 1100.0, "pierce": 1, "col": HOLY, "text": "Turn on your heel and shoot in every direction."},
		{"id": "ricochet", "name": "Dead Man's Ricochet", "shape": "chain", "cost": 25, "cd": 1.0, "mult": 2.0, "n": 6, "r": 300.0, "col": STORM, "text": "One bullet that leaps from skull to skull, six times."},
		{"id": "watcher", "name": "The Watcher", "shape": "sentry", "cost": 45, "cd": 12.0, "mult": 0.7, "dur": 9.0, "rate": 0.35, "r": 420.0, "speed": 1100.0, "col": SHADE, "text": "Set down an iron eye that shoots whatever it sees."},
		{"id": "powder_keg", "name": "Powder Keg", "shape": "rain", "cost": 35, "cd": 4.0, "mult": 5.0, "r": 10.0, "n": 1, "dur": 0.7, "hit_r": 170.0, "sway": "burn", "col": FIRE, "text": "Throw a keg with a short fuse. Stand back."},
		{"id": "smoke_step", "name": "Smoke Step", "shape": "blink", "cost": 20, "cd": 3.0, "mult": 1.4, "dist": 280.0, "r": 120.0, "sway": "chill", "col": SHADE, "text": "Vanish in smoke and appear where you point, choking those nearby."},
		{"id": "cold_blood", "name": "Cold Blood", "shape": "cry", "cost": 30, "cd": 16.0, "r": 0.0, "dur": 7.0, "mods": {"attack_speed": 0.35, "crit": 0.12}, "col": FROST, "text": "Your hand stops shaking. Faster shots, better aimed."}],
	"daggers": [
		{"id": "fan_of_knives", "name": "Fan of Knives", "shape": "volley", "cost": 25, "cd": 0.9, "mult": 1.5, "n": 14, "spread": 360.0, "speed": 760.0, "pierce": 1, "col": STEEL, "text": "Throw knives in every direction at once."},
		{"id": "shadow_step", "name": "Shadow Step", "shape": "blink", "cost": 20, "cd": 2.0, "mult": 5.0, "dist": 320.0, "r": 85.0, "seek": true, "col": SHADE, "text": "Step out of the shadow behind a foe, blades first."},
		{"id": "death_blossom", "name": "Death Blossom", "shape": "whirl", "cost": 35, "cd": 2.0, "mult": 1.0, "r": 110.0, "dur": 1.4, "tick": 0.12, "col": BLOOD, "text": "A dance too fast to follow."},
		{"id": "crimson_thread", "name": "Crimson Thread", "shape": "rush", "cost": 25, "cd": 1.5, "mult": 4.0, "dist": 280.0, "w": 60.0, "sway": "poison", "col": BLOOD, "text": "Pass through a line of foes; the wounds open a moment later."},
		{"id": "drowning_mist", "name": "Drowning Mist", "shape": "field", "cost": 35, "cd": 6.0, "mult": 1.0, "r": 150.0, "dur": 6.0, "tick": 0.5, "sway": "poison", "col": VENOM, "text": "A cloud that poisons all who breathe it."},
		{"id": "blade_echoes", "name": "Blade Echoes", "shape": "orbit", "cost": 40, "cd": 9.0, "mult": 1.3, "n": 6, "r": 85.0, "dur": 7.0, "tick": 0.4, "col": SHADE, "text": "The cuts you have made come back and circle you."}],
	"claws": [
		{"id": "blood_howl", "name": "Blood Howl", "shape": "cry", "cost": 25, "cd": 14.0, "r": 240.0, "dur": 7.0, "mods": {"attack_speed": 0.3, "lifesteal": 0.03}, "sway": "stun", "col": BLOOD, "text": "Howl until they freeze, then feed: faster claws, more life stolen."},
		{"id": "savage_leap", "name": "Savage Leap", "shape": "leap", "cost": 25, "cd": 2.5, "mult": 5.0, "dist": 340.0, "r": 115.0, "col": BLOOD, "text": "Spring onto them from across the room."},
		{"id": "wildfire", "name": "Wildfire", "shape": "field", "cost": 35, "cd": 6.0, "mult": 0.9, "r": 145.0, "dur": 6.0, "tick": 0.5, "sway": "burn", "col": FIRE, "text": "Rake the floor alight. It keeps burning."},
		{"id": "ghost_pack", "name": "Ghost Pack", "shape": "orbit", "cost": 40, "cd": 10.0, "mult": 1.5, "n": 3, "r": 130.0, "dur": 8.0, "tick": 0.45, "col": FROST, "text": "Three spirit wolves run circles round you."},
		{"id": "carnage", "name": "Carnage", "shape": "whirl", "cost": 35, "cd": 1.5, "mult": 1.0, "r": 115.0, "dur": 1.6, "tick": 0.13, "col": BLOOD, "text": "Tear at everything around you, all at once."},
		{"id": "rending_gale", "name": "Rending Gale", "shape": "wave", "cost": 30, "cd": 1.2, "mult": 3.6, "w": 110.0, "len": 560.0, "speed": 820.0, "col": STEEL, "text": "Three claws of wind that go on without you."}],
}

static func of(weapon: String) -> Array:
	return SKILLS.get(weapon, []) as Array

static func find(weapon: String, id: String) -> Dictionary:
	for s in of(weapon):
		if s.id == id:
			return s
	return {}

## Which of a weapon's skills these set gems teach.
static func known(weapon: String, gems: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var all := of(weapon)
	for i in all.size():
		if i == 0 or gems.has("a%d_3" % i):
			out.append(all[i].id as String)
	return out

## The bar: what he chose, as far as he knows it, then whatever else he knows.
static func bar(weapon: String, gems: Dictionary, chosen: Array) -> Array[String]:
	var k := known(weapon, gems)
	var out: Array[String] = []
	for id in chosen + k:
		if out.size() < BAR and k.has(id) and not out.has(id):
			out.append(id as String)
	return out

## Damage of a skill from its arm's gems.
static func power(weapon: String, id: String, gems: Dictionary) -> float:
	var all := of(weapon)
	for i in all.size():
		if all[i].id == id:
			return 1.0 + NOTABLE_BONUS * maxi(int(gems.get("a%d_3" % i, 0)) - 1, 0) + GREAT_BONUS * int(gems.get("a%d_6" % i, 0))
	return 1.0
