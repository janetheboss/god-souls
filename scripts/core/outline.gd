class_name Outline
extends RefCounted
## Shared soft dark edge for creature sprites, so enemies, bosses and the dummy separate cleanly from busy floors.

const CODE := """
shader_type canvas_item;
uniform float width = 2.0;
uniform vec4 line_color : source_color = vec4(0.02, 0.01, 0.01, 0.6);
uniform float deep = 1.3;             // paintings were made light, for a shader that darkened them
uniform float rim_k = 0.55;           // how hard the edge catches it
uniform vec2 lamp = vec2(-9999.0);   // where the hero stands with his light
varying vec2 at;
varying vec4 tint;   // in fragment() COLOR already holds the picture: multiplying by it there would darken it twice
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; tint = COLOR; }
float lum(vec4 c) { return dot(c.rgb, vec3(0.3, 0.59, 0.11)) * c.a; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (TEXTURE_PIXEL_SIZE.x > 0.2) { COLOR = c * tint; }   // a drawn shape, not a painting
	else {
		float a = 0.0;
		for (int i = 0; i < 8; i++) {
			float an = float(i) * 0.785398;
			a = max(a, texture(TEXTURE, UV + vec2(cos(an), sin(an)) * TEXTURE_PIXEL_SIZE * width).a);
		}
		if (c.a < 0.2 && a > 0.2) { COLOR = vec4(line_color.rgb, line_color.a * a * tint.a); }
		else {
			// the painting stands in the light: its folds and edges turned to the hero's lamp catch it, the far side falls dark
			vec2 to = lamp - at;
			float far = length(to);
			vec2 d = to / max(far, 1.0);
			vec2 px = (dFdx(UV) * d.x + dFdy(UV) * d.y) * 2.2;
			vec4 fwd = texture(TEXTURE, UV + px); vec4 back = texture(TEXTURE, UV - px);
			float fold = lum(back) - lum(fwd);                          // a slope that faces the lamp
			float rim = clamp(c.a - texture(TEXTURE, UV + px * 2.4).a, 0.0, 1.0);
			float near = lamp.x < -9000.0 ? 0.6 : 1.0 - smoothstep(90.0, 620.0, far);
			vec3 lit = c.rgb * mix(0.7, 1.12, near) + c.rgb * fold * 1.6 * near + vec3(1.0, 0.72, 0.42) * rim * rim_k * near;
			COLOR = vec4(pow(max(lit, vec3(0.0)), vec3(deep)), c.a) * tint;
		}
	}
}
"""
## For the 3D bodies' sheet. It is more than twice as fine as the screen, so every pixel takes the mean of what it covers (else edges and
## cloth glitter); a soft dark line parts the figure from the floor, the hero's lamp gilds the side turned to it, and a cold light from
## behind runs along whatever looks up: that rim is what makes a figure read on any floor.
const SOLID := """
shader_type canvas_item;
uniform vec2 lamp = vec2(-9999.0);
uniform vec4 line_color : source_color = vec4(0.015, 0.008, 0.01, 0.85);
uniform vec3 cold = vec3(0.62, 0.78, 1.0);
uniform vec3 warm = vec3(1.0, 0.72, 0.4);
uniform vec4 glow : source_color = vec4(0.0);    // an edge of its own for the one who is meant
varying vec2 at;
varying vec4 tint;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; tint = COLOR; }
vec4 fine(sampler2D t, vec2 uv, vec2 x, vec2 y) {      // nine points of what one pixel covers, colour weighed by how solid it is
	vec4 s = vec4(0.0);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec4 c = texture(t, uv + (x * float(i) + y * float(j)) * 0.34); s += vec4(c.rgb * c.a, c.a); }
	return vec4(s.rgb / max(s.a, 0.001), s.a / 9.0);
}
void fragment() {
	if (TEXTURE_PIXEL_SIZE.x > 0.2) { COLOR = texture(TEXTURE, UV) * tint; }
	else {
		vec2 x = dFdx(UV); vec2 y = dFdy(UV);
		vec4 c = fine(TEXTURE, UV, x, y);
		float wide = 0.0;
		for (int i = 0; i < 8; i++) { float an = float(i) * 0.785398; wide += texture(TEXTURE, UV + (x * cos(an) + y * sin(an)) * 1.5).a; }
		wide = clamp(wide / 5.0, 0.0, 1.0);
		vec2 to = lamp - at; float far = length(to); vec2 d = to / max(far, 1.0);
		float near = lamp.x < -9000.0 ? 0.6 : 1.0 - smoothstep(90.0, 620.0, far);
		float up = clamp(c.a - texture(TEXTURE, UV - y * 2.6).a, 0.0, 1.0) + 0.45 * clamp(c.a - texture(TEXTURE, UV - y * 5.0 + x * 1.5).a, 0.0, 1.0);
		float side = clamp(c.a - texture(TEXTURE, UV + (x * d.x + y * d.y) * 3.2).a, 0.0, 1.0);
		vec3 k = c.rgb; float l = dot(k, vec3(0.3, 0.59, 0.11));
		k = k * mix(0.9, 1.1, near) + k * (1.0 - l) * 0.2;      // what is dark comes up a little, what is light stays
		k += (cold * up * 0.55 + warm * side * 0.6 * near) * (0.35 + l);
		k = mix(k, 1.0 - exp(-k * 1.5), smoothstep(0.35, 1.0, l));                       // steel and pale skin bend over before they burn out
		vec3 whole = mix(line_color.rgb, k, smoothstep(0.35, 0.8, c.a));
		COLOR = vec4(max(whole, vec3(0.0)), max(c.a, wide * line_color.a)) * tint;
		if (glow.a > 0.0) {
			float most = 0.0;      // only where the figure really ends: thin cloth is half to be seen through, and has no edge
			for (int i = 0; i < 12; i++) { float an = float(i) * 0.5236; most = max(most, texture(TEXTURE, UV + (x * cos(an) + y * sin(an)) * 2.2).a); }
			float line = smoothstep(0.6, 0.95, most) * (1.0 - smoothstep(0.25, 0.75, c.a)) * glow.a;
			COLOR = vec4(mix(COLOR.rgb, glow.rgb, line), max(COLOR.a, line));
		}
	}
}
"""
## Nothing but such an edge: the hero's, over foes and fire alike (Player._edge).
const EDGE := """
shader_type canvas_item;
uniform vec4 glow : source_color = vec4(1.0, 0.84, 0.48, 0.95);
varying float much;      // (in fragment() COLOR holds the picture already, and there is none where the edge lies)
void vertex() { much = COLOR.a; }
void fragment() {
	vec2 x = dFdx(UV); vec2 y = dFdy(UV);
	float most = 0.0; float own = 0.0;
	for (int i = 0; i < 12; i++) { float an = float(i) * 0.5236; most = max(most, texture(TEXTURE, UV + (x * cos(an) + y * sin(an)) * 2.2).a); }
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) own += texture(TEXTURE, UV + (x * float(i) + y * float(j)) * 0.34).a / 9.0;
	COLOR = vec4(glow.rgb, glow.a * much * smoothstep(0.6, 0.95, most) * (1.0 - smoothstep(0.25, 0.75, own)));
}
"""
static var _mat: ShaderMaterial
static var _solid: ShaderMaterial
static var _his: ShaderMaterial
static var _meant: ShaderMaterial

static func material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = CODE
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat

static func solid() -> ShaderMaterial:
	if _solid == null:
		_solid = ShaderMaterial.new()
		_solid.shader = Shader.new()
		_solid.shader.code = SOLID
	return _solid

## The foe he means (Player.means): with a red edge.
static func meant() -> ShaderMaterial:
	if _meant == null:
		_meant = ShaderMaterial.new()
		_meant.shader = solid().shader
		_meant.set_shader_parameter("glow", Color(1.0, 0.16, 0.08, 1.0))
	return _meant

static func his() -> ShaderMaterial:
	if _his == null:
		_his = ShaderMaterial.new()
		_his.shader = Shader.new()
		_his.shader.code = EDGE
	return _his

## Where the hero's light is now.
static func light(at: Vector2) -> void:
	for m in [material(), solid(), meant()]: (m as ShaderMaterial).set_shader_parameter("lamp", at)
