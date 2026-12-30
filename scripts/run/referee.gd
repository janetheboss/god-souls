class_name Referee
extends Node
## Watches a keystone rift: only one that was played as the game is counts for the scoreboard and opens the next level. Every number that matters is kept twice, the second
## time disguised (Twin). The game itself always writes both; whoever changes one in the computer's memory leaves the other behind. Besides that: does the clock run as fast as
## the world's, is the guardian slain by blows, are the hero's bare numbers those of the game?
## It never takes anything from him: what he found stays his.

const LOOK := 0.25            ## seconds between two looks at everything (his life and the clock at every step)
const WINDOW := 20.0          ## seconds over which the two clocks are compared
const FAST := 1.08
const SLOW := 0.9

signal called(why: String)

var run: RunController
var why: String = ""          ## "": all is well
var clocks: bool = not Looks.scripted      ## (tests run faster than the world)
var _t: float = 0.0
var _odd: Dictionary = {}     ## what looked wrong at the last look: it is said only when it does so twice
var _game: float = 0.0
var _world: float = 0.0
var _last: float = -1.0
var _off: int = 0
var _bare: PlayerStats = PlayerStats.new()

func _init(r: RunController) -> void: run = r

func call_out(reason: String) -> void:
	if why != "": return
	why = reason
	if Looks.scripted: print("  REFEREE calls out: ", reason)
	called.emit(reason)

func _process(delta: float) -> void:
	if why != "" or run == null or run.over or run.room == null or not is_instance_valid(run.room): return
	if clocks: compare(delta, Time.get_unix_time_from_system())
	if not run.player.health.honest(): return call_out("your life was changed from outside")
	if run.rs.touched or not Twin.fits(run.rs.clock, run.rs._clock2): return call_out("the clock of the rift was changed from outside")
	_t -= delta
	if _t > 0.0: return
	_t = LOOK
	look()

## delta: the time the game believes has passed; world: the computer's own clock. A pause, a loading floor, a clock that is set anew say nothing.
func compare(delta: float, world: float) -> void:
	var gone := world - _last
	_last = world
	if gone <= 0.0 or gone > 0.5: return
	_game += delta
	_world += gone
	if _world < WINDOW: return
	var k := _game / _world
	_off = _off + 1 if k > FAST or k < SLOW else 0
	_game = 0.0
	_world = 0.0
	if _off >= 2: call_out("the game ran %s than time does" % ("faster" if k > 1.0 else "slower"))

func look() -> void:
	var p := run.player
	var rm := run.room
	var odd := {}
	if p.health.god: return call_out("the workshop's menu was used")
	if not p.mods.honest(): odd["your strength was changed from outside"] = true
	if p.weapons.touched or not Twin.fits(p.weapons.power, p.weapons._power2) or p.weapons.power > WeaponController.POWER_MAX + 0.01: odd["your %s was changed from outside" % p.weapons.fuel.name] = true
	if rm.touched or not Twin.fits(rm.progress, rm._progress2): odd["the bar was changed from outside"] = true
	if hash([p.weapons.def, Twin._k]) != p.weapons._def2: odd["your weapon was changed from outside"] = true
	if hash([p.skills._made, Twin._k]) != p.skills._made2: odd["your spells were changed from outside"] = true
	for k in ["max_health", "move_speed", "acceleration", "hit_invuln_time"]: if p.stats.get(k) != _bare.get(k): odd["your bare numbers are not the game's"] = true
	if p.health._iframes > 6.0 or p.health.invulnerable and not p.flying(): odd["nothing could hurt you"] = true
	var blessed: int = p.boons.blessed.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	if blessed > RiftData.FLOORS: odd["more blessings than there are trees"] = true
	if is_instance_valid(rm.boss) and RiftNet.leads() and not rm.boss.health.honest(): odd["the guardian's life was changed from outside"] = true
	for k in odd: if _odd.has(k): return call_out(k)
	_odd = odd

## The guardian is dead. Was he slain?
func slain(b: Boss) -> void:
	if b == null or not is_instance_valid(b) or b.mirror: return
	if not b.health.honest() or b.health.taken < b.health.max_health * 0.9: call_out("the guardian did not fall by blows")
