class_name Looks
extends RefCounted
## What the player has chosen about the picture: window, how fine the 3D world is drawn, how large words are, how much the picture shakes. What stands here before
## anything is applied is how the game was made to look.

const WINDOWS: Array = [[0, "Full screen"], [1, "Full screen, exclusive"], [2, "Window"]]
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3200, 1800), Vector2i(3840, 2160)]
const QUALITY: Array = [[0, "Low"], [1, "Medium"], [2, "High"]]
const TEXT: Array = [[1.0, "Normal"], [1.15, "Large"], [1.3, "Very large"]]
const REST: Dictionary = {"window": 0, "size": 2, "quality": 2, "sharp": 1.0, "text": 1.0, "shake": 1.0}

static var quality: int = 2
static var text: float = 1.0
static var shake: float = 1.0
static var sharp: float = 1.0
static var scripted: bool = OS.get_cmdline_args().has("-s")      ## tests and tools leave the window alone

## A size of words, as he wants it.
static func words(size: int) -> int: return roundi(size * text)
## Beside the fight there is less room than on a page.
static func signs(size: int) -> int: return roundi(size * (1.0 + (text - 1.0) * 0.5))

static func shadowed() -> int: return [0, 1, Stage.SHADOWED][quality]
static func smooth(full: Viewport.MSAA) -> Viewport.MSAA: return [Viewport.MSAA_DISABLED, mini(full, Viewport.MSAA_2X), full][quality] as Viewport.MSAA

## What of a save's settings belongs here, whatever stands in it.
static func clean(raw: Dictionary) -> Dictionary:
	var texts := TEXT.map(func(q: Array) -> float: return q[0])
	var said := float(raw.get("text", 1.0))
	texts.sort_custom(func(a: float, b: float) -> bool: return absf(a - said) < absf(b - said))
	return {"window": clampi(int(raw.get("window", 0)), 0, 2), "size": clampi(int(raw.get("size", 2)), 0, SIZES.size() - 1), "quality": clampi(int(raw.get("quality", 2)), 0, 2),
		"sharp": clampf(float(raw.get("sharp", 1.0)), 0.5, 1.0), "text": texts[0], "shake": clampf(float(raw.get("shake", 1.0)), 0.0, 1.0)}

static func take(st: Dictionary) -> void:
	quality = st.get("quality", 2)
	text = st.get("text", 1.0)
	shake = st.get("shake", 1.0)
	sharp = st.get("sharp", 1.0)

## All of it, on what is there now. The window is touched only where there is one, and only if it is another than he wants.
static func apply(st: Dictionary, tree: SceneTree) -> void:
	take(st)
	if DisplayServer.get_name() == "headless": return
	var root := tree.root
	root.msaa_2d = Viewport.MSAA_DISABLED      # what is flat is painted with soft edges already: four times the work for nothing one could see
	fit(root, Viewport.MSAA_2X)
	if is_instance_valid(Puppets._one):
		fit(Puppets._one, Viewport.MSAA_4X)
		if is_instance_valid(Puppets._one._more): fit(Puppets._one._more, Viewport.MSAA_4X)
	if Spells.ready(): fit(Spells.now._vp, Viewport.MSAA_2X)
	for s in tree.get_nodes_in_group("stage"): (s as Stage).look()

static func fit(v: Viewport, full: Viewport.MSAA) -> void:
	v.msaa_3d = smooth(full)
	v.scaling_3d_scale = sharp

static func window(st: Dictionary) -> void:
	if DisplayServer.get_name() == "headless" or scripted: return
	var mode: int = [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN, DisplayServer.WINDOW_MODE_WINDOWED][st.get("window", 0)]
	if DisplayServer.window_get_mode() != mode and not (mode == DisplayServer.WINDOW_MODE_WINDOWED and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED): DisplayServer.window_set_mode(mode)
	if mode != DisplayServer.WINDOW_MODE_WINDOWED: return
	var area := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var size := SIZES[st.get("size", 2)].min(area.size)
	if DisplayServer.window_get_size() == size: return
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(area.position + (area.size - size) / 2)

## The sizes his screen has room for.
static func room() -> Array:
	var most := DisplayServer.screen_get_size() if DisplayServer.get_name() != "headless" else SIZES[-1]
	return range(SIZES.size()).filter(func(i: int) -> bool: return i == 0 or SIZES[i].x <= most.x and SIZES[i].y <= most.y).map(func(i: int) -> Array: return [i, "%d x %d" % [SIZES[i].x, SIZES[i].y]])
