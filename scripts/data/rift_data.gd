class_name RiftData
extends RefCounted
## Tuning of the rifts: how many floors, how the bar fills, what drops, and what each enhanced level (1-150) changes.
## Level 0 is the normal dungeon.

const FLOORS := 7                ## floors in one run: every theme once, in any order
const MAX_LEVEL := 150
const MAX_ITEMS := 5             ## what a floor can drop, its boss included
const BOSS_ITEMS := 2            ## of those, kept back for the boss
const DROPS: Dictionary = {"leader": 0.65, "champion": 0.22, "": 0.01}      ## who falls -> the chance that he leaves something
const SURPLUS := 1.4             ## enemies on a floor are worth this many full bars
const ORB_CHANCE := 0.03         ## a common foe's chance to spill a healing orb
const ELITE_ORB := 0.3           ## a champion's (a leader always does)
const HORDE := Vector2i(3, 6)    ## foes in a common pack
const PACK_GAP := 5.5            ## cells between packs
const PACKS := 22                ## packs on a floor at most
const ELITE_PACKS := 5
const POINTS: Dictionary = {"champion": 6.0, "leader": 15.0}   ## what an elite adds to the bar; others add by their health
const LEADER_CHANCE := 0.45      ## an elite pack is one leader with minions, else three champions
const HOME_HP: Array[float] = [0.8, 0.8, 0.72, 0.64, 0.52]    ## enemies were tuned for floors 1-5 in order; any of them can now
const HOME_DMG: Array[float] = [1.15, 1.0, 0.82, 0.76, 0.62]    ## turn up anywhere, so each is brought back to one common strength

## The clock of an enhanced rift: seconds for all its floors. It stands while a menu is open and on a floor whose boss is dead. Closed in time the keystone comes
## back and deeper levels open, more of them the more time is left: [seconds left, levels]. Out of time everything else goes on as before.
const TIME := 900.0
const HASTE: Array = [[660.0, 10], [600.0, 6], [480.0, 3], [300.0, 2], [0.0, 1]]      ## who is far too strong for a level is soon where he belongs
static func opens(used: float) -> int:
	for q in HASTE: if TIME - used > (q[0] as float): return q[1]
	return 0

static func says_time(sec: float) -> String:
	return "%d:%02d" % [int(sec) / 60, int(sec) % 60]

const BOSS_HP := 17000.0          ## any boss can guard any floor, so they share one health

## Item stats that grow with the item's level. Counts, set markers and weapon powers never do.
const SCALES: Array[String] = ["damage", "attack_speed", "range", "crit", "lifesteal", "max_health", "move_speed", "dash_cd", "special_cd",
	"armor", "thunder", "echo", "nova", "burn", "dmg_full", "dmg_marked", "dmg_burning", "dmg_poisoned", "status_dmg", "minion_dmg", "minion_hp",
	"shock_dmg", "wave_dmg", "area_dmg", "special_dmg", "skill_dmg", "crit_dmg", "potion_heal"]
const RANKED: Array[String] = ["power_gain", "cost_red", "dash_dist", "heal_recv", "potion_cd"]   ## and these with its rank only
const ITEM_PER_LEVEL := 0.01     ## +1% of the item's own numbers per level: 2.5x at 150

static func item_mult(level: int) -> float:
	return 1.0 + ITEM_PER_LEVEL * level

## An item's own stats at its level.
static func item_mods(id: String, level: int, rank: int = 0) -> Dictionary:
	var out: Dictionary = {}
	var m: Dictionary = RelicsData.get_def(id).get("mods", {})
	for k in m:
		out[k] = (m[k] as float) * (item_mult(level) if k in SCALES else 1.0) * ((ItemData.RANKS[rank].mult as float) if k in SCALES or k in RANKED else 1.0)
	return out

## Enemy health and damage against the normal dungeon's first floor. depth: 0-based floor of the run. Into the dungeon one may come with three
## legendaries and find a set by the fourth floor, so it climbs steepest there; into an enhanced rift he comes fully dressed (RIFT_*).
const DEEP_HP: Array[float] = [0.9, 1.2, 1.9, 3.6, 5.6, 7.5, 9.5]
const DEEP_DMG: Array[float] = [1.0, 1.15, 1.35, 1.6, 1.85, 2.1, 2.4]      ## (and the tier besides: TierData.threat)
## The dungeon's elites and bosses live that many seconds of what their tier is made for (TierData), floor by floor (docs/BALANCE.md).
const LASTS: Dictionary = {"boss": [22.0, 25.0, 28.0, 30.0, 32.0, 35.0, 40.0], "leader": [7.0, 8.0, 9.0, 10.0, 11.0, 12.0, 13.0], "champion": [3.0, 3.5, 4.0, 4.5, 5.0, 5.5, 6.0]}
const GUESS: Array[float] = [1200.0, 3000.0, 8000.0, 80000.0]      ## what he may deal while nobody has measured it: nothing, two, four, six pieces of a set on him
const DEEP_FURY: Array[float] = [1.0, 1.15, 1.25, 1.3, 1.3, 1.3, 1.3]           ## how much harder everything hurts there while its boss lives

const RIFT_HP: Array[float] = [1.9, 2.3, 2.8, 3.4, 4.2, 5.2, 6.3]
const RIFT_DMG: Array[float] = [1.25, 1.45, 1.65, 1.9, 2.1, 2.3, 2.5]
const RIFT_BOSS: Array[float] = [5.0, 4.6, 4.3, 3.9, 3.5, 3.2, 3.4]
const SHARE: Dictionary = {"boss": 1.0, "leader": 0.35, "champion": 0.15}      ## and of a boss's life, an elite's

## The life of an elite or a boss. deals: in the dungeon, the damage a second to one foe that its tier is made for ("elite", "boss").
static func life_of(kind: String, level: int, depth: int, deals: Dictionary, terms_hp: float = 1.0) -> float:
	var d := mini(depth, FLOORS - 1)
	if level == 0: return (LASTS[kind][d] as float) * ((deals.boss if kind == "boss" else deals.elite) as float)
	return BOSS_HP * hp_mult(level, d) * RIFT_BOSS[d] * lerpf(4.2, 3.0, level / float(MAX_LEVEL)) * ease_in(level) * (SHARE[kind] as float) * terms_hp      # sets grow faster than he does

## The first levels are a way in, for one who has half a set: a tenth of the life, and by the same step more with each level (with what the level itself brings about
## 17% each); from the 25th on they are made for whoever wears a whole set of that level.
static func ease_in(level: int) -> float: return pow(0.1, 1.0 - clampf((level - 1) / 24.0, 0.0, 1.0))

## How much harder than in the first tier it may hurt one who can take so much (RunState.numbers, his toughness: 1 with nothing on).
static func answers(toughness: float) -> float: return clampf(toughness / 1.2, 1.0, 8.0)

## The deepest level whose first boss somebody who deals so much has down in a dozen seconds: so far the gate stands open to him from the start.
static func fits(what: Dictionary) -> int:
	var best := 1
	for l in range(2, MAX_LEVEL + 1):
		if life_of("boss", l, 0, {}) > 12.0 * maxf(what.boss as float, 0.6 * (what.elite as float)): break
		best = l
	return best

static func guess(on: Dictionary) -> Dictionary:
	var most := 0
	for sid in RelicsData.SETS: if RelicsData.set_size(sid) == 6: most = maxi(most, mini(RelicsData.set_count(on, sid), 6) / 2)
	return {"elite": GUESS[most], "boss": GUESS[most] * 0.8, "of": GUESS[most]}

## What was measured the last time, by the measure of what he wears now ("of": what one guessed of him then).
static func known(was: Dictionary, now: Dictionary) -> Dictionary:
	if was.is_empty(): return now
	var k: float = (now.of as float) / (was.get("of", now.of) as float)
	return {"elite": (was.elite as float) * k, "boss": (was.boss as float) * k, "of": now.of}

static func hp_mult(level: int, depth: int) -> float:
	return (DEEP_HP if level == 0 else RIFT_HP)[mini(depth, FLOORS - 1)] * (1.5 if level == 0 else 2.5 + 0.17 * level + 0.006 * level * level)

static func dmg_mult(level: int, depth: int) -> float:
	return (DEEP_DMG if level == 0 else RIFT_DMG)[mini(depth, FLOORS - 1)] * (0.72 if level == 0 else 1.15 + 0.045 * level)

## Powers of the elites, for each elite and for each boss.
static func powers(level: int, depth: int = 0) -> int:
	if level == 0: return 1 if depth < 1 else (2 if depth < 4 else 3)
	return 3 if level < 25 else (4 if level < 90 else 5)

static func boss_powers(level: int, depth: int = 0) -> int:
	return (1 if depth < 4 else 2) if level == 0 else (1 if level < 25 else (2 if level < 80 else 3))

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
