class_name InputSetup
extends RefCounted
## Registers the input map in code so it is versionable and testable.
## Gameplay plane: 2D top-down (x/y). Aim = mouse position. Right button walks, left attacks, Q W E R cast, D drinks.
## A gamepad (an Xbox one, a PlayStation one, or any the engine knows): left stick walks, right stick aims, the right trigger strikes, the four
## spells lie on X Y B and the right shoulder, A dashes, the left shoulder drinks, the left trigger picks up and opens (PAD).

static var pad: bool = false   ## the last thing touched was a gamepad: menus put their focus somewhere, and he aims by its sticks
static var device: int = 0     ## which one
static var sony: bool = false  ## it has crosses and circles where others have letters

## action -> its button at first, in Xbox words; SONY turns them into PlayStation's.
const PAD: Dictionary = {"attack": "RT", "skill_1": "X", "skill_2": "Y", "skill_3": "B", "skill_4": "RB", "dash": "A", "potion": "LB", "interact": "LT", "reload": "D-pad down", "next_class": "D-pad right", "map": "D-pad left", "inventory": "View", "pause": "Menu",
	"ui_accept": "A", "ui_cancel": "B", "ui_other": "X", "ui_tab": "Y", "ui_prev": "LB", "ui_next": "RB", "ui_leaf_prev": "LT", "ui_leaf_next": "RT", "ui_read": "RS", "ui_side": "D-pad side"}
const SONY: Dictionary = {"A": "Cross", "B": "Circle", "X": "Square", "Y": "Triangle", "LB": "L1", "RB": "R1", "LT": "L2", "RT": "R2", "RS": "R", "View": "Create", "Menu": "Options"}
const KEYS: Dictionary = {"attack": "LMB", "walk": "RMB", "skill_1": "Q", "skill_2": "W", "skill_3": "E", "skill_4": "R", "dash": "SPACE", "potion": "D", "interact": "G", "reload": "X", "stand": "Shift", "next_class": "Tab", "inventory": "I", "spells": "S", "map": "M",
	"move_up": "Up", "move_left": "Left", "move_down": "Down", "move_right": "Right", "pause": "Esc", "ui_other": "Right click"}

## What he may lay on another key or button (Settings): [action, what it does, on the keyboard, on the gamepad]. Menus and Esc stay as they are.
const FREE: Array = [["attack", "Strike", true, true], ["walk", "Walk, held", true, false], ["skill_1", "First spell", true, true], ["skill_2", "Second spell", true, true], ["skill_3", "Third spell", true, true], ["skill_4", "Fourth spell", true, true],
	["dash", "Dash", true, true], ["potion", "Drink", true, true], ["interact", "Pick up, open", true, true], ["stand", "Strike without walking", true, false], ["reload", "Reload", true, true], ["inventory", "Inventory", true, false], ["spells", "Your spells", true, false], ["map", "The whole map", true, true],
	["next_class", "Next class, in the town", true, true], ["move_up", "Walk up", true, false], ["move_left", "Walk left", true, false], ["move_down", "Walk down", true, false], ["move_right", "Walk right", true, false]]
const BUTTONS: Dictionary = {"A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "X": JOY_BUTTON_X, "Y": JOY_BUTTON_Y, "LB": JOY_BUTTON_LEFT_SHOULDER, "RB": JOY_BUTTON_RIGHT_SHOULDER, "L3": JOY_BUTTON_LEFT_STICK, "R3": JOY_BUTTON_RIGHT_STICK,
	"D-pad up": JOY_BUTTON_DPAD_UP, "D-pad down": JOY_BUTTON_DPAD_DOWN, "D-pad left": JOY_BUTTON_DPAD_LEFT, "D-pad right": JOY_BUTTON_DPAD_RIGHT}
const TRIGGERS: Dictionary = {"LT": JOY_AXIS_TRIGGER_LEFT, "RT": JOY_AXIS_TRIGGER_RIGHT}
const MICE: Dictionary = {1: "LMB", 2: "RMB", 3: "MMB", 8: "Mouse 4", 9: "Mouse 5"}
static var keys: Dictionary = {}     ## action -> "k<key>" or "m<mouse button>", where it is not what it was at first
static var pads: Dictionary = {}     ## action -> its button in Xbox words, the same
static var _at_first: Dictionary = {}      ## action -> its key at first, written the same way

## What to press for it, in a word: on the keyboard, or on the gamepad he holds.
static func word(action: String) -> String:
	if not pad: return key_word(action)
	var b := button(action)
	return SONY.get(b, b) if sony else b

static func button(action: String) -> String: return pads.get(action, PAD.get(action, ""))
## The key it lies on now; what is no action is given back as it is.
static func key_word(action: String) -> String: return said(keys[action]) if keys.has(action) else KEYS.get(action, action if not PAD.has(action) else "")

static func said(code: String) -> String:
	if code.begins_with("m"): return MICE.get(int(code.substr(1)), "Mouse " + code.substr(1))
	var k := int(code.substr(1)) as Key
	var shown := DisplayServer.keyboard_get_keycode_from_physical(k) if DisplayServer.get_name() != "headless" else k      # as it is printed on his keyboard
	return {"Space": "SPACE", "Escape": "Esc", "CapsLock": "Caps", "BackSpace": "Back"}.get(OS.get_keycode_string(shown), OS.get_keycode_string(shown))

## The key or button in that event, written as a save keeps it; "" if it is none that can be taken.
static func code_of(e: InputEvent, of_pad: bool) -> String:
	if of_pad:
		if e is InputEventJoypadButton and e.pressed: return str(BUTTONS.find_key(e.button_index)) if BUTTONS.values().has(e.button_index) else ""
		if e is InputEventJoypadMotion and e.axis_value > 0.6 and TRIGGERS.values().has(e.axis): return TRIGGERS.find_key(e.axis)
		return ""
	if e is InputEventKey and e.pressed and not e.echo and not e.physical_keycode in [KEY_ESCAPE, KEY_F1, KEY_NONE]: return "k%d" % e.physical_keycode
	if e is InputEventMouseButton and e.pressed and MICE.has(e.button_index): return "m%d" % e.button_index
	return ""

static func now_on(action: String, of_pad: bool) -> String:
	if of_pad: return button(action)
	return keys.get(action, _at_first.get(action, ""))

## Lays an action on it; whatever lay there takes the old one's place.
static func lay(action: String, code: String, of_pad: bool) -> void:
	var mine := pads if of_pad else keys
	var was := now_on(action, of_pad)
	for q in FREE:
		if q[0] != action and q[3 if of_pad else 2] and now_on(q[0], of_pad) == code: mine[q[0]] = was
	mine[action] = code
	for a in mine.keys(): if mine[a] == (PAD.get(a, "") if of_pad else _at_first.get(a, "")): mine.erase(a)
	_make()

## What a save says about them, whatever stands in it: only actions and keys there are, and no key for two.
static func clean(raw: Variant, of_pad: bool) -> Dictionary:
	var out := {}
	if not raw is Dictionary: return out
	for q in FREE:
		var v: Variant = raw.get(q[0])
		if not v is String or not q[3 if of_pad else 2]: continue
		if (BUTTONS.has(v) or TRIGGERS.has(v)) if of_pad else ((v as String).length() > 1 and (v as String).substr(1).is_valid_int() and (v[0] == "k" or v[0] == "m" and MICE.has(int((v as String).substr(1))))): out[q[0]] = v
	ensure()
	var seen := {}
	for q in FREE:
		if not q[3 if of_pad else 2]: continue
		var on: String = out.get(q[0], PAD.get(q[0], "") if of_pad else _at_first.get(q[0], ""))
		if seen.has(on) and q[0] != "map": return {}      # two on one: as it was at first (the map came later: a key laid before it stays)
		seen[on] = true
	return out

static func apply(st: Dictionary) -> void:
	ensure()
	keys = (st.get("keys", {}) as Dictionary).duplicate()
	pads = (st.get("pads", {}) as Dictionary).duplicate()
	_make()

## All of the map anew: as it was at first, and then his own.
static func _make() -> void:
	for a in KEYS.keys() + PAD.keys(): if InputMap.has_action(a) and not (a as String).begins_with("ui_a") and a != "ui_cancel": InputMap.action_erase_events(a)
	_first()
	for a in keys:
		_forget(a, false)
		var n := int((keys[a] as String).substr(1))
		if (keys[a] as String).begins_with("m"): _mouse(a, n as MouseButton)
		else: _key(a, n as Key)
	for a in pads: _forget(a, true)
	for a in pads.keys() + (["interact"] if not pads.has("interact") else []):      # (up on the cross picks up too, as long as nothing else lies there)
		if BUTTONS.has(button(a)): _pad_btn(a, BUTTONS[button(a)])
		elif TRIGGERS.has(button(a)): _pad_axis(a, TRIGGERS[button(a)], 1.0)
	if pads.values().has("D-pad up") and not pads.get("interact", "") == "D-pad up":
		for e in InputMap.action_get_events("interact"): if e is InputEventJoypadButton: InputMap.action_erase_event("interact", e)

static func _forget(action: String, of_pad: bool) -> void:
	for e in InputMap.action_get_events(action):
		if (e is InputEventJoypadButton or e is InputEventJoypadMotion) == of_pad: InputMap.action_erase_event(action, e)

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
	if not _at_first.is_empty(): return      # (every hero asks: what he has laid elsewhere stays there)
	_first()
	for q in FREE:
		for e in InputMap.action_get_events(q[0]):
			if e is InputEventKey: _at_first[q[0]] = "k%d" % e.physical_keycode
			elif e is InputEventMouseButton: _at_first[q[0]] = "m%d" % e.button_index

static func _first() -> void:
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
	_key("map", KEY_M)
	_pad_axis("move_left", JOY_AXIS_LEFT_X, -1.0); _pad_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_pad_axis("move_up", JOY_AXIS_LEFT_Y, -1.0); _pad_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)
	_pad_axis("aim_left", JOY_AXIS_RIGHT_X, -1.0); _pad_axis("aim_right", JOY_AXIS_RIGHT_X, 1.0)
	_pad_axis("aim_up", JOY_AXIS_RIGHT_Y, -1.0); _pad_axis("aim_down", JOY_AXIS_RIGHT_Y, 1.0)
	_pad_axis("attack", JOY_AXIS_TRIGGER_RIGHT, 1.0); _pad_axis("interact", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_pad_btn("skill_1", JOY_BUTTON_X); _pad_btn("skill_2", JOY_BUTTON_Y); _pad_btn("skill_3", JOY_BUTTON_B); _pad_btn("skill_4", JOY_BUTTON_RIGHT_SHOULDER)
	_pad_btn("dash", JOY_BUTTON_A); _pad_btn("potion", JOY_BUTTON_LEFT_SHOULDER); _pad_btn("interact", JOY_BUTTON_DPAD_UP)
	_pad_btn("reload", JOY_BUTTON_DPAD_DOWN); _pad_btn("next_class", JOY_BUTTON_DPAD_RIGHT); _pad_btn("map", JOY_BUTTON_DPAD_LEFT)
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
