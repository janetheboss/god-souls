class_name SkillRunner
extends Node2D
## The hero's spells (SkillsData), child of the Player: twelve or thirteen he knows, four on the bar. Casting spends Power (WeaponController.power) and
## starts a cooldown; each shape is a few lines here, and what stays on the ground is a SkillField owned by the room, so it dies with the floor.
## Items and sets use the same shapes through play() with "proc" set: those cost nothing, move nobody and set nothing else off.

signal cast_done(s: Dictionary)

const SWAY := {"burn": 0.35, "poison": 0.3, "plague": 0.3, "doom": 0.8, "stun": 1.3, "chill": 2.5, "weak": 4.0, "brand": 6.0}   ## seconds of blows (a second, or at death), or seconds
const DOOM_R: float = SpellWords.SAME.wound

var player: Player
var bar: Array[String] = []        ## the ids on Q W E R
var gems: Dictionary = {}          ## what is learned (GemData)
var tunes: Array = []              ## what worn items and sets change: {"spell": whose, "mult": x, "times": {}, "add": {}, "set": {}} (LegendFx)
var cd: Dictionary = {}            ## id -> seconds left
var hop: float = 0.0               ## how high a leap lifts him now (Player draws it)
var _aura: Dictionary = {}         ## the spell on the bar whose aura is about him
var _aura_n: Node3D = null
var _vow_n: Node3D = null
var _made2: int = 0                ## their fingerprint (Referee)
var _made: Dictionary = {}         ## spell id -> it, as enhancements and items leave it: all twelve
var form: String = ""              ## the shape of beast the druid is in
var _beast_t: float = 0.0          ## seconds until he is himself again, if he strikes nobody
var _beast_hold: float = 0.0       ## and seconds he cannot be anything else
const BEAST_S := 8.0
var paid: float = 0.0              ## what his last cast cost him
var _next: float = 0.0             ## how much harder his next spell strikes
var _gratis: Dictionary = {}         ## spell id -> true: ready and for nothing, once
var _vow: Dictionary = {}          ## the spell that will refuse his death; it goes with him from floor to floor
var _flip_t: float = 0.0           ## a somersault: what is left of it
var _flip_way: Vector2 = Vector2.ZERO
const FLIP_S := 0.32
var _ride: Dictionary = {}         ## he sits on the war horse
var _ride_t: float = 0.0
var _ride_n: int = 0
var _answer_t: float = 0.0
var _salvo_t: float = 0.0
var _whirl: Dictionary = {}
var _whirl_t: float = 0.0
var _tick: float = 0.0
var _orbits: Dictionary = {}       ## id -> [ability, seconds left, seconds to the next tick]: what circles him
var _cries: Dictionary = {}        ## id -> [spell, seconds left]: what lends him strength for a while, each by itself
var _bands: Dictionary = {}        ## id -> [spell, its helpers]: he has its mods while one of them stands
var _strafe: Dictionary = {}
var _strafe_t: float = 0.0
var close: bool = false            ## the battle mage: his spells are struck hand to hand (CloseData)
var _ray: Dictionary = {}          ## the ray that burns from his hand
var _ray_t: float = 0.0
var _leap_t: float = 0.0
var _leap_d: float = 0.01
var _leap_high: float = 74.0
var _soon: Array = []              ## [seconds, callable], dropped when the floor changes
var _t: float = 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	z_index = 3
	rng.randomize()
	player.weapons.killed.connect(_on_killed)
	player.weapons.hit_landed.connect(_on_landed)

func setup(cls: String, tree: Dictionary) -> void:
	clear()
	cd.clear()
	gems = tree
	bar.assign((tree.get("bar", ClassData.get_def(cls).bar) as Array).filter(func(id: String) -> bool: return not SkillsData.spell(cls, id).is_empty()))
	refresh()

## Works them out again after enhancements, items or sets changed. What is cooling down goes on cooling down.
func refresh() -> void:
	_made.clear()
	for his in SkillsData.of(player.weapons.cls):
		var raw: Dictionary = CloseData.of(his as Dictionary) if close else his
		var mine := tunes.filter(func(t: Dictionary) -> bool: return SkillsData.meant(t.spell as String, raw as Dictionary))
		var s := SkillsData.whole(raw as Dictionary) if mine.any(func(t: Dictionary) -> bool: return t.get("all", false)) else SkillsData.with_rune(raw as Dictionary, SkillsData.rune_of(raw.id as String, gems))
		mine = tunes.filter(func(t: Dictionary) -> bool: return SkillsData.meant(t.spell as String, s))      # (an enhancement may make another beast's of it)
		tune(s, mine)
		if mine.any(func(t: Dictionary) -> bool: return t.get("stand", false)): s["kind"] = HelpersData.STANDS.get(s.kind, s.kind)
		var mark := SkillsData.rune_of(raw.id as String, gems)
		var by: Array = [mark] + (range(SkillsData.RUNES) if mine.any(func(t: Dictionary) -> bool: return t.get("all", false)) else [])      # the picked one first: only two are shown on him
		var shown: Array[String] = []      # what can be seen of its enhancement (RuneFx)
		for k in by:
			if k < 0 or k >= (raw.runes as Array).size(): continue
			for q in RuneFx.signs(raw as Dictionary, raw.runes[k] as Dictionary): if not shown.has(q): shown.append(q)
		if not shown.is_empty(): s["signs"] = shown
		if mark >= 0 and s.col == raw.col: s["col"] = raw.runes[mark].get("col", RuneFx.hue(raw as Dictionary, RuneFx.signs(raw as Dictionary, raw.runes[mark] as Dictionary)))
		_made[s.id] = s
	_made2 = hash([_made, Twin._k])
	var all := {}      # what lies on the bar and has an aura lends it all the time
	_aura = {}
	var lies: Array[String] = bar + ([SkillsData.DASH.get(player.weapons.cls, "")] as Array[String])
	for id in lies:
		var a: Dictionary = made(id).get("aura", {})
		if not a.is_empty(): _aura = made(id)
		for k in a: all[k] = (all.get(k, 0.0) as float) + (a[k] as float)
	player.mods.set_layer("aura", all)
	var bodies: Array = []
	for id in lies:
		var s := made(id)
		if s.has("turns"): bodies.append(ClassData.FORMS[s.turns].body)
		if s.get("shape", "") == "ride": bodies.append("horse")
		if s.has("kind"): for k in s.get("kinds", [s.kind]): bodies.append(HelpersData.ALLIES[k].get("model", k))
	if player.weapons.cls == "monk": bodies.append_array(["bell", "tiger", "turtle", "dragon", "wind", "fist", "palm", "lotus"].map(func(q: String) -> String: return "p_" + q))      # the carved things his spells call up
	Puppets.soon(bodies)

## All that items and sets change about a spell, whatever order they are worn in: first what they add, then what they multiply (twice as many is
## twice all of them), then what they make of it. add and times change only what the spell has; one sway comes to another.
static func tune(s: Dictionary, ts: Array) -> void:
	s["worth"] = 1.0      # how much stronger they make it, and all it brings along
	for t in ts:
		for k in t.get("add", {}):
			var at := _where(s, k as String)
			if s.has(at): s[at] = s[at] + t.add[k]
			elif s.has("close") and k == "n" and s.get("leaves", {}).has("n"):
				s["leaves"] = (s.leaves as Dictionary).duplicate()
				s.leaves["n"] = s.leaves.n + t.add[k]
	for t in ts:
		for k in ["mult", "worth"]: s[k] = (s.get(k, 0.0) as float) * (t.get("mult", 1.0) as float)
		for k in t.get("times", {}):
			var at := _where(s, k as String)
			if s.has(at):
				var v: float = (s[at] as float) * (t.times[k] as float)
				s[at] = roundi(v) if s[at] is int and k == "n" else v
	for t in ts:
		var own: String = s.get("sway", "")
		s.merge(t.get("set", {}) as Dictionary, true)
		if own != "" and not own.contains(s.sway as String): s["sway"] = own + " " + (s.sway as String)

## What an item changes about a spell that flies, where it is struck with a chain.
static func _where(s: Dictionary, k: String) -> String:
	if not s.has("close") or s.has(k) or k == "n" and s.get("leaves", {}).has("n"): return k
	return CloseData.INSTEAD.get(k, k)

## Everything in the air ends: a new floor (then he goes on, and what will refuse his death goes with him), a new weapon, death.
func clear(on: bool = false) -> void:
	_soon.clear()
	_seven = {}
	eye = Vector2.INF
	stop_whirl()
	_orbits.clear()
	for f in belt(): (f as Node).queue_free()
	_walled()
	_next = 0.0
	_gratis.clear()
	_flip_t = 0.0
	_hide_t = 0.0
	_beast_hold = 0.0
	if not on: _end_vow()
	hop = 0.0
	_leap_t = 0.0
	for id in _cries.keys(): _end_cry(id as String)
	for id in _bands.keys(): _end_band(id as String)
	change("")

## Stunned: his turning stops, and he is off his horse.
func stop_whirl() -> void:
	_whirl = {}
	_strafe = {}
	_ray = {}
	_dismount()

func _end_cry(id: String) -> void:
	_cries.erase(id)
	player.mods.set_layer("cry_" + id, {})
	player.apply_mods()

func _end_band(id: String) -> void:
	_bands.erase(id)
	player.mods.set_layer("band_" + id, {})
	player.apply_mods()

## How dark what lies about him makes him.
func shade() -> Color:
	for id in _cries:
		match _cries[id][0].get("look", "") as String:
			"cloak": return Color(0.42, 0.42, 0.62)
			"wings": return Color(0.72, 0.46, 0.46)
			"dark": return Color(0.3, 0.3, 0.42)
	return Color.WHITE

## The spell on place i of the bar (SkillsData.BAR: his dash, on Space), and any of the twelve by its id.
func def(i: int) -> Dictionary:
	if i == SkillsData.BAR: return made(SkillsData.DASH.get(player.weapons.cls, ""))
	return _made.get(bar[i], {}) as Dictionary if i < bar.size() else {}

func made(id: String) -> Dictionary:
	return _made.get(id, {}) as Dictionary

func cooldown(i: int) -> float:
	return (def(i).cd as float) * (1.0 if def(i).get("fixed", false) else (1.0 - player.mods.total("special_cd")) * player.boons.worth("insight")) * (1.0 - player.mods.total("dash_cd") if i == SkillsData.BAR else 1.0)

## How many casts of it can wait.
func most(i: int) -> int:
	return (def(i).get("charges", 1) as int) + (int(player.mods.total("dash_charges")) if i == SkillsData.BAR else 0)

## How often it can be cast now: each cast adds one cooldown to what is left, and one of n may already be there again.
func charges(i: int) -> int:
	var s := def(i)
	return maxi(1 if _gratis.has(s.id) else 0, most(i) - ceili((cd.get(s.id, 0.0) as float) / maxf(cooldown(i), 0.01) - 0.001))

## Seconds off the cooldown of a spell, a tag's spells or ("*") all.
## but: the spell that did it, which must not bring itself back.
func cool(who: String, sec: float, but: String = "") -> void:
	for id in _made:
		if id != but and SkillsData.meant(who, _made[id] as Dictionary) and not _made[id].get("fixed", false):
			cd[id] = maxf((cd.get(id, 0.0) as float) - sec, 0.0)

func cost(i: int) -> float:
	return 0.0 if _gratis.has(def(i).id) else (def(i).cost as float) * (1.0 - player.mods.total("cost_red"))

## "" when slot i can be cast now, else what is missing.
func missing(i: int) -> String:
	var s := def(i)
	if s.is_empty():
		return "empty"
	if charges(i) < 1 or _vow.get("id", "") == s.id:      # what he has sworn need not be sworn again
		return "cooldown"
	if player.weapons.power < cost(i) and i != SkillsData.BAR:      # the dash takes what there is, and strikes as much weaker: he can always get away
		return "power"
	return ""

func cast(i: int, aim: Vector2) -> bool:
	if player.health.is_dead() or player.stun_t > 0.0 or player.flying() or missing(i) != "":
		return false
	var s := def(i)
	if player.root_t > 0.0 and s.shape in ["leap", "rush", "blink", "strikes", "flip", "ride"]:
		return false
	if i == SkillsData.BAR and player.mods.total("dash_dist") > 0.0:
		s = s.duplicate()
		var far := "dur" if s.shape == "ride" else "dist"
		s[far] = (s[far] as float) * (1.0 + player.mods.total("dash_dist"))
	var w := player.weapons
	paid = minf(cost(i), w.power)
	if paid < cost(i):      # a dash out of an empty orb carries him as far, but strikes only as hard as what was paid for it
		s = s.duplicate()
		for k in ["mult", "worth"]: s[k] = (s[k] as float) * paid / cost(i)
	w.power -= paid
	if not _gratis.erase(s.id): cd[s.id] = (cd.get(s.id, 0.0) as float) + cooldown(i)
	var d := aim.normalized() if aim.length() > 2.0 else player.facing
	player.facing = d
	_dismount()
	if s.has("turns") and (_beast_hold <= 0.0 or s.has("turns_s")) and (i != SkillsData.BAR or form == ""):      # (his dash leaves him the beast he is)      # he strikes it as the beast, and stays one (the great bear strikes everything as the bear)
		change(s.turns as String)
		_beast_hold = maxf(_beast_hold, s.get("turns_s", 0.0) as float)
	elif form != "" and _beast_hold <= 0.0 and s.tag in ["strike", "power"]: change("")      # nature's magic is done with a man's hands
	if s.has("gain"): w.power = minf(w.power + (s.gain as float) * (1.0 + player.mods.total("power_gain")) * w.power_share, WeaponController.POWER_MAX)
	if s.has("cools"):
		for id in cd:
			if id != s.id and not made(id).get("fixed", false): cd[id] = maxf((cd[id] as float) - (s.cools as float), 0.0)
	if s.has("next"): _next = s.next
	elif _next > 0.0 and (s.get("mult", 0.0) as float) > 0.0:      # the one that was made ready for
		s = s.duplicate()
		for k in ["mult", "worth"]: s[k] = (s[k] as float) * (1.0 + _next)
		_next = 0.0
	if s.id == SEVEN:      # it looks the same whatever he has learned or wears
		s = s.duplicate()
		s.col = SkillsData.HOLY
		s.erase("signs")
	var much := player.legend.spend(s)      # what was saved up for it goes into it
	if much > 1.0:
		s = s.duplicate()
		for k in ["mult", "worth"]: s[k] = (s[k] as float) * much
	player.weapons.show_move("paw_l" if s.move == "paw" and _paw > 0.0 else s.move as String, (s.dur as float) if s.shape in ["whirl", "strafe", "ray"] else (LONG.get(s.move, 0.4) as float), s.shape as String)
	var sp := Fx.solid(player.get_parent())
	var heard := loud(s)
	if sp != null and s.id != SEVEN: sp.cast(player.global_position, d, 44.0, s.col as Color, "storm" if s.id == SEVEN else s.get("el", "") as String, 2.0 if s.tag == "great" else 1.0)
	play(s, d, aim)
	if s.has("gift"):      # and for a while afterwards he has this
		_cries["gift_" + (s.id as String)] = [s, s.gift_s as float]
		player.mods.set_layer("cry_gift_" + (s.id as String), s.gift as Dictionary)
	if s.has("grace"): player.health.grace(s.grace as float)
	if sp != null and s.has("signs"):
		var key: String = "gift_" + (s.id as String) if s.has("gift") else s.id as String
		RuneFx.cast(sp, player, s, (func() -> bool: return _cries.has(key)) if _cries.has(key) else Callable(), _signs)
	Spells.unsay(heard)
	Sfx.play("special_" + player.weapons.weapon_id)
	cast_done.emit(s)
	return true

const LONG: Dictionary = {"breath": 0.8, "pray": 1.0, "lotus": 1.0}      ## moves that take their time (seconds)
const HIS: Array[String] = ["leap", "rush", "blink", "strikes", "cry", "hunt", "smoke", "flip", "ride", "vow"]      ## shapes that move or change him: nobody can do them for him
## How loud a spell of his is (Spells.say): the first is all there, and the more often he casts the same the fainter grow its light and smoke; another player's hero is
## softer still. What he does once in a while, and the Seven Sides, are always all there.
const SPAM := 0.42
const OTHERS := 0.36
var _heat: Dictionary = {}      ## spell -> [how hot, when that was]
func loud(s: Dictionary, now: bool = false) -> Array:
	var id := s.get("id", "") as String
	var q: Array = _heat.get(id, [0.0, _t])
	var hot := maxf((q[0] as float) - (_t - (q[1] as float)) * 0.45, 0.0)
	if now:
		_heat[id] = [minf(hot + (0.12 if s.has("proc") else 0.3), 1.0), _t]
	var often: bool = s.get("tag", "strike") == "strike" or s.has("proc")
	var v := lerpf(1.0, SPAM, hot) if often and id != SEVEN else 1.0
	return Spells.say(v if player.lead else v * OTHERS, not player.lead)

## A spell goes off once more for nothing (an item's gift). It tells nobody, so it cannot ask for another.
func again(id: String) -> void:
	var s := made(id)
	if s.is_empty(): return
	if s.shape in HIS:
		cool(id, 99.0)   # what moves or changes him is simply ready again
		return
	_later(0.18, func() -> void: free_cast(id, 1.0))

## A spell of his, whether on the bar or not, goes off for nothing: at his place, or where the nearest foe stands.
func free_cast(id: String, share: float) -> void:
	var s := made(id)
	if s.is_empty() or s.shape in HIS: return
	var foe := player.weapons._nearest_target(620.0)
	var me := player.global_position
	var d := (foe.global_position - me).normalized() if foe != null else player.facing
	var p := _stand_in(s, share)
	proc(p, (foe.global_position if foe != null else me + d * 160.0) if p.shape in ["field", "rain", "sentry"] and not s.get("round", false) else me, d)

## Someone else does what he has just done: every one of his watchers ("sentry") or helpers ("ally").
func mimic(s: Dictionary, who: String, share: float) -> void:
	if s.shape in HIS: return
	var them: Array = player.helpers.allies if who == "ally" else towers()
	for i in them.size():
		var which: int = (them[i] as Node2D).get_instance_id()
		_later(0.1 + 0.05 * i, func() -> void:
			var o := instance_from_id(which) as Node2D
			if o == null: return
			var foe: Node2D = null
			var bd := 560.0
			for t in player.weapons._targets():
				var q := t.global_position.distance_to(o.global_position)
				if q < bd:
					bd = q
					foe = t
			if foe == null: return
			var p := _stand_in(s, share)
			p["coef"] = 0.0
			if who == "sentry" and p.shape == "volley" and (p.n as int) > 6:      # seven turrets with every arrow would be hundreds in the air: a third of them, each worth more
				p["n"] = ceili((p.n as int) / 3.0)
				p["mult"] = (p.mult as float) * 1.4
			proc(p, foe.global_position if p.shape in ["field", "rain"] else o.global_position, (foe.global_position - o.global_position).normalized()))

## A spell as it is when it goes off without him: what is bound to his own body becomes one stroke of the same worth.
func _stand_in(s: Dictionary, share: float) -> Dictionary:
	var p := s.duplicate()
	p["mult"] = (s.get("mult", 0.0) as float) * share
	p.erase("round")
	match s.shape as String:
		"whirl": p.merge({"shape": "nova", "mult": (p.mult as float) * (s.dur as float) / (s.tick as float) * 0.6}, true)
		"strafe": p.merge({"shape": "volley", "n": 5, "spread": 20.0, "speed": 1000.0}, true)
		"orbit": p.merge({"shape": "nova", "mult": (p.mult as float) * 3.0}, true)
	return p

## Any shape, from the hero or (procs) from "at".
func play(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	var heard := loud(s, true)
	_play(s, d, aim)
	Spells.unsay(heard)

func _play(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	match s.shape as String:
		"whirl": _whirl_start(s)
		"wave": _wave(s, d)
		"volley": _volley(s, d)
		"leap": _leap(s, d, aim)
		"rush": _rush(s, d)
		"blink": _blink(s, d, aim)
		"nova": _nova(s)
		"cone": _cone(s, d)
		"pull": _pull(s)
		"smoke": _smoke(s)
		"chain": _chain(s, d, aim)
		"orbit": _orbit_start(s)
		"cry": _cry_start(s)
		"spiral": _spiral(s, d)
		"strikes": _strikes(s, aim)
		"hunt": _hunt(s)
		"field", "rain", "sentry", "ring": _ground(s, d, aim)
		"orb": _orb(s, d)
		"bomb": _bomb(s, d, aim)
		"strafe": _strafe_start(s)
		"ray": _ray_start(s, d)
		"flip": _flip(s, d)
		"ride": _ride_start(s)
		"vow": _swear(s)
	_sub(s, "also", _from(s), d)

## What a spell brings along ("also") or leaves where it ends ("leaves"): another shape, as much stronger as he has made the spell itself.
## but: whom it has already struck.
func _sub(s: Dictionary, what: String, at: Vector2, d: Vector2, but: Node2D = null) -> void:
	if not s.has(what): return
	var o := {"at": at}
	if but != null: o["but"] = but
	for k in ["id", "tag", "el", "col", "coef", "sway", "worth", "proc", "heavy", "hold", "venom"]:
		if s.has(k): o[k] = s[k]
	o.merge(s[what] as Dictionary, true)
	o["mult"] = (s[what].mult as float) * (s.get("worth", 1.0) as float)
	play(o, d, Vector2.ZERO)

## Set off by an item or a set, at a place: no cost, no movement, and nothing it hits sets off anything more.
func proc(s: Dictionary, at: Vector2, d: Vector2 = Vector2.RIGHT) -> void:
	var p := s.duplicate()
	p["proc"] = true
	p["at"] = at
	play(p, d, at - player.global_position)

func _from(s: Dictionary) -> Vector2:
	return s.at if s.has("at") else player.global_position

## He fights as he walks: nothing plants him.
func whirling() -> bool:
	return not _whirl.is_empty() or not _strafe.is_empty() or not _ray.is_empty() or not _ride.is_empty()

# --- hitting -------------------------------------------------------------------------------------------------------
func damage(s: Dictionary) -> float:
	var great: float = player.mods.total("special_dmg") if s.get("tag", "") in ["power", "great"] else 0.0
	var sung: float = player.legend.blows * (1.0 + player.mods.total("plain_dmg")) if s.get("voiced", false) else 1.0      # chord and riff are his basic attacks gone on
	return player.weapons.second() * (s.get("mult", 0.0) as float) * sung * player.legend.lift(s) * (1.0 + (0.0 if s.has("proc") and not s.get("voiced", false) else player.mods.total("skill_dmg") + great))

func hit(t: Node2D, s: Dictionary, from: Vector2, share: float = 1.0) -> bool:
	var ok := player.weapons.hit_with(t, damage(s) * share, from, "proc" if s.has("proc") else (s.get("id", "spell") as String), s.get("coef", 1.0) as float, s.get("heavy", false) as bool, s.get("el", "") as String)
	if ok:
		var sp := Fx.solid(player.get_parent())
		if sp != null: sp.star(t.global_position, 34.0, 52.0 if s.get("heavy", false) else 36.0, s.get("col", Color.WHITE) as Color, 0.2)
		if sp != null and s.has("signs"): RuneFx.struck(sp, player, t, s)
		sway(t, s)
		if not s.has("proc"):
			_splash(t, s)
			if s.has("frees") and not _gratis.has(s.frees):
				_gratis[s.frees] = true
				Fx.ring(player.get_parent(), player.global_position, 46.0, s.col as Color, 0.25)
	return ok

var _paw: float = 1.0      ## with which paw he struck last
var _signs: Dictionary = {}      ## what an enhancement has laid about him (RuneFx): its sign -> the thing itself
var _splash_t: float = 0.0
## Under the thunder's boost every spell leaps on from whom it strikes to those beside.
func _splash(t: Node2D, s: Dictionary) -> void:
	var much := player.mods.total("splash")
	if much <= 0.0 or _t < _splash_t: return
	_splash_t = _t + 0.1
	var at := t.global_position
	var worth := maxf(s.get("mult", 0.0) as float, 0.5) * much
	var near := player.weapons._targets().filter(func(o: Node2D) -> bool: return o != t and o.global_position.distance_to(at) < (SpellWords.SAME.beside as float))
	for o in near.slice(0, SpellWords.SAME.beside_n as int):
		if Fx.solid(player.get_parent()) != null: Spells.now.beam(at, 40.0, o.global_position, 40.0, 5.0, SkillsData.EL_COL.storm, 0.18, 26.0)
		hit(o, {"mult": worth, "el": "storm", "proc": true, "coef": 0.0}, at)

func sway(t: Node2D, s: Dictionary) -> void:
	for how in (s.get("sway", "") as String).split(" ", false): _sway(t, how, s)

func _sway(t: Node2D, how: String, s: Dictionary) -> void:
	var e := t as Enemy
	if e == null or e.health.is_dead() or player.far:
		return
	var v: float = (SWAY[how] as float) * (s.get("hold" if how in ["stun", "chill"] else "venom" if how in ["poison", "plague"] else "", 1.0) as float)
	var sec := player.weapons.second()
	match how:
		"burn": e.ignite(sec * v * player.legend.swell("fire"), SpellWords.SAME.burn_s)
		"poison": e.add_status("poison", sec * v * player.legend.swell("shadow"), SpellWords.SAME.poison_s)
		"plague":
			e.add_status("poison", sec * v * player.legend.swell("shadow"), SpellWords.SAME.poison_s)
			e.add_status("plague", 0.0, 4.0)
		"doom": e.add_status("doom", 0.0, SpellWords.SAME.doom_s)
		"stun": e.stun(v)
		"chill": e.chill(v)
		"weak":
			e.add_status("weak", SpellWords.SAME.takes, v)      # it strikes with a third less (Enemy._dmg), and takes a fifth more
		"brand":      # whatever strikes him next strikes harder; the rest is the enhancement's (_on_landed, _on_killed)
			e.add_status("mark", SpellWords.SAME.mark, v)
			var marks := (s.get("brand", "") as String).split(" ", false)
			if not marks.is_empty() or not e.has_meta("brand"): e.set_meta("brand", s)      # whose mark it is, foe by foe
			for b in marks: e.add_status("brand_" + b, 0.0, v)
			if marks.has("weak"): e.add_status("weak", 0.0, v)
	if how in ["weak", "brand"] and Fx.solid(player.get_parent()) != null: Spells.now.brand(e, "mark" if how == "brand" else "weak", s.get("col", Color.WHITE) as Color)

## A blow of his has landed: the beast stays, what answers his blows goes off, a marked foe is struck again.
func _on_landed(t: Node2D, _amount: float, _crit: bool) -> void:
	_beast_t = BEAST_S
	if _t >= _answer_t:
		for id in _cries:
			var a: Dictionary = _cries[id][0]
			if a.has("answer") and not (id as String).begins_with("gift_"):
				_answer_t = _t + (a.answer.rest as float)
				_later(0.02, _fire.bind(a, "answer", t.global_position))
	var e := t as Enemy
	if e == null: return
	if e.status.has("brand_feed"):
		player.weapons.power = minf(player.weapons.power + SpellWords.FEED[1] * player.weapons.coef, WeaponController.POWER_MAX)
		player.health.win(player.health.max_health * SpellWords.FEED[0] * player.weapons.coef)
	if e.status.has("brand_burst"):
		e.status.brand_burst[0] = (e.status.brand_burst[0] as float) + player.weapons.coef
		if (e.status.brand_burst[0] as float) >= (SpellWords.SAME.burst_n as int): _burst(e)

## legend.blast: how much harder his marks burst, how far, and to how many of the nearest they pass on.
func _burst(e: Enemy) -> void:
	for k in ["brand_burst", "mark"]: e.status.erase(k)
	var at := e.global_position
	var s: Dictionary = e.get_meta("brand", {})
	var how := player.legend.blast
	var who := e.get_instance_id()      # he may be gone by then
	_later(0.03, func() -> void:
		_boom(at, (SpellWords.SAME.burst_r as float) * (how.r as float), SkillsData.FIRE, false, "fire")
		area(at, (SpellWords.SAME.burst_r as float) * (how.r as float), {"mult": (SpellWords.SAME.burst as float) * (s.get("worth", 1.0) as float) * (how.mult as float), "sway": "burn", "id": "burst", "el": "fire", "coef": 0.0, "heavy": true}, 160.0)
		if int(how.pass_on) > 0: _pass_on(s, instance_from_id(who) as Enemy, at, int(how.pass_on), 320.0))

## A mark goes from one foe to the n nearest that do not bear it.
func _pass_on(s: Dictionary, from: Enemy, at: Vector2, n: int, far: float) -> void:
	var near := player.weapons._targets().filter(func(o: Node2D) -> bool: return o != from and o is Enemy and not (o as Enemy).health.is_dead() and not (o as Enemy).status.has("brand_burst") and o.global_position.distance_to(at) < far)
	near.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	for o in near.slice(0, n):
		sway(o, {"sway": "brand", "brand": s.get("brand", ""), "id": s.get("id", ""), "worth": s.get("worth", 1.0), "col": s.get("col", SkillsData.FIRE)})
		if Fx.solid(player.get_parent()) != null: Spells.now.beam(at, 40.0, o.global_position, 40.0, 5.0, s.get("col", SkillsData.FIRE) as Color, 0.25, 12.0)

## Every mark that can burst does, on this foe or (null) on everyone he can see. Those marked by it are not of this moment.
func pop(who: Node2D = null) -> void:
	var them := player.weapons._targets().filter(func(t: Node2D) -> bool: return t is Enemy and (t as Enemy).status.has("brand_burst") and (who == null or t == who) and t.global_position.distance_to(player.global_position) < 900.0)
	for t in them: _burst(t as Enemy)

## A Bursting Wound bursts when its bearer dies; a plague passes to those nearby.
func _on_killed(t: Node2D, _src: String) -> void:
	var e := t as Enemy
	if e == null:
		return
	var at := e.global_position
	if e.status.has("doom"):
		_later(0.06, func() -> void:
			_boom(at, DOOM_R, SkillsData.BLOOD)
			area(at, DOOM_R, {"mult": SWAY.doom, "sway": "doom", "id": "wound", "el": "fire", "coef": 0.2}))
	if e.status.has("brand_burst"): _burst(e)
	if e.status.has("brand_spread"): _pass_on(e.get_meta("brand", {}) as Dictionary, e, at, SpellWords.SAME.pass_n, 260.0)
	if e.status.has("plague"):
		for o in player.weapons._targets():
			if o != t and o is Enemy and o.global_position.distance_to(at) < 170.0:
				sway(o, {"sway": "plague"})

## What a spell upon him sends out by itself (its "answer", its "salvo") towards a place. It sets nothing further off.
func _fire(s: Dictionary, what: String, at: Vector2) -> void:
	var o := s.duplicate()
	o["proc"] = true
	var me := player.global_position
	_sub(o, what, me, (at - me).normalized() if at.distance_to(me) > 4.0 else player.facing)

func area(at: Vector2, r: float, s: Dictionary, kb: float = 0.0) -> int:
	var n := 0
	for t in player.weapons._targets():
		if WeaponController.gap(t, at) <= r and hit(t, s, at):
			n += 1
			if kb > 0.0 and t.has_method("knockback"):
				player.shove(t, (t.global_position - at).normalized() * kb)
	return n

func _later(sec: float, cb: Callable) -> void:
	_soon.append([sec, cb])

func _room() -> Room:
	return player.get_parent() as Room

## The farthest point along d that can be walked to in a straight line.
func _reach(d: Vector2, dist: float) -> Vector2:
	var from := player.global_position
	var rm := _room()
	var to := from + d * dist
	var map := player.get_parent().get("map") as RiftMap      # a rift's, or the town's
	if map == null: return to
	while dist > 10.0 and (not map.clear_line(from, from + d * dist) or rm != null and rm.stops_shot(from + d * dist)):
		dist -= 15.0
	return from + d * maxf(dist - 8.0, 0.0)

# --- shapes --------------------------------------------------------------------------------------------------------
func _whirl_start(s: Dictionary) -> void:
	_whirl = s
	_whirl_t = s.dur as float
	_tick = 0.0

func _wave(s: Dictionary, d: Vector2) -> void:
	for i in range(1, s.get("times", 1) as int): _later(0.22 * i, _wave_once.bind(s, d))
	_wave_once(s, d)

func _wave_once(s: Dictionary, d: Vector2) -> void:
	var n: int = s.get("n", 1)
	var all := {}      # once: one of them is enough for each foe
	for i in n:
		var w := d.rotated(deg_to_rad((s.get("spread", 0.0) as float) * (float(i) / maxi(n - 1, 1) - 0.5))) if n > 1 else d
		var o := _from(s)
		var p := Projectile.spawn(player.get_parent(), o + w * 30.0, w * (s.speed as float), 0.0, s.col as Color, false, 999,
			func(t: Node2D, _a: float) -> void:
				if hit(t, s, o) and s.has("kb") and t is Enemy and not t is Boss: player.shove((t as Enemy), w * (s.kb as float)))      # carried off with it, or (less than nothing) dragged back
		p.radius = (s.w as float) * 0.5
		p.wave = s.w as float
		if s.get("once", false): p._hit_ids = all
		p.look = s.get("look", "crest")
		p.life = (s.len as float) / (s.speed as float)
	if not s.has("proc"): Fx.shake(player, 5.0, 0.18)

func _volley(s: Dictionary, d: Vector2) -> void:
	var n: int = s.n
	var spread := deg_to_rad(s.spread as float)
	var all := {}      # once: whoever one of them has struck, the others pass by
	for i in n:
		var a := TAU * i / n if (s.spread as float) >= 360.0 else lerpf(-spread * 0.5, spread * 0.5, float(i) / maxi(n - 1, 1))
		var p := Projectile.spawn(player.get_parent(), _from(s) + d.rotated(a) * 18.0, d.rotated(a) * (s.speed as float), 0.0, s.col as Color, false, s.pierce as int,
			func(t: Node2D, _a: float) -> void:
				if not hit(t, s, player.global_position): return
				if s.has("shards"): _shatter(s, t, d.rotated(a))
				_sub(s, "leaves", t.global_position, d.rotated(a), t))
		p.lift = 40.0
		p.size = s.get("size", 1.0)
		p.radius *= p.size
		p.life = s.get("life", 0.9)
		p.back = s.get("back", false)
		if s.get("once", false): p._hit_ids = all
		p.seek = s.get("seek", 0.0)
		p.nth = i if spread < TAU - 0.01 else 0      # sent to every side, each takes who is nearest its way
		p.look = s.get("look", "arrow" if player.weapons.cls == "hunter" else "orb")
	if not s.has("proc"): Fx.shake(player, 4.0, 0.15)

## It breaks on whom it struck, and the pieces fly on through those behind.
func _shatter(s: Dictionary, t: Node2D, d: Vector2) -> void:
	var n: int = s.shards
	var bit := s.duplicate()
	bit.erase("shards")
	bit["mult"] = (s.mult as float) * 0.45
	bit["coef"] = 0.2
	var from := t.global_position
	if Fx.solid(player.get_parent()) != null: Spells.now.icebreak(from, 40.0, s.col as Color)
	for i in n:
		var w := d.rotated(deg_to_rad(76.0) * (float(i) / maxi(n - 1, 1) - 0.5))
		var p := Projectile.spawn(player.get_parent(), from + w * 14.0, w * (s.speed as float) * 0.9, 0.0, s.col as Color, false, 2, func(o: Node2D, _a: float) -> void: hit(o, bit, from))
		p.lift = 30.0
		p.life = 0.34
		p.look = "shard"
		p.spare(t)

func _leap(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	var to := _reach(d, minf(s.dist as float, maxf(aim.length(), 60.0)))
	_leap_d = s.get("air", 0.34)
	_leap_t = _leap_d
	_leap_high = 74.0
	if s.get("look", "") == "sword" and Fx.solid(player.get_parent()) != null:      # out of sight, and down with it
		_leap_high = 520.0
		Spells.now.pillar(player.global_position, 38.0, s.col as Color, 0.5)
		OathFx.sword(Spells.now, to, s.r as float, s.col as Color, _leap_d)
	player.fling(to - player.global_position, _leap_d)
	if s.get("look", "") == "meteor" and Fx.solid(player.get_parent()) != null:      # he burns all the way
		for i in 7: _later(_leap_d * i / 7.0, func() -> void: Spells.now.fire(player.global_position, 40.0 + 70.0 * sin(PI * i / 7.0), 12, 34.0, s.col as Color, 0.45))
	_later(_leap_d + 0.01, func() -> void:
		var at := player.global_position
		hop = 0.0
		if s.get("look", "") == "meteor" and Fx.solid(player.get_parent()) != null:
			Spells.now.impact(at, s.r as float, s.col as Color, false, "fire")
			Spells.now.cracks(at, (s.r as float) * 0.8, s.col as Color)
			Fx.shake(player, 9.0, 0.25)
		else: _boom(at, s.r as float, s.col as Color)
		player.health.heal(player.health.max_health * (s.get("heal", 0.0) as float))
		area(at, s.r as float, s, 160.0)
		_sub(s, "leaves", at, d))

func _rush(s: Dictionary, d: Vector2) -> void:
	var from := player.global_position
	var far: float = s.dist
	var hooked: bool = s.get("look", "") == "hook"
	if hooked:      # to the first he hits with it, and no farther
		for t in player.weapons._targets():
			var rel := WeaponController.center_of(t) - from
			if rel.dot(d) > 0.0 and absf(rel.cross(d)) < (s.w as float) * 0.5 + player.weapons._radius_of(t): far = minf(far, maxf(rel.dot(d) - player.weapons._radius_of(t) - 22.0, 30.0))
	var to := _reach(d, far)
	if hooked and Fx.solid(player.get_parent()) != null: ChainFx.hook(Spells.now, player, to + d * 26.0, s.col as Color)
	player.fling(to - from, 0.16)
	_later(0.12, func() -> void:
		var l := from.distance_to(to) + 40.0
		var sp := Fx.solid(player.get_parent())
		if sp and s.get("look", "") == "stampede": BearFx.stampede(sp, from, d, l, s.w as float, s.col as Color)
		elif sp and s.get("look", "") in ["kick", "air", "hook"]: sp.rush_of_air(from, d, l, s.w as float, s.col as Color)
		elif sp:   # the blade's path through them: two long cuts, and the floor torn open under it
			for i in 5: sp.cracks(from + d * l * (i + 0.5) / 5.0, (s.w as float) * 0.62, s.col as Color, 1.3)
			sp.slash(from + d * l * 0.5, d, l * 0.55, 120.0, s.col as Color, 0.24, 1.0, 0.55, 30.0)
			sp.slash(from + d * l * 0.5, d, l * 0.55, 120.0, s.col as Color, 0.24, -1.0, -0.55, 30.0)
			sp.sparks(from + d * l * 0.6, 26.0, 26, l * 0.5, s.col as Color, d)
		else: Fx.beam(player.get_parent(), from, d, l, s.w as float, s.col as Color, 0.3)
		for t in player.weapons._targets():
			var rel := WeaponController.center_of(t) - from
			var r := player.weapons._radius_of(t)
			if rel.dot(d) > -r and rel.dot(d) < l + r and absf(rel.cross(d)) < (s.w as float) * 0.5 + r:
				hit(t, s, from)
				if s.has("haul") and t is Enemy and not t is Boss: _draw_in(t as Enemy, to + d * 70.0)
		for i in 4 if s.has("trail") else 0: _sub(s, "trail", from + d * l * (i + 0.5) / 4.0, d)
		if s.has("haul"): _later(0.3, _sub.bind(s, "leaves", to + d * 50.0, d))      # when they are there too
		else: _sub(s, "leaves", to, d)
		Fx.shake(player, 6.0, 0.2))

func _blink(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	var from := player.global_position
	var far: float = s.dist
	var to := _reach(d, minf(far, maxf(aim.length(), 60.0)))
	Fx.burst(player.get_parent(), from, s.col as Color, 14, 60.0)
	player.global_position = to
	Stage.jumped(player)
	player.velocity = Vector2.ZERO
	player.health.grace(0.25)
	if player.weapons.cls == "mage":      # his sign closes behind him
		if Fx.solid(player.get_parent()) != null: Spells.now.glyph(from, 62.0, SkillsData.ARCANE, 0.7)
	_boom(from if s.get("leave", false) else to, s.r as float, s.col as Color, false, s.get("el", ""))
	area(from if s.get("leave", false) else to, s.r as float, s)
	_sub(s, "leaves", from, d)

## All round him (or a place). wait: it comes a moment later. times: again and again. heal: a share of his life.
func _nova(s: Dictionary) -> void:
	var wait: float = s.get("wait", 0.0)
	for i in s.get("times", 1) as int:
		var go := func() -> void:
			var at := _from(s)
			if s.get("look", "") == "chains" and Fx.solid(player.get_parent()) != null: ChainFx.lash(Spells.now, at, player.facing, s.r as float, 360.0, s.col as Color, 0.36)
			elif s.get("look", "") == "slam" and Fx.solid(player.get_parent()) != null:
				BearFx.slam(Spells.now, at, s.r as float, s.col as Color, s.has("proc"))
				Fx.shake(player, 4.0 if s.has("proc") else 11.0, 0.24)
			elif s.get("look", "") == "chord" and Fx.solid(player.get_parent()) != null: OathFx.chord(Spells.now, at, s.r as float, s.col as Color)
			else: _boom(at, s.r as float, s.col as Color, s.has("proc"), s.get("el", ""))
			area(at, s.r as float, s, s.get("kb", 0.0) as float if not (s.has("proc") and player.legend.voiced) else 0.0)
			if i == 0: _sub(s, "leaves", at, player.facing)
			if s.has("heal") and not s.has("proc"): player.health.heal(player.health.max_health * (s.heal as float) / (s.get("times", 1) as int))
		if wait + 0.45 * i <= 0.0: go.call()
		else:
			if i == 0 and wait > 0.0:
				Fx.ring(player.get_parent(), _from(s), s.r as float, s.col as Color, maxf(wait, 0.15))
				if Fx.solid(player.get_parent()) != null:
					if s.get("look", "") == "charge": Spells.now.charge(_from(s), wait, s.col as Color)
					else: Spells.now.glyph(_from(s), s.r as float, (s.col as Color).darkened(0.5), wait + 0.2)
					for k in 0 if s.has("look") else 4: _later(wait * k / 4.0, func() -> void: Spells.now.sparks(_from(s), 12.0, 8, 40.0, s.col as Color, Vector2.ZERO, 0.3))
			_later(wait + 0.45 * i, go)

func _cone(s: Dictionary, d: Vector2) -> void:
	for i in s.get("times", 1) as int:      # a flurry: blow upon blow, wherever he has got to
		if i == 0: _cone_once(s, d)
		else: _later((s.get("gap", 0.05) as float) * i, _cone_once.bind(s, d))
	if s.has("step") and not s.has("proc"): player.lunge(d, s.step as float)      # he throws himself into it
	_sub(s, "leaves", _from(s) + d * (s.r as float) * 0.7, d)

func _cone_once(s: Dictionary, d: Vector2) -> void:
	var o := _from(s)
	if s.get("look", "") == "flame" and Fx.solid(player.get_parent()) != null:
		for i in 3: _later(0.07 * i, func() -> void: Spells.now.flame(o, d, s.r as float, s.arc as float, s.col as Color))
	elif s.get("look", "") == "fists" and Fx.solid(player.get_parent()) != null:
		Spells.now.fist(o, d.rotated(rng.randf_range(-0.5, 0.5) * deg_to_rad(s.arc as float) * 0.55), s.r as float, s.col as Color)
	elif s.get("look", "") == "touch" and Fx.solid(player.get_parent()) != null:
		for i in maxi(1, roundi((s.arc as float) / 90.0)): Spells.now.palm_print(o + d.rotated(TAU * i / maxi(1, roundi((s.arc as float) / 90.0)) if (s.arc as float) > 200.0 else 0.0) * (s.r as float) * 0.6, d, s.col as Color)
	elif s.get("look", "") == "claws":      # three gashes side by side
		for i in 3: Fx.slash(player.get_parent(), o + d.orthogonal() * (i - 1) * 17.0, d.rotated(rng.randf_range(-0.25, 0.25)), (s.r as float) * (0.82 + 0.09 * i), (s.arc as float) * 0.7, s.col as Color if i != 1 else Color.WHITE, 0.2)
	elif s.get("look", "") == "hammerfall" and Fx.solid(player.get_parent()) != null: OathFx.hammerfall(Spells.now, o, d, s.r as float, s.col as Color)
	elif s.get("look", "") == "bash" and Fx.solid(player.get_parent()) != null: OathFx.bash(Spells.now, o, d, s.r as float, s.col as Color)
	elif s.get("look", "") == "paw" and Fx.solid(player.get_parent()) != null:
		_paw = -_paw
		BearFx.paw(Spells.now, o, d, s.r as float, s.arc as float, s.col as Color, _paw)
		Fx.shake(player, 6.0, 0.16)
	elif s.get("look", "") == "flail" and Fx.solid(player.get_parent()) != null: OathFx.flail(Spells.now, o, d, s.r as float, s.arc as float, s.col as Color)
	elif s.get("look", "") == "glare" and Fx.solid(player.get_parent()) != null: OathFx.glare(Spells.now, o, d, s.r as float, s.arc as float, s.col as Color)
	elif s.get("look", "") == "chains" and Fx.solid(player.get_parent()) != null: ChainFx.lash(Spells.now, o, d, s.r as float, s.arc as float, s.col as Color, 0.3)
	elif s.get("look", "") == "icespear" and Fx.solid(player.get_parent()) != null: ChainFx.spear(Spells.now, o, d, s.r as float, s.arc as float, s.col as Color)
	elif s.get("look", "") == "thunderfist" and Fx.solid(player.get_parent()) != null:
		Spells.now.skybolt(o + d * (s.r as float) * 0.55, (s.r as float) * 0.5, s.col as Color)
		Spells.now.fist(o, d.rotated(rng.randf_range(-0.3, 0.3) if (s.get("times", 1) as int) > 1 else 0.0), s.r as float, s.col as Color, 1.3)
	elif s.get("look", "") == "kick" and Fx.solid(player.get_parent()) != null: Spells.now.sweep(o, d, s.r as float, s.arc as float, s.col as Color)
	else:
		Fx.slash(player.get_parent(), o, d, s.r as float, s.arc as float, s.col as Color, 0.22)
		Fx.slash(player.get_parent(), o, d.rotated(0.35), (s.r as float) * 0.8, s.arc as float, Color.WHITE, 0.14)
	var half := deg_to_rad(s.arc as float) * 0.5
	var n := 0
	for t in player.weapons._targets():
		if WeaponController.gap(t, o) <= (s.r as float) and (half >= PI or WeaponController.gap(t, o) < 10.0 or absf(d.angle_to(WeaponController.center_of(t) - o)) <= half + 0.2) and hit(t, s, o):
			n += 1
			var kb: float = s.get("kb", 0.0)
			if kb > 0.0 and t.has_method("knockback"): player.shove(t, (t.global_position - o).normalized() * kb)
			elif kb < 0.0 and t is Enemy and not t is Boss: _draw_in(t as Enemy, o)
	if n > 0: Fx.shake(player, 3.0, 0.1)

## The hammers that circle him now, the oldest first. Each keeps its place in the ring: when all are taken a cast makes the oldest anew where it flies.
var _belt: Array = []
static func belt_most(s: Dictionary) -> int: return roundi(mini(6 + 2 * (s.n as int), 20) * minf(50.0 / (s.size as float), 1.0))      # fewer of the great ones, or one sees nothing else
func belt() -> Array:
	_belt = _belt.filter(func(f: Variant) -> bool: return is_instance_valid(f) and not f.is_queued_for_deletion() and f.get_parent() == player.get_parent())
	return _belt

## Some of them ward him while they circle.
func _walled() -> void:
	var much := belt().reduce(func(a: float, f: SkillField) -> float: return a + (f.s.get("wall", 0.0) as float), 0.0) as float
	if not is_equal_approx(much, player.mods.layer("belt").get("guard", 0.0) as float): player.mods.set_layer("belt", {"guard": much} if much > 0.0 else {})

func _spiral(s: Dictionary, d: Vector2) -> void:
	if s.get("about", false):
		for i in s.n as int:
			var on := belt()
			while on.size() > belt_most(s): (on.pop_front() as Node).queue_free()
			if on.size() == belt_most(s):
				var old: SkillField = on.pop_front()
				on.append(old)
				old.renew(s)
				continue
			var had := on.map(func(f: SkillField) -> int: return f.place)
			var f := SkillField.lay(player.get_parent(), self, s, player.global_position)
			while had.has(f.place): f.place += 1
			on.append(f)
		_walled()
		return
	for i in s.n as int:
		var f := SkillField.lay(player.get_parent(), self, s, _from(s))
		f.turn = d.angle() + TAU * i / (s.n as int)

## Seven strikes from seven shadows: he is nowhere until the last, then stands beside the one it fell on.
## Each foe in reach once before any of them twice, he himself beside it.
func _strikes(s: Dictionary, aim: Vector2) -> void:
	if s.get("id", "") == SEVEN and not s.has("proc"): return _seven_sides(s, aim)
	var n: int = s.n
	var gap := 0.11
	var o := player.global_position
	var done: Array = []
	var stays: bool = s.get("free", false)      # it is done for him, and he goes on fighting
	var last := [o]
	if not stays:
		player.fling(Vector2.ZERO, gap * n + 0.05)
		player.health.grace(gap * n + 0.3)
	for i in n:
		_later(gap * i, func() -> void:
			var foes := player.weapons._targets().filter(func(t: Node2D) -> bool: return t is Enemy and not (t as Enemy).asleep and t.global_position.distance_to(o) < (s.r as float))
			var at := o + aim.limit_length(200.0)
			if not foes.is_empty():
				var fresh := foes.filter(func(t: Node2D) -> bool: return not done.has(t))
				if fresh.is_empty():
					done.clear()
					fresh = foes
				fresh.sort_custom(func(x: Node2D, y: Node2D) -> bool: return x.global_position.distance_squared_to(player.global_position) < y.global_position.distance_squared_to(player.global_position))
				var t := fresh[0] as Enemy
				done.append(t)
				at = t.global_position
				var side := -t.face_dir.normalized() * (t.hit_radius + 30.0) if t.face_dir != Vector2.ZERO else Vector2.RIGHT * 44.0
				if done.size() > 1 and foes.size() == 1: side = side.rotated(TAU * i / n)
				var was := player.global_position
				if not stays and (_room() == null or not _room().solid_at(at + side)):
					player.global_position = at + side
					Stage.jumped(player)
					player.facing = -side.normalized()
				if Fx.solid(player.get_parent()) != null: Spells.now.sparks(was, 40.0, 10, 60.0, s.col as Color, player.facing, 0.35)
				Fx.spray(player.get_parent(), at, player.facing, 9)
			if not stays: player.weapons.show_move(["flurry", "kick", "palm"][i % 3], gap * 1.6, "strikes")
			last[0] = at
			if Fx.solid(player.get_parent()) != null: Spells.now.gate(at, s.hit_r as float, s.col as Color)
			else: for k in 2: Fx.slash(player.get_parent(), player.global_position, player.facing.rotated(0.5 - k), 100.0, 110.0, s.col as Color, 0.2)
			Fx.shake(player, 5.0, 0.1)
			area(at, s.hit_r as float, s)
			if i == n - 1: _sub(s, "leaves", last[0] as Vector2, player.facing))

# --- Strike of Seven Sides ------------------------------------------------------------------------------------------
## Too quick to follow: he darts from one foe to the next, and for an eyeblink stands beside each of them in the blow itself, seven times, each time at another of its sides. What one
## sees of him is the blow and the golden image he leaves of it (the user, 1 January 2027: as in the game they know; before, he glided right through on seven beams of light). Whatever is learned or
## worn changes what it does (more blows, a last great one, stunned foes), never how it looks: more blows fall within the same seven flights.
const SEVEN := "seven_gates"
const SIDES := 7
const COME := 0.15           ## seconds till he is there
const PASS := 0.135          ## seconds for one flight through
const WIDE := 128.0          ## px from the middle to where he comes from
const NEAR := 50.0           ## and to where he stands as he strikes
const DART := 0.34           ## the part of it he is on his way: the blow falls as he arrives, and the rest of the time he stands in it
## how he flies through, one after the other: [clip, where it begins, where it is when he strikes, where it ends, how high he flies]
const FLIGHTS: Array = [["KickFly", 0.1, 0.1, 0.1, 24.0], ["Palm", 0.0, 0.1, 0.16, 6.0], ["KickTurn", 0.0, 0.11, 0.17, 10.0], ["Melee_Hook", 0.1, 0.34, 0.42, 6.0], ["Flurry", 0.0, 0.05, 0.11, 6.0], ["KickTurn", 0.02, 0.12, 0.18, 14.0], ["KickFly", 0.1, 0.1, 0.1, 30.0]]
var _seven: Dictionary = {}  ## while he does it: {s, t, i: which flight (-1: he comes), at: the middle, a, b: from where to where, way, was, first: the first side's angle, done, hit}
var eye := Vector2.INF       ## what the camera looks at meanwhile: he is too quick for it

func _seven_sides(s: Dictionary, aim: Vector2) -> void:
	var o := player.global_position
	var foes := _in_reach(o, s)
	var at := o + aim.limit_length(200.0)
	if not foes.is_empty():
		foes.sort_custom(func(x: Node2D, y: Node2D) -> bool: return x.global_position.distance_squared_to(o + aim) < y.global_position.distance_squared_to(o + aim))
		at = foes[0].global_position
	var way := (at - o).normalized() if at.distance_to(o) > 4.0 else player.facing
	_seven = {"s": s, "t": 0.0, "i": -1, "o": o, "at": at, "first": (-way).angle(), "done": [], "hit": false, "was": o, "way": way}
	_seven["a"] = _side(at, 0)
	eye = o
	player.fling(Vector2.ZERO, COME + PASS * SIDES + 0.1)
	player.health.grace(COME + PASS * SIDES + 0.3)
	var sp := Fx.solid(player.get_parent())
	if sp != null: sp.wake(o, _seven.a, SkillsData.HOLY)

func _in_reach(o: Vector2, s: Dictionary) -> Array:
	return player.weapons._targets().filter(func(t: Node2D) -> bool: return t is Enemy and not (t as Enemy).asleep and t.global_position.distance_to(o) < (s.r as float))

## Where he stands before flight i: every side comes once, three seventh parts of a turn apart, and never inside a rock.
func _side(at: Vector2, i: int, near: bool = false) -> Vector2:
	var d := Vector2.from_angle((_seven.first as float) + TAU * 3.0 * i / SIDES) * Vector2(1.0, 0.82)
	var map := player.get_parent().get("map") as RiftMap
	var r := NEAR if near else WIDE
	while map != null and r > 24.0 and not map.clear_line(at, at + d * r): r -= 12.0
	return at + d * r

func _next_flight() -> void:
	var i: int = _seven.i + 1
	_seven.i = i
	_seven.t = 0.0
	_seven.hit = false
	_seven.was = player.global_position
	var foes := _in_reach(_seven.o, _seven.s)      # whom he has not struck yet comes first, the nearest of them
	if not foes.is_empty():
		var fresh := foes.filter(func(t: Node2D) -> bool: return not (_seven.done as Array).has(t))
		if fresh.is_empty():
			(_seven.done as Array).clear()
			fresh = foes
		var here: Vector2 = _seven.at
		fresh.sort_custom(func(x: Node2D, y: Node2D) -> bool: return x.global_position.distance_squared_to(here) < y.global_position.distance_squared_to(here))
		(_seven.done as Array).append(fresh[0])
		_seven.at = fresh[0].global_position
	_seven.a = _side(_seven.at, i)
	_seven.b = _side(_seven.at, i, true)
	_seven.way = ((_seven.at as Vector2) - (_seven.a as Vector2)).normalized()
	var sp := Fx.solid(player.get_parent())
	if sp != null: sp.dart(_seven.was, _seven.b, SkillsData.HOLY)
	Sfx.play("dash")

func _seven_on(delta: float) -> void:
	var t: float = _seven.t + delta
	_seven.t = t
	eye = eye.lerp(_seven.at, 1.0 - exp(-9.0 * delta))
	if _seven.i < 0:
		player.global_position = (_seven.o as Vector2).lerp(_seven.a, smoothstep(0.0, 1.0, t / COME))
		if t >= COME: _next_flight()
		return
	var k := t / PASS
	if k < DART:      # in a bow round the outside, and in
		var q := k / DART
		player.global_position = (_seven.was as Vector2).lerp(_seven.a, q).lerp((_seven.a as Vector2).lerp(_seven.b, q), q)
	else: player.global_position = (_seven.b as Vector2) + (_seven.way as Vector2) * 9.0 * (1.0 - pow(1.0 - minf((k - DART) / (1.0 - DART), 1.0), 3.0))      # his weight goes on into it
	player.facing = _seven.way
	if not _seven.hit and k >= DART:
		_seven.hit = true
		_seven_hits()
	if k >= 1.0:
		if _seven.i < SIDES - 1: _next_flight()
		else: _seven_end()

## The blows that belong to this flight: one, or some of those an enhancement or an item adds.
func _seven_hits() -> void:
	var s: Dictionary = _seven.s
	var n: int = s.n
	var at: Vector2 = _seven.at
	for j in int((_seven.i + 1) * n / SIDES) - int(_seven.i * n / SIDES): area(at, s.hit_r as float, s)
	var f: Array = FLIGHTS[_seven.i]
	SideGhost.leave(player, _seven.b, [f[0], f[2], _seven.way, f[4]], 0.1)
	var sp := Fx.solid(player.get_parent())
	var way: Vector2 = _seven.way
	if sp != null:
		var on := at - way * 16.0
		sp.flash(on, 50.0, 24.0, SkillsData.HOLY.lightened(0.5), 0.09)
		sp.star(on, 50.0, 88.0, SkillsData.HOLY, 0.15)
		sp.sparks(on, 50.0, 14, 150.0, SkillsData.HOLY.lightened(0.3), way, 0.32)
		sp.smoke(_seven.b, 4.0, 3, 30.0, Color(0.5, 0.46, 0.4, 0.3), 0.45)
		if (f[0] as String).begins_with("Kick"): sp.slash(at - way * 44.0, way, 78.0, 150.0, SkillsData.HOLY, 0.13, 1.0 if _seven.i % 2 == 0 else -1.0, 0.25, 44.0)
	else: Fx.slash(player.get_parent(), at, way, 100.0, 110.0, SkillsData.HOLY, 0.2)
	Fx.spray(player.get_parent(), at, _seven.way, 9)
	Fx.shake(player, 5.0, 0.1)

func _seven_end() -> void:
	var s: Dictionary = _seven.s
	var at: Vector2 = _seven.at
	var way: Vector2 = _seven.way
	_seven = {}
	eye = Vector2.INF
	player.facing = -way      # he stands across from the first of the last flight, and looks back at them
	if s.has("leaves"):      # the last great blow: it falls, and looks as the end always looks
		var last := {"mult": (s.leaves.mult as float) * (s.get("worth", 1.0) as float), "id": SEVEN, "el": s.el, "col": s.col, "coef": s.get("coef", 1.0), "heavy": true}
		area(at, s.leaves.r as float, last, s.leaves.kb as float)
	var sp := Fx.solid(player.get_parent())
	if sp != null:
		sp.star(at, 46.0, 170.0, SkillsData.HOLY, 0.3)
		sp.ring(at, WIDE + 50.0, SkillsData.HOLY, 0.4)
		sp.sparks(at, 46.0, 34, 230.0, SkillsData.HOLY.lightened(0.3), Vector2.ZERO, 0.6)
	else: Fx.ring(player.get_parent(), at, WIDE + 50.0, SkillsData.HOLY, 0.4)
	Fx.shake(player, 9.0, 0.22)

## How he is drawn meanwhile: [clip, second of it, which way, how high].
func seven_pose() -> Array:
	if _seven.i < 0: return ["Dash", 0.1, _seven.way, 16.0]
	var f: Array = FLIGHTS[_seven.i]
	var k: float = clampf((_seven.t as float) / PASS, 0.0, 1.0)
	return [f[0], lerpf(f[1], f[2], k / DART) if k < DART else lerpf(f[2], f[3], (k - DART) / (1.0 - DART)), _seven.way, f[4]]

# --- unseen --------------------------------------------------------------------------------------------------------
const AMBUSH: float = 1.0 + SpellWords.SAME.ambush            ## how much harder the blow he comes out of hiding with
var _hide_t: float = 0.0       ## seconds he is still unseen
var _shown: bool = false       ## he has struck: seen again once this blow is over

func hidden() -> bool:
	return _hide_t > 0.0

## The blow that gives him away counts whole, all it strikes in that moment too.
func reveal() -> void:
	if _shown: return
	_shown = true
	_later(0.03, func() -> void:
		_hide_t = 0.0
		_shown = false)

## A bomb of smoke at his feet: it hurts, hides him, and those round him lose him.
func _smoke(s: Dictionary) -> void:
	var at := _from(s)
	var sp := Fx.solid(player.get_parent())
	var ash := (s.col as Color).lerp(Color(0.2, 0.2, 0.24), 0.72)
	if sp != null:
		for i in 9:
			_later((s.dur as float) * i / 9.0, func() -> void: sp.smoke(at, 14.0, 14 if i == 0 else 7, (s.r as float) * 1.5, Color(ash.r, ash.g, ash.b, 0.8), 1.5))
		sp.ring(at, s.r as float, ash.lightened(0.1), 0.35)
	else: Fx.ring(player.get_parent(), at, s.r as float, s.col as Color, 0.4)
	Fx.shake(player, 4.0, 0.15)
	area(at, s.r as float, s)
	if not s.has("proc"): vanish(s.hide as float)

## Nobody finds him for so long, or until he strikes.
func vanish(sec: float) -> void:
	_hide_t = sec
	_shown = false
	for t in player.weapons._targets():
		if t is Enemy and not player.far: (t as Enemy).lose()

## They come, and as long as one of them stands he has what the spell lends him. Called again, new ones take the old ones' places.
func _hunt(s: Dictionary) -> void:
	if _bands.has(s.id):
		for a in _bands[s.id][1]:
			if is_instance_valid(a): (a as Ally).leave()
		_end_band(s.id as String)
	var them: Array = []
	var kinds: Array = s.get("kinds", [s.kind])      # one of each in turn
	for i in s.n as int:
		var a := player.helpers.call_ally(kinds[i % kinds.size()] as String, s.dur as float)
		if a != null: them.append(a)
	_bands[s.id] = [s, them]
	player.mods.set_layer("band_" + (s.id as String), s.get("mods", {}) as Dictionary)
	player.apply_mods()
	player.health.heal(player.health.max_health * (s.get("heal", 0.0) as float))
	var sp := Fx.solid(player.get_parent())
	if sp: sp.pillar(player.global_position, 40.0, s.col as Color, 0.6)
	Fx.ring(player.get_parent(), player.global_position, 110.0, s.col as Color, 0.4)

## Whom and what he has called up, to be taken along to the next floor: helpers as [the spell they belong to, kind, seconds left, share of their life], his turrets
## as [the spell, how long they have stood].
func packed() -> Dictionary:
	var out := {"spells": {}, "them": [], "towers": []}
	var of := {}
	for id in _bands:
		out.spells[id] = _bands[id][0]
		for a in _bands[id][1]: if is_instance_valid(a): of[a] = id
	for a in player.helpers.allies:
		if is_instance_valid(a) and not a.is_queued_for_deletion() and not a.health.is_dead(): out.them.append([of.get(a, ""), a.kind, a.life, a.health.current / a.health.max_health])
	for n: SkillField in towers(): out.towers.append([n.s, n._t])
	return out

func unpack(was: Dictionary) -> void:
	var back := {}
	for q in was.them:
		var a := player.helpers.call_ally(q[1] as String, 1.0)
		if a == null: continue
		a.life = q[2]
		a.health.current = a.health.max_health * (q[3] as float)
		if q[0] == "": continue
		if not back.has(q[0]): back[q[0]] = []
		(back[q[0]] as Array).append(a)
	for id in back:
		_bands[id] = [was.spells[id], back[id]]
		player.mods.set_layer("band_" + (id as String), (was.spells[id] as Dictionary).get("mods", {}) as Dictionary)
	if not back.is_empty(): player.apply_mods()
	for i in (was.towers as Array).size():
		var f := SkillField.lay(player.get_parent(), self, was.towers[i][0] as Dictionary, player.global_position + Vector2.from_angle(TAU * i / (was.towers as Array).size() + 0.6) * 74.0)
		f._t = was.towers[i][1]

## To his feet: knockback slows by 1500 a second, so this lands it there, and walls stop it.
func _draw_in(e: Enemy, at: Vector2) -> void:
	player.shove(e, (at - e.global_position).normalized() * sqrt(3000.0 * maxf(at.distance_to(e.global_position) - 55.0, 0.0)))

func _pull(s: Dictionary) -> void:
	var at := _from(s)
	var air: bool = s.get("look", "") == "breath" and Fx.solid(player.get_parent()) != null
	if air: Spells.now.inhale(at, s.r as float, s.col as Color, 0.4)
	elif s.get("look", "") == "stone" and Fx.solid(player.get_parent()) != null: BearFx.rake(Spells.now, at, s.r as float, 0.4)
	elif s.get("look", "") == "chains" and Fx.solid(player.get_parent()) != null: ChainFx.drag(Spells.now, at, s.r as float, s.col as Color)
	else: Fx.ring(player.get_parent(), at, s.r as float, s.col as Color, 0.3)
	for t in player.weapons._targets():
		var away := t.global_position.distance_to(at)
		if t is Enemy and not t is Boss and away <= (s.r as float) and away > 60.0:
			_draw_in(t as Enemy, at)
	_later(0.4, func() -> void:
		var c: Vector2 = s.at if s.has("at") else player.global_position
		if air: Spells.now.exhale(c, 165.0, s.col as Color)
		elif s.get("look", "") == "stone" and Fx.solid(player.get_parent()) != null:
			BearFx.slam(Spells.now, c, 150.0, s.col as Color, s.has("proc"))
			Fx.shake(player, 10.0, 0.24)
		else: _boom(c, 165.0, s.col as Color)
		if s.has("heal") and not s.has("proc"): player.health.win(player.health.max_health * (s.heal as float))
		area(c, SpellWords.SAME.smash, s))

func _chain(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	var done := {}
	if s.has("but") and is_instance_valid(s.but): done[(s.but as Node2D).get_instance_id()] = true
	for i in s.get("forks", 1) as int: _chain_once(s, d.rotated([0.0, 0.5, -0.5][i % 3]), aim, done)

func _chain_once(s: Dictionary, d: Vector2, aim: Vector2, done: Dictionary) -> void:
	var at := _from(s) + Vector2(0, -30)
	var thrown: bool = s.get("look", "") == "shield" and Fx.solid(player.get_parent()) != null      # the thing itself flies from one to the next, and back
	var way: Array[Vector2] = [at]
	var look := _from(s) + d * clampf(aim.length(), 80.0, 420.0) if not s.has("but") else _from(s)
	for i in s.n as int:
		var best: Node2D = null
		var bd := 260.0 if i == 0 else (s.r as float)
		for t in player.weapons._targets():
			var q := t.global_position.distance_to(look)
			if not done.has(t.get_instance_id()) and q < bd:
				bd = q
				best = t
		if best == null:
			if i == 0:
				if thrown: way.append(at + d * 300.0)
				else: Fx.beam(player.get_parent(), at, d, 420.0, 5.0, s.col as Color, 0.15)
			break
		done[best.get_instance_id()] = true
		var c := WeaponController.center_of(best)
		if thrown: way.append(c)
		elif Fx.solid(player.get_parent()) != null and s.get("el", "") == "storm": Spells.now.bolt(at, 24.0, c, 24.0, 8.0, s.col as Color, 0.26)
		else: Fx.beam(player.get_parent(), at, (c - at).normalized(), at.distance_to(c), 6.0, s.col as Color, 0.22)
		hit(best, s, at)
		_sub(s, "leaves", best.global_position, d, best)
		at = c
		look = c
	if thrown: Spells.now.toss(way, s.col as Color)

func _orbit_start(s: Dictionary) -> void:
	var sp := Fx.solid(player.get_parent())
	if sp and not _orbits.has(s.id):
		var id: String = s.id
		var on := func() -> bool: return _orbits.has(id)
		if s.has("close"): ChainFx.balls(sp, player, s.n as int, s.r as float, s.col as Color, on)
		elif s.get("look", "") in ["hammer", "dagger"]: sp.circle(player, s.n as int, s.r as float, s.col as Color, 4.2, on, s.look as String)
		elif s.get("swarm", false): sp.swarm(player, (s.n as int) * 2, s.r as float, s.col as Color, on)
		else: sp.circle(player, s.n as int, s.r as float, s.col as Color, 4.2, on)
	_orbits[s.id] = [s, s.dur as float, 0.0]

func _cry_start(s: Dictionary) -> void:
	_cries[s.id] = [s, s.dur as float]
	player.mods.set_layer("cry_" + (s.id as String), s.get("mods", {}) as Dictionary)
	player.apply_mods()
	player.health.heal(player.health.max_health * (s.get("heal", 0.0) as float))
	if s.has("ward"): player.health.ward = maxf(player.health.ward, player.health.max_health * (s.ward as float))
	if s.has("hide"): _later(0.04, vanish.bind(s.hide as float))      # what it brings along strikes first, and does not give him away
	_salvo_t = 0.25
	var r := maxf(s.get("r", 0.0) as float, 90.0)
	var sp := Fx.solid(player.get_parent())
	if sp and s.get("look", "") == "icemail": sp.icemail(player, s.col as Color, func() -> bool: return _cries.has(s.id))
	elif sp and s.get("look", "") == "surge":
		sp.pillar(player.global_position, 52.0, s.col as Color, 0.9)
		sp.surge(player, s.get("el", "") as String, s.col as Color, func() -> bool: return _cries.has(s.id))
	elif sp and s.get("look", "") in ["wings", "cloak", "dark", "rocks"]: sp.call(s.look as String, player, s.col as Color, func() -> bool: return _cries.has(s.id))
	elif sp and s.get("look", "") == "steel": OathFx.steel(sp, player, s.col as Color, func() -> bool: return _cries.has(s.id))
	elif sp and s.get("look", "") == "champion": OathFx.champion(sp, player, s.col as Color, func() -> bool: return _cries.has(s.id))
	elif sp and s.get("look", "") == "seal": OathFx.seal(sp, player, s.col as Color)
	elif sp and s.get("look", "") == "lotus": sp.lotus(player, s.col as Color, func() -> bool: return _cries.has(s.id))
	elif sp and s.get("look", "") == "halo":
		sp.pillar(player.global_position, 46.0, s.col as Color, 0.8)
		sp.halo(player, s.col as Color, func() -> bool: return _cries.has(s.id))
	elif sp:
		sp.pillar(player.global_position, 46.0, s.col as Color, 0.8)
		sp.cracks(player.global_position, r * 0.7, s.col as Color, 2.2)
	for i in [2] if s.get("look", "") == "champion" else [0, 1, 2]:
		_later(0.09 * i, func() -> void: Fx.ring(player.get_parent(), player.global_position, r * (0.5 + 0.25 * i), s.col as Color, 0.4))
	for t in player.weapons._targets():
		if WeaponController.gap(t, player.global_position) <= (s.get("r", 0.0) as float):
			sway(t, s)
	Fx.shake(player, 7.0, 0.3)

## How big the bear is: the great one a head taller, and still growing if his enhancement says so; and heavier with every stack of the bear's set.
func girth() -> float:
	var much := 1.0 + 0.024 * player.legend.stack("wrath")
	if _beast_hold > 0.0: much += 0.24
	if _cries.has("great_bear") and _cries.great_bear[0].has("grows"): much += 0.022 * ((_cries.great_bear[0].dur as float) - (_cries.great_bear[1] as float))
	return much

## The druid as a beast, or ("") himself again: how he strikes, what he is made of and how he looks change with it.
func change(to: String) -> void:
	_beast_t = BEAST_S
	if to == form: return
	var was := form
	form = to
	player.weapons.shape(to)
	player.mods.set_layer("form", ClassData.FORMS[to].mods as Dictionary if to != "" else {})
	var life := player.health.current / maxf(player.health.max_health, 1.0)
	player.apply_mods()
	player.health.current = player.health.max_health * life      # as hurt as he was
	var sp := Fx.solid(player.get_parent())
	if sp:
		var c: Color = ClassData.FORMS[to].color if to != "" else SkillsData.LEAF
		sp.smoke(player.global_position, 26.0, 12, 62.0, Color(0.2, 0.18, 0.16, 0.42), 0.6)
		sp.sparks(player.global_position, 40.0, 16, 80.0, c, Vector2.ZERO, 0.4)
	if player.legend != null: player.legend.turned(was, to)

## Head over heels, the way he goes, or back from where he looks if he stands. In the air nothing touches him.
func _flip(s: Dictionary, d: Vector2) -> void:
	var from := player.global_position
	_flip_way = player.pilot.vector("move_left", "move_right", "move_up", "move_down").normalized()
	if _flip_way == Vector2.ZERO: _flip_way = player.velocity.normalized() if player.velocity.length() > 60.0 else -d
	var to := _reach(_flip_way, s.dist as float)
	player.fling(to - from, FLIP_S)
	if Fx.solid(player.get_parent()) != null: Spells.now.wake(from, to, Color(0.75, 0.12, 0.1))
	_flip_t = FLIP_S
	Fx.burst(player.get_parent(), from, Color(0.5, 0.45, 0.4), 8, 40.0)
	_sub(s, "leaves", from, d)

## Up on the war horse: very fast, through all of them, wherever he points or steers. A spell, or his time, brings him down.
func _ride_start(s: Dictionary) -> void:
	_ride = s
	_ride_t = s.dur as float
	_mounts = true
	_gait = GAITS[2]
	_gait_t = 0.0
	_hoof = 0.6      # it comes out of the air, all four gathered
	_shown_h = 0.0
	_tick = 0.0
	_ride_n = 0
	player.collision_layer = 0
	player.collision_mask = 8
	var sp := Fx.solid(player.get_parent())
	if sp: sp.pillar(player.global_position, 50.0, s.col as Color, 0.5)

func _dismount() -> void:
	if _ride.is_empty(): return
	_ride = {}
	_off = [player.global_position, player.velocity]      # it runs on without him and is gone
	player.collision_layer = 1
	player.collision_mask = 1
	if Fx.solid(player.get_parent()) != null: Spells.now.sparks(player.global_position, 40.0, 30, 120.0, SkillsData.HOLY, Vector2.ZERO, 0.6)

func riding() -> bool: return not _ride.is_empty()
## How much faster than on his own feet.
func gallop() -> float: return _ride.speed as float if riding() else 0.0

## He swears not to die. It lies upon him until death comes, however long that is.
func _swear(s: Dictionary) -> void:
	_vow = s
	player.mods.set_layer("vow", s.get("mods", {}) as Dictionary)
	var sp := Fx.solid(player.get_parent())
	if sp: sp.pillar(player.global_position, 50.0, s.col as Color, 0.9)
	Fx.ring(player.get_parent(), player.global_position, 120.0, s.col as Color, 0.5)

func _end_vow() -> void:
	_vow = {}
	player.mods.set_layer("vow", {})

## Death has come (Health.saver, by way of LegendFx). True: it goes away again, and what the spell keeps for that moment is his.
func refuse_death() -> bool:
	var s := _vow
	if s.is_empty():
		for id in _cries:
			if _cries[id][0].has("saves") and not (id as String).begins_with("gift_"):
				s = _cries[id][0]
				_cries[id][0] = s.duplicate()
				_cries[id][0].erase("saves")      # once
				break
	else:
		_end_vow()
		cd[s.id] = s.cd      # its time runs from here, or two could be refused one after the other
	if s.is_empty(): return false
	var w: Dictionary = s.saves
	player.health.current = player.health.max_health * (w.life as float)
	player.health.grace(w.grace as float)
	if w.has("mods"):
		_cries["gift_saved"] = [s, w.s as float]
		player.mods.set_layer("cry_gift_saved", w.mods as Dictionary)
	if w.get("all", false):
		cool("*", 999.0)
		player.weapons.power = WeaponController.POWER_MAX
	var o := s.duplicate()
	if w.has("burst"): o["leaves"] = w.burst
	_sub(o, "leaves", player.global_position, player.facing)
	Fx.popup(player.get_parent(), player.global_position + Vector2(0, -100), "NOT YET", s.col as Color, true)
	var sp := Fx.solid(player.get_parent())
	if sp:
		sp.pillar(player.global_position, 60.0, s.col as Color, 1.2)
		sp.impact(player.global_position, 150.0, s.col as Color)
	return true

## A thing that wanders off and does its work as it goes (SkillField moves it).
func _orb(s: Dictionary, d: Vector2) -> void:
	var n: int = s.get("n", 1)
	var all := {}      # once: one of them is enough for each foe
	for i in n:
		var w := d.rotated(deg_to_rad((s.get("spread", 0.0) as float) * (float(i) / maxi(n - 1, 1) - 0.5))) if n > 1 else d
		var f := SkillField.lay(player.get_parent(), self, s, _from(s) + w * 36.0)
		f.go = w * (s.speed as float)

## It flies, and bursts where it meets anyone, or rock, or the end of its way.
## aimed: over their heads, to where he pointed. seek: it turns towards somebody.
func _bomb(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	var n: int = s.get("n", 1)
	var all := {}      # once: one of them is enough for each foe
	for i in n:
		var w := d.rotated(deg_to_rad((s.get("spread", 0.0) as float) * (float(i) / maxi(n - 1, 1) - 0.5))) if n > 1 else d
		var p := Projectile.spawn(player.get_parent(), _from(s) + w * 20.0, w * (s.speed as float), 0.0, s.col as Color, false, 0)
		p.size = s.get("size", 1.0)
		p.lift = 40.0
		p.radius = 11.0 * p.size
		p.life = s.life as float
		if s.get("aimed", false):
			p.life = minf(p.life, maxf(aim.length() - 20.0, 60.0) / (s.speed as float))
			p.pierce = 999
		p.seek = s.get("seek", 0.0)
		p.nth = i
		p.look = s.get("look", "fireball")
		p.on_end = func(at: Vector2) -> void:
			_boom(at, s.r as float, s.col as Color, (s.r as float) < 150.0 or s.has("proc"), s.get("el", ""))
			area(at, s.r as float, s, 60.0 if not s.has("proc") else 0.0)
			_sub(s, "leaves", at, w)

func _strafe_start(s: Dictionary) -> void:
	_strafe = s
	_strafe_t = s.dur as float
	_tick = 0.0

## A steady ray (or n) from his hand, that turns as he aims and goes through everything up to the next rock. Cast again it burns on. Set off by
## something else it is one stroke worth most of it.
func _ray_start(s: Dictionary, d: Vector2) -> void:
	var sp := Fx.solid(player.get_parent())
	if s.has("proc"):
		var once := s.duplicate()
		once["mult"] = (s.mult as float) * (s.dur as float) / (s.tick as float) * 0.6
		once["coef"] = 0.4
		_ray_hit(once, _from(s), d)
		for w in _ways(s, d): Fx.beam(player.get_parent(), _from(s) + w * 20.0, w, _free(_from(s), w, s.len as float), 20.0, s.col as Color, 0.3)
		return
	var new := _ray.is_empty()
	_ray = s
	_ray_t = s.dur as float
	if not new: return
	_tick = 0.0
	if sp and s.get("el", "") != "storm": sp.ray(player, func() -> Array: return [] if _ray.is_empty() else [_ray.w, _ray.col] + _ways(_ray, player.facing).map(func(w: Vector2) -> Array: return [w, _free(player.global_position, w, _ray.len as float)]))

## The n ways a spread goes.
func _ways(s: Dictionary, d: Vector2) -> Array:
	var n: int = s.get("n", 1)
	return range(n).map(func(i: int) -> Vector2: return d.rotated(deg_to_rad((s.get("spread", 0.0) as float) * (float(i) / maxi(n - 1, 1) - 0.5))) if n > 1 else d)

## How far one can see that way, `far` at most.
func _free(from: Vector2, d: Vector2, far: float) -> float:
	var rm := _room()
	var l := 24.0
	while l < far and (rm == null or not rm.stops_shot(from + d * l)): l += 24.0
	return minf(l, far)

func _ray_hit(s: Dictionary, from: Vector2, d: Vector2) -> void:
	for w in _ways(s, d):
		var l := _free(from, w as Vector2, s.len as float)
		if s.get("el", "") == "storm" and Fx.solid(player.get_parent()) != null:      # lightning never lies still
			for i in 4: Spells.now.beam(from + w * 26.0, 40.0, from + w * l + (w as Vector2).orthogonal() * rng.randf_range(-0.6, 0.6) * (s.w as float), rng.randf_range(20.0, 60.0), 7.0 if i == 0 else 4.0, s.col as Color, 0.13, 34.0)
			Spells.now.stage.spark(from + w * l * 0.6, s.col as Color, 260.0, 2.2, 0.12)
		for t in player.weapons._targets():
			var rel := WeaponController.center_of(t) - from
			var r := player.weapons._radius_of(t)
			if rel.dot(w) > -r and rel.dot(w) < l + r and absf(rel.cross(w)) < (s.w as float) * 0.5 + r: hit(t, s, from)

## One moment of shooting on the run: an arrow for each of the nearest foes he can see.
func _strafe_shot() -> void:
	var s := _strafe
	var rm := _room()
	var o := player.global_position
	var foes := player.weapons._targets().filter(func(t: Node2D) -> bool: return t.global_position.distance_to(o) < (s.r as float) and (rm == null or rm.sees(o, t.global_position)))
	foes.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(o) < b.global_position.distance_squared_to(o))
	for i in s.n as int:
		var d := player.facing.rotated(rng.randf_range(-0.12, 0.12))
		if not foes.is_empty():
			d = ((foes[i % foes.size()] as Node2D).global_position - o).normalized()
			if i == 0: player.facing = d
		var p := Projectile.spawn(player.get_parent(), o + d * 18.0, d * 1150.0, 0.0, s.col as Color, false, s.pierce as int, func(t: Node2D, _a: float) -> void: hit(t, s, o))
		p.lift = 40.0
		p.life = 0.6
		p.look = "arrow"
	player.weapons.show_move(s.move as String, 0.2, "strafe")

func _ground(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	var at: Vector2 = s.at if s.has("at") else _reach(d, clampf(aim.length(), 0.0, 520.0))
	if s.get("round", false) or s.get("under", false) or s.shape == "ring" and not s.has("at"): at = player.global_position
	if s.has("row"):      # a wall: so many side by side, across his way
		var side := d.orthogonal()
		for i in s.row as int:
			var p := at + side * ((s.r as float) * 1.2 * (i - ((s.row as int) - 1) * 0.5))
			if _room() == null or not _room().solid_at(p): SkillField.lay(player.get_parent(), self, s, p)
		return
	if s.shape == "sentry":   # so many at a time: the oldest makes way
		var mine := towers()
		while mine.size() >= (s.get("max", 1) as int):
			(mine.pop_front() as Node).queue_free()
	SkillField.lay(player.get_parent(), self, s, at)

func sentries() -> int: return towers().size()

## The turrets that are his, the oldest first (in a party others have theirs beside them).
func towers() -> Array:
	if not player.is_inside_tree(): return []
	return get_tree().get_nodes_in_group("sentry").filter(func(n: Node) -> bool: return (n as SkillField).runner == self and n.get_parent() == player.get_parent() and not n.is_queued_for_deletion())

## What stands for him and what his spells lend him just now, for the HUD, each as LegendFx.clocks has it: [name, colour, how much of its time is left 0-1, is it there, picture, words]. What he can call
## up is told as "how many of how many", also while there is none; what makes him stronger as the seconds it stays.
func standing() -> Array:
	var out: Array = []
	for id in _made:
		var s := made(id)
		var there: Array = []
		var left := 0.0
		var most := 0
		if s.shape == "sentry":
			there = towers().filter(func(f: SkillField) -> bool: return f.s.id == id)
			most = s.get("max", 1)
			if not there.is_empty(): left = 1.0 - (there[0] as SkillField)._t / ((there[0] as SkillField).s.dur as float)      # the first of them to go
		elif s.shape == "hunt":
			there = (_bands[id][1] as Array).filter(func(a: Variant) -> bool: return is_instance_valid(a) and not a.is_queued_for_deletion() and not a.health.is_dead()) if _bands.has(id) else []
			most = mini(s.n as int, HelpersData.MOST)
			for a in there: left = maxf(left, (a.life as float) / ((s.dur as float) * (1.0 + player.mods.total("summon_dur"))))
		elif s.shape == "spiral" and s.get("about", false):
			there = belt()
			most = belt_most(s)
			for f in there: left = maxf(left, 1.0 - f._t / (f.s.dur as float))
		if most == 0 or there.is_empty() and not id in bar: continue
		out.append([s.name, s.col, clampf(left, 0.0, 1.0), not there.is_empty(), "skill:" + (id as String), "%d/%d" % [there.size(), maxi(most, there.size())]])
	var lent := {}      # spell -> [it, seconds left, of how many]: one picture each, however much it lends
	for id in _cries:
		var s: Dictionary = _cries[id][0]
		var whole: float = s.saves.s if id == "gift_saved" else s.gift_s if (id as String).begins_with("gift_") else s.dur
		if not lent.has(s.id) or (_cries[id][1] as float) > (lent[s.id][1] as float): lent[s.id] = [s, _cries[id][1], whole]
	for n in player.get_parent().get_children() if player.mods.layer("shelter") != {} and player.get_parent() != null else []:      # the ground he stands on
		if n is SkillField and (n as SkillField).runner == self and (n as SkillField).s.get("shelter", {}) == player.mods.layer("shelter") and not lent.has(n.s.id): lent[n.s.id] = [n.s, maxf((n.s.dur as float) - (n as SkillField)._t, 0.0), n.s.dur]
	for id in lent:
		var q: Array = lent[id]
		out.append([q[0].name, q[0].col, clampf((q[1] as float) / maxf(q[2] as float, 0.1), 0.0, 1.0), true, "skill:" + (id as String), str(ceili(q[1] as float))])
	if not _vow.is_empty(): out.append([_vow.name, _vow.col, 1.0, true, "skill:" + (_vow.id as String), "ON"])      # it waits for his death
	return out

## A blow that lands with weight: ring, rubble, shake. el: water breaks and arcane light writes, where others break the floor.
func _boom(at: Vector2, r: float, col: Color, small: bool = false, el: String = "") -> void:
	var par := player.get_parent()
	var sp := Fx.solid(par)
	if sp:
		sp.impact(at, r, col, small, el)
		if not small: Fx.shake(player, 9.0, 0.26)
		return
	Fx.ring(par, at, r, col, 0.32)
	Fx.ring(par, at, r * 0.6, col.lightened(0.4), 0.2)
	Fx.burst(par, at, col, 14, r * 0.8)
	if small:
		return
	Fx.burst(par, at, Color(0.5, 0.42, 0.35), 10, r * 0.6)
	Fx.shake(player, 9.0, 0.26)

# --- time ----------------------------------------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	var heard := Spells.say(1.0 if player.lead and not _seven.is_empty() else (0.75 if player.lead else OTHERS), not player.lead)
	_step(delta)
	Spells.unsay(heard)

func _step(delta: float) -> void:
	_t += delta
	for k in cd:
		cd[k] = maxf((cd[k] as float) - delta, 0.0)
	if player.health.is_dead():
		clear()
		return
	for q in _soon.duplicate():
		q[0] = (q[0] as float) - delta
		if (q[0] as float) <= 0.0:
			_soon.erase(q)
			(q[1] as Callable).call()
	if not _belt.is_empty() or player.mods.layer("belt") != {}: _walled()
	if not _seven.is_empty(): _seven_on(delta)
	if _leap_t > 0.0:
		_leap_t = maxf(_leap_t - delta, 0.0)
		hop = sin(PI * (1.0 - _leap_t / _leap_d)) * _leap_high
	if _flip_t > 0.0:
		_flip_t = maxf(_flip_t - delta, 0.0)
		hop = sin(PI * (1.0 - _flip_t / FLIP_S)) * 46.0
	if not _off.is_empty() and _ride.is_empty(): _leaves(delta)
	if not _ride.is_empty():
		_trot(delta)
		_ride_t -= delta
		_tick -= delta
		if _tick <= 0.0:
			_tick += _ride.tick as float
			_ride_n += 1
			area(player.global_position, _ride.r as float, _ride, _ride.get("kb", 0.0) as float)
			if _ride.has("pull"):      # chained to his saddle
				for t in player.weapons._targets():
					var away := player.global_position - t.global_position
					if t is Enemy and not t is Boss and away.length() < (_ride.r as float) * 2.4 and away.length() > 50.0: player.shove((t as Enemy), away.normalized() * minf(_ride.pull as float, away.length() * 7.0))
			_sub(_ride, "trail", player.global_position, player.facing)
		if _ride_t <= 0.0:
			var ends := _ride
			_dismount()
			_sub(ends, "leaves", player.global_position, player.facing)
	_hide_t = maxf(_hide_t - delta, 0.0)
	_beast_hold = maxf(_beast_hold - delta, 0.0)
	if form != "" and _beast_hold <= 0.0:
		_beast_t -= delta
		if _beast_t <= 0.0: change("")
	if not _strafe.is_empty():
		_strafe_t -= delta
		_tick -= delta
		if _tick <= 0.0:
			_tick += _strafe.rate as float
			_strafe_shot()
		if _strafe_t <= 0.0: _strafe = {}
	if not _ray.is_empty():
		_ray_t -= delta
		_tick -= delta
		if _tick <= 0.0:
			_tick += _ray.tick as float
			player.weapons.show_move(_ray.move as String, 0.25, "ray")
			_ray_hit(_ray, player.global_position, player.facing)
		if _ray_t <= 0.0: _ray = {}
	for id in _bands.keys():      # none of them stands any more
		if not (_bands[id][1] as Array).any(func(a: Variant) -> bool: return is_instance_valid(a) and not (a as Ally).is_queued_for_deletion()): _end_band(id as String)
	var back := player.mods.total("regen")
	if back > 0.0: player.health.heal(player.health.max_health * back * delta)
	if not _whirl.is_empty():
		_whirl_t -= delta
		_tick -= delta
		if _tick <= 0.0:
			_tick = _whirl.tick as float
			player.weapons.show_move(_whirl.move as String, 0.3, "whirl")
			if _whirl.get("look", "") == "flail" and Fx.solid(player.get_parent()) != null: OathFx.flail(Spells.now, player.global_position, Vector2.from_angle(_t * 13.0), _whirl.r as float, 330.0, _whirl.col as Color, 0.24)
			elif _whirl.has("close") and Fx.solid(player.get_parent()) != null: ChainFx.lash(Spells.now, player.global_position, Vector2.from_angle(_t * 11.0), _whirl.r as float, 360.0, _whirl.col as Color, 0.28, 1.0)
			else: Fx.slash(player.get_parent(), player.global_position, Vector2.from_angle(_t * 13.0), _whirl.r as float, 360.0, _whirl.col as Color, 0.2)
			area(player.global_position, _whirl.r as float, _whirl)
			if _whirl.has("pull"):
				for t in player.weapons._targets():
					var away := player.global_position - t.global_position
					if t is Enemy and not t is Boss and away.length() < (_whirl.r as float) * 2.2 and away.length() > 60.0: player.shove((t as Enemy), away.normalized() * (_whirl.pull as float))
		if _whirl_t <= 0.0:
			_whirl = {}
	for k in _orbits.keys():
		var o: Array = _orbits[k]
		o[1] -= delta
		o[2] -= delta
		if o[2] <= 0.0:
			o[2] = o[0].tick as float
			area(player.global_position, (o[0].r as float) + (0.0 if o[0].get("swarm", false) else 26.0), o[0])
		if o[1] <= 0.0:
			_orbits.erase(k)
	_salvo_t -= delta
	for id in _cries.keys():
		var on: Dictionary = _cries[id][0]
		if not (id as String).begins_with("gift_"):
			if on.has("salvo") and _salvo_t <= 0.0:
				var foe := player.weapons._nearest_target(620.0)
				if foe != null:
					_salvo_t = on.salvo.every
					_fire(on, "salvo", foe.global_position)
			if on.has("grows"):      # stronger with every second
				var secs := floorf((on.dur as float) - (_cries[id][1] as float))
				var more := (on.mods as Dictionary).duplicate()
				for k in on.grows: more[k] = (more.get(k, 0.0) as float) + (on.grows[k] as float) * secs
				player.mods.set_layer("cry_" + (id as String), more)
		_cries[id][1] -= delta
		if _cries[id][1] <= 0.0:
			var over: Dictionary = _cries[id][0]
			_end_cry(id as String)
			if not (id as String).begins_with("gift_"): _sub(over, "leaves", player.global_position, player.facing)
	if _next > 0.0 and Fx.solid(player.get_parent()) != null and Engine.get_physics_frames() % 6 == 0: Spells.now.sparks(player.global_position, 46.0, 2, 34.0, SkillsData.FIRE, Vector2.ZERO, 0.35)
	if not _vow.is_empty() and not is_instance_valid(_vow_n) and Fx.solid(player.get_parent()) != null:
		_vow_n = Spells.now.vow(player, _vow.col as Color, func() -> bool: return not _vow.is_empty())
	if not _aura.is_empty() and not is_instance_valid(_aura_n) and Fx.solid(player.get_parent()) != null:
		var mine := _aura
		_aura_n = Spells.now.aura(player, mine.col as Color, mine.get("el", "") as String, func() -> bool: return _aura == mine)
	queue_redraw()

var _horse: Node2D = null
## The horse under him: drawn before him, so that he sits on it.
func _saddle() -> void:
	if _horse == null:
		_horse = Node2D.new()
		_horse.show_behind_parent = true
		player.add_child(_horse)
		_horse.draw.connect(func() -> void:
			if not riding() and _off.is_empty(): return
			var to: Vector2 = _off[1] if not riding() else player.velocity if player.velocity.length() > 20.0 else player.facing
			var at: Vector2 = HORSE_AT if riding() else HORSE_AT + (_off[0] as Vector2) - player.global_position
			var b := Puppets.one(_horse).body(_horse, "horse")
			if _mounts and not b.is_empty(): b.yaw = atan2(to.x, to.y / sin(Puppets.TILT))      # it comes looking where he looks
			if not b.is_empty():
				Puppets.one(_horse).steel(b)
				b["turn"] = 11.0
				b["bank"] = 0.3
				b["melt"] = 0.28      # one gait flows into the next
			_mounts = false
			_horse.material = Outline.solid()
			var c := Color(1.14, 1.12, 1.08).lerp(_steed * 1.1, 0.12)      # its own steel and gold; the light he called it with lies on it only
			c.a = _shown_h
			Puppets.show_on(_horse, _horse, "horse", _gait[0] as String, _hoof, to, HORSE_H, at, _t, c))
	_horse.queue_redraw()

const HORSE_H := 150.0
const HORSE_AT := Vector2(0, 19)
const GAITS: Array = [["Walk", 0.45], ["Trot", 1.41], ["Run", 3.55]]      ## how many of its own heights the floor passes under it in a second of the clip (tools/beast_moves.py), so that no hoof slides
var _gait: Array = GAITS[2]
var _gait_t: float = 0.0     ## how long it has gone so
var _hoof: float = 0.0       ## seconds into the clip
## when each hoof comes down, in shares of the stride (HORSE in tools/beast_moves.py). At a gallop: hind, hind, fore, fore, and a breath in the air
const BEATS: Dictionary = {"Walk": {"leg64_Lb2": 0.0, "leg12_Lf2": 0.25, "leg52_Rb2": 0.5, "leg00_Rf2": 0.75}, "Trot": {"leg64_Lb2": 0.0, "leg00_Rf2": 0.01, "leg52_Rb2": 0.5, "leg12_Lf2": 0.51}, "Run": {"leg52_Rb2": 0.0, "leg64_Lb2": 0.13, "leg00_Rf2": 0.35, "leg12_Lf2": 0.49}}
const STRIDE: Dictionary = {"Walk": 1.2, "Trot": 0.8, "Run": 0.8, "Idle": 4.0}      ## seconds
var _mounts: bool = false
var _steed := Color.WHITE
var _shown_h: float = 0.0      ## how much of it is there: it comes out of the light and goes back into it
var _off: Array = []           ## he is down: [where it runs on, how fast]
func _leaves(delta: float) -> void:
	_off[0] = (_off[0] as Vector2) + (_off[1] as Vector2) * delta
	_hoof += delta
	_shown_h -= delta / 0.4
	if _shown_h <= 0.0: _off = []

## One hoof comes down: dust, a spark of the light it is made of, and it is heard.
func _beat(bone: String) -> void:
	var run: bool = _gait[0] == "Run"
	if run: Sfx.play("hoof")
	if Fx.solid(player.get_parent()) == null or not Puppets.has("horse"): return
	var b := Puppets.one(_horse).body(_horse, "horse") if _horse != null else {}
	if b.is_empty() or not b.has("scale"): return
	var at := player.global_position + HORSE_AT + Puppets.one(_horse).spot(b, bone) + Vector2(0, 4)
	Spells.now.smoke(at, 5.0, 3 if run else 1, 20.0, Color(0.36, 0.32, 0.28, 0.42), 0.6)
	if run: Spells.now.sparks(at, 4.0, 4, 46.0, _steed, -player.velocity.normalized(), 0.35)
	if run and _ride.get("el", "") == "fire": Spells.now.fire(at, 6.0, 4, 14.0, _steed, 0.5)

func _trot(delta: float) -> void:
	_steed = _ride.col
	_shown_h = minf(_shown_h + delta / 0.12, 1.0)
	_off = []
	var fast := player.velocity.length() / HORSE_H
	var now := GAITS.find(_gait)      # it keeps to its gait a little beyond where it would take it up
	var want: Array = ["Idle", 0.0] if fast < 0.1 else GAITS[0] if fast < (0.75 if now > 0 else 1.0) else GAITS[1] if fast < (2.1 if now > 1 else 2.4) else GAITS[2]
	_gait_t += delta
	if want[0] != _gait[0] and (_gait_t >= 0.2 or fast < 0.1 or now < 0):
		_hoof = fposmod(_hoof / (STRIDE[_gait[0]] as float), 1.0) * (STRIDE[want[0]] as float)      # as far in the new stride as it was in the old one
		_gait = want
		_gait_t = 0.0
	var was := _hoof
	var pace := fast / (_gait[1] as float) if (_gait[1] as float) > 0.0 else 1.0
	_hoof += delta * (pace if want[0] == _gait[0] else minf(pace, 1.5))
	if not BEATS.has(_gait[0]): return
	var long: float = STRIDE[_gait[0]]
	for bone in BEATS[_gait[0]]:
		var on: float = BEATS[_gait[0]][bone]
		if floorf(_hoof / long - on) > floorf(was / long - on): _beat(bone as String)

## It runs towards us: its head and neck come before him, not behind his knees. Drawn on him, once he is.
func head_over(ci: CanvasItem) -> void:
	if seat().is_empty(): return
	var pp := Puppets.one(_horse)
	var b := pp.body(_horse, "horse")
	if cos(b.yaw as float) < 0.7: return
	var s: float = b.scale
	var r := pp.region(b)
	var o := HORSE_AT - pp.feet(b) * s
	var cut := Rect2(HORSE_AT + pp.spot(b, "head0") + Vector2(-15, -20), Vector2(30, 46))
	ci.draw_texture_rect_region(pp.sheet(b), cut, Rect2(r.position + (cut.position - o) / s, cut.size / s), Color(1.14, 1.12, 1.08, _shown_h).lerp(_steed * 1.1, 0.12))

## Where he sits on it: [the middle of its back, in px from where he stands; which way it looks; how far it is in its stride, 0-1]. [] when it has not been seen yet.
func seat() -> Array:
	if not riding() or _horse == null or not Puppets.has("horse"): return []
	var pp := Puppets.one(_horse)
	var b := pp.body(_horse, "horse")
	if b.is_empty() or not b.has("scale") or b.clip == "": return []
	var long := (b.anim as AnimationPlayer).get_animation(b.clip as String).length
	return [HORSE_AT + pp.spot(b, "spine1"), b.yaw, fposmod(_hoof, long) / long, b.get("lean", 0.0)]

func _draw() -> void:
	if riding() or _horse != null: _saddle()
	for k in _orbits if Fx.solid(player.get_parent()) == null else {}:
		var _orbit: Dictionary = _orbits[k][0]
		var _orbit_t: float = _orbits[k][1]
		var c: Color = _orbit.col
		var fade := clampf(_orbit_t / 0.4, 0.0, 1.0)
		if _orbit.get("swarm", false):   # locusts: a restless cloud, not a ring
			for i in _orbit.n as int:
				var h := fposmod(i * 0.618, 1.0)
				var sa := _t * (2.0 + 3.0 * h) * (1.0 if i % 2 == 0 else -1.0) + i * 2.4
				var sr := (_orbit.r as float) * (0.35 + 0.65 * absf(sin(_t * (0.7 + h) + i)))
				var sp := Vector2(cos(sa), sin(sa) * 0.62) * sr + Vector2(0, -24.0 + 8.0 * sin(_t * 9.0 + i))
				draw_line(sp, sp - Vector2(-sin(sa), cos(sa) * 0.62) * 9.0 * (1.0 if i % 2 == 0 else -1.0), Color(c.r, c.g, c.b, 0.85 * fade), 3.0)
				draw_circle(sp, 2.6, Color(0.12, 0.16, 0.05, fade))
		for i in 0 if _orbit.get("swarm", false) else _orbit.n as int:
			var a := _t * 4.2 + TAU * i / (_orbit.n as int)
			var at := Vector2(cos(a) * (_orbit.r as float), sin(a) * (_orbit.r as float) * 0.62 - 26.0)
			var dir := Vector2(-sin(a), cos(a) * 0.62).normalized()
			var side := dir.orthogonal()
			draw_colored_polygon(PackedVector2Array([at - dir * 26.0 - side * 5.0, at + dir * 26.0, at - dir * 26.0 + side * 5.0, at - dir * 17.0]), Color(c.r, c.g, c.b, 0.85 * fade))
			draw_line(at - dir * 22.0, at + dir * 24.0, Color(1, 1, 1, 0.8 * fade), 1.5)
			draw_line(at - dir * 60.0, at - dir * 20.0, Color(c.r, c.g, c.b, 0.25 * fade), 6.0)
	for id in _cries:
		draw_set_transform(Vector2(0, 17), 0.0, Vector2(1.0, 0.36))
		var c2: Color = _cries[id][0].col
		for i in 3:
			var k := fmod(_t * 0.8 + i / 3.0, 1.0)
			draw_arc(Vector2.ZERO, 18.0 + 26.0 * k, 0.0, TAU, 30, Color(c2.r, c2.g, c2.b, 0.7 * (1.0 - k)), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
