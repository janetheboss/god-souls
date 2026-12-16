class_name InputSetup
extends RefCounted
## Registers the input map in code so it is versionable and testable.
## Gameplay plane: 2D top-down (x/y). Aim = mouse position.

static func ensure() -> void:
	_key("move_left", KEY_A); _key("move_left", KEY_LEFT)
	_key("move_right", KEY_D); _key("move_right", KEY_RIGHT)
	_key("move_up", KEY_W); _key("move_up", KEY_UP)
	_key("move_down", KEY_S); _key("move_down", KEY_DOWN)
	_key("dash", KEY_SPACE); _key("dash", KEY_SHIFT)
	_key("pause", KEY_ESCAPE)
	_key("restart", KEY_R)
	_key("reload", KEY_Q)
	_key("interact", KEY_E)
	_key("debug", KEY_F1)
	_mouse("attack", MOUSE_BUTTON_LEFT)
	_mouse("special", MOUSE_BUTTON_RIGHT)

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
