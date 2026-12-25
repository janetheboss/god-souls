class_name RewardRoller
extends RefCounted
## What falls. Now and then something great, legendary or of a set (roll): once a piece of a set is worn, the pieces that fall are the ones
## still missing; once it is whole, any piece again, for a better copy of it. And all the time plain things (plain): common, rare, epic.

const SET_SHARE := 0.3            ## of ordinary drops, until a set is whole; then mostly legendaries
const SET_AFTER := 0.15
const PAIR_SHARE := 0.22          ## of the rest: half of a pair, the half he lacks first
const CALL := 1                   ## pieces worn before a set calls

## The set that calls: the one with most pieces worn, not yet whole. "" when none does.
static func calling(worn: Dictionary, need: int = CALL) -> String:
	var best := ""
	var most := need - 1
	for sid in RelicsData.SETS:
		var n := RelicsData.set_count(worn, sid)
		if n > most and n < RelicsData.set_size(sid) and RelicsData.set_size(sid) > 2:
			most = n
			best = sid
	return best

static func missing(sid: String, worn: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id in RelicsData.all():
		if RelicsData.all()[id].set == sid and not worn.values().has(id):
			out.append(id as String)
	return out

## A common, rare or epic thing this class can wear. from: "" a foe, "elite" or "boss": the greater, the better.
const PLAIN_ODDS: Dictionary = {"": [0.56, 0.9], "elite": [0.25, 0.72], "boss": [0.0, 0.45]}      ## up to here common, up to here rare
static func plain(cls: String, rng: RandomNumberGenerator, from: String = "") -> String:
	var x := rng.randf()
	var worth: String = "common" if x < PLAIN_ODDS[from][0] else ("rare" if x < PLAIN_ODDS[from][1] else "epic")
	var what := RelicsData.PLAIN.keys().filter(func(k: String) -> bool: return ClassData.ARMS.get(k, cls) == cls)
	return "n_%s_%s" % [worth, what[rng.randi() % what.size()]]

## One great item for this class. set_piece: a piece of a set for certain. worn: {slot: id}, what he has on.
static func roll(cls: String, worn: Dictionary, rng: RandomNumberGenerator, set_piece: bool = false) -> String:
	var pool := RelicsData.pool(cls)
	var whole := RelicsData.SETS.keys().any(func(s: String) -> bool: return RelicsData.set_size(s) > 2 and RelicsData.set_count(worn, s) >= RelicsData.set_size(s))
	if set_piece or rng.randf() < (SET_AFTER if whole else SET_SHARE):
		var sid := calling(worn)
		var pieces: Array = missing(sid, worn) if sid != "" else pool.filter(func(id: String) -> bool:
			var of: String = RelicsData.get_def(id).set
			return of != "" and (whole or not worn.values().has(id) and RelicsData.set_size(of) > 2))   # the first piece begins a great set, not a pair
		if not pieces.is_empty():
			return pieces[rng.randi() % pieces.size()]
	if rng.randf() < PAIR_SHARE:
		var halves := pool.filter(func(id: String) -> bool:
			var of: String = RelicsData.get_def(id).set
			return of != "" and RelicsData.set_size(of) == 2 and (whole or not worn.values().has(id)))
		var other := halves.filter(func(id: String) -> bool: return RelicsData.set_count(worn, RelicsData.get_def(id).set as String) == 1)
		if not other.is_empty(): halves = other
		return halves[rng.randi() % halves.size()]
	var rest := pool.filter(func(id: String) -> bool: return RelicsData.get_def(id).set == "")
	return rest[rng.randi() % rest.size()]
