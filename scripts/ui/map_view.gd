class_name MapView
extends Control
## The rift's map: a window in the corner that goes along with him, and (map, M) the whole floor laid over the screen, through which he sees where he walks.
## What he has seen of the floor stands in Room.fog, a point for every cell: alpha its floor, green whether he has looked there at all. The shader makes smooth
## walls of it; where the known only ends, there is none.

const SMALL := Rect2(1036, 20, 226, 164)
const LARGE := Rect2(190, 84, 900, 460)
const NEAR := 5.4        ## px a cell is wide in the corner
const SHADER := """
shader_type canvas_item;
uniform sampler2D fog : filter_linear, repeat_disable;
uniform vec2 cells;
uniform vec2 from;
uniform vec2 span;
uniform vec2 hero;
uniform vec3 ink;
uniform float large;
vec4 soft(vec2 p) {      // round corners out of square cells (a cubic spline, in four looks)
	vec2 c = floor(p - 0.5) + 0.5, f = p - c, g = 1.0 - f;
	vec2 w0 = g * g * g / 6.0, w3 = f * f * f / 6.0;
	vec2 w1 = 2.0 / 3.0 - 0.5 * f * f * (2.0 - f), w2 = 1.0 - w0 - w1 - w3;
	vec2 a = w0 + w1, b = w2 + w3;
	vec2 pa = (c - 1.0 + w1 / a) / cells, pb = (c + 1.0 + w3 / b) / cells;
	return (texture(fog, pa) * a.x + texture(fog, vec2(pb.x, pa.y)) * b.x) * a.y + (texture(fog, vec2(pa.x, pb.y)) * a.x + texture(fog, pb) * b.x) * b.y;
}
void fragment() {
	vec2 p = from + UV * span;
	vec4 f = soft(p);
	if (p.x < 0.0 || p.y < 0.0 || p.x > cells.x || p.y > cells.y) f = vec4(0.0);
	float px = max(fwidth(f.a), 0.3 * fwidth(p.x));      // (a lone pillar is a dimple, no wall)
	float ground = smoothstep(-0.8, 0.8, (f.a - 0.5) / px);
	float known = smoothstep(0.62, 0.9, f.g);
	float wall = (1.0 - smoothstep(0.9, 2.1, abs(f.a - 0.5) / px)) * known;
	float rim = (1.0 - smoothstep(0.5, 0.95, f.a)) * ground * known;
	float close = exp(-dot(p - hero, p - hero) / 90.0);
	vec3 c = mix(ink * (0.30 + 0.16 * close), ink * 0.62, rim * 0.7);
	float a = ground * mix(0.78, 0.5, large);
	float dark = (1.0 - ground) * smoothstep(0.0, 0.6, f.a) * 0.5;      // the walls throw a little shade outwards: they stand off any floor
	c = mix(c, vec3(0.0), dark * (1.0 - wall));
	a = max(a, dark);
	c = mix(c, min(ink * 1.12 + 0.06, vec3(1.0)), wall);
	a = max(a, wall * 0.96);
	vec2 e = min(UV, 1.0 - UV) * span;      // it fades away towards its frame
	a *= smoothstep(0.0, 1.6, min(e.x, e.y));
	COLOR = vec4(c, a);
}
"""

var large: bool = false
var room: Room
var player: Player
var _t: float = 0.0
var _ground := ColorRect.new()
var _on := Control.new()
var _mat := ShaderMaterial.new()

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_mat.shader = Shader.new()
	_mat.shader.code = SHADER
	_ground.material = _mat
	for c: Control in [_ground, _on]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_on.draw.connect(_marks)

## Which part of the floor it shows, in cells.
func part() -> Rect2:
	if not large: return Rect2(player.global_position / RiftMap.CELL - SMALL.size / NEAR * 0.5, SMALL.size / NEAR)
	var all := Vector2(room.map.w, room.map.rows)
	var k := minf(LARGE.size.x / all.x, LARGE.size.y / all.y)
	var span := LARGE.size / k
	return Rect2((all - span) * 0.5, span)

func box() -> Rect2: return LARGE if large else SMALL

func show_it(p: Player, rm: Room, delta: float) -> void:
	visible = rm != null and p != null and rm.fog_tex != null
	if not visible: return
	_t += delta
	player = p
	room = rm
	var b := box()
	for c: Control in [_ground, _on]:
		c.position = b.position
		c.size = b.size
	var q := part()
	var ink: Color = (rm.fd.accent as Color).lerp(Color(0.86, 0.82, 0.74), 0.62)
	for u in [["fog", rm.fog_tex], ["cells", Vector2(rm.map.w, rm.map.h)], ["from", q.position], ["span", q.size], ["hero", p.global_position / RiftMap.CELL], ["ink", Vector3(ink.r, ink.g, ink.b)], ["large", 1.0 if large else 0.0]]:
		_mat.set_shader_parameter(u[0], u[1])
	_on.queue_redraw()

## A place of the room on the map, in px from its corner.
func at(p: Vector2) -> Vector2:
	var q := part()
	return (p / RiftMap.CELL - q.position) / q.size * box().size

## What stands on it: [where, what sort, its colour, whether it is still pointed at from beyond the edge, its name on the large one].
func marks() -> Array:
	var out: Array = []
	for t in room.things:
		var to: Vector2 = t.pos
		if t.has("sign"): out.append([to, "tree", Auras.HOLY, true, "The Burning Tree"])      # known from the start
		elif not _seen(to): continue
		elif t.has("way"): out.append([to, "gate", Color(0.55, 0.78, 1.0), true, "The way down"])
		elif t.has("back"): out.append([to, "gate", Color(0.95, 0.76, 0.42), false, "The way back"])
		elif t.has("loot"): out.append([to, "loot", ItemData.RANK_COLOR[ItemData.rank_of(t.loot.item)] if ItemData.rank_of(t.loot.item) > 0 else ItemData.color(t.loot.item), false, ""])
		else: out.append([to, "find", Color(0.6, 1.0, 0.7), false, ""])
	for e in room.enemies:
		if not is_instance_valid(e) or e.asleep or e.health.is_dead(): continue
		if e is Boss: out.append([e.global_position, "boss", Color(1.0, 0.25, 0.16), true, ""])
		elif e.elite: out.append([e.global_position, "foe", Color(1.0, 0.76, 0.25) if e.kind == "leader" else Color(0.42, 0.68, 1.0), false, ""])
	if room.state == "cleared": out.append([room.portal, "gate", Color(0.55, 0.78, 1.0), true, "The way out" if room.way.is_empty() else "The way down"])
	return out

func _seen(p: Vector2) -> bool:
	var c := room.map.cell_of(p)
	return Rect2i(0, 0, room.fog.get_width(), room.fog.get_height()).has_point(c) and room.fog.get_pixelv(c).a > 0.0 and (c.y < room.map.rows or player.global_position.y > room.map.rows * RiftMap.CELL)

func _marks() -> void:
	if room == null or not is_instance_valid(room) or not is_instance_valid(player): return
	var inside := Rect2(Vector2.ZERO, box().size)
	var k := 1.35 if large else 1.0
	for m in marks():
		var p := at(m[0] as Vector2)
		var beyond := not inside.grow(-7.0).has_point(p)
		if beyond:
			if not m[3]: continue
			var c := inside.get_center()      # where the line to it leaves the map
			var d := p - c
			p = c + d * minf((inside.size.x * 0.5 - 10.0) / maxf(absf(d.x), 0.01), (inside.size.y * 0.5 - 10.0) / maxf(absf(d.y), 0.01))
		_mark(p, m[1] as String, m[2] as Color, k * (0.8 if beyond else 1.0))
		if large and m[4] != "":
			var f := UiTheme.get_theme().default_font
			var w := f.get_string_size(m[4] as String, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			var to := Vector2(clampf(p.x - w * 0.5, 0.0, inside.size.x - w), p.y + 24.0)
			_on.draw_string_outline(f, to, m[4], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color(0, 0, 0, 0.9))
			_on.draw_string(f, to, m[4], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, m[2])
	var them := room.heroes.filter(func(h: Player) -> bool: return is_instance_valid(h) and h != player)
	for h: Player in them + [player]:
		var p := at(h.global_position)
		if inside.has_point(p): _arrow(p, h.facing.angle(), Color(1.0, 0.97, 0.88) if h == player else ClassData.get_def(h.weapons.cls).color as Color, k * (1.0 if h == player else 0.85))

func _shape(p: Vector2, pts: Array, col: Color, turn: float = 0.0, s: float = 1.0) -> void:
	var line := PackedVector2Array(pts.map(func(q: Vector2) -> Vector2: return p + (q * s).rotated(turn)))
	_on.draw_colored_polygon(line, col)
	line.append(line[0])
	_on.draw_polyline(line, Color(0.03, 0.02, 0.02, 0.95), 1.2, true)

func _arrow(p: Vector2, way: float, col: Color, s: float) -> void:
	_on.draw_circle(p, 9.0 * s, Color(col.r, col.g, col.b, 0.13))
	_shape(p, [Vector2(8.5, 0), Vector2(-5.5, 5.6), Vector2(-2.6, 0), Vector2(-5.5, -5.6)], col, way, s)

func _mark(p: Vector2, sort: String, col: Color, s: float) -> void:
	var beat := 0.5 + 0.5 * sin(_t * 4.0)
	match sort:
		"tree":
			_on.draw_circle(p, (8.0 + 3.0 * beat) * s, Color(col.r, col.g, col.b, 0.16))
			var star: Array = []
			for i in 16: star.append(Vector2.from_angle(TAU * i / 16.0) * (8.5 if i % 4 == 0 else 5.6 if i % 2 == 0 else 3.6))
			_shape(p, star, col, 0.0, s)
		"gate":      # an arch, and light in it
			_on.draw_circle(p, (8.0 + 2.5 * beat) * s, Color(col.r, col.g, col.b, 0.2))
			var arch: Array = [Vector2(-5, 6)]
			for i in 7: arch.append(Vector2(0, -1.5) + Vector2.from_angle(PI + PI * i / 6.0) * 5.0)
			arch.append(Vector2(5, 6))
			_shape(p, arch, col.darkened(0.35), 0.0, s)
			_on.draw_rect(Rect2(p + Vector2(-2.2, -3.0) * s, Vector2(4.4, 9.0) * s), col.lightened(0.45 + 0.25 * beat))
		"boss":
			_on.draw_circle(p, (9.0 + 3.0 * beat) * s, Color(col.r, col.g, col.b, 0.25))
			_shape(p, [Vector2(-7, -7), Vector2(-3.2, -3.8), Vector2(3.2, -3.8), Vector2(7, -7), Vector2(5.4, 1.2), Vector2(2.6, 6.4), Vector2(-2.6, 6.4), Vector2(-5.4, 1.2)], col, 0.0, s)
			for x in [-2.2, 2.2]: _on.draw_circle(p + Vector2(x, 0.6) * s, 1.3 * s, Color(0.05, 0.0, 0.0))
		"foe": _shape(p, [Vector2(-4.4, -4.6), Vector2(-1.8, -2.6), Vector2(1.8, -2.6), Vector2(4.4, -4.6), Vector2(3.4, 1.2), Vector2(0, 4.8), Vector2(-3.4, 1.2)], col, 0.0, s)
		"loot": _shape(p, [Vector2(0, -4.8), Vector2(3.6, 0), Vector2(0, 4.8), Vector2(-3.6, 0)], col, 0.0, s)
		_: _shape(p, [Vector2(-3.6, -3.0), Vector2(3.6, -3.0), Vector2(3.6, 3.4), Vector2(-3.6, 3.4)], col, 0.0, s)
