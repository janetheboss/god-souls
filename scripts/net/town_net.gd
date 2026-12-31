class_name TownNet
extends Node
## The town, shared: whoever is in the party and in the town just now is seen there, walks about and tries his spells. Nothing else is shared: the chest, the altars and
## the tables open each player's own things on his own machine. Child of the Hub; it lives as long as the town does.

const EVERY := 0.07       ## seconds between two words about oneself
const SILENT := 4.0       ## after so long without a word he is not in the town any more (who leaves says so; a computer that catches its breath for a second or two is still there)
const FAR := 320.0

var party: Party
var hub: Hub
var at_page: Callable = func() -> String: return ""      ## what he has open (Game)
var friends: Dictionary = {}     ## id -> {"p": Player, "card": how he is dressed, "t": seconds since he was heard, "at": what he looks at}
var _t: float = 0.0

func _init(p: Party, h: Hub) -> void:
	party = p
	hub = h

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	party.heard.connect(_heard)
	hub.player.acted.connect(func(what: String, i: int, aim: Vector2) -> void: if party.together(): party.say_all({"t": "ta", "k": what, "i": i, "d": aim}))

func _process(delta: float) -> void:
	for id in friends.keys():
		friends[id].t += delta
		if friends[id].t > SILENT or not party.them.has(id): _gone(id)
	_t -= delta
	if _t > 0.0 or not party.together(): return
	_t = EVERY
	var p := hub.player
	party.say_all({"t": "th", "p": p.global_position, "v": p.velocity, "f": p.facing, "l": p.health.current / maxf(p.health.max_health, 1.0), "m": p.health.max_health, "w": p.weapons.power, "s": p.stun_t, "b": p.skills.form, "at": at_page.call()}, false)

func _heard(from: int, m: Dictionary) -> void:
	match m.t:
		"th":
			if not m.get("p") is Vector2 or not (m.p as Vector2).is_finite(): return
			if not friends.has(from): _come(from, m.p as Vector2)
			var f: Dictionary = friends[from]
			f.t = 0.0
			f.at = str(m.get("at", "")).left(40)
			if not is_same(f.card, party.them[from].card): _dress(from)
			(f.p as Player).seen_as(m, FAR)
		"ta": if friends.has(from): (friends[from].p as Player).again(str(m.k), int(m.i), m.d as Vector2)
		"gone": _gone(from)

func _come(id: int, at: Vector2) -> void:
	var p := Player.new()
	p.far = true
	p.lead = false
	p.pilot = Pilot.new(true)
	p.position = at
	hub.add_child(p)
	hub.stage.shade(p, at, 13.0, 78.0)
	friends[id] = {"p": p, "card": {}, "t": 0.0, "at": ""}
	_dress(id)

func _dress(id: int) -> void:
	var f: Dictionary = friends[id]
	f.card = party.them[id].card
	var rs := RunState.new()
	rs.cls = f.card["class"]
	(f.p as Player).called = party.name_of(id)
	RunController.dress(f.p as Player, f.card as Dictionary, rs)

func _gone(id: int) -> void:
	if not friends.has(id): return
	var p: Player = friends[id].p
	friends.erase(id)
	p.helpers.clear_all()
	p.skills.clear(true)
	p.queue_free()
