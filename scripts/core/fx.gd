class_name Fx
extends Node2D
## Short-lived VFX/placeholder drawn in code. Production particles/sprites can replace these.

var kind: String = "ring"
var dur: float = 0.25
var t: float = 0.0
var color: Color = Color.WHITE
var radius: float = 50.0
var arc_deg: float = 100.0
var length: float = 100.0
var width: float = 10.0
var dir: Vector2 = Vector2.RIGHT
var txt: String = ""

static func _make(parent: Node, pos: Vector2, k: String, c: Color, d: float) -> Fx:
	if parent == null or not is_instance_valid(parent):
		return null
	var f := Fx.new()
	f.kind = k
	f.color = c
	f.dur = d
	f.position = pos
	f.z_index = 20
	parent.add_child(f)
	return f

static func slash(parent: Node, pos: Vector2, d: Vector2, r: float, arc: float, c: Color, dur: float = 0.18) -> void:
	var f := _make(parent, pos, "slash", c, dur)
	if f: f.dir = d; f.radius = r; f.arc_deg = arc

static func ring(parent: Node, pos: Vector2, r: float, c: Color, dur: float = 0.35) -> void:
	var f := _make(parent, pos, "ring", c, dur)
	if f: f.radius = r

static func beam(parent: Node, pos: Vector2, d: Vector2, l: float, w: float, c: Color, dur: float = 0.15) -> void:
	var f := _make(parent, pos, "beam", c, dur)
	if f: f.dir = d; f.length = l; f.width = w

static func burst(parent: Node, pos: Vector2, c: Color, n: int = 8, r: float = 40.0) -> void:
	var f := _make(parent, pos, "burst", c, 0.35)
	if f: f.radius = r; f.width = n

static func popup(parent: Node, pos: Vector2, s: String, c: Color) -> void:
	var f := _make(parent, pos, "text", c, 0.7)
	if f: f.txt = s

func _process(delta: float) -> void:
	t += delta
	if t >= dur:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var k := clampf(t / dur, 0.0, 1.0)
	var c := Color(color.r, color.g, color.b, (1.0 - k) * (0.5 if kind == "slash" else 1.0))
	match kind:
		"slash":
			var a := dir.angle()
			var half := deg_to_rad(arc_deg) * 0.5
			draw_arc(Vector2.ZERO, radius * (0.7 + 0.3 * k), a - half, a + half, 20, c, 6.0 * (1.0 - k) + 1.0)
		"ring":
			draw_arc(Vector2.ZERO, radius * k, 0.0, TAU, 36, c, 5.0)
		"beam":
			draw_line(Vector2.ZERO, dir * length, c, width * (1.0 - k) + 1.0)
		"burst":
			for i in int(width):
				var a := TAU * i / width + 0.3
				draw_line(Vector2.from_angle(a) * radius * k * 0.5, Vector2.from_angle(a) * radius * (0.4 + k), c, 3.0 * (1.0 - k) + 1.0)
		"text":
			draw_string(ThemeDB.fallback_font, Vector2(-10, -22.0 * k), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)
