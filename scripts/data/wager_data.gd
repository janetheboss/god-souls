class_name WagerData
extends RefCounted
## The demon's bets. Terms: cruelties a hero may accept before an enhanced rift, each paying shards and luckier rolls.
## The Wager Table: shards staked on one line of an item, and the Last Bet that seals it.

const MOST := 3                   ## terms in one rift
## pays: added to the shard multiplier. The rest is read by Room (foes) and RunController (the hero).
const TERMS: Dictionary = {
	"restless": {"name": "Restless Dead", "text": "Every foe moves a quarter faster.", "pays": 0.25, "speed": 1.25},
	"stubborn": {"name": "Stubborn Flesh", "text": "Foes and their master have half again the health.", "pays": 0.35, "hp": 1.5},
	"glass": {"name": "Glass Oath", "text": "Everything hurts you a third more.", "pays": 0.35, "threat": 1.33},
	"dry": {"name": "Dry Altars", "text": "No healing orbs fall.", "pays": 0.25},
	"crowned": {"name": "Crowned Horde", "text": "Every elite carries one more power.", "pays": 0.25, "elite": 1},
	"court": {"name": "The Demon's Favourite", "text": "The boss carries two more powers.", "pays": 0.3, "boss": 2},
	"mortal": {"name": "Pound of Flesh", "text": "You enter with a quarter less life.", "pays": 0.3, "life": 0.75},
	"hollow": {"name": "Hollow Hands", "text": "Your blows gather a third less Power.", "pays": 0.25, "power": 0.67},
}

## Known terms, none twice, MOST at most.
static func clean(terms: Array) -> Array:
	var out: Array = []
	for t in terms:
		if TERMS.has(t) and not out.has(t) and out.size() < MOST:
			out.append(t)
	return out

static func pays(terms: Array) -> float:
	return terms.reduce(func(a: float, t: String) -> float: return a + (TERMS[t].pays as float), 1.0)

## The product (speed, hp, threat, life, power) or sum (elite, boss) of one thing over the accepted terms.
static func times(terms: Array, key: String) -> float:
	return terms.reduce(func(a: float, t: String) -> float: return a * (TERMS[t].get(key, 1.0) as float), 1.0)

static func plus(terms: Array, key: String) -> int:
	return terms.reduce(func(a: int, t: String) -> int: return a + int(TERMS[t].get(key, 0)), 0)

static func names(terms: Array) -> String:
	return ", ".join(terms.map(func(t: String) -> String: return TERMS[t].name as String))

# --- the Wager Table -----------------------------------------------------------------------------------------------
const STAKE := 15                 ## shards, times the item level's shard bonus (a stat can become any of 22, so a certain one takes many throws)
const LAST_BET := 11              ## the Last Bet costs this many stakes
const ODDS := 0.5                 ## that it adds a demonic line

static func stake(_id: String, item: Dictionary) -> int:
	return roundi(STAKE * RiftData.shard_mult(ItemData.level(item)))

## The places of an item's stats: the fixed ones, by the name of what stood there when it was made, then the rolled ones, by number.
static func places(id: String, item: Dictionary) -> Array:
	return (RelicsData.get_def(id).mods as Dictionary).keys() + range((item.lines as Array).size())

## What stands there now.
static func stat_at(item: Dictionary, p: Variant) -> String:
	return item.lines[p][0] if p is int else (item.get("made", {}) as Dictionary).get(p, [p])[0]

static func can_stake(item: Dictionary, p: Variant) -> bool:
	return not item.sealed and (p is String or p >= 0 and p < (item.lines as Array).size() and int(item.lines[p][2]) == 0)

## What a stat could become (but: the place that is thrown): anything there is, only nothing the item has already.
static func open_stats(id: String, item: Dictionary, but: Variant = null) -> Array:
	var has := places(id, item).filter(func(p: Variant) -> bool: return not is_same(p, but)).map(func(p: Variant) -> String: return stat_at(item, p))
	return ItemData.RANGE.keys().filter(func(st: String) -> bool: return not st in has)

## One stat thrown again: another one, another quality, no way back. (A primal's stays perfect; only what it is changes.)
static func restake(rng: RandomNumberGenerator, id: String, item: Dictionary, p: Variant) -> void:
	var from := open_stats(id, item, p)
	var now := [from[rng.randi() % from.size()], 100 if ItemData.rank_of(item) == 2 else ItemData.quality(rng)]
	if p is int: item.lines[p] = now + [0]
	else:
		if not item.has("made"): item["made"] = {}
		item.made[p] = now
	item["wagered"] = true

## Even odds: a demonic line, or one line gone. Sealed either way. True when he won.
static func last_bet(rng: RandomNumberGenerator, id: String, item: Dictionary) -> bool:
	var won := rng.randf() < ODDS
	var from := open_stats(id, item)
	if won:
		(item.lines as Array).append([from[rng.randi() % from.size()], ItemData.quality(rng, 1), 1])
	elif not (item.lines as Array).is_empty():
		(item.lines as Array).remove_at(rng.randi() % (item.lines as Array).size())
	item.sealed = true
	item["wagered"] = true
	return won
