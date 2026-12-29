class_name Pilot
extends RefCounted
## What moves a hero: the player's own hands on whatever he touches last (the engine's actions), or, fed by hand, `held` (tests).

static var deaf: bool = false      ## a page is open while the game goes on (others are in the rift): what is pressed is meant for it
var by_hand: bool = false
var held: Dictionary = {}      ## action -> how far it is pressed, 0-1
var _now: Dictionary = {}
var _was: Dictionary = {}

func _init(hand: bool = false) -> void: by_hand = hand

## He holds a gamepad: he points a way, not at a place.
var pad: bool:
	get: return by_hand or InputSetup.pad

## Once a step of the game, before anything is asked.
func look() -> void:
	_was = _now
	_now = held.duplicate()

func pressed(a: String) -> bool: return not deaf and (_now.has(a) if by_hand else Input.is_action_pressed(a))
func just(a: String) -> bool: return not deaf and (_now.has(a) and not _was.has(a) if by_hand else Input.is_action_just_pressed(a))

func vector(left: String, right: String, up: String, down: String, dead: float = -1.0) -> Vector2:
	if deaf: return Vector2.ZERO
	if not by_hand: return Input.get_vector(left, right, up, down, dead)
	return Vector2((_now.get(right, 0.0) as float) - (_now.get(left, 0.0) as float), (_now.get(down, 0.0) as float) - (_now.get(up, 0.0) as float)).limit_length(1.0)
