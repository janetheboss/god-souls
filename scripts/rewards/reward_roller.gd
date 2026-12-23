class_name RewardRoller
extends RefCounted
## What falls. Everything is legendary or of a set. A set calls to its own: once two of its pieces are worn, the set pieces that
## fall are the ones still missing, so a set begun can be finished in a rift.

const SET_SHARE := 0.2            ## of ordinary drops
const CALL := 2                   ## pieces worn before a set calls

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

## One item for this weapon. set_piece: a piece of a set for certain. worn: {slot: id}, what he has on.
static func roll(weapon_id: String, worn: Dictionary, rng: RandomNumberGenerator, set_piece: bool = false) -> String:
	var pool := RelicsData.pool(weapon_id)
	if set_piece or rng.randf() < SET_SHARE:
		var sid := calling(worn)
		if sid == "" and set_piece:
			sid = calling(worn, 1)
		var pieces: Array = missing(sid, worn) if sid != "" else pool.filter(func(id: String) -> bool: return RelicsData.get_def(id).set != "" and not worn.values().has(id))
		if not pieces.is_empty():
			return pieces[rng.randi() % pieces.size()]
	var rest := pool.filter(func(id: String) -> bool: return RelicsData.get_def(id).set == "")
	return rest[rng.randi() % rest.size()]
