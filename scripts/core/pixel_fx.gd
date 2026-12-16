class_name PixelFx
extends CanvasLayer
## Whole-screen pixel-art pass (GPU shader): snaps the final image to a chunky pixel grid, posterizes with ordered dither,
## and darkens pixel edges so every vector shape, sprite, font and UI panel reads as the same pixel art.

const SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform float block = 2.0;
uniform float levels = 48.0;
uniform float edge = 0.16;
float bayer(vec2 p) {
	int x = int(mod(p.x, 4.0)); int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return m[i] / 16.0 - 0.5;
}
vec3 fetch(vec2 cell, vec2 res) { return texture(screen_tex, (cell * block + block * 0.5) / res).rgb; }
void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 cell = floor(FRAGCOORD.xy / block);
	vec3 c = fetch(cell, res);
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float lx = dot(fetch(cell + vec2(1.0, 0.0), res), vec3(0.299, 0.587, 0.114));
	float ly = dot(fetch(cell + vec2(0.0, 1.0), res), vec3(0.299, 0.587, 0.114));
	float e = clamp((abs(l - lx) + abs(l - ly)) * 2.2 - 0.12, 0.0, 1.0);
	c *= 1.0 - edge * e;
	c = c * 1.06 - 0.02;
	c = floor(c * levels + bayer(cell) * 0.9 + 0.5) / levels;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
"""
var rect: ColorRect
var mat: ShaderMaterial

func _init() -> void:
	layer = 4   # below the HUD (5) and menus (10): text/UI stay crisp, only the world is pixelated
	rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	mat = ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	add_child(rect)

## size 1 = off; 2 = fine pixels (default); 3-4 = chunky. Scales with window height so the look is resolution independent.
func set_size_level(level: int) -> void:
	visible = level > 1
	mat.set_shader_parameter("block", float(level) * maxf(get_viewport().get_visible_rect().size.y, 1.0) / 720.0 * (DisplayServer.window_get_size().y / maxf(get_viewport().get_visible_rect().size.y, 1.0)))
