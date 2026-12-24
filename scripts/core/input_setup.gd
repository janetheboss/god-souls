class_name InputSetup
extends RefCounted
## Registers the input map in code so it is versionable and testable.
## Gameplay plane: 2D top-down (x/y). Aim = mouse position. Right button walks, left attacks, Q W E R cast, D drinks.

static var pad: bool = false   ## the last thing touched was a gamepad: menus put their focus somewhere, and he aims where he goes

## Told of every input (Screens, which never sleeps).
static func heard(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf((e as InputEventJoypadMotion).axis_value) > 0.4):
		pad = true
	elif e is InputEventMouseButton or e is InputEventKey or (e is InputEventMouseMotion and (e as InputEventMouseMotion).relative.length() > 3.0):
		pad = false

static func ensure() -> void:
	_key("move_left", KEY_LEFT); _key("move_right", KEY_RIGHT); _key("move_up", KEY_UP); _key("move_down", KEY_DOWN)
	_key("dash", KEY_SPACE)
	_key("stand", KEY_SHIFT)   # attack without running up
	_key("pause", KEY_ESCAPE)
	_key("reload", KEY_X)
	_key("interact", KEY_G)
	_key("potion", KEY_D)
	_key("ultimate", KEY_F)
	_key("summon", KEY_C)
	_key("debug", KEY_F1)
	for i in 4:
		_key("skill_%d" % (i + 1), [KEY_Q, KEY_W, KEY_E, KEY_R][i])
	_key("inventory", KEY_I)
	_key("next_weapon", KEY_TAB)
	_pad_axis("move_left", JOY_AXIS_LEFT_X, -1.0); _pad_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_pad_axis("move_up", JOY_AXIS_LEFT_Y, -1.0); _pad_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)
	_pad_axis("aim_left", JOY_AXIS_RIGHT_X, -1.0); _pad_axis("aim_right", JOY_AXIS_RIGHT_X, 1.0)
	_pad_axis("aim_up", JOY_AXIS_RIGHT_Y, -1.0); _pad_axis("aim_down", JOY_AXIS_RIGHT_Y, 1.0)
	_pad_axis("attack", JOY_AXIS_TRIGGER_RIGHT, 1.0); _pad_btn("attack", JOY_BUTTON_RIGHT_SHOULDER)
	_pad_axis("potion", JOY_AXIS_TRIGGER_LEFT, 1.0); _pad_btn("potion", JOY_BUTTON_LEFT_SHOULDER)
	_pad_btn("dash", JOY_BUTTON_A); _pad_btn("interact", JOY_BUTTON_X); _pad_btn("reload", JOY_BUTTON_Y); _pad_btn("pause", JOY_BUTTON_START)
	_pad_btn("ultimate", JOY_BUTTON_B); _pad_btn("summon", JOY_BUTTON_DPAD_UP)
	_pad_btn("skill_1", JOY_BUTTON_DPAD_LEFT); _pad_btn("skill_2", JOY_BUTTON_DPAD_RIGHT); _pad_btn("skill_3", JOY_BUTTON_DPAD_DOWN); _pad_btn("skill_4", JOY_BUTTON_RIGHT_STICK)
	_pad_btn("inventory", JOY_BUTTON_BACK)
	_pad_btn("ui_accept", JOY_BUTTON_A); _pad_btn("ui_cancel", JOY_BUTTON_B)   # the engine gives menus the cross but no buttons
	_mouse("attack", MOUSE_BUTTON_LEFT)
	_mouse("walk", MOUSE_BUTTON_RIGHT)

static func _add(action: String, ev: InputEvent) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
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
