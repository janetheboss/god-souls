class_name Books
extends RefCounted
## Watches the save while the game runs: shards, keystones, levels, Paragon, the scoreboard, and every item. All the game changes is written to the disk at once (SaveService),
## and noted here; what is another without having been written was changed from outside, and becomes again what it was.

const PATIENCE := 2.0         ## seconds something may be unwritten
const EVERY := 0.25
const AT_ONCE := 12           ## items looked at each time

static var on: bool = not OS.get_cmdline_args().has("-s") or OS.has_environment("BOOKS")      ## (tests write into a save as they like; BOOKS=1: watched all the same)
static var of: Dictionary = {}          ## the save that is watched
static var _ints: Dictionary = {}       ## shards, keystones, rift_best -> disguised (Twin)
static var _marks: Dictionary = {}      ## paragon, ladder -> their fingerprint
static var _items: Dictionary = {}      ## uid -> fingerprint
static var _odd: Dictionary = {}        ## what is unwritten -> for how long
static var _t: float = 0.0
static var _at: int = 0

static func watch(save: Dictionary) -> void:
	of = save
	note(save)

static func mark(it: Dictionary) -> int: return hash([it.get("id"), it.get("rank"), it.get("lines"), it.get("made"), it.get("sealed"), it.get("offer"), it.get("wagered"), Twin._k])

## It is being written: so it is right as it is.
static func note(save: Dictionary) -> void:
	if not is_same(save, of) or of.is_empty(): return
	for k in ["shards", "keystones", "rift_best"]: _ints[k] = Twin.of(save[k] as int)
	for k in ["paragon", "ladder"]: _marks[k] = hash([save.get(k), Twin._k])
	_items.clear()
	for u in save.items: _items[u] = mark(save.items[u])
	_odd.clear()

## Returned: what was changed from outside, and is as it was again. (Game._process)
static func look(delta: float) -> Array:
	if of.is_empty() or not on: return []
	_t -= delta
	if _t > 0.0: return []
	_t = EVERY
	var now := {}
	for k in _ints: if not Twin.fits(of[k] as int, _ints[k]): now[k] = true
	for k in _marks: if hash([of.get(k), Twin._k]) != _marks[k]: now[k] = true
	var uids: Array = (of.items as Dictionary).keys()
	if uids.size() != _items.size(): now["items"] = true
	for i in mini(AT_ONCE, uids.size()):
		_at = (_at + 1) % uids.size()
		if _items.get(uids[_at]) != mark(of.items[uids[_at]]): now["items"] = true
	if _odd.has("items") and not now.has("items") and not uids.all(func(u: String) -> bool: return _items.get(u) == mark(of.items[u])): now["items"] = true
	var out := []
	for k in now:
		_odd[k] = (_odd.get(k, 0.0) as float) + EVERY
		if _odd[k] > PATIENCE: out.append(k)
	for k in _odd.keys(): if not now.has(k): _odd.erase(k)
	if not out.is_empty(): _mend(out)
	return out

static func _mend(what: Array) -> void:
	if Looks.scripted: print("  BOOKS mends ", what, " shards ", of.shards, " was ", roundi(Twin.back(_ints.shards)))
	var disk := SaveService.validate(SaveService.read(SaveService.path)) if what.any(func(k: String) -> bool: return not _ints.has(k)) else {}
	for k in what:
		_odd.erase(k)
		if _ints.has(k): of[k] = roundi(Twin.back(_ints[k]))
		elif disk.is_empty(): continue
		elif k != "items": of[k] = disk[k]
		else:
			for u in (of.items as Dictionary).keys(): if not disk.items.has(u): of.items.erase(u)
			for u in disk.items:
				if not of.items.has(u): of.items[u] = disk.items[u]
				elif mark(of.items[u]) != mark(disk.items[u]):      # the same thing, as it was: whoever wears it wears it still
					(of.items[u] as Dictionary).clear()
					(of.items[u] as Dictionary).merge(disk.items[u])
	note(of)
