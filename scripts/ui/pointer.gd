class_name Pointer
extends Node
## The mouse pointer (art: tools/pointer.py). It is the system's own pointer in another dress, not something the game draws: no effect can lie
## over it and it never lags. Gold, and red while it is on a foe. Gone while a gamepad is played.

const SHARE := 0.063              ## of the window's height
const TIP := 5.0 / 128.0

var _is := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.size_changed.connect(func() -> void: _is = "")

func _process(_delta: float) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if InputSetup.pad else Input.MOUSE_MODE_VISIBLE
	var want := "pointer_foe" if on_foe() else "pointer"
	if want == _is: return
	_is = want
	var im := (load("res://art/ui/%s.png" % want) as Texture2D).get_image()
	if im.is_compressed(): im.decompress()
	var side := clampi(roundi(get_tree().root.size.y * SHARE), 40, 128)
	im.resize(side, side, Image.INTERPOLATE_LANCZOS)
	for shape in [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND]: Input.set_custom_mouse_cursor(ImageTexture.create_from_image(im), shape, Vector2.ONE * side * TIP)

func on_foe() -> bool:
	var g := get_parent() as Game
	if g == null or g.run == null or not is_instance_valid(g.run.player): return false
	var p := g.run.player
	p.pointed = p._foe_at(p.cursor()) if not InputSetup.pad and not g.run.over and not g.screens.open else null
	return p.pointed != null

func _exit_tree() -> void:      # the system would keep the pictures longer than the engine lives
	for shape in [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND]: Input.set_custom_mouse_cursor(null, shape)
