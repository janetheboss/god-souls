class_name RiftData
extends RefCounted
## Tuning of the rifts: how many floors, how the bar fills, what drops, and what each enhanced level (1-150) changes.
## Level 0 is the normal dungeon.

const FLOORS := 7                ## floors in one run: every theme once, in any order
const MAX_LEVEL := 150
const MAX_ITEMS := 4             ## items a floor can drop, its boss included
const START_RELICS := 3          ## relics each weapon may carry into a run (chosen at the Reliquary); the rest is found on the way
const BOSS_ITEMS := 2            ## of those, kept back for the boss
const SURPLUS := 1.4             ## enemies on a floor are worth this many full bars
const ORB_CHANCE := 0.03         ## a common foe's chance to spill a healing orb
const ELITE_ORB := 0.3           ## a champion's (a leader always does)
const HORDE := Vector2i(3, 6)    ## foes in a common pack
const PACK_GAP := 5.5            ## cells between packs
const PACKS := 22                ## packs on a floor at most
const ELITE_PACKS := 5
const POINTS: Dictionary = {"champion": 4.0, "leader": 10.0}   ## what an elite adds to the bar; others add by their health
const LEADER_CHANCE := 0.45      ## an elite pack is one leader with minions, else three champions
const HOME_HP: Array[float] = [0.8, 0.8, 0.72, 0.64, 0.52]    ## enemies were tuned for floors 1-5 in order; any of them can now
const HOME_DMG: Array[float] = [1.15, 1.0, 0.82, 0.76, 0.62]    ## turn up anywhere, so each is brought back to one common strength

const BOSS_HP := 17000.0          ## any boss can guard any floor, so they share one health

## Item stats that grow with the item's level. Counts, set markers and weapon powers never do.
const SCALES: Array[String] = ["damage", "attack_speed", "range", "crit", "lifesteal", "max_health", "move_speed", "dash_cd", "special_cd",
	"armor", "thunder", "echo", "nova", "burn", "dmg_full", "dmg_marked", "dmg_burning", "dmg_poisoned", "status_dmg", "minion_dmg", "minion_hp",
	"shock_dmg", "wave_dmg", "area_dmg", "special_dmg", "skill_dmg", "crit_dmg", "potion_heal"]
const ITEM_PER_LEVEL := 0.01     ## +1% of the item's own numbers per level: 2.5x at 150

static func item_mult(level: int) -> float:
	return 1.0 + ITEM_PER_LEVEL * level

## An item's own stats at its level.
static func item_mods(id: String, level: int) -> Dictionary:
	var out: Dictionary = {}
	var m: Dictionary = RelicsData.get_def(id).get("mods", {})
	for k in m:
		out[k] = (m[k] as float) * (item_mult(level) if k in SCALES else 1.0)
	return out

## Enemy health and damage against the normal dungeon's first floor. depth: 0-based floor of the run. The first floors are met with
## three legendaries; a set is whole around the fourth, so they climb steepest there.
const DEEP_HP: Array[float] = [0.9, 1.2, 1.9, 3.6, 5.6, 7.5, 9.5]
const DEEP_DMG: Array[float] = [1.0, 1.1, 1.3, 1.7, 2.15, 2.55, 2.95]
const DEEP_BOSS: Array[float] = [0.6, 0.75, 0.9, 1.2, 1.35, 1.4, 1.5]   ## and of that, a boss's share: before a set is whole it is one foe who takes longest

static func hp_mult(level: int, depth: int) -> float:
	return DEEP_HP[mini(depth, FLOORS - 1)] * (1.5 if level == 0 else 2.5 + 0.17 * level + 0.0035 * level * level)

static func dmg_mult(level: int, depth: int) -> float:
	return DEEP_DMG[mini(depth, FLOORS - 1)] * (0.72 if level == 0 else 1.15 + 0.037 * level)

## Elite powers per elite (and, in enhanced rifts, per boss).
static func powers(level: int) -> int:
	return 1 if level < 5 else (2 if level < 30 else (3 if level < 80 else 4))

static func boss_powers(level: int) -> int:
	return 0 if level == 0 else (1 if level < 25 else (2 if level < 80 else 3))

static func shard_mult(level: int) -> float:
	return 1.0 + 0.06 * level

static var _home: Dictionary = {}
static func home_of(enemy_id: String) -> int:
	if _home.is_empty():
		for i in 5:
			var f: Dictionary = FloorsData.FLOORS[i]
			for id in (f.enemies as Array) + [f.elite, f.boss]:
				_home[id] = i
	return _home.get(enemy_id, 0) as int
