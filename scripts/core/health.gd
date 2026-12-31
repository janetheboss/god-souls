class_name Health
extends Node
## Reusable health component: damage, i-frames, death.

const NO_BLOW := 1e11       ## from here on it is nobody's blow: the game itself ends it (Room)

signal changed(current: float, maximum: float)
signal damaged(amount: float)
signal died

@export var max_health: float = 100.0:
	set(v):
		if not Twin.fits(max_health, _max2): _touched = true      # changed since the game last wrote it
		max_health = v
		_max2 = Twin.of(v)
@export var hit_invuln_time: float = 0.0  ## i-frames after taking a hit

var current: float:
	set(v):
		if not Twin.fits(current, _current2): _touched = true      # changed since the game last wrote it
		current = v
		_current2 = Twin.of(v)
var _max2: float = Twin.of(100.0)      ## both once more, disguised (Twin)
var _current2: float = Twin.of(0.0)
var _touched: bool = false
var invulnerable: bool = false  ## set externally (e.g. dash)
var god: bool = false  ## debug
var heal_scale: float = 1.0  ## healing received (heal_recv)
var hit_taken: float = 0.0   ## the health the last damage actually took
var taken: float = 0.0       ## everything ever dealt to it, whole blows, however little it had left; but none counts for more than its whole life
var fought: float = 0.0      ## seconds it was under blows: a pause counts for two at most
var _struck: int = -1
var ward: float = 0.0        ## a shield: spent before his life, fading slowly
var saver: Callable = Callable()   ## asked before he dies; true = he does not
var _iframes: float = 0.0

func _ready() -> void:
	current = max_health

## Has nobody but the game changed them?
func honest() -> bool: return not _touched and Twin.fits(current, _current2) and Twin.fits(max_health, _max2) and current <= max_health * 1.001 + 0.01

func is_dead() -> bool:
	return current <= 0.0

## Returns true if damage was applied.
func take_damage(amount: float, ignore_iframes: bool = false) -> bool:
	if is_dead() or invulnerable or god or (_iframes > 0.0 and not ignore_iframes) or amount <= 0.0:
		return false
	if amount < NO_BLOW:
		taken += minf(amount, max_health)
		var now := Engine.get_physics_frames()
		if _struck >= 0: fought += minf((now - _struck) / 60.0, 2.0)
		_struck = now
	var kept := minf(ward, amount)
	ward -= kept
	amount -= kept
	hit_taken = minf(amount, current)
	current = maxf(current - amount, 0.0)
	_iframes = hit_invuln_time
	damaged.emit(amount)
	changed.emit(current, max_health)
	if is_dead() and not (saver.is_valid() and saver.call()):
		died.emit()
	return true

## A moment nothing can hurt (a blink).
func grace(sec: float) -> void:
	_iframes = maxf(_iframes, sec)

func reset() -> void:
	current = max_health
	ward = 0.0
	_iframes = 0.0
	invulnerable = false
	changed.emit(current, max_health)

func _process(delta: float) -> void:
	_iframes = maxf(_iframes - delta, 0.0)
	ward = maxf(ward - max_health * 0.03 * delta, 0.0)

func heal(amount: float) -> void:
	if is_dead():
		return
	current = minf(current + amount * heal_scale, max_health)
	changed.emit(current, max_health)

## What his blows and kills give back, whatever gives it: so much of his life a second in all, for he strikes many, and ever faster.
const WON := 0.045
var _won: float = 0.0        ## how much of that is left just now (a second and a half's worth at most)
var _won_at: float = -1000.0
func win(amount: float) -> void:
	var now := Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)
	_won = minf(_won + (now - _won_at) * WON * max_health, max_health * WON * 1.5)
	_won_at = now
	if is_dead() or amount <= 0.0: return
	var got := minf(minf(amount * heal_scale, _won), max_health - current)
	_won -= got
	current += got
	changed.emit(current, max_health)

## Change max health, raising current by the same delta (used by upgrades).
func set_max(new_max: float) -> void:
	var delta := new_max - max_health
	max_health = new_max
	current = clampf(current + maxf(delta, 0.0), 0.0, max_health)
	changed.emit(current, max_health)
