class_name Party
extends Node
## Who plays together, up to four: their names, the cards of their heroes, invitations. All that goes over the network passes here; the rift they share is RiftNet's.
## Rules (the user's, docs/COOP_PLAN.md): invited and joined in the town only; everybody has the same game; the one who invited first owns the party.

signal changed                              ## somebody came, went, or is dressed otherwise
signal heard(from: int, what: Dictionary)   ## a message that is not about the party itself
signal told(words: String)                  ## something he should read

const PROTO := 9                ## raise it whenever what is sent, or what it means, changes
const MOST := 4
const NAME_LEN := 32

var game: Game
var save_of: Callable = func() -> Dictionary: return game.save      ## his save (tests: one without a game)
var link: Link = null
var them: Dictionary = {}       ## id -> {"name", "card" (a small save, see card()), "in": is he in the rift}
var invites: Array[Dictionary] = []   ## [{"id": who, "name", "lobby"}], newest first
var name_: String = "You"
var _calls: Array[int] = []     ## who is to be invited as soon as the lobby stands
var _steamed: bool = false
var _sent: Dictionary = {}      ## who -> how many messages he has sent in this second (Guard)
var _second: int = 0
var _making: bool = false       ## his own lobby is on its way: Steam may say that he is in it before it says that it is there

func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS

## Both have the same game if this is equal: how they talk, and every number of the rules.
static var _version: String = ""
static func version() -> String:
	if _version == "":
		var all := [PROTO, SkillsData.SKILLS, RelicsData.all(), RelicsData.SETS, LegendData.ITEMS, LegendData.SETS, LegendData.PAIRS, EnemiesData.ENEMIES, BossesData.BOSSES, FloorsData.FLOORS, ClassData.CLASSES, RiftData.STEEP, RiftData.ITEM]
		_version = "%d-%s" % [PROTO, var_to_str(all).md5_text().left(10)]
	return _version

func together() -> bool: return not them.is_empty()
func me() -> int: return link.me if link != null else 0
func owner_id() -> int: return link.first() if link != null else 0
func mine() -> bool: return link == null or owner_id() == me()      ## is he the one who chooses?
func ids() -> Array: return them.keys()
func name_of(id: int) -> String: return name_ if id == me() else (them.get(id, {}) as Dictionary).get("name", "Somebody")

# --- his hero, for the others -------------------------------------------------------------------------------------
## What of his save tells how his hero is dressed: a save with nothing else in it.
static func card(save: Dictionary) -> Dictionary:
	var cls: String = save["class"]
	var on := Chest.worn(save, cls)
	var things := {}
	for sl in on: things[on[sl]] = save.items[on[sl]]
	return {"version": ProgressionData.SAVE_VERSION, "class": cls, "items": things.duplicate(true), "next": save.next, "worn": {cls: on.duplicate()}, "gems": {cls: GemData.of(save, cls).duplicate(true)},
		"cube": {"own": _ones(Cube.on(save, cls).values()), "on": {cls: Cube.on(save, cls).duplicate()}}, "paragon": (save.paragon as Dictionary).duplicate(), "gifts": (save.gifts as Array).duplicate(), "rift_best": save.rift_best}

static func _ones(ids_: Array) -> Dictionary:
	var out := {}
	for id in ids_: out[id] = 1
	return out

## The same out of a stranger's hands: only what a save may hold.
static func clean_card(raw: Variant) -> Dictionary:
	return SaveService.validate(raw if raw is Dictionary else {})

func dress_anew() -> void:      ## he wears something else, or is another class
	if together(): say_all({"t": "card", "card": card(save_of.call())})

func news(words: String) -> void: told.emit(words)

# --- talking -------------------------------------------------------------------------------------------------------
func say(to: int, what: Dictionary, sure: bool = true) -> void:
	if link != null: link.send(to, var_to_bytes(what), sure)
func say_all(what: Dictionary, sure: bool = true) -> void:
	if link == null: return
	var b := var_to_bytes(what)
	for id in them: link.send(id, b, sure)

func _process(_delta: float) -> void:
	SteamLink.tick()
	if link == null: return
	for q: Array in link.poll():
		if link == null: return
		if Time.get_ticks_msec() / 1000 != _second:
			_second = Time.get_ticks_msec() / 1000
			_sent.clear()
		_sent[q[0]] = (_sent.get(q[0], 0) as int) + 1
		if _sent[q[0]] > Guard.A_SECOND or (q[1] as PackedByteArray).size() > Guard.BYTES: continue
		var what: Variant = bytes_to_var(q[1])      # (never with objects in it)
		if what is Dictionary and what.get("t") is String and Guard.fits(what): _hear(q[0], what)

func _hear(from: int, what: Dictionary) -> void:
	match what.t:
		"hello":
			if str(what.get("v")) != version():
				say(from, {"t": "other", "v": version()})
				if mine(): told.emit("%s has another version of the game." % str(what.get("name", "Somebody")).left(NAME_LEN))
				return
			if them.size() >= MOST - 1 and not them.has(from): return
			var fresh := not them.has(from)
			them[from] = {"name": str(what.get("name", "")).strip_edges().left(NAME_LEN), "card": clean_card(what.get("card")), "in": (them.get(from, {}) as Dictionary).get("in", false), "barred": false}
			if fresh:
				_greet(from)
				told.emit("%s has joined you." % name_of(from))
			changed.emit()
		"other":
			told.emit("You and the others have different versions of the game. Play the same one, then join again.")
			leave()
		"card":
			if not them.has(from): return
			them[from].card = clean_card(what.get("card"))
			changed.emit()
		_: if them.has(from): heard.emit(from, what)

func _greet(id: int) -> void: say(id, {"t": "hello", "v": version(), "name": name_, "card": card(save_of.call())})

# --- coming and going ----------------------------------------------------------------------------------------------
func begin(l: Link) -> void:
	leave()
	link = l
	l.came.connect(_greet)
	l.gone.connect(func(id: int) -> void:
		if not them.has(id): return
		var who := name_of(id)
		them.erase(id)
		told.emit("%s has left." % who)
		heard.emit(id, {"t": "gone"})
		changed.emit())
	l.shut.connect(func(why: String) -> void:
		told.emit(why)
		leave())
	for id in l.others(): _greet(id)
	changed.emit()

func leave() -> void:
	if link == null: return
	var l := link
	link = null
	for id in them.keys():
		them.erase(id)
		heard.emit(id, {"t": "gone"})
	l.close()
	changed.emit()

func _exit_tree() -> void: leave()

## In a rift nobody comes in.
func doors(on: bool) -> void: if link != null: link.let_in(on)

# --- Steam ---------------------------------------------------------------------------------------------------------
## "" if Steam is there, else what is wrong.
func steam() -> String:
	var why := SteamLink.wake()
	if why != "" or _steamed: return why
	_steamed = true
	name_ = SteamLink.my_name()
	var s := SteamLink.api
	s.connect("lobby_created", _made)
	s.connect("lobby_joined", _joined)
	s.connect("lobby_invite", func(who: int, lobby: int, app: int) -> void:
		if app != SteamLink.APP and app != 0 or invites.any(func(i: Dictionary) -> bool: return i.lobby == lobby): return
		invites.push_front({"id": who, "name": SteamLink.name_of(who), "lobby": lobby})
		if invites.size() > 5: invites.pop_back()
		told.emit("%s invites you to play together: Esc, then Party." % SteamLink.name_of(who))
		changed.emit())
	s.connect("join_requested", func(lobby: int, _who: int) -> void: join(lobby))
	return ""

func invite(id: int) -> void:
	if game.hub == null: return news("You can only invite in the town.")
	if link is SteamLink:
		SteamLink.api.call("inviteUserToLobby", (link as SteamLink).lobby, id)
		return news("%s is invited." % SteamLink.name_of(id))
	if not _calls.has(id): _calls.append(id)
	if _making: return
	_making = true
	SteamLink.api.call("createLobby", SteamLink.FRIENDS_ONLY, SteamLink.MOST)

func _made(ok: int, lobby: int) -> void:
	_making = false
	if ok != 1:
		_calls.clear()
		return news("Steam could not open a party. Try again.")
	SteamLink.api.call("setLobbyData", lobby, "game", SteamLink.TAG)
	SteamLink.api.call("setLobbyData", lobby, "version", version())
	_sit(lobby)
	for id in _calls: invite(id)
	_calls.clear()

func join(lobby: int) -> void:
	if game.hub == null: return news("You can only join in the town.")
	SteamLink.api.call("joinLobby", lobby)

func _joined(lobby: int, _may: int, _locked: bool, how: int) -> void:
	if _making or link is SteamLink and (link as SteamLink).lobby == lobby: return      # his own
	invites = invites.filter(func(i: Dictionary) -> bool: return i.lobby != lobby)
	changed.emit()
	if how != 1: return news("That party is full, closed, or gone.")
	var of: String = str(SteamLink.api.call("getLobbyData", lobby, "game"))
	var v: String = str(SteamLink.api.call("getLobbyData", lobby, "version"))
	if of != SteamLink.TAG or v != version() or game.hub == null:
		SteamLink.api.call("leaveLobby", lobby)
		return news("You can only join in the town." if game.hub == null else ("That is a party of another game." if of != SteamLink.TAG else "You and your friend have different versions of the game."))
	_sit(lobby)

func _sit(lobby: int) -> void:
	var l := SteamLink.new()
	begin(l)
	l.enter(lobby)
	changed.emit()
