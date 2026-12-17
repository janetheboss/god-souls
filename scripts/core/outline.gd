class_name Outline
extends RefCounted
## Shared 1px-on-screen dark outline for creature sprites, so enemies, bosses and the dummy separate cleanly from busy floors.

const CODE := """
shader_type canvas_item;
uniform float width = 3.0;
uniform vec4 line_color : source_color = vec4(0.95, 0.85, 0.65, 0.5);
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float a = 0.0;
	for (int i = 0; i < 8; i++) {
		float an = float(i) * 0.785398;
		a = max(a, texture(TEXTURE, UV + vec2(cos(an), sin(an)) * TEXTURE_PIXEL_SIZE * width).a);
	}
	if (c.a < 0.2 && a > 0.2) { COLOR = vec4(line_color.rgb, line_color.a * a * COLOR.a); }
	else { COLOR = c * COLOR; }
}
"""
static var _mat: ShaderMaterial

static func material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = CODE
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat
