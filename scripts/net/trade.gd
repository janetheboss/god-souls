class_name Trade
extends RefCounted
## Two players in the town, each laying things out of his own chest on the table. It is done only when both have agreed to exactly what lies there: whoever changes his
## offer takes back both agreements. Then he with the lower number asks once more, the other hands over, and only on his word does the first do the same.

signal changed
signal over(done: bool)

const MOST := 12
var game: Game
var with: int = 0                ## the other one; 0: nobody
var asked: Array[int] = []       ## who would like to trade with him
var on: bool = false             ## both sit at the table
var mine: Array[String] = []     ## uids out of his chest
var theirs: Array[Dictionary] = []
var agreed: bool = false
var they_agree: bool = false
var _rev: int = 0                ## how often he has changed his offer
var _their_rev: int = 0
var _waits: bool = false         ## he has asked for the last word

func _init(g: Game) -> void:
	game = g
	g.party.heard.connect(_heard)

func _say(k: String, more: Dictionary = {}) -> void: game.party.say(with, {"t": "trade", "k": k}.merged(more))

## What may be offered: nothing that somebody wears, or that a build holds.
static func may(save: Dictionary, uid: String) -> bool: return (save.items as Dictionary).has(uid) and not Chest.kept(save).has(uid)

func ask(id: int) -> void:
	if game.hub == null: return game.tell("You can only trade in the town.")
	if on or with != 0: return game.tell("One trade at a time.")
	with = id
	if asked.has(id): return answer(id, true)
	_say("ask")
	game.tell("You ask %s to trade." % game.party.name_of(id))
	changed.emit()

func answer(id: int, yes: bool) -> void:
	asked.erase(id)
	if on or yes and game.hub == null: return
	if yes:
		with = id
		_say("yes")
		_sit()
	else: game.party.say(id, {"t": "trade", "k": "no"})
	changed.emit()

func _sit() -> void:
	on = true
	mine = []
	theirs = []
	agreed = false
	they_agree = false
	_rev = 0
	_their_rev = 0
	_waits = false
	game.screens.party_ui.trade()

func lay(uid: String) -> void:
	if not on or _waits: return
	if mine.has(uid): mine.erase(uid)
	elif mine.size() < MOST and may(game.save, uid): mine.append(uid)
	else: return
	_rev += 1
	agreed = false
	they_agree = false
	_say("offer", {"r": _rev, "q": mine.map(func(u: String) -> Dictionary: return game.save.items[u])})
	changed.emit()

func agree(yes: bool) -> void:
	if not on or _waits or yes and mine.is_empty() and theirs.is_empty(): return
	agreed = yes
	_say("agree", {"y": yes, "mine": _rev, "yours": _their_rev})
	_close()
	changed.emit()

## Both agree to the same: the lower number asks for the last word.
func _close() -> void:
	if agreed and they_agree and game.party.me() < with and not _waits:
		_waits = true
		_say("do", {"mine": _rev, "yours": _their_rev})

func _swap() -> void:
	for u in mine: (game.save.items as Dictionary).erase(u)
	for it in theirs:
		it["new"] = true
		Chest.put(game.save, it)
	SaveService.save_data(game.save)
	_end(true)

func leave() -> void:
	if with == 0: return
	_say("end")
	_end(false)

func _end(done: bool) -> void:
	var was := on
	on = false
	with = 0
	mine = []
	theirs = []
	agreed = false
	they_agree = false
	_waits = false
	if was: over.emit(done)
	changed.emit()

func _heard(from: int, m: Dictionary) -> void:
	if m.t == "gone":
		asked.erase(from)
		if from == with:
			game.tell("The trade is off: %s is gone." % game.party.name_of(from))
			_end(false)
		return
	if m.t != "trade": return
	if m.k == "ask":
		if game.hub == null or on: return game.party.say(from, {"t": "trade", "k": "no"})
		if with == from: return answer(from, true)      # both asked at once
		if not asked.has(from): asked.append(from)
		game.tell("%s wants to trade: Esc, then Party." % game.party.name_of(from))
		changed.emit()
		return
	if from != with: return
	match m.k:
		"yes": if not on: _sit()
		"no":
			game.tell("%s does not want to trade now." % game.party.name_of(from))
			_end(false)
		"end":
			game.tell("%s has left the trade." % game.party.name_of(from))
			_end(false)
		"offer":
			if _waits: return
			_their_rev = int(m.get("r", 0))
			theirs = []
			for q in (m.get("q") if m.get("q") is Array else []).slice(0, MOST):
				if q is Dictionary and not RelicsData.get_def(str(q.get("id", ""))).is_empty(): theirs.append(ItemData.clean(str(q.id), q, false))
			agreed = false
			they_agree = false
			changed.emit()
		"agree":
			they_agree = bool(m.get("y")) and int(m.get("mine", -1)) == _their_rev and int(m.get("yours", -1)) == _rev
			_close()
			changed.emit()
		"do":      # the last word: is it still what both have agreed to?
			if agreed and int(m.get("mine", -1)) == _their_rev and int(m.get("yours", -1)) == _rev and mine.all(func(u: String) -> bool: return may(game.save, u)):
				_say("done")
				_swap()
			else: _say("undo")
		"done": if _waits: _swap()
		"undo":
			_waits = false
			agreed = false
			they_agree = false
			changed.emit()
