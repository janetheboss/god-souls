class_name RiftGround
extends Polygon2D
## The ground of a rift floor, drawn from its map in one shader: painted flagstones, rock walls that rise at the back of every
## space (or, over a chasm, cliffs falling away below it), a dark rock mass beyond, shadows where they meet.

const CODE := """
shader_type canvas_item;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D ground_a : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ground_b : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D wall : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D abyss : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 span;            // map size in px
uniform vec2 plate = vec2(1200.0, 660.0);   // px one painted plate covers
uniform float rough = 0.0;    // how ragged the edges are, px
uniform float chasm = 0.0;    // 1: the floor hangs over an abyss
uniform vec4 accent : source_color;
const float H = 74.0;         // wall height, px
varying vec2 p;
void vertex() { p = VERTEX; }
// no sin(): its rounding differed between neighbouring cells and cut straight seams into the noise
float hash(vec2 q) { vec3 k = fract(vec3(q.xyx) * 0.1031); k += dot(k, k.yzx + 33.33); return fract((k.x + k.y) * k.z); }
float noise(vec2 q) { vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }
vec2 mirror(vec2 uv) { return abs(mod(uv + 1.0, 2.0) - 1.0); }   // tiles without a seam
float m(vec2 q) {
	vec2 r = rough * (vec2(noise(q * 0.021), noise(q * 0.021 + 37.0)) - 0.5) + rough * 0.16 * (vec2(noise(q * 0.07), noise(q * 0.07 + 11.0)) - 0.5);
	return texture(mask, (q + r) / span).r;
}
void fragment() {
	float here = m(p);
	vec3 c;
	if (here > 0.5) {
		vec2 uv = mirror(p / plate);
		float mixv = smoothstep(0.42, 0.58, noise(p / 900.0));
		c = mix(texture(ground_a, uv).rgb, texture(ground_b, mirror(p / plate * vec2(0.83, 0.91) + 0.37)).rgb, mixv);
		float near = min(m(p + vec2(30.0, 0.0)), min(m(p - vec2(30.0, 0.0)), min(m(p - vec2(0.0, 46.0)), m(p + vec2(0.0, 26.0)))));
		c *= 1.18 * mix(0.5, 1.0, smoothstep(0.1, 0.9, near)) * mix(0.6, 1.0, smoothstep(0.5, 0.95, here));
	} else {
		float t = -1.0;
		float up = 1.0 - chasm * 2.0;          // rock stands north of the floor; a cliff hangs south of it
		for (int i = 1; i <= 24; i++) {
			if (m(p + vec2(0.0, up * H * float(i) / 24.0)) > 0.5) { t = float(i) / 24.0; break; }
		}
		if (t > 0.0) {                          // the wall's face
			c = texture(wall, vec2(p.x / 560.0, (up * p.y / 560.0))).rgb;
			float lit = chasm > 0.5 ? mix(0.75, 0.05, t) : mix(0.5, 1.5, t);
			c *= lit;
			c += accent.rgb * 0.05 * (1.0 - t);
			c = mix(c, vec3(0.95, 0.9, 0.85) * dot(c, vec3(0.5)), smoothstep(0.93, 1.0, t) * (1.0 - chasm) * 0.6);   // a lit lip on top
		} else {
			float d = 0.0;
			for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; d = max(d, m(p + vec2(cos(a), sin(a)) * 70.0)); }
			vec3 rock = texture(wall, p / 760.0).rgb * mix(0.13, 0.42, d);
			vec3 deep = texture(abyss, mirror(p / vec2(1900.0, 1080.0))).rgb * 0.62;
			c = mix(rock, deep, chasm);
			float rim = m(p - vec2(0.0, 9.0));    // the near edge of the rock mass, seen from above
			c += (1.0 - chasm) * 0.16 * step(0.5, rim) * vec3(1.0, 0.92, 0.85);
		}
	}
	COLOR = vec4(c, 1.0) * COLOR;
}
"""
static var _shader: Shader

static func make(map: RiftMap, fd: Dictionary) -> RiftGround:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var g := RiftGround.new()
	var s := Vector2(map.w, map.h) * RiftMap.CELL
	g.polygon = PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)])
	var art := fd.art as int
	var ground: int = fd.get("ground", art)   # caves have natural rock underfoot, not the halls' flagstones
	var rock: int = fd.get("wall", art)
	var mt := ShaderMaterial.new()
	mt.shader = _shader
	mt.set_shader_parameter("mask", ImageTexture.create_from_image(map.image()))
	mt.set_shader_parameter("ground_a", WeaponArt.world("floor_%d_0" % ground))
	mt.set_shader_parameter("ground_b", WeaponArt.world("floor_%d_%d" % [ground, fd.get("second", 1)]))
	mt.set_shader_parameter("wall", WeaponArt.world("wall_%d" % rock))
	mt.set_shader_parameter("abyss", WeaponArt.world("abyss_%d" % art))
	mt.set_shader_parameter("span", s)
	mt.set_shader_parameter("plate", Vector2(1200, 660) * float(fd.get("plate", 1.0)))
	mt.set_shader_parameter("rough", 0.0 if map.layout == "dungeon" else 26.0)
	mt.set_shader_parameter("chasm", 1.0 if fd.get("chasm", false) else 0.0)
	mt.set_shader_parameter("accent", fd.accent)
	g.material = mt
	g.z_index = -20
	return g
