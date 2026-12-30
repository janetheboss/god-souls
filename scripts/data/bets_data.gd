class_name BetsData
extends RefCounted
## What the demon offers in the middle of a rift: once in each he sits at his table on one of its floors. A stake in shards against a condition; who has too few of them stakes a
## quarter of his life. He never touches items, and never pays with strength: that only the Burning Tree gives. In a keystone rift, where nothing falls but from the
## guardian, he pays more shards instead of a thing. Each player bets for himself.

## until: "guardian": it is decided when the guardian falls; sec: or by a clock. need: how many. pays: how many times the stake comes back. thing: and something for the chest.
const BETS: Dictionary = {
	"stand": {"name": "On Your Feet", "text": "Do not fall until the guardian is dead.", "until": "guardian", "pays": 2.5, "thing": true},
	"thirst": {"name": "Dry Throat", "text": "Drink nothing until the guardian is dead.", "until": "guardian", "pays": 3.0},
	"harvest": {"name": "Quick Harvest", "text": "Slay {need} enemies within {sec} seconds. The clock starts now.", "need": 30, "sec": 60.0, "pays": 3.0},
	"crowns": {"name": "Four Crowns", "text": "Slay {need} elites within {sec} seconds. The clock starts now.", "need": 4, "sec": 120.0, "pays": 2.5, "thing": true},
	"second": {"name": "His Second", "text": "He calls his Second, who carries four powers. Slay him within {sec} seconds.", "need": 1, "sec": 60.0, "pays": 3.0, "thing": true},
	"coin": {"name": "The Coin", "text": "He throws a coin. Heads: your stake comes back twice. Tails: it is his. You know at once.", "pays": 2.0},
}
const SECOND := "The Demon's Second"      ## by this name every machine knows him
const FLESH := 0.75                       ## what is left of his life, till the rift is over, if he staked that and lost
const LUCK := 3                           ## the thing he pays with is thrown as if so many terms were accepted

static func text(id: String) -> String: return (BETS[id].text as String).format({"need": BETS[id].get("need", 0), "sec": int(BETS[id].get("sec", 0.0))})
static func stake(level: int, tier: int) -> int: return roundi(RiftData.guardian_shards(level, tier) * (0.2 if level > 0 else 0.6) / 10.0) * 10
static func prize(id: String, level: int, tier: int) -> int: return roundi(stake(level, tier) * ((BETS[id].pays as float) + (1.0 if level > 0 and BETS[id].has("thing") else 0.0)))
static func thing(id: String, level: int) -> bool: return level == 0 and BETS[id].get("thing", false)
static func timed(bet: Dictionary) -> bool: return BETS.has(bet.get("id")) and BETS[bet.id].has("sec")

## Three of them, the same however often he is asked.
static func offers(sd: int) -> Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = sd + 5
	var all := BETS.keys()
	var out := []
	while out.size() < 3: out.append(all.pop_at(dice.randi() % all.size()))
	return out

## On which floor of the rift he sits: one of the first three, for the guardian may come early.
static func floor_of(plan: Array) -> int: return posmod(hash([int(plan[0].seed), "demon"]), 3)

## Shards that lie in a purse, a chest or a hoard of a normal rift.
static func purse(tier: int) -> int: return roundi(RiftData.guardian_shards(0, tier) * 0.5)

## What a save says about one that runs.
static func clean(raw: Variant) -> Dictionary:
	if not raw is Dictionary: return {}
	if raw.get("flesh_taken") == true: return {"flesh_taken": true}
	if not BETS.has(raw.get("id")): return {}
	return {"id": raw.id, "stake": maxi(int(raw.get("stake", 0)), 0), "flesh": raw.get("flesh") == true, "left": clampf(float(raw.get("left", 0.0)), 0.0, 600.0), "have": maxi(int(raw.get("have", 0)), 0)}
