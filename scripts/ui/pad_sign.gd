class_name PadSign
extends RefCounted
## The button for an action, drawn: the letter in its colour, PlayStation's four shapes, a shoulder's plate, or a key of the keyboard.

const FACE: Dictionary = {"A": Color(0.45, 0.85, 0.35), "B": Color(0.95, 0.35, 0.3), "X": Color(0.35, 0.6, 1.0), "Y": Color(1.0, 0.82, 0.25)}
const SONY: Dictionary = {"A": Color(0.55, 0.7, 1.0), "B": Color(1.0, 0.45, 0.45), "X": Color(0.95, 0.6, 0.85), "Y": Color(0.4, 0.9, 0.75)}

## A sign that stands on a page beside what it does, and only while a gamepad is in use.
class Mark extends Control:
	var action: String
	func _init(what: String, r: float = 11.0) -> void:
		action = what
		custom_minimum_size = Vector2(PadSign.wide(what, r, true) + 4.0, r * 2.0 + 2.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = InputSetup.pad
		draw.connect(func() -> void: PadSign.draw(self, action, size * 0.5, r))
	func _process(_delta: float) -> void:
		if visible != InputSetup.pad: visible = InputSetup.pad
		if visible and InputSetup.sony != (get_meta("sony", false) as bool):
			set_meta("sony", InputSetup.sony)
			queue_redraw()

## How broad the sign for it is. pad: as on a gamepad, whatever is in his hands.
static func wide(action: String, r: float, pad: bool = false) -> float:
	var b: String = InputSetup.PAD.get(action, "") if InputSetup.pad or pad else ""
	if FACE.has(b) or b == "RS" or b.begins_with("D-pad"): return r * 2.0 + 2.0
	return maxf(UiTheme.display().get_string_size(InputSetup.word(action) if InputSetup.pad else b, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(r * 1.25), 8)).x + r * 0.9, r * 2.0)

## r: half its height. at: its middle.
static func draw(on: CanvasItem, action: String, at: Vector2, r: float) -> void:
	var b: String = InputSetup.PAD.get(action, "") if InputSetup.pad else ""
	if b.begins_with("D-pad"):      # the cross, the arm that is meant lit
		for d in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
			var lit: bool = (d.x != 0.0 if b.ends_with("side") else {"up": Vector2.UP, "right": Vector2.RIGHT, "down": Vector2.DOWN, "left": Vector2.LEFT}.get(b.trim_prefix("D-pad "), Vector2.ZERO) == d)
			on.draw_line(at, at + d * r, Color(0, 0, 0, 0.9), r * 0.95)
			on.draw_line(at, at + d * (r - 1.5), Color(1.0, 0.86, 0.5) if lit else Color(0.36, 0.35, 0.37), r * 0.62)
		return
	if b == "RS":      # the right stick, up and down
		on.draw_circle(at, r + 1.5, Color(0, 0, 0, 0.9))
		on.draw_circle(at, r, Color(0.11, 0.11, 0.13))
		on.draw_circle(at, r * 0.42, Color(0.75, 0.72, 0.68))
		for y in [-1.0, 1.0]: on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, y * r * 0.92), at + Vector2(r * 0.32, y * r * 0.56), at + Vector2(-r * 0.32, y * r * 0.56)]), Color(1.0, 0.86, 0.5))
		return
	if not FACE.has(b):
		var says := InputSetup.word(action).replace("D-pad ", "")
		var f := UiTheme.display()
		var size := maxi(int(r * 1.25), 8)
		var w := maxf(f.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + r * 0.9, r * 2.0)
		if InputSetup.pad: on.draw_style_box(UiTheme.box(Color(0.1, 0.09, 0.1, 0.95), Color(0.75, 0.7, 0.62), 1, 5, 0), Rect2(at - Vector2(w * 0.5, r), Vector2(w, r * 2.0)))
		on.draw_string_outline(f, at + Vector2(-w * 0.5, size * 0.36), says, HORIZONTAL_ALIGNMENT_CENTER, w, size, 4, Color(0, 0, 0, 0.9))
		on.draw_string(f, at + Vector2(-w * 0.5, size * 0.36), says, HORIZONTAL_ALIGNMENT_CENTER, w, size, UiTheme.GOLD if not InputSetup.pad else Color(0.95, 0.92, 0.85))
		return
	var c: Color = (SONY if InputSetup.sony else FACE)[b]
	on.draw_circle(at, r + 1.5, Color(0, 0, 0, 0.9))
	on.draw_circle(at, r, Color(0.11, 0.11, 0.13))
	on.draw_arc(at, r - 0.5, 0.0, TAU, 28, Color(c, 0.75), 1.5, true)
	if not InputSetup.sony:
		var f := UiTheme.get_theme().default_font
		var size := int(r * 1.45)
		on.draw_string(f, at + Vector2(-r, size * 0.36), b, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, size, c)
		return
	var q := r * 0.48
	var w := maxf(r * 0.2, 1.6)
	match b:
		"A": for d in [Vector2(1, 1), Vector2(1, -1)]: on.draw_line(at - d * q, at + d * q, c, w, true)
		"B": on.draw_arc(at, q * 1.15, 0.0, TAU, 28, c, w, true)
		"X": on.draw_rect(Rect2(at - Vector2.ONE * q, Vector2.ONE * q * 2.0), c, false, w)
		"Y":
			var tri := [Vector2(0, -1.15), Vector2(1.1, 0.75), Vector2(-1.1, 0.75), Vector2(0, -1.15)].map(func(v: Vector2) -> Vector2: return at + v * q)
			on.draw_polyline(PackedVector2Array(tri), c, w, true)
