class_name Pace
extends Node
## Keeps the pictures even. The screen shows so many a second; a computer that cannot make as many shows some of them twice as long as others, runs hot over it, and slows
## itself down on top: that is what stutters. So when it falls behind, the next whole part of the screen's rate is taken (72 of 144), and a higher one again only when
## there has been time to spare for a good while. The settings say what is wanted at most (Game.pace).

const LATE := 0.15          ## share of a second's pictures that may come too late
const SPARE := 0.62         ## of the time a picture has at the higher rate, the work may take so much for it to be tried
const LEAST := 60.0         ## pictures a second: never fewer

static var one: Pace = null
var rate: float = 60.0      ## the screen's
var least: int = 1          ## the smallest part that is wanted: 1 every picture, 2 every other
var part: int = 1           ## the one taken now
var _behind: int = 0        ## seconds in a row it was late
var _ahead: int = 0         ## seconds in a row it had time to spare
var _wait: float = 0.0      ## seconds before a higher rate is tried again,
var _next: float = 15.0     ## and how many it will be the next time: longer each time it did not hold
var _t: float = 0.0
var _all: int = 0
var _late: int = 0
var _work: float = 0.0
var _longest: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	one = self

## What is wanted: every picture the screen can show, or a calm part of them.
func want(screen: float, all: bool) -> void:
	rate = screen if screen > 0.0 else 60.0
	least = 1 if all else ceili(rate / 100.0)
	part = least
	_behind = 0
	_ahead = 0
	_wait = 0.0
	_next = 15.0
	_take()

func _take() -> void:
	Engine.max_fps = 0 if part == 1 else roundi(rate / part)

func _process(_d: float) -> void:
	var now := Time.get_ticks_usec() / 1000.0
	var took := now - _was
	_was = now
	if took > 1000.0: return
	_t += took / 1000.0
	_all += 1
	_late += int(took > 1000.0 * (part + 0.5) / rate)      # it has missed the moment it was made for
	_longest = maxf(_longest, took)
	_work += maxf(_card(), (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0)
	if _t < 1.0: return
	if _longest < 250.0 and DisplayServer.window_is_focused(): judge(float(_late) / _all, _work / _all, _t)      # (a floor is loading, or he is elsewhere: that says nothing)
	_t = 0.0
	_all = 0
	_late = 0
	_work = 0.0
	_longest = 0.0
var _was: float = 0.0

## Milliseconds the graphics card worked on the last picture.
var _seen: Dictionary = {}
func _card() -> float:
	var sum := 0.0
	for v in [get_tree().root, Puppets._one if is_instance_valid(Puppets._one) else null, Spells.now._vp if Spells.ready() else null]:
		if v == null: continue
		var id: RID = (v as Viewport).get_viewport_rid()
		if not _seen.has(id):
			_seen[id] = true
			RenderingServer.viewport_set_measure_render_time(id, true)
		sum += RenderingServer.viewport_get_measured_render_time_gpu(id)
	return sum

## Once a second: late: share of its pictures that came too late, work: ms spent on one, sec: how long it was.
func judge(late: float, work: float, sec: float) -> void:
	_wait = maxf(_wait - sec, 0.0)
	_behind = _behind + 1 if late > LATE else 0
	_ahead = _ahead + 1 if late < 0.03 and part > least and work < SPARE * 1000.0 * (part - 1) / rate else 0
	if _behind >= 2 and rate / (part + 1) >= LEAST:
		part += 1
		_wait = _next
		_next = minf(_next * 2.0, 240.0)
		_behind = 0
		_take()
	elif _ahead >= 5 and _wait <= 0.0:
		part -= 1
		_ahead = 0
		_take()
