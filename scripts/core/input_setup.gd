class_name InputSetup
extends RefCounted
## Registers the input map in code so it is versionable and testable.
## Gameplay plane: 2D top-down (x/y). Aim = mouse position. Right button walks, left attacks, Q W E R cast, D drinks.
## A gamepad (an Xbox one, a PlayStation one, or any the engine knows): left stick walks, right stick aims, the right trigger strikes, the four
## spells lie on X Y B and the right shoulder, A dashes, the left shoulder drinks, the left trigger picks up and opens (PAD).

static var pad: bool = false   ## the last thing touched was a gamepad: menus put their focus somewhere, and he aims by its sticks
static var device: int = 0     ## which one
static var sony: bool = false  ## it has crosses and circles where others have letters

## action -> its button, in Xbox words; SONY turns them into PlayStation's.
const PAD: Dictionary = {"attack": "RT", "skill_1": "X", "skill_2": "Y", "skill_3": "B", "skill_4": "RB", "dash": "A", "potion": "LB", "interact": "LT", "reload": "D-pad down", "next_class": "D-pad right", "inventory": "View", "pause": "Menu",
	"ui_accept": "A", "ui_cancel": "B", "ui_other": "X", "ui_tab": "Y", "ui_prev": "LB", "ui_next": "RB", "ui_leaf_prev": "LT", "ui_leaf_next": "RT", "ui_read": "RS", "ui_side": "D-pad side"}
const SONY: Dictionary = {"A": "Cross", "B": "Circle", "X": "Square", "Y": "Triangle", "LB": "L1", "RB": "R1", "LT": "L2", "RT": "R2", "RS": "R", "View": "Create", "Menu": "Options"}
const KEYS: Dictionary = {"attack": "LMB", "skill_1": "Q", "skill_2": "W", "skill_3": "E", "skill_4": "R", "dash": "SPACE", "potion": "D", "interact": "G", "reload": "X", "next_class": "Tab", "inventory": "I", "pause": "Esc", "ui_other": "Right click"}

## What to press for it, in a word: on the keyboard, or on the gamepad he holds.
static func word(action: String) -> String:
	if not pad: return KEYS.get(action, "")
	var b: String = PAD.get(action, "")
	return SONY.get(b, b) if sony else b

## Told of every input (Screens, which never sleeps).
static func heard(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf((e as InputEventJoypadMotion).axis_value) > 0.4):
		if not pad or e.device != device: named(Input.get_joy_name(e.device))
		pad = true
		device = e.device
	elif e is InputEventMouseButton or e is InputEventKey or (e is InputEventMouseMotion and (e as InputEventMouseMotion).relative.length() > 3.0):
		pad = false

## Whose make it is, by the name it gives itself.
static func named(what: String) -> void:
	sony = ["ps3", "ps4", "ps5", "playstation", "dualsense", "dualshock", "sony", "wireless controller"].any(func(w: String) -> bool: return what.to_lower().contains(w)) and not what.to_lower().contains("xbox")

static func ensure() -> void:
	_key("move_left", KEY_LEFT); _key("move_right", KEY_RIGHT); _key("move_up", KEY_UP); _key("move_down", KEY_DOWN)
	_key("dash", KEY_SPACE)
	_key("stand", KEY_SHIFT)   # attack without running up
	_key("pause", KEY_ESCAPE)
	_key("reload", KEY_X)
	_key("interact", KEY_G)
	_key("potion", KEY_D)
	_key("debug", KEY_F1)
	for i in 4:
		_key("skill_%d" % (i + 1), [KEY_Q, KEY_W, KEY_E, KEY_R][i])
	_key("inventory", KEY_I)
	_key("spells", KEY_S)
	_key("next_class", KEY_TAB)
	_pad_axis("move_left", JOY_AXIS_LEFT_X, -1.0); _pad_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_pad_axis("move_up", JOY_AXIS_LEFT_Y, -1.0); _pad_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)
	_pad_axis("aim_left", JOY_AXIS_RIGHT_X, -1.0); _pad_axis("aim_right", JOY_AXIS_RIGHT_X, 1.0)
	_pad_axis("aim_up", JOY_AXIS_RIGHT_Y, -1.0); _pad_axis("aim_down", JOY_AXIS_RIGHT_Y, 1.0)
	_pad_axis("attack", JOY_AXIS_TRIGGER_RIGHT, 1.0); _pad_axis("interact", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_pad_btn("skill_1", JOY_BUTTON_X); _pad_btn("skill_2", JOY_BUTTON_Y); _pad_btn("skill_3", JOY_BUTTON_B); _pad_btn("skill_4", JOY_BUTTON_RIGHT_SHOULDER)
	_pad_btn("dash", JOY_BUTTON_A); _pad_btn("potion", JOY_BUTTON_LEFT_SHOULDER); _pad_btn("interact", JOY_BUTTON_DPAD_UP)
	_pad_btn("reload", JOY_BUTTON_DPAD_DOWN); _pad_btn("next_class", JOY_BUTTON_DPAD_RIGHT)
	_pad_btn("pause", JOY_BUTTON_START); _pad_btn("inventory", JOY_BUTTON_BACK); _pad_btn("inventory", JOY_BUTTON_TOUCHPAD)
	# menus: the engine gives them the cross and the left stick, but no buttons. other: what the right mouse button does; prev, next (the shoulders): the tabs
	# of a page, tab: the next one too; leaf (the triggers): the pages of a list
	_pad_btn("ui_accept", JOY_BUTTON_A); _pad_btn("ui_cancel", JOY_BUTTON_B); _pad_btn("ui_other", JOY_BUTTON_X); _pad_btn("ui_tab", JOY_BUTTON_Y)
	_pad_btn("ui_prev", JOY_BUTTON_LEFT_SHOULDER); _pad_btn("ui_next", JOY_BUTTON_RIGHT_SHOULDER)
	_pad_axis("ui_leaf_prev", JOY_AXIS_TRIGGER_LEFT, 1.0); _pad_axis("ui_leaf_next", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_key("ui_leaf_prev", KEY_PAGEUP); _key("ui_leaf_next", KEY_PAGEDOWN)
	_mouse("ui_other", MOUSE_BUTTON_RIGHT)
	_mouse("attack", MOUSE_BUTTON_LEFT)
	_mouse("walk", MOUSE_BUTTON_RIGHT)

static func _add(action: String, ev: InputEvent) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	ev.device = -1      # of every controller, not only of the first
	InputMap.action_add_event(action, ev)

static func _key(action: String, code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	_add(action, ev)

static func _mouse(action: String, button: MouseButton) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	_add(action, ev)

static func _pad_axis(action: String, axis: JoyAxis, dir: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = dir
	_add(action, ev)

static func _pad_btn(action: String, b: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = b
	_add(action, ev)
