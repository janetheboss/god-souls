class_name OpenRift
extends Node
## The rift that is open, for one player or for a party: who is in it, how it stood when the last one left, where he himself left it, and who wants it closed.
## Rules (the user's, docs/COOP_PLAN.md): the party's owner opens it, everybody is in it at once, for a keystone rift each needs a keystone of his own; anyone leaves
## and comes back to the very spot; the rift keeps its bar and its clock (which stands while nobody is inside); it is closed before its end only if all vote for it.

signal changed

var game: Game
var party: Party
var rift: Dictionary = {}        ## {"id", "plan", "level", "terms", "tier", "floor", "progress", "from"}; {}: none is open
var barred: bool = false         ## one of the others has opened it, and he has no keystone for it
var votes: Dictionary = {}       ## who wants it closed
var _shot: Dictionary = {}       ## how it stood when nobody was left inside (RiftNet.shot_of)
var _spot: Dictionary = {}       ## {"floor", "at", "blessed", "found", "kills"}: where he left it, and what was his in it
var net: RiftNet = null

func _init(g: Game, p: Party) -> void:
	game = g
	party = p

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	party.heard.connect(_heard)
	party.changed.connect(_count)

## Others are in the rift with him, or in the town: then no page of his holds the game up.
func _process(_delta: float) -> void:
	var live: bool = game.run != null and is_instance_valid(game.run) and not game.run.over and net != null and not net.inside.is_empty() \
		or game.hub != null and is_instance_valid(game.hub) and party.together()
	if live != Screens.live:
		Screens.live = live
		if game.screens.open: get_tree().paused = not live
	Pilot.deaf = live and game.screens.open

func open() -> bool: return not rift.is_empty() and not barred
func level() -> int: return rift.get("level", 0)
## In a keystone rift nobody changes anything about his hero until it is over, wherever he is.
func sealed() -> bool: return open() and level() > 0 and not (game.run != null and game.run.rs.won)
func insiders() -> Array: return party.ids().filter(func(id: int) -> bool: return party.them[id]["in"])

# --- opening -------------------------------------------------------------------------------------------------------
func begin(lv: int, terms: Array, tier: int, from: Dictionary = {}) -> void:
	if not rift.is_empty():
		if party.together() or level() > 0: return game.tell("A rift is open already: go back into it through its portal, or abandon it (Esc).")
		done()      # alone, a normal one: the gate has asked him
	if not party.together() and game.run != null: game.run = null      # (straight from one into another: the old one goes with the scene)
	if not party.mine(): return game.tell("%s owns the party, and chooses the rift." % party.name_of(party.owner_id()))
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var r := {"id": rng.randi(), "plan": RunController.make_plan(rng, lv), "level": lv, "terms": WagerData.clean(terms) if lv > 0 else [], "tier": tier if lv == 0 else 0, "floor": 0, "progress": 0.0, "from": from, "by": party.me()}
	if not from.is_empty(): r.merge({"plan": from.plan, "tier": from.tier, "floor": from.floor, "progress": from.progress}, true)
	if lv > 0 and not _pay(): return game.tell("You need a keystone for that.")
	rift = r
	barred = false
	votes = {}
	var told := r.duplicate(true)
	told.erase("from")
	party.say_all({"t": "rift", "r": told})
	party.doors(false)
	_in(true)

func _pay() -> bool:
	if (game.save.keystones as int) < 1: return false
	game.save.keystones = (game.save.keystones as int) - 1
	SaveService.save_data(game.save)
	return true

static func clean(r: Variant) -> Dictionary:      ## out of another's hands
	if not r is Dictionary or not r.get("plan") is Array or (r.plan as Array).size() != RiftData.FLOORS: return {}
	var plan: Array = []
	for f in r.plan:
		if not f is Dictionary or not f.get("theme") is int or f.theme < 0 or f.theme >= FloorsData.FLOORS.size() or not BossesData.BOSSES.has(f.get("boss")): return {}
		plan.append({"theme": f.theme, "boss": f.boss, "level": clampi(int(r.get("level", 0)), 0, RiftData.MAX_LEVEL), "depth": plan.size(), "seed": int(f.get("seed", 1))})
	return {"id": int(r.get("id", 0)), "plan": plan, "level": clampi(int(r.get("level", 0)), 0, RiftData.MAX_LEVEL), "terms": WagerData.clean(r.get("terms", []) if r.get("terms") is Array else []), "tier": clampi(int(r.get("tier", 0)), 0, TierData.NAMES.size() - 1),
		"floor": clampi(int(r.get("floor", 0)), 0, RiftData.FLOORS - 1), "progress": clampf(float(r.get("progress", 0.0)), 0.0, 1.0), "from": {}, "by": int(r.get("by", 0))}

# --- in and out ----------------------------------------------------------------------------------------------------
## first: all go in together, as it opens.
func _in(first: bool = false) -> void:
	if not open() or game.run != null and not game.run.over: return
	while game._veil != null and not game._dark: await get_tree().process_frame      # another opened it while he was on his way somewhere: first he arrives
	game.behind(_enter.bind(first))

func back() -> void: _in()

func _enter(first: bool) -> void:
	if not open() or game.run != null and not game.run.over: return
	var in_it := insiders()
	var run := RunController.new()
	net = RiftNet.new(party, run)
	net.head = int(rift.by) if first else (in_it.min() if not in_it.is_empty() else party.me())
	run.add_child(net)
	var here := rift.duplicate(true)
	here["alone"] = not party.together()
	var same: bool = not _spot.is_empty() and int(_spot.floor) == int(rift.floor)
	game.enter_rift(run, here, _spot)
	net.mind(run.player)
	if not _shot.is_empty() and in_it.is_empty() and int(_shot.floor) == int(rift.floor): net.restore(_shot)
	_shot = {}
	if same:
		run.room.place(run.player, run.room._free(_spot.at as Vector2))
		run.recall(run.floors[run.rs.floor_i])
	if not first: run.player.health.grace(2.0)      # he steps into a fight that goes on
	party.say_all({"t": "in", "id": rift.id, "p": run.player.global_position})
	changed.emit()

## Out of it, as it stands: he may come back.
func leave() -> void:
	var run := game.run
	if run == null or run.over: return
	if run.rs.won: return run.finish(false)
	var last := insiders().is_empty()
	run.sweep()
	if BetsData.timed(run.rs.bet): run.bet_end(false, "You walked away")
	run.note_floor()
	_spot = {"floor": run.rs.floor_i, "at": run.player.global_position, "blessed": run.player.boons.blessed.duplicate(), "found": run.found.duplicate(), "kills": run.rs.kills, "floors": run.floors, "used": run.rs.used, "bet": run.rs.bet}
	rift.floor = run.rs.floor_i
	rift.progress = run.room.progress
	if last: _shot = RiftNet.shot_of(run)
	party.say_all({"t": "out", "id": rift.id, "shot": _shot if last else {}, "floor": run.rs.floor_i, "p": rift.progress})
	net = null
	game.behind(game.go_hub)
	changed.emit()

## It is over: won, or abandoned.
func done() -> void:
	rift = {}
	barred = false
	votes = {}
	_shot = {}
	_spot = {}
	net = null
	party.doors(true)
	changed.emit()

# --- closing it before its end -------------------------------------------------------------------------------------
func voters() -> Array: return [party.me()] + party.ids().filter(func(id: int) -> bool: return not party.them[id].get("barred", false))

func vote() -> void:
	if not open(): return
	var me := party.me()
	if votes.has(me): votes.erase(me)
	else: votes[me] = true
	party.say_all({"t": "vote", "id": rift.id, "y": votes.has(me)})
	if votes.has(me) and party.together(): game.tell("You want to abandon the rift. It closes when all of you want it.")
	_count()

func _count() -> void:
	if not open() or votes.is_empty() or not voters().all(func(id: int) -> bool: return votes.has(id)):
		changed.emit()
		return
	var run := game.run
	if party.together(): game.tell("The rift is abandoned.")
	if run != null and not run.over: run.finish(false)
	done()
	if game.hub != null: game.hub.portal("")

# --- what the others say -------------------------------------------------------------------------------------------
func _heard(from: int, m: Dictionary) -> void:
	match m.t:
		"rift":
			if from != party.owner_id() or not rift.is_empty(): return
			var r := clean(m.get("r"))
			if r.is_empty(): return
			rift = r
			votes = {}
			barred = r.level > 0 and not _pay()
			if barred:
				party.say_all({"t": "barred"})
				return game.tell("%s has opened a keystone rift of level %d. You have no keystone, so you cannot go in." % [party.name_of(from), r.level])
			game.screens.close()
			_in(true)
		"barred":
			if party.them.has(from): party.them[from]["barred"] = true
			game.tell("%s has no keystone and stays in the town." % party.name_of(from))
			_count()
		"in", "here":
			if m.get("id") != rift.get("id") or not party.them.has(from): return
			party.them[from]["in"] = true
			if game.run != null and net != null and not game.run.over:
				if m.t == "here" and party.them.has(int(m.get("head", 0))): net.head = int(m.head)
				net.enter(from, m.p as Vector2 if m.get("p") is Vector2 else Vector2.INF)
				if m.t == "in": party.say(from, {"t": "here", "id": rift.id, "head": net.head, "p": game.run.player.global_position})
				if from == net.head: net.arrived()
			changed.emit()
		"out":
			if m.get("id") != rift.get("id") or not party.them.has(from): return
			party.them[from]["in"] = false
			if net != null: net.gone(from)
			elif m.get("shot") is Dictionary and not (m.shot as Dictionary).is_empty():
				_shot = m.shot
				rift.progress = clampf(float(m.get("p", 0.0)), 0.0, 1.0)
				rift.floor = clampi(int(m.get("floor", 0)), 0, RiftData.FLOORS - 1)
			changed.emit()
		"floor": if m.get("id") == rift.get("id") and net == null: rift.floor = clampi(int(m.get("n", 0)), 0, RiftData.FLOORS - 1)
		"vote":
			if m.get("id") != rift.get("id"): return
			if m.get("y"):
				votes[from] = true
				if not votes.has(party.me()) and not barred: game.tell("%s wants to abandon the rift. If you want it too: Esc, Abandon the rift." % party.name_of(from))
			else: votes.erase(from)
			_count()
		"won": if m.get("id") == rift.get("id") and game.run == null:
			game.tell("The others have closed the rift.")
			done()
			if game.hub != null: game.hub.portal("")
		"gone":
			votes.erase(from)
			_count()
