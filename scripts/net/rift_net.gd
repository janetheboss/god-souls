class_name RiftNet
extends Node
## One rift, several computers. Everybody plays his own hero on his own machine; one of them, the head, looks after the foes, and the others see what he tells them:
## mirrors, which draw themselves like any foe but neither think nor strike. A blow on a mirror goes to the head. What foes throw is born everywhere, and strikes each
## player's own hero there; only a foe's bare hands are the head's to judge. The other heroes are seen as they say they are, and do their spells again here, for show.
## The floors are the same because their seeds are. If the head goes, the next one takes over: his mirrors wake up.

static var now: RiftNet = null

const HERO_EVERY := 0.06        ## seconds between two words about his own hero
const FOES_EVERY := 0.08
const BAR_EVERY := 0.4
const A_PACKET := 14            ## so many foes go into one
const FAR := 260.0              ## px a hero may be off before he is set there at once

var party: Party
var run: RunController
var head: int = 0
var foes: Dictionary = {}       ## number -> Enemy, on this floor
var inside: Array[int] = []     ## who else is in the rift
var _no: int = 0
var _hero_t: float = 0.0
var _foes_t: float = 0.0
var _bar_t: float = 0.0
var _blows: Array = []          ## to the head: [number, how much, from where]
var _deeds: Array = []          ## [number, what, with what]
var _astray: int = 0            ## how often the head has spoken of another floor
var _hearing: bool = false      ## what is done now has come over the network
var _seen: Dictionary = {}      ## how a foe was told last, so that what stands still is not told again and again

func _init(p: Party, r: RunController) -> void:
	party = p
	run = r

func _enter_tree() -> void: now = self
func _exit_tree() -> void: if now == self: now = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	party.heard.connect(_heard)

## Does this machine look after the foes? (Alone, always.)
static func leads() -> bool: return now == null or now.head == now.party.me()

# --- his own hero --------------------------------------------------------------------------------------------------
func mind(p: Player) -> void:      ## what he does, the others see him do
	p.acted.connect(func(what: String, i: int, aim: Vector2) -> void: _all({"t": "a", "k": what, "i": i, "d": aim, "p": p.global_position}))

func _process(delta: float) -> void:
	if run == null or run.room == null or not is_instance_valid(run.room): return
	_hero_t -= delta
	_foes_t -= delta
	_bar_t -= delta
	if _hero_t <= 0.0:
		_hero_t = HERO_EVERY
		var p := run.player
		var w := p.weapons
		_all({"t": "h", "n": run.rs.floor_i, "p": p.global_position, "v": p.velocity, "f": p.facing, "l": p.health.current / maxf(p.health.max_health, 1.0), "m": p.health.max_health, "w": w.power, "s": p.stun_t, "b": p.skills.form}, false)
	if leads():
		if _foes_t <= 0.0:
			_foes_t = FOES_EVERY
			_tell_foes()
		if _bar_t <= 0.0:
			_bar_t = BAR_EVERY
			_all({"t": "r", "n": run.rs.floor_i, "p": run.room.progress, "c": run.rs.clock, "f": run.rs.falls})
	elif not _blows.is_empty() or not _deeds.is_empty():
		party.say(head, {"t": "b", "n": run.rs.floor_i, "q": _blows, "w": _deeds})
		_blows = []
		_deeds = []

func _all(what: Dictionary, sure: bool = true) -> void:
	for id in inside: party.say(id, what, sure)

func hero(id: int) -> Player:
	for m in run.party: if m.id == id: return m.p
	return null

# --- what the head tells -------------------------------------------------------------------------------------------
## A foe has come: it gets a number, and a frame later, when all is set, the others hear of it.
func born(e: Enemy, pack: int = -1) -> void:
	if not leads() or _hearing: return
	_no += 1
	e.n = _no
	foes[_no] = e
	if pack >= 0: e.set_meta("pack", pack)
	_announce.call_deferred(e)

func _announce(e: Enemy) -> void:
	if is_instance_valid(e) and not e.health.is_dead(): _all({"t": "s", "n": run.rs.floor_i, "e": about(e)})

static func about(e: Enemy) -> Dictionary:
	return {"n": e.n, "id": e.def_id, "k": e.kind, "p": e.kit.powers if e.kit != null else [], "at": e.global_position, "pt": e.points, "nm": e.display_name, "ti": e.titled, "un": e.uncounted, "ca": e.called, "ra": e.raised, "sz": e.size_k,
		"a": e.modulate.a, "m": e.health.max_health, "h": e.health.current, "z": e.asleep, "vi": e.visible, "pk": e.get_meta("pack", -1), "w": "boss" if e is Boss else ("debtor" if e is Debtor else ""), "dm": e.dmg_mult}

func _tell_foes() -> void:
	var out: Array = []
	for n in foes.keys():
		var e: Variant = foes[n]
		if not is_instance_valid(e) or (e as Enemy).health.is_dead():
			foes.erase(n)
			continue
		var f := e as Enemy
		if f.asleep and _seen.get(n) == "asleep": continue
		var q: Array = [n, f.global_position, f.state, f.state_t, f.tele_dir, f._strike_t, f.hop, f.health.current / maxf(f.health.max_health, 1.0), int(f.asleep) | int(f.visible) << 1 | int(f.health.invulnerable) << 2, f.velocity, f.stun_t, f.chill_t, f.size_k]
		if f.kit != null: q.append([f.kit.shield, f.kit.thorns, f.kit._pull])
		if f is Boss:
			var b := f as Boss
			if f.kit == null: q.append([])
			q.append([b.phase, pack(b._pending), b._wind, b._wind_total, b._radial_off, b._wave_gap, b.last_t, b.gone_t, b.images, b.daze / b.firm_at])
		_seen[n] = "asleep" if f.asleep else ""
		out.append(q)
		if out.size() >= A_PACKET:
			_all({"t": "f", "n": run.rs.floor_i, "q": out}, false)
			out = []
	if not out.is_empty(): _all({"t": "f", "n": run.rs.floor_i, "q": out}, false)

## It is dead, or swept away.
func fell(e: Enemy) -> void:
	if e.n == 0 or not leads() or _hearing: return
	foes.erase(e.n)
	_all({"t": "x", "n": run.rs.floor_i, "e": e.n, "b": e.banished, "u": e.uncounted})

## Something a foe has thrown, or the floor itself: a frame later, when its maker has given it all it has.
func thrown(z: Node) -> void:
	if leads() and not _hearing and not inside.is_empty(): _tell_thrown.call_deferred(z)

func _tell_thrown(z: Node) -> void:
	if not is_instance_valid(z) or z.is_queued_for_deletion(): return
	var what := {"t": "z", "n": run.rs.floor_i, "p": (z as Node2D).position}
	if z is Hazard:
		var h := z as Hazard
		what.merge({"k": "hazard", "s": h.kind, "h": pack(h.h), "by": h.by.n if is_instance_valid(h.by) else 0})
	elif z is AoeZone:
		var a := z as AoeZone
		what.merge({"k": "zone", "h": [a.radius, a.delay, a.damage, a.color, a.art, a.effect, a.linger]})
	elif z is Projectile:
		var q := z as Projectile
		what.merge({"k": "shot", "h": [q.vel, q.damage, q.color, q.art, q.radius, q.life, q.look, q.size, q.lift], "by": q.maker.n if is_instance_valid(q.maker) else 0})
	_all(what)

func wall(at: Vector2, ang: float, col: Color) -> void: if leads() and not _hearing: _all({"t": "z", "n": run.rs.floor_i, "k": "wall", "p": at, "h": [ang, col]})

## Something befalls the hero of another: his own machine sees to it.
func befalls(him: Player, what: String, with: Array) -> void:
	if not leads() or _hearing: return
	var i := run.hero_of(him)
	if i > 0: party.say(run.party[i].id, {"t": "o", "m": what, "a": with})

## A word of the head's about the rift: "full", "drop", "orb", "key", "down".
func word(what: String, with: Array = []) -> void: if not _hearing: _all({"t": "w", "n": run.rs.floor_i, "k": what, "a": with})

# --- what goes to the head -----------------------------------------------------------------------------------------
func blow(e: Enemy, amount: float, from: Vector2) -> void:
	for b in _blows:
		if b[0] == e.n:
			b[1] += amount
			return
	_blows.append([e.n, amount, from])

func deed(e: Enemy, what: String, with: Array) -> void: if _deeds.size() < 200: _deeds.append([e.n, what, with])

# --- things that hold others in them -------------------------------------------------------------------------------
## Foes and heroes become their numbers; what cannot travel is left out.
func pack(v: Variant) -> Variant:
	if v is Dictionary:
		var out := {}
		for k in v:
			var q: Variant = pack(v[k])
			if q != null: out[k] = q
		return out
	if v is Array: return v.map(func(q: Variant) -> Variant: return pack(q))
	if v is Callable or v is Signal: return null
	if v is Object:
		if not is_instance_valid(v): return null
		if v is Enemy and (v as Enemy).n > 0: return {"~foe": (v as Enemy).n}
		if v is Player: return {"~hero": party.me() if (v as Player).lead else run.party[run.hero_of(v as Player)].id}
		return null
	return v

func unpack(v: Variant) -> Variant:
	if v is Dictionary:
		if v.has("~foe"): return foes.get(v["~foe"])
		if v.has("~hero"): return run.player if v["~hero"] == party.me() else hero(int(v["~hero"]))
		var out := {}
		for k in v: out[k] = unpack(v[k])
		return out
	if v is Array: return v.map(func(q: Variant) -> Variant: return unpack(q))
	return v

# --- hearing -------------------------------------------------------------------------------------------------------
func _heard(from: int, m: Dictionary) -> void:
	if run == null or run.over and m.t != "w" or run.room == null or not is_instance_valid(run.room): return
	_hearing = from == head      # what the head says is not to be told on; what a blow of the others brings about here is
	match m.t:
		"gone": gone(from)
		"h": if m.get("n") == run.rs.floor_i: _see_hero(from, m)
		"a": _act(from, m)
		"b": if leads() and m.get("n") == run.rs.floor_i: _take(m)
		"?": if leads() and m.get("n") == run.rs.floor_i: party.say(from, {"t": "!", "n": run.rs.floor_i, "s": snapshot()})
		"d": if from == head or absi(int(m.get("n")) - run.rs.floor_i) == 1: run.go_to(int(m.get("n")))      # (two have gone two ways at once: where the head is, all are)
		"fell": if leads(): run.fallen(float(m.get("toll", 0.0)))
		"o": if from == head: _suffer(str(m.get("m")), m.get("a", []) as Array)
		"r" when from == head and m.get("n") != run.rs.floor_i:
			_astray += 1
			if _astray > 6: run.go_to(int(m.get("n")))
		_: if from == head and m.get("n") == run.rs.floor_i:
			match m.t:
				"!": restore(m.s as Dictionary)
				"s": mirror(m.e as Dictionary)
				"f": for q: Array in m.q: _see_foe(q)
				"x": _lose(m)
				"z": _catch(m)
				"r":
					_astray = 0
					run.room.progress = clampf(float(m.p), 0.0, 1.0)
					run.rs.clock = maxf(float(m.c), 0.0)
					run.rs.falls = maxi(int(m.f), 0)
				"w": run.on_word(str(m.k), m.a as Array)
	_hearing = false

func _see_hero(id: int, m: Dictionary) -> void:
	var p := hero(id)
	if p == null: return
	var at: Vector2 = m.p
	if not at.is_finite(): return
	if p.global_position.distance_to(at) > FAR:
		p.global_position = at
		Stage.jumped(p)
	p.net_at = at
	p.net_v = (m.v as Vector2).limit_length(1500.0)
	p.facing = m.f
	p.health.max_health = maxf(float(m.m), 1.0)
	p.health.current = p.health.max_health * clampf(float(m.l), 0.0, 1.0)
	p.weapons.power = float(m.w)
	p.stun_t = float(m.s)
	if p.skills.form != m.b and (m.b == "" or ClassData.FORMS.has(m.b)): p.skills.change(m.b as String)

func _act(id: int, m: Dictionary) -> void:
	var p := hero(id)
	if p == null or p.health.is_dead(): return
	p.again(str(m.k), int(m.i), m.d as Vector2)

func _take(m: Dictionary) -> void:
	for q: Array in m.q:
		var e: Variant = foes.get(q[0])
		if is_instance_valid(e) and is_finite(float(q[1])): (e as Enemy).take_hit(maxf(float(q[1]), 0.0), q[2] as Vector2)
	for q: Array in m.w:
		var e: Variant = foes.get(q[0])
		if is_instance_valid(e) and not (e as Enemy).health.is_dead() and q[1] in ["add_status", "stun", "knockback", "pull_to", "ignite", "lose", "chill"]: (e as Enemy).callv(q[1] as String, q[2] as Array)

func _suffer(what: String, with: Array) -> void:
	if what in ["hurt", "hinder", "drag", "thrown", "frighten", "sent"] and not run.player.health.is_dead(): run.player.callv(what, with)

# --- mirrors -------------------------------------------------------------------------------------------------------
func mirror(q: Dictionary) -> Enemy:
	var n := int(q.n)
	if foes.has(n) and is_instance_valid(foes[n]): return foes[n]
	var rm := run.room
	var e: Enemy
	match q.w:
		"boss": e = rm.raise_boss()
		"debtor":
			e = Debtor.new()
			e.setup("carrion_rat", true)
			e.position = q.at
			rm.add_child(e)
			rm.debtor = e as Debtor
			rm._track(e)
		_:
			if not EnemiesData.ENEMIES.has(q.id): return null
			e = rm.add_enemy(q.id as String, q.at as Vector2, q.k as String, q.p as Array)
	e.n = n
	e.mirror = not leads()
	_no = maxi(_no, n)
	foes[n] = e
	e.global_position = q.at
	Stage.jumped(e)
	e.net_at = q.at
	e.points = float(q.pt)
	e.display_name = str(q.nm)
	e.titled = q.ti
	e.uncounted = q.un
	e.called = q.ca
	e.raised = q.ra
	e.size_k = float(q.sz)
	e.modulate.a = float(q.a)
	e.dmg_mult = float(q.dm)
	e.asleep = q.z
	e.visible = q.vi
	e.health.max_health = maxf(float(q.m), 1.0)
	e.health.current = clampf(float(q.h), 0.0, e.health.max_health)
	var pk := int(q.pk)
	if pk >= 0 and pk < rm.packs.size():
		e.set_meta("pack", pk)
		rm.packs[pk].spawned = true
		(rm.packs[pk].members as Array).append(e)
		if e.kit != null: e.kit.pack = rm.packs[pk].members
	return e

func _see_foe(q: Array) -> void:
	var v: Variant = foes.get(q[0])
	if not is_instance_valid(v) or not (v as Enemy).mirror: return
	var e := v as Enemy
	e.net_at = q[1]
	if e.global_position.distance_to(e.net_at) > FAR or e.asleep:
		e.global_position = e.net_at
		Stage.jumped(e)
	e.state = q[2]
	e.state_t = q[3]
	e.tele_dir = q[4]
	if float(q[5]) > e._strike_t: e._strike_t = q[5]
	e.hop = q[6]
	e.health.current = maxf(e.health.max_health * clampf(float(q[7]), 0.0, 1.0), 0.001)
	e.asleep = bool(int(q[8]) & 1)
	e.visible = bool(int(q[8]) & 2)
	e.health.invulnerable = bool(int(q[8]) & 4)
	e.net_v = q[9]
	e.stun_t = q[10]
	e.chill_t = q[11]
	e.size_k = q[12]
	if q.size() > 13 and e.kit != null and (q[13] as Array).size() == 3:
		e.kit.shield = q[13][0]
		e.kit.thorns = q[13][1]
		e.kit._pull = q[13][2]
	if q.size() > 14 and e is Boss:
		var b := e as Boss
		var k: Array = q[14]
		b.phase = clampi(int(k[0]), 0, b._phases().size() - 1)
		b._pending = unpack(k[1])
		b._wind = k[2]
		b._wind_total = k[3]
		b._radial_off = k[4]
		b._wave_gap = k[5]
		b.last_t = k[6]
		b.gone_t = k[7]
		b.images = k[8]
		b.daze = float(k[9]) * b.firm_at

func _lose(m: Dictionary) -> void:
	var v: Variant = foes.get(int(m.e))
	foes.erase(int(m.e))
	if not is_instance_valid(v): return
	var e := v as Enemy
	e.mirror = false
	e.banished = m.b
	e.uncounted = m.u
	e.fading = true
	e.perish()

func _catch(m: Dictionary) -> void:
	var rm := run.room
	var h: Variant = m.get("h")
	var by: Variant = foes.get(int(m.get("by", 0)))
	match m.k:
		"hazard": Hazard.cast(rm, m.p as Vector2, m.s as String, unpack(h) as Dictionary, by as Enemy if is_instance_valid(by) else null)
		"zone":
			var z := AoeZone.spawn(rm, m.p as Vector2, h[0], h[1], h[2], h[3])
			z.art = h[4]
			z.effect = h[5]
			z.linger = h[6]
		"shot":
			var s := Projectile.spawn(rm, m.p as Vector2, h[0], h[1], h[2], true)
			s.art = h[3]
			s.radius = h[4]
			s.life = h[5]
			s.look = h[6]
			s.size = h[7]
			s.lift = h[8]
			if is_instance_valid(by): s.maker = by
		"wall": Barrier.raise(rm, m.p as Vector2, h[0], h[1])

# --- coming, going, taking over ------------------------------------------------------------------------------------
## A new floor lies before him: he asks the head how it stands there. (Who leads has it from his own seeds.)
func arrived() -> void:
	foes.clear()
	_seen.clear()
	_blows.clear()
	_deeds.clear()
	if not leads(): party.say(head, {"t": "?", "n": run.rs.floor_i})

## A floor he comes back to: the head sets it up as it was, and tells whoever is there before him.
func stand_as(s: Dictionary) -> void:
	restore(s)
	_all({"t": "!", "n": run.rs.floor_i, "s": snapshot()})

## Another hero is in the rift, dressed as his card says.
func enter(id: int, at: Vector2 = Vector2.INF) -> void:
	if inside.has(id): return
	inside.append(id)
	run.admit(id, party.them[id].card, at)
	hero(id).called = party.name_of(id)

func gone(id: int) -> void:
	if not inside.has(id): return
	inside.erase(id)
	run.dismiss(id)
	if head == id: take_over()

## The head has gone: who has the lowest number of those who are left is the next. All of them reckon the same.
func take_over() -> void:
	head = (inside + [party.me()]).min()
	if not leads(): return
	for n in foes.keys():
		if not is_instance_valid(foes[n]): foes.erase(n)
		else: (foes[n] as Enemy).mirror = false
	_seen.clear()

# --- the rift as it stands -----------------------------------------------------------------------------------------
## The floor on which they are now, for those who are out.
func tell_floor(id: int) -> void: party.say_all({"t": "floor", "id": id, "n": run.rs.floor_i})

## All one needs to know to stand in it as it is now: for whoever comes in, or comes back.
func snapshot() -> Dictionary: return shot_of(run)

static func shot_of(r: RunController) -> Dictionary:
	var rm := r.room
	var all: Array = []
	var i := 0
	for e in rm.enemies:
		if not is_instance_valid(e) or e.health.is_dead(): continue
		if e.n == 0:      # (alone they have no numbers)
			i -= 1
			var q := about(e)
			q.n = i
			all.append(q)
		else: all.append(about(e))
	var up: Upheaval = rm.upheaval if is_instance_valid(rm.upheaval) else null
	return {"floor": r.rs.floor_i, "progress": rm.progress, "clock": r.rs.clock, "falls": r.rs.falls, "kills": r.rs.kills, "won": r.rs.won, "dropped": r.dropped, "state": rm.state, "foes": all, "paid": r.rs.paid,
		"packs": rm.packs.map(func(pk: Dictionary) -> Array: return [pk.spawned, pk.awake, (pk.foes as Array).size() if pk.spawned else 0, (pk.members as Array).size()]), "swept": rm.full and (rm.def.get("level", 0) as int) > 0,
		"rise": [up.rect, up.rise_at] if up != null else []}

## The floor as that shot has it. Whoever leads has foes of flesh, the others mirrors.
func restore(s: Dictionary) -> void:
	var rm := run.room
	var was := _hearing
	_hearing = true
	run.rs.clock = float(s.clock)
	run.rs.falls = int(s.falls)
	run.rs.kills = maxi(run.rs.kills, int(s.kills))
	run.rs.paid = s.paid
	run.dropped = int(s.dropped)
	for e in rm.enemies.duplicate():      # (a Debtor of its own making)
		if is_instance_valid(e):
			rm.enemies.erase(e)
			e.queue_free()
	rm.debtor = null
	foes.clear()
	var packs: Array = s.packs
	if s.swept: rm.packs.clear()
	for i in mini(packs.size(), rm.packs.size()):
		var pk: Dictionary = rm.packs[i]
		if not packs[i][0]: continue
		var living: int = (s.foes as Array).filter(func(q: Dictionary) -> bool: return int(q.pk) == i).size()
		var rest: Array = (pk.foes as Array).slice(int(packs[i][3]))
		pk.foes = range(living).map(func(_k: int) -> Dictionary: return {}) + rest
		pk.spawned = true
		pk.awake = packs[i][1]
		pk.members = []
	rm.progress = clampf(float(s.progress), 0.0, 1.0)
	if s.state != "hunt" and s.rise is Array and (s.rise as Array).size() == 2: rm.fill_bar(s.rise as Array)
	for q: Dictionary in s.foes: mirror(q)
	_hearing = was
