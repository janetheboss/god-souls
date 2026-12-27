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

# --- the unknown -----------------------------------------------------------------------------------------------------
## Shards for something nobody has seen yet: he says for which place on the body, the demon says what. Always a legendary or a piece of a set his class can wear, at the
## level of the deepest rift he has closed, and it may be ancient. kind (RelicsData.KIND_NAME) -> what it costs, times the level's shard bonus.
const BLIND: Dictionary = {"weapon": 700, "amulet": 600, "ring": 600, "head": 450, "shoulders": 450, "torso": 450, "arm": 450, "pants": 450, "legs": 450}

static func blind_level(save: Dictionary) -> int: return maxi(save.rift_best as int, 1)
static func blind_price(save: Dictionary, kind: String) -> int: return roundi((BLIND[kind] as int) * RiftData.shard_mult(blind_level(save)))

## What could come: everything his class wears there.
static func blind_pool(cls: String, kind: String) -> Array:
	return RelicsData.pool(cls).filter(func(id: String) -> bool: return RelicsData.slots_for(RelicsData.get_def(id).kind as String).any(func(sl: String) -> bool: return RelicsData.SLOT_KIND[sl] == kind))

## Paid and drawn: its uid in the chest, "" without the shards for it.
static func blind(save: Dictionary, kind: String, rng: RandomNumberGenerator) -> String:
	if not BLIND.has(kind) or (save.shards as int) < blind_price(save, kind): return ""
	var from := blind_pool(save["class"] as String, kind)
	save.shards = (save.shards as int) - blind_price(save, kind)
	var lv := blind_level(save)
	var it := ItemData.roll(rng, from[rng.randi() % from.size()], lv, 0, ItemData.rank_roll(rng, lv))
	it["new"] = true
	return Chest.put(save, it)

# --- the Wager Table -----------------------------------------------------------------------------------------------
const STAKE := 30                 ## shards, times the item level's shard bonus: for one stat, two others thrown, and what it was can be kept
const LAST_BET := 6               ## the Last Bet costs this many stakes
const THROWN := 2                 ## how many others he may choose from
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
	return not item.sealed and not item.has("offer") and (p is String or p >= 0 and p < (item.lines as Array).size() and int(item.lines[p][2]) == 0)

## What a stat could become (but: the place that is thrown): anything there is, only nothing the item has already.
static func open_stats(id: String, item: Dictionary, but: Variant = null) -> Array:
	var has := places(id, item).filter(func(p: Variant) -> bool: return not is_same(p, but)).map(func(p: Variant) -> String: return stat_at(item, p))
	return ItemData.RANGE.keys().filter(func(st: String) -> bool: return not st in has)

## Paid: others are thrown for that place, each a different stat. They lie with the item until he takes one, or keeps what it was: nothing is lost by leaving, and
## nothing won. (A primal's stats stay perfect; only which they are changes.)
static func offer(rng: RandomNumberGenerator, id: String, item: Dictionary, p: Variant) -> void:
	var from := open_stats(id, item, p)
	var out: Array = []
	for i in THROWN: out.append([from.pop_at(rng.randi() % from.size()), 100 if ItemData.rank_of(item) == 2 else ItemData.quality(rng)])
	item["offer"] = {"at": p, "new": out}

## k: which of them he takes; -1: it stays as it was.
static func take(item: Dictionary, k: int) -> void:
	var o: Dictionary = item.offer
	item.erase("offer")
	if k < 0: return
	if o.at is int: item.lines[o.at] = (o.new[k] as Array) + [0]
	else:
		if not item.has("made"): item["made"] = {}
		item.made[o.at] = o.new[k]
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
