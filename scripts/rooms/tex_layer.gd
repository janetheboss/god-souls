class_name TexLayer
extends Node2D
## Draws one texture over a rect (tiled or stretched), optionally additive and pulsing. Used for glow, vignette, hazards.

var tex: Texture2D
var rect: Rect2 = Rect2(0, 0, 1200, 660)
var tiled: bool = true
var base_alpha: float = 1.0
var pulse: float = 0.0       ## 0 = static; otherwise alpha oscillates with this amplitude
var scroll: Vector2 = Vector2.ZERO
var tint: Color = Color.WHITE
var _t: float = 0.0

func _ready() -> void:
	if pulse > 0.0 or scroll != Vector2.ZERO:
		set_process(true)
	else:
		set_process(false)

func make_additive() -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m

## A pool of firelight on the floor around p.
static func light(parent: Node, p: Vector2, radius: float, col: Color, strength: float = 0.5, flicker: float = 0.12) -> TexLayer:
	var l := TexLayer.new()
	l.tex = WeaponArt.glow()
	l.rect = Rect2(p.x - radius, p.y - radius * 0.7, radius * 2.0, radius * 1.4)
	l.tiled = false
	l.tint = col
	l.base_alpha = strength
	l.pulse = flicker
	l._t = p.x + p.y   # out of step with its neighbours
	l.make_additive()
	parent.add_child(l)
	return l

const POOL := """
shader_type canvas_item;
uniform sampler2D surf : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 box;      // rect in local px: x, y, w, h
uniform vec4 rim : source_color;
uniform vec2 flow;
varying vec2 lp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 q = lp - box.xy;
	vec2 e = min(q, box.zw - q);
	float corner = 26.0;   // rounded corners, then a ragged bank
	vec2 c = max(vec2(corner) - e, vec2(0.0));
	float d = min(min(e.x, e.y), corner - length(c)) - 9.0 * n(lp * 0.09) - 4.0 * n(lp * 0.27);
	vec3 s = texture(surf, lp / 360.0 + flow * TIME + 0.02 * vec2(n(lp * 0.03 + TIME * 0.3), n(lp * 0.03 - TIME * 0.25))).rgb;
	s *= 0.9 + 0.2 * sin(TIME * 1.7 + lp.x * 0.02);
	float bank = 1.0 - smoothstep(0.0, 9.0, d);
	s = mix(s, rim.rgb * 0.22, bank * 0.75);              // scorched edge
	s += rim.rgb * 0.2 * smoothstep(5.0, 9.0, d) * (1.0 - smoothstep(9.0, 17.0, d));   // a lit lip keeps the danger area clear
	COLOR = vec4(s, smoothstep(-2.0, 2.0, d));
}
"""
static var _pool_shader: Shader

## A hazard pool: surface texture with a ragged lit bank filling r (the danger rect).
static func pool(parent: Node, r: Rect2, surface: Texture2D, rim: Color, flow: Vector2) -> void:
	if _pool_shader == null:
		_pool_shader = Shader.new()
		_pool_shader.code = POOL
	var l := TexLayer.new()
	l.tex = surface
	l.rect = r
	l.tiled = false
	var m := ShaderMaterial.new()
	m.shader = _pool_shader
	m.set_shader_parameter("surf", surface)
	m.set_shader_parameter("box", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	m.set_shader_parameter("rim", rim)
	m.set_shader_parameter("flow", flow)
	l.material = m
	parent.add_child(l)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	if tex == null:
		return
	var a := base_alpha * (1.0 + pulse * sin(_t * 1.7)) if pulse > 0.0 else base_alpha
	var c := Color(tint.r, tint.g, tint.b, clampf(a, 0.0, 1.0))
	if tiled:
		var ts := tex.get_size()
		var off := Vector2(fposmod(scroll.x * _t, ts.x), fposmod(scroll.y * _t, ts.y))
		var x := rect.position.x + off.x - ts.x
		while x < rect.end.x:
			var y := rect.position.y + off.y - ts.y
			while y < rect.end.y:
				var dst := Rect2(Vector2(x, y), ts)
				var clip := dst.intersection(rect)
				if clip.size.x > 0.0 and clip.size.y > 0.0:
					draw_texture_rect_region(tex, clip, Rect2(clip.position - dst.position, clip.size), c)
				y += ts.y
			x += ts.x
	else:
		draw_texture_rect(tex, rect, false, c)
