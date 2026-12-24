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
static var _mat: ShaderMaterial
static var _solid: ShaderMaterial

static func material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = CODE
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat

## For 3D bodies: they are lit already, so the edge only glimmers.
static func solid() -> ShaderMaterial:
	if _solid == null:
		_solid = material().duplicate()
		_solid.set_shader_parameter("rim_k", 0.12)
		_solid.set_shader_parameter("deep", 1.0)
	return _solid

## Where the hero's light is now.
static func light(at: Vector2) -> void:
	material().set_shader_parameter("lamp", at)
	solid().set_shader_parameter("lamp", at)
