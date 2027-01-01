class_name RiftData
extends RefCounted
## Tuning of the rifts. A rift is up to FLOORS places one after another and one bar for all of them; when it is full its guardian comes, wherever the hero stands, and
## with him the rift is closed. Level 0 is a normal rift (as hard as its tier, TierData): things fall everywhere, the guardian leaves keystones and a few shards.
## Level 1-150 is a keystone rift: against the clock, nothing falls before the guardian, and he pays for all of it.

const FLOORS := 5                ## places in one rift at most, each another one
const MAX_LEVEL := 150
const MAX_ITEMS := 3             ## what the foes of one floor of a normal rift can drop
const GUARDIAN_ITEMS := 4        ## and its guardian
const DROPS: Dictionary = {"leader": 0.65, "champion": 0.22, "guard": 0.03, "": 0.003}      ## who falls -> the chance that he leaves something
const SURPLUS := 1.4             ## all the foes of all the floors are worth this many full bars: about three and a half floors fill it
const ORB_CHANCE := 0.009         ## a common foe's chance to spill a healing orb
const ELITE_ORB := 0.3           ## a champion's (a leader always does)
## Hordes (the user, 31 December 2026: "a lot more numbers of the enemies"). What there is of the smaller ones comes in greater numbers: [as much life as this at most, how many].
const HORDES: Array = [[85.0, Vector2i(17, 23)], [130.0, Vector2i(13, 18)], [INF, Vector2i(9, 13)]]
const FOLLOW := Vector2i(8, 12)   ## common ones that go with an elite pack
const THIN: Dictionary = {"hp": 0.36, "dmg": 0.62, "points": 0.38}      ## and one of a horde has so much of the life, the blow and the worth on the bar that one of a pack of five had
const AT_ONCE: Dictionary = {"near": 7, "far": 4}      ## so many of the common ones strike at the same time, with their hands and from afar; the others wait their turn
const FEW: Dictionary = {"ranged": 3, "lobber": 3, "beam": 3, "burst": 4, "leap": 6, "quake": 2, "call": 1, "mend": 1, "blink": 5}      ## no more than so many of that way of fighting in one horde, if others live here
const PACK_GAP := 5.5            ## cells between packs
const PACKS := 22                ## packs on a floor at most
const ELITE_PACKS := 5
const POINTS: Dictionary = {"champion": 6.0, "leader": 13.0, "guard": 2.0}   ## what an elite adds to the bar; others add by their health
const LEADER_CHANCE := 0.45      ## an elite pack is one leader with a guard of its own kind, else three champions
const HOME_HP: Array[float] = [0.8, 0.8, 0.72, 0.64, 0.52]    ## enemies were tuned for floors 1-5 in order; any of them can now
const HOME_DMG: Array[float] = [1.15, 1.0, 0.82, 0.76, 0.62]    ## turn up anywhere, so each is brought back to one common strength

## A keystone rift's clock: seconds from the first step to the guardian's last. It stands while a menu is open. In time, the keystone comes back and the next level opens,
## one at a time: only who has beaten a level may try the one behind it. Too late, the guardian pays all the same.
const TIME := 900.0

## What a guardian leaves. Shards: a few in a normal rift, more the hotter it burns; in a keystone rift as much as the whole way there would be worth.
static func guardian_items(level: int, tier: int = 0) -> int: return 10 + level / 15 if level > 0 else GUARDIAN_ITEMS + TierData.more(tier)
static func guardian_shards(level: int, tier: int = 0) -> float: return 3000.0 * shard_mult(level) if level > 0 else 150.0 + 50.0 * tier

static func says_time(sec: float) -> String:
	return "%d:%02d" % [int(sec) / 60, int(sec) % 60]

const BOSS_HP := 17000.0          ## any boss can guard any floor, so they share one health

## Item stats that ITEM and the rank make stronger. Counts, set markers and weapon powers never do.
const SCALES: Array[String] = ["damage", "attack_speed", "range", "crit", "lifesteal", "max_health", "move_speed", "dash_cd", "special_cd",
	"armor", "thunder", "echo", "nova", "burn", "dmg_full", "dmg_marked", "dmg_burning", "dmg_poisoned", "status_dmg", "minion_dmg", "minion_hp",
	"shock_dmg", "wave_dmg", "area_dmg", "special_dmg", "skill_dmg", "crit_dmg", "potion_heal"]
const RANKED: Array[String] = ["power_gain", "cost_red", "dash_dist", "heal_recv", "potion_cd"]   ## and these with its rank only
const ITEM := 1.5                ## all of them so much: what things of level 50 had while they still had levels, for which everything was balanced

## An item's own stats.
static func item_mods(id: String, rank: int = 0) -> Dictionary:
	var out: Dictionary = {}
	var m: Dictionary = RelicsData.get_def(id).get("mods", {})
	for k in m:
		out[k] = (m[k] as float) * (ITEM if k in SCALES else 1.0) * ((ItemData.RANKS[rank].mult as float) if k in SCALES or k in RANKED else 1.0)
	return out

## Enemy health and damage, the same on every floor: the guardian comes wherever the bar is full (the tier besides: TierData.horde, threat).
const DEEP_HP := 1.5
const DEEP_DMG := 1.2
## A normal rift's elites and its guardian live that many seconds of what their tier is made for (TierData; docs/BALANCE.md).
const LASTS: Dictionary = {"boss": 32.0, "leader": 8.5, "champion": 3.8, "guard": 1.3}
const GUESS: Array[float] = [1200.0, 3000.0, 8000.0, 80000.0]      ## what he may deal while nobody has measured it: nothing, two, four, six pieces of a set on him
const DEEP_FURY := 1.25           ## how much harder everything hurts there while its guardian lives

const MORE_LIFE := 0.5            ## for each hero more in the rift all foes live half again as long (as the great action RPGs have it)
const RIFT_HP := 2.9
const RIFT_DMG := 1.65
const RIFT_BOSS := 24.0           ## a keystone rift's only guardian, against BOSS_HP and the level's health
const SHARE: Dictionary = {"boss": 1.0, "leader": 0.175, "champion": 0.075, "guard": 0.026}      ## and of his life, an elite's

## The life of an elite or a guardian. deals: in a normal rift, the damage a second to one foe that its tier is made for ("elite", "boss").
static func life_of(kind: String, level: int, deals: Dictionary, terms_hp: float = 1.0) -> float:
	if level == 0: return (LASTS[kind] as float) * ((deals.boss if kind == "boss" else deals.elite) as float)
	return BOSS_HP * hp_mult(level) / RIFT_HP * RIFT_BOSS * lerpf(4.2, 3.0, level / float(MAX_LEVEL)) * ease_in(level) * (SHARE[kind] as float) * terms_hp * pow(deep(level), 1.0 - DEEP_SHARE)      # sets grow faster than he does

## The first levels are a way in, for one who has half a set: a tenth of the life, and by the same step more with each level (with what the level itself brings about
## 17% each); from the 25th on they are made for whoever wears a whole set of that level.
static func ease_in(level: int) -> float: return pow(0.1, 1.0 - clampf((level - 1) / 24.0, 0.0, 1.0))

## How much harder than in the first tier it may hurt one who can take so much (RunState.numbers, his toughness: 1 with nothing on).
static func answers(toughness: float) -> float: return clampf(toughness / 1.2, 1.0, 8.0)

## dream: what the Dream of Morpheus is worth now (RunState.dream): awake over eleven legendaries it is worth a whole set.
static func guess(on: Dictionary, dream: float = 0.0) -> Dictionary:
	var most := mini(int(dream), 3)
	for sid in RelicsData.SETS: if RelicsData.set_size(sid) == 6: most = maxi(most, mini(RelicsData.set_count(on, sid), 6) / 2)
	return {"elite": GUESS[most], "boss": GUESS[most] * 0.8, "of": GUESS[most]}

## What was measured the last time, by the measure of what he wears now ("of": what one guessed of him then).
static func known(was: Dictionary, now: Dictionary) -> Dictionary:
	if was.is_empty(): return now
	var k: float = (now.of as float) / (was.get("of", now.of) as float)
	return {"elite": (was.elite as float) * k, "boss": (was.boss as float) * k, "of": now.of}

## From the 25th level on everything lives longer by this much more with each level, beside the curve itself (together about 7%): the best things there are deal some three
## hundred times what a first whole set does, and level 150 shall be the edge of what they can close in time, not a walk (docs/BALANCE.md, "The ladder"). The common foes
## take only a share of it: they are there to be mown down.
const STEEP := 1.048
const STEEP_FROM := 25
const DEEP_SHARE := 0.7
static func deep(level: int) -> float: return pow(STEEP, maxi(level - STEEP_FROM, 0))

static func hp_mult(level: int) -> float:
	return DEEP_HP * 1.5 if level == 0 else RIFT_HP * (2.5 + 0.17 * level + 0.006 * level * level) * pow(deep(level), DEEP_SHARE)

static func dmg_mult(level: int) -> float:
	return DEEP_DMG * 0.72 if level == 0 else RIFT_DMG * (1.15 + 0.045 * level)

## Powers of the elites, for each elite and for each guardian.
static func powers(level: int) -> int: return 2 if level == 0 else (3 if level < 25 else (4 if level < 90 else 5))
static func boss_powers(level: int) -> int: return 1 if level < 25 else (2 if level < 80 else 3)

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
