class_name Terrain
extends RefCounted
## What a rift's floor, walls and cliffs are made of, as meshes. It only draws: RiftMap's grid still decides what is solid. The edge between
## floor and rock is taken from the grid as closed lines, softened a little, and a painted wall is stood along them (its picture runs on
## along the line, its foot at the bottom, its crown at the top). A wall is never so high that it hides floor behind it: full height where it
## faces us, a kerb where we look over it. A chasm has no rock: the same lines carry a stone lip and a cliff that falls into cloud.

const CELL := RiftMap.CELL
const WALL := 118.0               ## how high rock and walls stand, px on screen
const DEEP := 620.0               ## how far down a chasm goes
const PIECE := RiftMap.PIECE     ## map cells a mesh covers, so only what is seen is drawn
const LAYER := 16                ## its own render layer: lamps and torches do not cast its shadow (they would cut the floor into hard wedges)
const OFF := 9.0                  ## a line never leaves the grid's edge by more than this (tests/test_terrain.gd)

## [px into the rock, share of the height] from the foot up; a wall leans back, so its sides are seen too
const BUILT: Array = [[-9.0, 0.0], [-8.0, 0.11], [-3.0, 0.14], [0.0, 0.88], [-4.0, 0.92], [-4.0, 1.0], [6.0, 1.02]]
const ROCK: Array = [[-9.0, 0.0], [-5.0, 0.22], [-3.0, 0.5], [2.0, 0.78], [11.0, 1.0]]
## the lip of an island and the cliff under it: [px out over the drop, px up]
const CLIFF: Array = [[-15.0, 0.0], [-13.0, 9.0], [-2.0, 9.0], [1.0, 0.0], [-2.0, -30.0], [-5.0, -120.0], [-14.0, -260.0], [-40.0, -430.0], [-80.0, -620.0]]

## Rock thicker than a wall is open: behind the crown of a wall, and past the kerb we look over, it falls away to what lies below (FloorsData "below").
## [px out over the drop, px: from the crown while above nought, below that from the floor]
const DROP_BUILT: Array = [[-16.0, 0.0], [3.0, 0.0], [5.0, -9.0], [0.0, -12.0], [1.0, -70.0], [9.0, -73.0], [9.0, -84.0], [3.0, -88.0], [6.0, -210.0], [18.0, -216.0], [24.0, -600.0]]
const DROP_ROCK: Array = [[-14.0, 0.0], [0.0, -6.0], [6.0, -30.0], [4.0, -80.0], [14.0, -150.0], [30.0, -230.0], [46.0, -320.0], [80.0, -600.0]]
## Banks instead of cliffs, for water or lava that lies close under the ground (FloorsData "shelf"): of earth, and of cooled crust.
const BANKS: Dictionary = {"mud": [[-15.0, 0.0], [-9.0, 2.0], [2.0, -3.0], [12.0, -10.0], [26.0, -20.0], [44.0, -32.0], [70.0, -52.0]], "crust": [[-15.0, 0.0], [-12.0, 8.0], [-2.0, 8.0], [2.0, -5.0], [3.0, -26.0], [9.0, -50.0], [24.0, -84.0]]}
const SHORE: Array = [[-16.0, 0.0], [-8.0, -3.0], [2.0, -7.0], [18.0, -9.0], [32.0, -15.0], [50.0, -22.0], [74.0, -32.0], [110.0, -50.0]]      ## from the last rocks into the sea
const NOISE := """
float hash(vec2 q) { vec3 v = fract(vec3(q.xyx) * 0.1031); v += dot(v, v.yzx + 33.33); return fract((v.x + v.y) * v.z); }
float noise(vec2 q) { vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }
float lum(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }
// what shines of itself in a painting: bright and full of colour (embers, windows, crystals)
float shine(vec3 c) { float hi = max(c.r, max(c.g, c.b)); float lo = min(c.r, min(c.g, c.b)); return smoothstep(0.3, 0.75, hi) * smoothstep(0.35, 0.75, (hi - lo) / max(hi, 0.01)); }
"""

## The floor: two materials, the second lying in patches and gathering at the walls. q: px as they are on the ground, seen from above.
const GROUND := "shader_type spatial;\nrender_mode cull_back, diffuse_burley, specular_schlick_ggx;" + NOISE + """
uniform sampler2D a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D an : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bn : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D near : filter_linear, repeat_disable;   // the floor blurred: how open it is here
uniform sampler2D edge : filter_linear, repeat_disable;   // r: the same, sharp: the foot of a wall is dark. g: where they walked. b: what stands on it takes the light. a: the way to the wall
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float road = 1.0;      // 1: the path is the first ground, -1: the second
uniform float hills = 1.0;     // how uneven it lies
uniform vec2 span;
uniform float deep;            // map px in one px of ground, down the screen
uniform float tile = 620.0;
uniform float tile_b = 560.0;
uniform float wet = 0.5;
uniform float much = 0.5;      // how much of the second there is
uniform float glow = 0.4;
uniform float bright = 1.0;
uniform float relief = 1.5;
uniform float loose = 0.0;     // 1: earth, sand, snow: it may be laid twice over itself, so that no repeat shows (slabs would be cut through)
uniform vec4 seep : source_color = vec4(0.0);     // what glows up through the joints here and there; a: how much
varying vec2 q;
void vertex() { q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * 100.0; }
void fragment() {
	vec2 m = vec2(q.x, q.y * deep) / span;
	float open = texture(near, m).r; vec4 at = texture(edge, m); float foot = at.r;
	float turn = smoothstep(0.46, 0.54, noise(q / 410.0 + 71.0)); float ta = turn * loose;
	vec2 ua = q / tile; vec2 ub = q / tile_b + 0.37; vec2 off = vec2(0.47, 0.29);
	vec3 ca = mix(texture(a, ua).rgb, texture(a, ua + off).rgb, ta); vec3 cb = mix(texture(b, ub).rgb, texture(b, ub + off).rgb, turn);
	float patchy = noise(q / 330.0) * 0.6 + noise(q / 120.0 + 7.0) * 0.28 + noise(q / 36.0) * 0.12;
	float trod = smoothstep(0.25, 0.75, at.g + (patchy - 0.5) * 0.9);
	float want = patchy + (1.0 - smoothstep(0.45, 0.95, foot)) * 0.42 - (1.0 - much) - trod * 0.34 * road;
	float w = smoothstep(-0.07, 0.07, want + (sqrt(lum(cb)) - sqrt(lum(ca))) * 0.5);
	vec3 c = mix(ca, cb, w);
	vec3 n = mix(mix(texture(an, ua).rgb, texture(an, ua + off).rgb, ta), mix(texture(bn, ub).rgb, texture(bn, ub + off).rgb, turn), w) * 2.0 - 1.0; n.xy *= relief;
	vec2 g0 = q / 1500.0; vec2 g1 = q / 460.0 + 0.3; float e0 = 0.012; float h0 = texture(grain, g0).r; float h1 = texture(grain, g1).r;      // the lie of the land: the low sun shows it
	vec2 slope = vec2(texture(grain, g0 + vec2(e0, 0.0)).r - h0, texture(grain, g0 + vec2(0.0, e0)).r - h0) * 3.2 + vec2(texture(grain, g1 + vec2(e0, 0.0)).r - h1, texture(grain, g1 + vec2(0.0, e0)).r - h1) * 2.2;
	n.xy += vec2(-slope.x, slope.y) * hills * (1.0 - 0.6 * trod); c *= mix(1.0, 0.72 + 0.5 * smoothstep(0.25, 0.75, h1 * 0.6 + h0 * 0.4), min(hills, 1.0) * 0.8);
	c *= mix(1.0, 1.16, trod * (1.0 - at.b));
	float wide = noise(q / 610.0 + 3.0); float mid = noise(q / 170.0 + 11.0);     // no two places the same: worn here, sooty there
	c *= mix(0.72, 1.22, wide * 0.65 + mid * 0.35);
	float hollow = 1.0 - at.b * 0.82;      // where something stands on it no sky reaches
	c *= mix(0.3, 1.0, smoothstep(0.42, 0.98, foot)) * mix(0.72, 1.0, smoothstep(0.3, 0.8, open)) * hollow * mix(0.74, 1.0, smoothstep(0.5, 0.9, at.a));
	float pool = wet * smoothstep(0.56, 0.72, noise(q / 210.0 + 21.0) + (0.3 - lum(c)) * 0.35);
	c *= mix(1.0, 0.62, pool); n.xy *= mix(1.0, 0.25, pool);
	ALBEDO = c * bright; ROUGHNESS = mix(mix(0.86, 0.6, wet), 0.24, pool); SPECULAR = mix(0.35, 0.5, pool);
	EMISSION = c * shine(c) * glow;
	if (seep.a > 0.0) {
		float where = smoothstep(0.62, 0.8, noise(q / 240.0 + 51.0) * 0.7 + noise(q / 70.0 + 5.0) * 0.4) * (1.0 - w);
		float joint = smoothstep(0.022, 0.004, lum(ca)); float beat = 0.75 + 0.25 * sin(TIME * 0.9 + noise(q / 160.0) * 12.0);
		EMISSION += (seep.rgb * joint * 1.1 + vec3(0.5) * joint * joint * joint * seep.rgb + seep.rgb * 0.012) * where * beat * seep.a;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x, 1.0, -n.y)), 0.0)).xyz);
}
"""

## A wall front or a cliff: its painting by the mesh's own uv. COLOR.r: how light it is here (dark at the foot); UV2.y: px below the floor.
const FRONT := "shader_type spatial;\nrender_mode cull_disabled, diffuse_burley, specular_schlick_ggx;" + NOISE + """
uniform sampler2D a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D an : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float glow = 1.0;
uniform float wet = 0.5;
uniform float bright = 1.0;
uniform vec4 mist : source_color = vec4(0.0);
uniform float sink = 0.0;     // how far down what shines from below lies; 0: nothing does
void fragment() {
	vec3 c = texture(a, UV).rgb; float worn = noise(UV2 / 190.0);
	float down = clamp(UV2.y / (sink > 0.0 ? sink : 560.0), 0.0, 1.0);
	c *= COLOR.r * mix(0.75, 1.2, worn) * bright * (sink > 0.0 ? mix(1.0, 0.3, smoothstep(0.0, 0.7, down)) : mix(1.0, 0.07, smoothstep(0.0, 0.42, down)));
	ALBEDO = c; ROUGHNESS = mix(0.85, 0.5, wet * 0.7); SPECULAR = 0.4;
	EMISSION = texture(a, UV).rgb * shine(texture(a, UV).rgb) * glow * COLOR.r * (1.0 - down) + mist.rgb * smoothstep(0.1, 1.0, down);
	if (sink > 0.0) EMISSION = mist.rgb * (texture(a, UV).rgb * 3.0 * smoothstep(0.15, 1.0, down) + 0.55 * pow(down, 5.0));      // it lights the stones from below
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;       // it is seen from one side only, whichever way its corners wind
	NORMAL_MAP = texture(an, UV).rgb; NORMAL_MAP_DEPTH = 1.0;
}
"""

## The top of the rock: lit at its rim, lost in the dark where no path is near. COLOR.r: 1 at the rim.
const TOP := "shader_type spatial;\nrender_mode cull_disabled, diffuse_burley, specular_schlick_ggx;" + NOISE + """
uniform sampler2D a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D an : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D near : filter_linear, repeat_disable;
uniform vec2 span;
uniform float deep;
uniform float tile = 560.0;
uniform float bright = 1.0;
uniform float least = 0.1;    // how light it stays away from the paths
uniform float crag = 1.0;     // rock: its steep sides catch the light; a roof's do not
uniform sampler2D side : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // and are of the wall's own stone
uniform vec4 mist : source_color = vec4(0.0);
varying vec3 wp;
varying vec3 wv;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0; wv = NORMAL; }
void fragment() {
	vec2 q = wp.xz; float open = texture(near, vec2(q.x, q.y * deep) / span).r; float rim = COLOR.r;
	vec3 wn = normalize(wv);
	vec3 gn = abs((INV_VIEW_MATRIX * vec4(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), 0.0)).xyz);       // as it truly lies, or a picture is dragged down every slope
	vec3 k = pow(gn, vec3(4.0)); k /= k.x + k.y + k.z; float steep = smoothstep(0.86, 0.55, gn.y);
	vec2 u = q / tile; vec2 v = vec2(q.x, -wp.y) / tile; vec2 s = vec2(q.y, -wp.y) / tile;
	vec3 c = texture(a, u).rgb * k.y + (crag > 0.5 ? texture(a, v).rgb * k.z + texture(a, s).rgb * k.x : (texture(side, v * 1.3).rgb * k.z + texture(side, s * 1.3).rgb * k.x) * 1.15); vec3 n = (texture(an, u).rgb * k.y + texture(an, v).rgb * k.z + texture(an, s).rgb * k.x) * 2.0 - 1.0;
	float lit = smoothstep(0.02, 0.42, open);
	c *= mix(0.75, 1.2, noise(q / 260.0)) * mix(least, 0.6, lit) * mix(1.0, mix(3.2, 1.7, step(0.3, least)), max(smoothstep(0.45, 1.0, rim) * mix(1.0 - steep, 1.0, crag), steep * lit * 0.3 * crag)) * mix(1.0, 1.0 / max(mix(least, 0.6, lit), 0.05) * 0.34, steep * (1.0 - crag)) * bright;
	ALBEDO = c; ROUGHNESS = 0.9; SPECULAR = 0.25;
	EMISSION = mist.rgb * (1.0 - lit) * mix(0.3, 1.0, noise(q / 340.0 + vec2(TIME * 0.02, 0.0)));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn + mix(vec3(n.x, 0.0, -n.y), vec3(n.x, n.y, 0.0), steep) * 0.8), 0.0)).xyz);
}
"""

## What lies under the islands: nothing but weather, layer under layer, the lower the slower as he walks; now and then it lightens in there.
const ABYSS := """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 deep : source_color;
uniform vec4 cloud : source_color;
uniform float storm = 0.0;
varying vec2 q;
void vertex() { q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * 100.0; }
float layer(vec2 p, vec2 go) { vec2 w = texture(noise, p * 0.7 + go * 0.5).rg - 0.5; return texture(noise, p + w * 0.22 + go).r * 0.62 + texture(noise, p * 2.7 - go * 1.4).r * 0.26 + texture(noise, p * 6.1 + go).r * 0.12; }
void fragment() {
	vec2 eye = CAMERA_POSITION_WORLD.xz * 100.0; vec3 c = deep.rgb;
	for (int i = 0; i < 3; i++) {
		float f = float(i); float n = layer((q - eye * (0.72 - f * 0.22)) / (3400.0 - f * 700.0) + f * 0.31, vec2(TIME * (0.0016 + f * 0.0012), TIME * 0.0007));
		float n2 = layer((q - eye * (0.72 - f * 0.22) + vec2(-46.0, -70.0)) / (3400.0 - f * 700.0) + f * 0.31, vec2(TIME * (0.0016 + f * 0.0012), TIME * 0.0007));
		float body = smoothstep(0.34 + f * 0.05, 0.98, n);
		c = mix(c, cloud.rgb * (0.35 + f * 0.3) * (1.0 + clamp((n - n2) * 5.0, -0.5, 0.9)), body * (0.6 + f * 0.12));
	}
	float far = texture(noise, q / 5200.0 + floor(TIME * 0.4) * 0.37).r; float beat = max(sin(TIME * 17.0), 0.0) * smoothstep(0.93, 1.0, fract(TIME * 0.4) + 0.0) + smoothstep(0.985, 1.0, fract(TIME * 0.4 + 0.5));
	c += cloud.rgb * storm * beat * smoothstep(0.55, 0.75, far) * 2.2;
	ALBEDO = c;
}
"""
## Stone (bark, wood, slate) laid on from three sides by where it is in the world. COLOR: how much light reaches it, and the shade of this one block.
const ROCKS := "shader_type spatial;\nrender_mode diffuse_burley, specular_schlick_ggx;" + NOISE + """
uniform sampler2D a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D an : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 col : source_color = vec4(1.0);
uniform float tile = 430.0;
uniform float motley = 0.0;
uniform float sink = 0.0;
uniform vec4 mist : source_color = vec4(0.0);
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 n = normalize(wn); vec3 w = pow(abs(n), vec3(5.0)); w /= w.x + w.y + w.z; vec3 q = wp * 100.0 / tile;
	vec3 c = texture(a, q.zy * vec2(1.0, -1.0)).rgb * w.x + texture(a, q.xz).rgb * w.y + texture(a, q.xy * vec2(1.0, -1.0)).rgb * w.z;
	vec3 nx = texture(an, q.zy * vec2(1.0, -1.0)).rgb * 2.0 - 1.0; vec3 ny = texture(an, q.xz).rgb * 2.0 - 1.0; vec3 nz = texture(an, q.xy * vec2(1.0, -1.0)).rgb * 2.0 - 1.0;
	n = normalize(n + (vec3(0.0, nx.y, nx.x) * w.x + vec3(ny.x, 0.0, -ny.y) * w.y + vec3(nz.x, nz.y, 0.0) * w.z) * 0.9);
	if (motley > 0.0) { float h = hash(floor(vec2(wp.x * 17.0, wp.y * 2.6 + wp.z))); c *= mix(vec3(1.0), mix(vec3(0.55, 0.75, 1.1), vec3(1.5, 1.05, 0.6), h) * (0.6 + 0.7 * fract(h * 7.3)), motley); }
	c *= COLOR.rgb * col.rgb;
	if (sink > 0.0) { float down = clamp(-wp.y * 61.57 / sink, 0.0, 1.0); EMISSION = mist.rgb * (c * 3.0 * smoothstep(0.15, 1.0, down) + 0.4 * pow(down, 5.0)); c *= mix(1.0, 0.3, smoothstep(0.0, 0.7, down)); }
	ALBEDO = c; ROUGHNESS = 0.88; SPECULAR = 0.25; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
"""
## The caps of mushrooms, blisters: skin with a light inside, spots on it, darker where it curves away.
const CAPS := "shader_type spatial;\nrender_mode diffuse_burley, specular_schlick_ggx;" + NOISE + """
uniform vec4 col : source_color;
uniform sampler2D tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6); float grain = texture(tex, wp.xz * 0.9 + wp.y * 0.4).r; vec2 p = wp.xz * 9.0; vec2 f = fract(p) - 0.5; float spot = smoothstep(0.3, 0.2, length(f + (vec2(hash(floor(p)), hash(floor(p) + 5.1)) - 0.5) * 0.4)) * step(0.55, hash(floor(p) + 9.0));
	vec3 deep = col.rgb * mix(vec3(0.16, 0.1, 0.3), vec3(0.5), grain); ALBEDO = mix(deep, col.rgb * 0.9 + 0.1, spot) * COLOR.rgb; ROUGHNESS = 0.35; SPECULAR = 0.5;
	EMISSION = col.rgb * (rim * 0.55 + spot * 0.5 + smoothstep(0.45, 0.8, grain) * 0.14) * (0.85 + 0.15 * sin(TIME * 1.3 + wp.x * 2.0));
}
"""
## Old bone: yellowed, stained in its hollows, fine cracks in it.
const BONE := "shader_type spatial;\nrender_mode diffuse_burley, specular_schlick_ggx;\n" + """
uniform sampler2D tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = wp.xz + wp.y * vec2(0.37, 0.61); float n = texture(tex, q * 0.9).r; float n2 = texture(tex, q * 3.1 + 0.4).r; float crack = smoothstep(0.03, 0.0, abs(n2 - 0.5)) * smoothstep(0.45, 0.6, n);
	vec3 c = mix(vec3(0.34, 0.24, 0.13), vec3(0.66, 0.58, 0.44), smoothstep(0.3, 0.65, n * 0.7 + n2 * 0.3)); ALBEDO = c * mix(0.35, 1.0, COLOR.r) * (1.0 - crack * 0.6); ROUGHNESS = 0.72; SPECULAR = 0.35;
}
"""
## Leaded glass, a light behind it.
const GLASS := "shader_type spatial;\nrender_mode unshaded, cull_disabled;" + NOISE + """
uniform vec4 hue : source_color;
uniform vec4 other : source_color;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = vec2(wp.x, wp.y) * 7.5; vec2 i = floor(p); vec2 f = fract(p); float m = 9.0; float e = 9.0; vec2 id = i;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); vec2 o = vec2(hash(i + g), hash(i + g + 7.7)); float d = length(g + o - f); if (d < m) { e = m; m = d; id = i + g; } else e = min(e, d); }
	float h = hash(id + 3.3); vec3 c = mix(hue.rgb, other.rgb, step(0.62, h)); c = mix(c, vec3(1.0, 0.78, 0.4), step(0.86, h));
	ALBEDO = c * (0.55 + 0.7 * fract(h * 9.1)) * smoothstep(0.03, 0.09, e - m) * (0.85 + 0.15 * sin(TIME * 0.7 + wp.x));
}
"""
## Molten rock far down: plates of crust adrift, light in the joints between them, here and there an open river.
const LAVA := "shader_type spatial;\nrender_mode unshaded, cull_disabled;" + NOISE + """
uniform sampler2D tex : filter_linear_mipmap, repeat_enable;
uniform vec4 hot : source_color = vec4(1.0, 0.32, 0.05, 1.0);
uniform vec4 crust : source_color = vec4(0.05, 0.035, 0.035, 1.0);
varying vec2 q;
void vertex() { q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * 100.0; }
vec2 cells(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); float a = 9.0; float b = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); vec2 o = vec2(hash(i + g), hash(i + g + 19.7));
		float d = length(g + 0.5 + 0.42 * sin(TIME * 0.13 + 6.28 * o) - f); if (d < a) { b = a; a = d; } else if (d < b) b = d; }
	return vec2(a, b - a); }
void fragment() {
	vec2 go = vec2(TIME * 5.0, TIME * 2.0); vec2 w = vec2(noise((q + go) / 90.0), noise((q + go) / 90.0 + 31.0)) - 0.5;
	float river = noise((q + go * 0.6) / 520.0) * 0.65 + noise((q - go) / 190.0) * 0.35;
	vec2 c = cells((q + go + w * 70.0) / 150.0); float fine = texture(tex, (q + go) / 260.0).r;
	float open = smoothstep(0.64, 0.86, river) * 0.7; float joint = smoothstep(0.11 + open * 0.55, 0.0, c.y + (fine - 0.5) * 0.12);
	float heat = clamp(joint * (0.45 + open) , 0.0, 1.4);
	vec3 col = crust.rgb * (0.4 + fine * 1.5) + hot.rgb * 0.02 * smoothstep(0.35, 0.8, river);
	col += hot.rgb * heat * 0.95 + vec3(1.0, 0.62, 0.22) * pow(clamp(heat, 0.0, 1.0), 4.0) * 0.8;
	ALBEDO = col;
}
"""
## Still water in the dark: what little light there is lies on it in moving strokes.
const WATER := "shader_type spatial;\nrender_mode cull_disabled, specular_schlick_ggx;" + NOISE + """
uniform sampler2D tex : filter_linear_mipmap, repeat_enable;
uniform vec4 hot : source_color;
uniform vec4 crust : source_color;
uniform sampler2D near : filter_linear, repeat_disable;      // how near the land is
uniform vec2 span;
uniform float deep;
uniform float surf = 0.0;
varying vec2 q;
void vertex() { q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * 100.0; }
float wave(vec2 p) { return texture(tex, p / 1900.0 + vec2(TIME * 0.004, TIME * 0.0025)).r * 0.7 + texture(tex, p / 900.0 - vec2(TIME * 0.011, -TIME * 0.008)).r * 0.38; }
void fragment() {
	float h = wave(q); vec2 d = vec2(wave(q + vec2(9.0, 0.0)) - h, wave(q + vec2(0.0, 9.0)) - h);
	float murk = noise(q / 430.0 + vec2(TIME * 0.01)) * 0.6 + noise(q / 130.0) * 0.4;
	float sky = texture(tex, vec2(q.x / 700.0, q.y / 1500.0) + d * 1.7).r;       // what stands over it, drawn out and broken by the swell
	ALBEDO = crust.rgb * (0.5 + murk * 0.8); ROUGHNESS = 0.34; SPECULAR = 0.5; METALLIC = 0.0;
	EMISSION = crust.rgb * 0.3 * murk + hot.rgb * (smoothstep(0.45, 0.9, sky) * 0.07 + smoothstep(0.004, 0.03, d.y) * 0.035 + pow(murk, 4.0) * 0.06);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-d.x * 3.0, 1.0, -d.y * 3.0)), 0.0)).xyz);
	if (surf > 0.0) {      // waves that run up the beach: each a torn line of foam with a thin veil behind it
		vec2 wob = vec2(texture(tex, q / 620.0 + TIME * 0.004).r, texture(tex, q / 190.0 - TIME * 0.006).r) - 0.5;
		float land = texture(near, vec2(q.x, q.y * deep) / span).r + wob.x * 0.16 + wob.y * 0.07;
		float run = land * 7.0 - TIME * 0.17; float at = fract(run); float one = hash(vec2(floor(run), 3.0));
		float lace = smoothstep(0.42, 0.62, texture(tex, q / 170.0 + vec2(one, TIME * 0.012)).r * 0.65 + texture(tex, q / 47.0 + one * 0.7).r * 0.35);
		float crest = smoothstep(0.0, 0.04, at) * smoothstep(0.3, 0.05, at); float veil = smoothstep(0.75, 0.1, at) * 0.35;
		float reach = smoothstep(0.42, 0.8, land); float rim = smoothstep(0.84, 0.92, land);
		float foam = clamp((crest * (0.35 + 0.65 * lace) + veil * lace) * reach + rim * (0.25 + 0.75 * lace) * 0.7, 0.0, 1.0) * surf;
		ALBEDO = mix(ALBEDO + crust.rgb * 1.6 * smoothstep(0.5, 1.0, land), vec3(0.44, 0.49, 0.5), foam * 0.85); EMISSION += vec3(0.09, 0.11, 0.12) * foam; ROUGHNESS = mix(ROUGHNESS, 0.9, foam);
	}
}
"""
## Wheels that turn: the larger the slower, every other one the other way. They darken with the depth.
const COGS := "shader_type spatial;\nrender_mode diffuse_burley, specular_schlick_ggx;" + NOISE + """
uniform sampler2D tex : filter_linear_mipmap, repeat_enable;
uniform vec4 brass : source_color;
uniform vec4 mist : source_color = vec4(0.0);
varying vec3 at;
varying float down;
void vertex() {
	float a = TIME * 0.32 / length(MODEL_MATRIX[0].xyz) * (INSTANCE_ID % 2 == 0 ? 1.0 : -1.0); mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	at = VERTEX; VERTEX.xz = m * VERTEX.xz; NORMAL.xz = m * NORMAL.xz; down = clamp(-(MODEL_MATRIX * vec4(VERTEX, 1.0)).y / 7.5, 0.0, 1.0);
}
void fragment() {
	float worn = texture(tex, at.xz * 0.45).r; float fine = texture(tex, at.xz * 2.1 + at.y).r; float rust = smoothstep(0.45, 0.7, worn * 0.7 + fine * 0.3);
	vec3 c = mix(brass.rgb, vec3(0.13, 0.055, 0.025), rust * 0.75) * COLOR.r * (0.9 + fine * 0.9);
	ALBEDO = c * mix(1.0, 0.16, down); METALLIC = mix(0.65, 0.1, rust); ROUGHNESS = mix(0.38, 0.85, rust); EMISSION = mist.rgb * down * 0.5;
}
"""
## Blades and fronds: they give way to the wind, and light falls through them.
const LEAVES := "shader_type spatial;\nrender_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;" + NOISE + """
uniform vec4 col : source_color;
varying float up;
void vertex() { vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = clamp(VERTEX.y * 4.0, 0.0, 1.0); float gust = noise(at.xz * 0.6 + vec2(TIME * 0.7, TIME * 0.3)) - 0.4; VERTEX.x += up * up * (gust * 0.12 + 0.012 * sin(TIME * 3.1 + at.x * 9.0)); }
void fragment() {
	vec3 c = col.rgb * COLOR.rgb * mix(0.35, 1.25, up); ALBEDO = c; ROUGHNESS = 0.75; SPECULAR = 0.25; BACKLIGHT = c * 0.5; NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(COLOR.r - 0.8, 1.0, 0.25)), 0.0)).xyz);
}
"""
static var _shaders: Dictionary = {}

var map: RiftMap
var fd: Dictionary
var chasm := false
var built := true
var _high := PackedFloat32Array()  ## how high the rock stands at each lattice point
var _run := PackedInt32Array()     ## rock cells right above each cell
var _lines: Array = []             ## each closed: {at: PackedVector2Array, n: into the rock, cell: which dual cell each point is of}
var _cut: Dictionary = {}          ## a dual cell and the edge it leaves by -> [line, first, last]: the part of a line that crosses it
var _wob := FastNoiseLite.new()
var _ground_of := PackedByteArray()      ## what is floor to the eye (_trace)
var _firm := PackedByteArray()     ## 1: floor, or rock near enough to it to be a wall; 0: open to the depth (empty: this place has none)
var _sea := PackedByteArray()      ## 1: rock that is water (RiftMap.sea); empty: this place has no coast
var _tide: Image                   ## (_tides)
var _cliff: Array = CLIFF
var _drop: Array = DROP_ROCK
var _drops: Array = []             ## the lines round what is firm, as _lines are round the floor
var _drop_cut: Dictionary = {}
var _ground: ShaderMaterial
var _bits: Dictionary = {}         ## [kind, piece] -> arrays being filled
var _heap: Dictionary = {}         ## [kind of stone, piece] -> where each of them lies and its shade, as a MultiMesh takes it
var _soft: Image                   ## the grid as a picture: how far into the open a place is
var _sharp: Image                  ## where its edge runs, the path, what stands there, and how far the wall is (GROUND "edge")
var _path: Image                   ## where they walked, 4 px to a cell
var _under: Image                  ## what stands on the floor and keeps the light from it

## The pictures a place is made of, as [name, how deep its relief is]: the two grounds, the face of its walls or cliffs, and the top of them.
static func pictures(d: Dictionary) -> Array:
	var art := d.art as int
	return [["ground_%d_a" % art, 5.0], ["ground_%d_b" % art, 5.0], ["face_%d" % art, 6.0], ["roof_%d" % art, 6.0]]

static func build(m: RiftMap, floor_def: Dictionary, stage: Stage = null, laid: Terrain = null) -> Node3D:
	WeaponArt.fetch(pictures(floor_def), true)
	WeaponArt.forget_places(pictures(floor_def))
	var t := laid if laid != null else lay(m, floor_def)
	var root := Node3D.new()
	root.name = "Terrain"
	for step in t.steps(root): step.call()
	if stage != null:
		stage.ground = root
		stage.floor_of(t._ground, floor_def.get("floor_bright", 0.95))
	return root

## All that is only numbers. It runs on another core (Room.ahead, Upheaval): no picture, no node, nothing that others share may be touched from here on.
static func lay(m: RiftMap, floor_def: Dictionary) -> Terrain:
	var t := Terrain.new()
	t.map = m
	t.fd = floor_def
	t.chasm = floor_def.get("chasm", false)
	t.built = floor_def.get("built", RiftMap.BUILT.has(m.layout))
	t._wob.seed = m.w * 7 + m.start.y
	t._wob.frequency = 0.011
	m.marks()
	t._trace()
	for line: Dictionary in t._lines + t._drops: t._wall(line)
	if t.chasm or not t._firm.is_empty(): t._isles()
	if not t.chasm: t._tops()
	t._soft = m.image()
	for c: Vector2i in m.marked: t._soft.set_pixelv(c, Color.WHITE)      # what a monument stands on is floor, a step higher
	t._sharp = t._soft.duplicate()
	var mid := t._soft.duplicate() as Image
	t._soft.resize(m.w / 5, m.h / 5, Image.INTERPOLATE_TRILINEAR)
	t._soft.resize(m.w * 2, m.h * 2, Image.INTERPOLATE_CUBIC)
	t._sharp.resize(m.w * 4, m.h * 4, Image.INTERPOLATE_CUBIC)
	if DisplayServer.get_name() == "headless": return t
	t._under = Image.create(m.w * 4, m.h * 4, false, Image.FORMAT_L8)
	if not t._sea.is_empty(): t._tides()
	t._walked()
	t._stones()
	mid.resize(m.w / 2, m.h / 2, Image.INTERPOLATE_BILINEAR)
	mid.resize(m.w * 4, m.h * 4, Image.INTERPOLATE_CUBIC)
	t._under.resize(m.w * 2, m.h * 2, Image.INTERPOLATE_TRILINEAR)
	t._under.resize(m.w * 4, m.h * 4, Image.INTERPOLATE_CUBIC)
	var four := [t._sharp.get_data(), t._path.get_data(), t._under.get_data(), mid.get_data()]
	var all := PackedByteArray()
	var n := m.w * m.h * 16
	all.resize(n * 4)
	for c in 4:
		var from: PackedByteArray = four[c]
		for i in n: all[i * 4 + c] = from[i]
	t._sharp = Image.create_from_data(m.w * 4, m.h * 4, false, Image.FORMAT_RGBA8, all)
	return t

## How its ground ends: a cliff, or a bank with water close under it.
func shelf() -> void:
	_cliff = BANKS.get(fd.get("shelf", ""), CLIFF)
	_drop = SHORE if fd.get("sea", false) else (DROP_BUILT if built else DROP_ROCK)

## How near the land is, out at sea: 1 on it, nothing six cells out.
func _tides() -> void:
	var far := PackedInt32Array()
	far.resize(map.w * map.h)
	far.fill(6)
	var q: Array[int] = []
	for i in far.size(): if _firm[i] == 1:
		far[i] = 0
		q.append(i)
	var k := 0
	while k < q.size():
		var i := q[k]
		k += 1
		if far[i] >= 5: continue
		for o: int in [1, -1, map.w, -map.w]:
			var j := i + o
			if j >= 0 and j < far.size() and absi(j % map.w - i % map.w) < 2 and far[j] > far[i] + 1:
				far[j] = far[i] + 1
				q.append(j)
	_tide = Image.create(map.w, map.h, false, Image.FORMAT_L8)
	for i in far.size(): _tide.set_pixel(i % map.w, i / map.w, Color.from_hsv(0, 0, 1.0 - far[i] / 6.0))
	_tide.resize(map.w * 4, map.h * 4, Image.INTERPOLATE_CUBIC)

## The way most of them took, from where one comes in to the hall at the far end, with a few ways off it: it is worn into the ground.
func _walked() -> void:
	_path = Image.create(map.w * 4, map.h * 4, false, Image.FORMAT_L8)
	if map.dist.is_empty(): return
	var rng := RandomNumberGenerator.new()
	rng.seed = map.w * 13 + map.start.y * 5 + map.start.x
	var ends: Array[Vector2i] = [map.arena.get_center()]
	for c in map.spots(rng, 26.0, 5): ends.append(c)
	for k in ends.size():
		var c := ends[k]
		if not map.inside(c) or map.dist[map._i(c)] < 0: continue
		var way := PackedVector2Array()
		while map.dist[map._i(c)] > 0:
			way.append(map.pos_of(c))
			var next := c
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				if map.at(c + o) == 1 and map.dist[map._i(c + o)] >= 0 and map.dist[map._i(c + o)] < map.dist[map._i(next)]: next = c + o
			if next == c: break
			c = next
		for turn in 6:      # nobody walks along squares
			var was := way.duplicate()
			for i in range(1, way.size() - 1): way[i] = (was[i - 1] + was[i] * 2.0 + was[i + 1]) * 0.25
		for i in way.size(): _blot(_path, way[i], 62.0 if k == 0 else 44.0, 0.95 if k == 0 else 0.7)

## A soft spot r px wide in a picture of the floor.
func _blot(im: Image, p: Vector2, r: float, much: float) -> void:
	var k := 4.0 / CELL
	var q := p * k
	var n := r * k
	for y in range(maxi(floori(q.y - n), 0), mini(ceili(q.y + n) + 1, im.get_height())):
		for x in range(maxi(floori(q.x - n), 0), mini(ceili(q.x + n) + 1, im.get_width())):
			var a := much * (1.0 - smoothstep(0.35, 1.0, Vector2(x + 0.5, y + 0.5).distance_to(q) / n))
			if a > im.get_pixel(x, y).r: im.set_pixel(x, y, Color(a, a, a))

# --- the line between floor and rock -------------------------------------------------------------------------------
func _corners(x: int, y: int) -> Array[Vector2i]:
	return [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x + 1, y + 1), Vector2i(x, y + 1)]

## The lattice edge k of a dual cell as one number shared with the neighbour across it.
func _edge(x: int, y: int, k: int) -> int:
	match k:
		0: return 2 * (y * map.w + x)
		1: return 2 * (y * map.w + x + 1) + 1
		2: return 2 * ((y + 1) * map.w + x)
	return 2 * (y * map.w + x) + 1

func _middle(e: int) -> Vector2:
	var c := Vector2i((e >> 1) % map.w, (e >> 1) / map.w)
	return map.pos_of(c) + (Vector2(0, CELL * 0.5) if e & 1 else Vector2(CELL * 0.5, 0))

func _trace() -> void:
	var g := map.grid
	shelf()
	if fd.get("sea", false): _sea = map.sea()
	var w := map.w
	_run.resize(w * map.h)
	for y in range(1, map.h):
		for x in w:
			var i := y * w + x
			_run[i] = _run[i - w] + 1 if g[i - w] == 0 else 0
	_high.resize(w * map.h)
	for i in _high.size(): _high[i] = _tall(map.pos_of(Vector2i(i % w, i / w)))
	if chasm and not map.marked.is_empty():      # no pit: a place with a ring of stones
		g = g.duplicate()
		for c: Vector2i in map.marked: g[map._i(c)] = 1
	if chasm and not map.wood.is_empty():
		g = g.duplicate()
		for c: Vector2i in map.wood: g[map._i(c)] = 0
	_ground_of = g
	_follow(g, _lines, _cut)
	if chasm or not fd.has("below"): return
	var solid := g.duplicate()
	for c: Vector2i in map.marked: solid[map._i(c)] = 1
	if _sea.is_empty(): _firm = _wide(_wide(_wide(solid, 1, 2), 0, 1), 1, 1)       # two cells of depth or none: no slits
	else:
		for i in solid.size(): if _sea[i] == 0: solid[i] = 1      # the cliffs stand inland: only towards the sea does the ground end, one row of rocks past the sand
		_firm = _wide(_wide(_wide(solid, 1, 2), 0, 2), 1, 1)
	for i in _firm.size(): if i % w == 0 or i % w == w - 1 or i < w or i >= _firm.size() - w: _firm[i] = 0
	_follow(_firm, _drops, _drop_cut)
	for line: Dictionary in _drops: line["deep"] = true

## g with every `what` grown by n cells to all sides.
func _wide(g: PackedByteArray, what: int, n: int) -> PackedByteArray:
	var out := g.duplicate()
	for y in map.h:
		for x in map.w:
			if g[y * map.w + x] != what: continue
			for dy in range(maxi(y - n, 0), mini(y + n, map.h - 1) + 1):
				for dx in range(maxi(x - n, 0), mini(x + n, map.w - 1) + 1): out[dy * map.w + dx] = what
	return out

## The lines between the 1 and the 0 of g, each closed, 0 to its left; cuts: where they cross each dual cell.
func _follow(g: PackedByteArray, lines: Array, cuts: Dictionary) -> void:
	var w := map.w
	var to: Dictionary = {}        # where a line that comes in by an edge goes out, and through which dual cell
	for y in map.h - 1:
		for x in w - 1:
			var i := y * w + x
			var c := [g[i], g[i + 1], g[i + w + 1], g[i + w]]
			if c[0] == c[1] and c[1] == c[2] and c[2] == c[3]: continue
			for k in 4:
				if c[k] == 0 and c[(k + 1) % 4] == 1:       # rock ends here: along its edge to where it begins again
					var j := (k + 1) % 4
					while c[(j + 1) % 4] == 1: j = (j + 1) % 4
					to[_edge(x, y, k)] = [_edge(x, y, j), i]
	var parts := 2 if built else 4
	for first: int in to.keys():
		if not to.has(first): continue
		var pts := PackedVector2Array()
		var via := PackedInt32Array()
		var from := PackedInt32Array()
		var e := first
		while to.has(e):
			pts.append(_middle(e))
			from.append(e)
			via.append(to[e][1])
			var nx: int = to[e][0]
			to.erase(e)
			e = nx
		var n := pts.size()
		var at := PackedVector2Array()
		for i in n:
			cuts[from[i]] = [lines.size(), i * parts, (i + 1) * parts]
			for s in parts:
				var f := float(s) / parts
				if built: at.append(pts[i].lerp(pts[(i + 1) % n], f))
				else: at.append(pts[i].cubic_interpolate(pts[(i + 1) % n], pts[(i - 1 + n) % n], pts[(i + 2) % n], f))
		var size := at.size()
		var inward := PackedVector2Array()
		inward.resize(size)
		for i in size:
			var d := (at[(i + 1) % size] - at[(i - 1 + size) % size]).normalized()
			inward[i] = Vector2(-d.y, d.x)
		if not built:
			for i in size: at[i] += inward[i] * clampf(_wob.get_noise_2dv(at[i] * 1.7) * 14.0, -OFF * 0.6, OFF * 0.6)
		lines.append({"at": at, "n": inward})

## px of rock from p to the floor north of it, and so how high it may stand there.
func _rise(p: Vector2) -> float:
	var c := map.cell_of(p)
	if map.at(c) == 1: return 0.0
	return (p.y - (c.y - _run[map._i(c)]) * CELL) * 0.86

const STEP_UP := 13.0             ## the plinth of a monument
func _tall(p: Vector2) -> float:
	if map.marked.has(map.cell_of(p)): return minf(_rise(p), STEP_UP)
	if not _sea.is_empty():
		var c := map.cell_of(p)
		if map.inside(c) and _sea[map._i(c)] == 1: return minf(_rise(p), 6.0)
	if built and fd.has("below") and _rise(p) < WALL: return minf(_rise(p), 15.0)       # past a kerb no slope of rubble: a parapet, and then the drop
	return minf(_rise(p), WALL + (0.0 if built else _wob.get_noise_2dv(p * 0.9) * 60.0))

## The way the top of the rock leans at a lattice point.
func _lean(c: Vector2i) -> Vector3:
	var i := map._i(c)
	var x := _high[mini(i + 1, _high.size() - 1)] - _high[maxi(i - 1, 0)]
	var y := _high[mini(i + map.w, _high.size() - 1)] - _high[maxi(i - map.w, 0)]
	return Vector3(-x / cos(Stage.PITCH), CELL * 2.0, -y / cos(Stage.PITCH) * sin(Stage.PITCH)).normalized()

# --- meshes --------------------------------------------------------------------------------------------------------
func _bin(kind: String, p: Vector2) -> Dictionary:
	var key := [kind, Vector2i((p / (CELL * PIECE)).floor())]
	if not _bits.has(key):
		_bits[key] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "t": PackedFloat32Array(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	return _bits[key]

## What has to be made here, in parts small enough to be spread over many pictures; in this order.
func steps(root: Node3D) -> Array[Callable]:
	var out: Array[Callable] = []
	var mats := {}
	out.append(func() -> void: _paint(mats))
	for key in _bits:
		out.append(func() -> void:
			var mi := MeshInstance3D.new()
			mi.mesh = _mesh(_bits[key], key[0] in ["wall", "drop"])
			mi.material_override = mats[key[0]]
			mi.layers = LAYER
			root.add_child(mi))
	if not _heap.is_empty(): out.append(func() -> void: _paint_stones(mats))
	for key in _heap:
		out.append(func() -> void:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = _stone(key[0])
			mm.instance_count = (_heap[key] as PackedFloat32Array).size() / 16
			mm.buffer = _heap[key]
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			if (key[0] as String).get_slice(":", 1) in LOW: mi.set_meta("strew", true)
			mi.material_override = mats[(key[0] as String).substr(0, 2) if key[0][0] == "k" else key[0][0]]
			mi.layers = LAYER
			root.add_child(mi))
	out.append(func() -> void:
		var span := Vector2(map.w, map.h) * CELL
		if not chasm:
			if _firm.is_empty(): return root.add_child(_sheet(span, 0.0, _ground, -CELL))       # the outermost cells are rock, and rock is drawn from their middle on
			return root.add_child(_sheet(span, -_depth(), mats["below"], 1100.0))
		if fd.has("below"): return root.add_child(_sheet(span, -_depth(), mats["below"], 1100.0))
		root.add_child(_sheet(span, -DEEP, _mat("abyss", ABYSS, {"noise": Spells.noise(), "deep": (fd.accent as Color).lerp(Color(0.05, 0.07, 0.14), 0.88) * 0.5, "cloud": (fd.accent as Color).lerp(Color(0.32, 0.36, 0.48), 0.72) * 0.55, "storm": fd.get("storm", 0.4)}), 2400.0)))
	return out

func _paint(mats: Dictionary) -> void:
	var art := fd.art as int
	var near := ImageTexture.create_from_image(_soft)
	var span := Vector2(map.w, map.h) * CELL
	var mist: Color = (fd.accent as Color).lerp(Color(0.35, 0.4, 0.6), 0.55) * (fd.get("mist", 0.05) as float)
	_ground = _mat("ground", GROUND, {"a": _pic("ground_%d_a" % art), "an": _bump("ground_%d_a" % art, 5.0), "b": _pic("ground_%d_b" % art), "bn": _bump("ground_%d_b" % art, 5.0),
		"near": near, "edge": ImageTexture.create_from_image(_sharp), "span": span, "deep": sin(Stage.PITCH), "tile": fd.get("tile", 620.0), "tile_b": fd.get("tile_b", 540.0),
		"wet": fd.get("wet", 0.5), "much": fd.get("much", 0.4), "glow": fd.get("floor_glow", 0.35), "bright": fd.get("floor_bright", 0.95), "seep": Color(fd.accent, fd.get("seep", 0.0)), "loose": fd.get("loose", 0.0),
		"relief": fd.get("relief", 1.5), "grain": Spells.noise(), "road": fd.get("road", 1.0), "hills": fd.get("hills", 1.2 if fd.get("loose", 0.0) > 0.0 else 0.45)})
	var pics := pictures(fd)
	var face: String = pics[2][0]
	mats["wall"] = _mat("front", FRONT, {"a": _pic(face), "an": _bump(face, 6.0), "glow": fd.get("wall_glow", 0.0), "wet": fd.get("wet", 0.5), "bright": fd.get("wall_bright", 1.3), "mist": mist * 2.0 if chasm else Color.BLACK})
	if not chasm:
		var over: String = pics[3][0]
		mats["top"] = _mat("top", TOP, {"a": _pic(over), "an": _bump(over, 6.0), "near": near, "span": span, "deep": sin(Stage.PITCH), "bright": fd.get("top_bright", 1.2), "crag": 0.0 if built else 1.0, "side": _pic(face), "mist": mist if _firm.is_empty() else Color.BLACK, "least": 0.1 if _firm.is_empty() else 0.62})
	mats["floor"] = _ground
	if not _firm.is_empty() or chasm and fd.has("below"):
		var bl: Dictionary = fd.below
		var kind: String = bl.kind
		var hot := Color(bl.hot) if kind == "lava" else Stage.calm(Color(bl.hot), 0.5) * 0.62      # what lies below is dark, or the eye goes there first
		if fd.get("sea", false): face = pics[3][0]      # shingle
		mats["drop"] = _mat("front", FRONT, {"a": _pic(face), "an": _bump(face, 6.0), "wet": fd.get("wet", 0.5), "bright": fd.get("wall_bright", 1.3), "sink": _depth(), "mist": hot * (bl.get("shine", 0.35) as float)})
		if chasm: mats["wall"] = mats["drop"]
		mats["below"] = _mat(kind, {"lava": LAVA, "water": WATER, "mist": ABYSS}[kind], {"tex": Spells.noise(), "hot": hot, "crust": Color(bl.crust), "near": near if _tide == null else ImageTexture.create_from_image(_tide), "span": span, "deep": sin(Stage.PITCH), "surf": bl.get("surf", 0.0)} if kind != "mist" else {"noise": Spells.noise(), "deep": Color(bl.crust), "cloud": hot, "storm": bl.get("storm", 0.0)})

# --- what stands on the lines: masonry where men built, boulders where nobody did ----------------------------------
## Stones by the hundred, each kind one mesh. (Numbers only: see lay.)
func _stones() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = map.w * 31 + map.start.x * 7 + map.start.y
	var heap := {}
	var put := func(kind: String, p: Vector2, up: float, size: Vector3, turn: float, tip: float = 0.0) -> void:
		var key := [kind, Vector2i((p / (CELL * PIECE)).floor())]
		if not heap.has(key): heap[key] = []
		if kind[0] != "k" and up < 30.0 and size.x > 12.0 and not map.solid_at(p): _blot(_under, p, size.x * 0.5 + 16.0, 0.55)
		(heap[key] as Array).append(Transform3D(Basis.from_euler(Vector3(tip, turn, tip * 0.6)) * Basis.from_scale(size * Stage.U), Stage.at(p, up)))
	for line in _lines + _drops:
		var at: PackedVector2Array = line.at
		var nn: PackedVector2Array = line.n
		if line.has("deep"): _ledge(line, at, nn, rng, put)
		elif built: _masonry(line, at, nn, rng, put)
		else: _boulders(line, at, nn, rng, put)
	if not built and not chasm: _strew(rng, put)
	if fd.has("kit"): _furnish(rng, put)
	_carpentry(rng, put)
	_raise_marks(rng, put)
	_strewn(rng, put)
	for key in heap:
		var all: Array = heap[key]
		var buf := PackedFloat32Array()
		buf.resize(all.size() * 16)
		var k := 0
		for t: Transform3D in all:
			var b := t.basis
			var shade := rng.randf_range(0.62, 1.12) * (0.62 if (key[0] as String).substr(0, 2) in ["kb", "ko"] and (key[0] as String).get_slice(":", 1) in LOW else 1.0)      # no two cut from the same bed
			for v: float in [b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z, shade, shade * rng.randf_range(0.95, 1.0), shade * rng.randf_range(0.88, 1.02), 1.0]:
				buf[k] = v
				k += 1
		_heap[key] = buf

## The rock of the place is laid over all of them, and iron, wood, glass and fire over what is made of those.
func _paint_stones(mats: Dictionary) -> void:
	var above := pictures(fd)[3][0] as String
	var face := pictures(fd)[2][0] as String if not fd.has("whole_wall") else above       # a wall of books is no stone
	var bright := (fd.get("wall_bright", 1.3) as float) * 0.95
	var hot := Color((fd.below as Dictionary).hot) * ((fd.below as Dictionary).get("shine", 0.35) as float) if fd.has("below") else Color.BLACK
	var sink := _depth() if fd.has("below") else 0.0
	var laid := func(pic: String, col: Color, tile: float, motley: float = 0.0) -> ShaderMaterial:
		return _mat("rocks", ROCKS, {"a": _pic(pic), "an": _bump(pic, 6.0), "col": col, "tile": tile, "mist": hot, "sink": sink, "motley": motley})
	var stone: ShaderMaterial = laid.call(face, Color.WHITE * bright, fd.get("cliff", 430.0) as float)      # laid on from all sides, as large as on the walls
	mats["b"] = stone
	mats["r"] = stone
	mats["kb"] = stone
	mats["kr"] = stone
	mats["km"] = stone
	mats["t"] = laid.call(above, Color.WHITE * (fd.get("top_bright", 1.2) as float) * (0.75 if _firm.is_empty() else 0.95), fd.get("cliff", 430.0) as float)      # up on the rock, where little light comes
	mats["w"] = laid.call("wood", Color.WHITE * 1.2, 180.0)
	mats["kw"] = laid.call("wood", Color.WHITE * 1.3, 180.0)
	mats["kt"] = laid.call("bark", Color(0.75, 0.72, 0.74) * 1.3, 160.0)
	mats["ks"] = laid.call(above, Color(1.0, 1.0, 1.1) * 1.7, 260.0, 0.35)
	mats["kp"] = laid.call("wood", Color(0.95, 0.62, 0.5) * 1.3, 90.0, 1.0)
	var plain := func(col: Color, metal: float, rough: float, shine: Color = Color.BLACK) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.vertex_color_use_as_albedo = true
		m.metallic = metal
		m.roughness = rough
		m.metallic_specular = 0.5
		if shine != Color.BLACK:
			m.emission_enabled = true
			m.emission = shine
		return m
	var ac: Color = fd.accent
	mats["ki"] = plain.call(Color(0.2, 0.17, 0.16), 0.55, 0.5)
	mats["kj"] = _mat("cogs", COGS, {"tex": Spells.noise(), "brass": Color(fd.get("brass", "8a6a3c")), "mist": ac * 0.1})
	mats["ko"] = _mat("bone", BONE, {"tex": Spells.noise()})
	mats["kq"] = plain.call(ac.lerp(Color(0.1, 0.14, 0.18), 0.55) * 0.35, 0.2, 0.06, Stage.calm(ac, 0.3) * 0.1)
	mats["kk"] = plain.call(Color(0.012, 0.012, 0.016), 0.0, 1.0)
	mats["ks"].set_shader_parameter("mist", Color.BLACK)
	mats["kg"] = plain.call(Color(0.1, 0.05, 0.03), 0.0, 1.0, Color(fd.get("fire", ac.lerp(Color(1.0, 0.5, 0.15), 0.35))) * 1.5)
	mats["kl"] = _mat("leaves", LEAVES, {"col": Color(fd.get("leaf", "5a6a30"))})
	mats["g"] = plain.call(Color(0.1, 0.09, 0.05), 0.0, 1.0, ac.lerp(Color(1.0, 0.72, 0.35), 0.6) * 0.9)       # a window with somebody's light behind it
	mats["ku"] = _mat("caps", CAPS, {"col": ac, "tex": Spells.noise()})
	mats["kc"] = plain.call(ac.lerp(Color.WHITE, 0.35) * 0.7, 0.1, 0.12, ac * 0.16)
	mats["kv"] = _mat("glass", GLASS, {"hue": Color(fd.get("glass", ac)), "other": Color(fd.get("sky", "8fa6d8"))})

## The parts of the kit (art/models/kit, tools/kit.py) and what each is made of.
const PARTS: Dictionary = {"arcade": "b", "pilaster": "b", "niche": "bk", "gate": "bik", "furnace": "big", "gear": "i", "chain": "i", "crucible": "ig", "pillar": "b", "capital": "b", "spire": "b",
	"ruin": "b", "stub": "b", "stalagmites": "b", "needle": "b", "crystals": "c", "icicles": "c", "bones": "o", "tree": "t", "mushrooms": "ou", "house": "swbg", "window": "bv", "shelf": "wp", "maw": "mou",
	"isle": "rb", "obelisk": "bg", "chimney": "b", "dormer": "wsg",
	"colossus": "b", "sarcophagus": "bog", "altar": "bog", "anvil": "big", "roots": "tou", "menhirs": "bg", "orrery": "big", "skullbeast": "ok", "cart": "wo", "well": "bwq", "tomes": "pwog", "fountain": "bq", "boat": "w", "cage": "bwio", "heart": "mu", "throne": "bog",
	"wreck": "wp", "anchor": "ib", "pilings": "w", "boardsx": "w", "boardsy": "w", "post": "w", "hut": "wsgk", "willow": "tl", "basalt": "b", "vent": "bg", "trebuchet": "wib", "stakes": "wi", "palisade": "w", "standard": "wpi",
	"flight": "b", "cheek": "bg", "belfry": "biw", "stele": "bk", "lamp": "bg", "cog": "j", "clockface": "igb", "boiler": "ig", "pistons": "ib", "reeds": "lt", "kelp": "l", "drift": "t", "arrows": "wp", "shields": "iw",
	"column": "b", "turf": "l", "fern": "l", "flags": "b", "gravel": "b", "remains": "o", "skulls": "o", "creepers": "t", "lights": "og", "folios": "po", "shards": "c", "scrap": "i", "growths": "mu"}
const LOW: Array[String] = ["turf", "fern", "flags", "gravel", "remains", "skulls", "creepers", "lights", "folios", "shards", "scrap", "growths", "kelp", "drift", "arrows", "shields", "boardsx", "boardsy"]
const HIGH: Dictionary = {"stalagmites": 95.0, "crystals": 80.0, "bones": 190.0, "tree": 150.0, "mushrooms": 85.0, "stub": 80.0, "crucible": 80.0, "ruin": 140.0, "obelisk": 152.0, "spire": 74.0, "chimney": 80.0, "dormer": 70.0,
	"colossus": 92.0, "sarcophagus": 66.0, "altar": 84.0, "anvil": 62.0, "roots": 78.0, "menhirs": 104.0, "orrery": 138.0, "skullbeast": 82.0, "cart": 64.0, "well": 116.0, "tomes": 98.0, "fountain": 104.0, "boat": 98.0, "cage": 120.0, "heart": 124.0, "throne": 146.0, "column": 128.0,
	"wreck": 128.0, "anchor": 122.0, "pilings": 76.0, "hut": 138.0, "willow": 152.0, "basalt": 114.0, "vent": 64.0, "trebuchet": 158.0, "stakes": 56.0, "standard": 158.0, "belfry": 132.0, "stele": 135.0, "lamp": 102.0, "clockface": 146.0, "boiler": 115.0, "pistons": 140.0, "reeds": 68.0}     ## how far up the screen each reaches

## Straight pieces of back wall with `rows` cells of rock behind them, as [where the foot begins, how long].
static func runs(m: RiftMap, rows: int) -> Array:
	var out: Array = []
	for y in range(rows + 1, m.h - 2):
		var x := 1
		while x < m.w:
			var from := x
			while x < m.w and m.at(Vector2i(x, y)) == 1 and not m.marked.has(Vector2i(x, y - 1)) and range(1, rows + 1).all(func(k: int) -> bool: return m.at(Vector2i(x, y - k)) == 0): x += 1
			if x - from >= 2: out.append([Vector2(from, y) * CELL, (x - from) * CELL])
			x += 1
	return out

## Into how many bays such a wall falls: always one in the middle.
static func bays(long: float) -> int:
	var n := maxi(int(long / 175.0), 1)
	return n if n % 2 == 1 else n - 1

func _part(what: String, p: Vector2, up: float, size: Vector3, turn: float, put: Callable) -> void:
	for k in PARTS[what] as String: put.call("k%s:%s" % [k, what], p, up, size * 100.0, turn)

## The place's own architecture (FloorsData "kit"): bays in the walls, what carries the halls, what stands in the depth.
func _furnish(rng: RandomNumberGenerator, put: Callable) -> void:
	var kit: Dictionary = fd.kit
	var any := func(key: String) -> String:
		var l: Array = kit.get(key, [])
		return "" if l.is_empty() else l[rng.randi() % l.size()]
	if built and not chasm:
		for run: Array in runs(map, 3):
			var a: Vector2 = run[0]
			var n := bays(run[1])
			var gap: float = run[1] / n
			for i in n:
				var off := absi(i - n / 2)
				var what: String = any.call("great" if off == 0 and n > 1 else ("bay" if off % 2 == 1 or n == 1 else "rest"))
				if what != "": _part(what, a + Vector2(gap * (i + 0.5), 13.0), 0.0, Vector3.ONE * minf(gap / 205.0, 1.0), 0.0, put)
			for i in n + 1:
				var p := a + Vector2(clampf(gap * i, 16.0, (run[1] as float) - 16.0), 7.0)
				var rib: String = any.call("rib")
				if rib != "": _part(rib, p, 0.0, Vector3.ONE, 0.0, put)
				var top: String = any.call("crown")
				if top != "" and _rise(p - Vector2(0, 26)) > WALL + 76.0: _part(top, p - Vector2(0, 14), WALL, Vector3.ONE * (1.15 if i % 2 == 0 else 0.8), 0.0, put)
	if built and not (kit.get("roof", []) as Array).is_empty():       # what sits on the roofs between the streets
		for y in range(1, map.h - 1):
			for x in range(1, map.w - 1):
				var c := Vector2i(x, y)
				if map.at(c) == 1 or map.marked.has(c) or rng.randf() > 0.2 or not _firm.is_empty() and _firm[map._i(c)] == 0 or _high[map._i(c)] < WALL - 1.0: continue
				var what: String = any.call("roof")
				if _rise(map.pos_of(c)) > WALL + (HIGH[what] as float): _part(what, map.pos_of(c), WALL - 3.0, Vector3.ONE * rng.randf_range(0.85, 1.1), 0.0, put)
	for f: Array in kit.get("fringe", []):       # [what, every so many px, 0 at the foot or 1 at the crown]: along living rock that looks at us
		for line: Dictionary in _lines:
			var next := 0.0
			var at: PackedVector2Array = line.at
			for i in at.size():
				next -= at[i].distance_to(at[(i + 1) % at.size()])
				if next > 0.0 or (line.n as PackedVector2Array)[i].y > -0.8 or chasm or line.h[i] < 84.0: continue
				next = f[1]
				_part(f[0], at[i] + Vector2(0, 10.0 - 16.0 * (f[2] as float)), (line.h[i] as float) * (f[2] as float), Vector3.ONE * (line.h[i] as float) / WALL, 0.0, put)
	var lone := func() -> String:      # what stands out there, now and then one of the place's monuments
		var all: Array = fd.get("marks", [])
		return all[rng.randi() % all.size()] if not all.is_empty() and rng.randf() < 0.34 else any.call("deep")
	if chasm:
		for y in range(2, map.h - 2, 4):
			for x in range(2, map.w - 2, 4):
				var c := Vector2i(x + rng.randi_range(-1, 1), y + rng.randi_range(-1, 1)).clamp(Vector2i(2, 2), Vector2i(map.w - 3, map.h - 3))
				if (kit.deep as Array).has("cog") and map.at(c) == 0:      # wheels lie flat down there, under the floors as well: small ones high, great ones deep
					var low := rng.randf()
					_part("cog", map.pos_of(c), lerpf(-46.0, -300.0, low), Vector3.ONE * lerpf(1.3, 4.2, low) * rng.randf_range(0.85, 1.1), 0.0, put)
				if rng.randf() > (kit.get("many", 0.6) as float) or range(-2, 3).any(func(dy: int) -> bool: return range(-2, 3).any(func(dx: int) -> bool: return map.at(c + Vector2i(dx, dy)) == 1)): continue
				var what: String = lone.call()
				if fd.has("below"):      # the water is shallow: it stands in it
					_part(what, map.pos_of(c), -_depth() - 4.0, Vector3.ONE * minf((_rise(map.pos_of(c)) + _depth()) / (HIGH[what] as float), rng.randf_range(0.8, 1.25)), rng.randf_range(-0.5, 0.5) + PI * float(rng.randf() < 0.5), put)
					continue
				var top := rng.randf_range(-330.0, -60.0)
				var wide := rng.randf_range(0.7, 1.4)
				if HIGH.has(what):      # on a rock of its own
					top = rng.randf_range(-190.0, -50.0)
					_part("isle", map.pos_of(c), top, Vector3.ONE * 1.5, rng.randf() * TAU, put)
					_part(what, map.pos_of(c) + Vector2(0, 26), top - 4.0, Vector3.ONE * 0.95, rng.randf_range(-0.4, 0.4), put)
					continue
				_part(what, map.pos_of(c), top, Vector3.ONE * wide if what == "isle" else Vector3(wide, (top + DEEP) / 300.0, wide), rng.randf() * TAU if what != "capital" else 0.0, put)
	if _firm.is_empty(): return
	var down := _depth()
	for y in range(1, map.h - 2):
		var x := 1
		while x < map.w - 1:
			var from := x
			var h := _high[y * map.w + x]
			while x < map.w - 1 and _firm[y * map.w + x] == 1 and _firm[(y + 1) * map.w + x] == 0 and absf(_high[y * map.w + x] - h) < 9.0: x += 1
			var long := (x - from) * CELL
			if long >= CELL * 2.0 and built:
				var what: String = any.call("drop")
				var n := maxi(roundi(long / 240.0), 1)
				for i in n:
					var p := Vector2(from * CELL + long * (i + 0.5) / n, (y + 1) * CELL)
					if what != "": _part(what, p + Vector2(0, 6), h - 12.0, Vector3(long / n / 240.0, (h - 12.0 + down) / 300.0, 1.0), 0.0, put)
					var swag: String = any.call("swag")
					if swag != "": _part(swag, p + Vector2(0, 36), h - 34.0, Vector3(long / n / 300.0, 1.0, 1.0), 0.0, put)
					var hung: String = any.call("hung")
					if hung != "" and rng.randf() < 0.3: _part(hung, p + Vector2(rng.randf_range(-60, 60), 40), rng.randf_range(-130.0, -30.0), Vector3.ONE * rng.randf_range(0.8, 1.5), 0.0, put)
			x = maxi(x, from + 1)
	var step: Vector2i = kit.get("step", Vector2i(3, 3))
	for y in range(2, map.h - 2, step.y):
		for x in range(2, map.w - 2, step.x):
			var c := Vector2i(x + rng.randi_range(-1, 1), y + rng.randi_range(-1, 1)).clamp(Vector2i(2, 2), Vector2i(map.w - 3, map.h - 3))
			if rng.randf() > (kit.get("many", 0.55) as float) or range(-1, 2).any(func(dy: int) -> bool: return range(-1, 2).any(func(dx: int) -> bool: return _firm[map._i(c + Vector2i(dx, dy))] == 1)): continue
			var what: String = lone.call()
			if what == "": break
			var p := map.pos_of(c)
			var top := rng.randf_range(-170.0, minf(_rise(p) * 0.7, 130.0))
			var wide := rng.randf_range(0.75, 1.15)
			if what == "house":       # a whole one, its feet in the water; its eaves where they hide nothing
				var eaves := minf(_rise(p) * 0.86 - 128.0, rng.randf_range(-50.0, 90.0))
				if eaves > 60.0 - down: _part("house", p, eaves, Vector3(rng.randf_range(0.88, 1.05), 1.0, 0.95), 0.0, put)
				continue
			if kit.get("stands", false):       # it grows out of what lies below, as high as it may
				var tall := minf((_rise(p) + down) / (HIGH[what] as float), rng.randf_range(1.5, 2.6))
				_part(what, p, -down - 6.0, Vector3.ONE * tall, rng.randf() * TAU, put)
				continue
			var foot := top if not HIGH.has(what) else top - (HIGH[what] as float) * wide        # some stand on their foot, the colossi hang from their top
			if HIGH.has(what): _part("pillar", p, foot, Vector3(wide * 1.5, (foot + down) / 300.0, wide * 1.5), rng.randf() * TAU, put)
			_part(what, p, foot, Vector3.ONE * wide if HIGH.has(what) or what == "isle" else Vector3(wide, (top + down) / 300.0, wide), rng.randf() * TAU if not what in ["house", "capital"] and not (built and HIGH.has(what)) else 0.0, put)      # (a square top set askew looks broken)

## The boards of a walk over water with the posts that carry them, and the steps between two terraces with a wall at either end.
func _carpentry(rng: RandomNumberGenerator, put: Callable) -> void:
	for c: Vector2i in map.wood:
		var along: bool = map.wood[c]
		var p := map.pos_of(c)
		_part("boardsx" if along else "boardsy", p, 2.0, Vector3.ONE, PI * (rng.randi() % 2), put)
		var n := c.x if along else c.y
		if n % 3 != 0: continue
		for s: int in [-1, 1]:
			var o := Vector2i(0, s) if along else Vector2i(s, 0)
			if map.at(c + o) == 0: _part("post", p + Vector2(o) * 27.0, 0.0, Vector3.ONE * rng.randf_range(0.9, 1.1), rng.randf() * TAU, put)
	for s: Rect2i in map.stairs:
		var r := map.world_rect(s)
		for x in s.size.x: _part("flight", Vector2(r.position.x + (x + 0.5) * CELL, r.get_center().y), 0.0, Vector3.ONE, 0.0, put)
		for x: float in [r.position.x - 10.0, r.end.x + 10.0]: _part("cheek", Vector2(x, r.get_center().y + 4.0), 0.0, Vector3(1.0, 0.94, 1.0), 0.0, put)

## A monument on every block that stands alone, as large as its place allows and never so high that it hides who walks behind it; what fits beside it stands there too.
func _raise_marks(rng: RandomNumberGenerator, put: Callable) -> void:
	var of: Array = fd.get("marks", [])
	if of.is_empty(): return
	var turn := rng.randi()
	for i in map.marks().size():
		var all_: Rect2i = map._marks[i].box
		var place := _widest(all_)
		var box := map.world_rect(place)
		for c: Vector2i in map._marks[i].cells:      # beside it, where nothing will stand: heaps of what fell, or one would think he could walk there
			if place.has_point(c): continue
			for k in 3: put.call(("b%d" if built else "r%d") % (rng.randi() % 4), map.pos_of(c) + Vector2(rng.randf_range(-20, 20), rng.randf_range(-14, 20)), STEP_UP + 3.0, Vector3(1.4, 0.8, 1.0) * rng.randf_range(17.0, 34.0), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
		var set_ := func(what: String, p: Vector2, wide: float) -> void:
			var high := (_rise(p) + 16.0) / ((HIGH.get(what, 90.0) as float) + 1.0)
			var k := minf(minf(wide / 250.0, box.size.y / 158.0), minf(high, 1.75))
			if k < 0.4: return
			_part(what, p, STEP_UP - 2.0, Vector3.ONE * k, rng.randf_range(-0.16, 0.16), put)
			_blot(_under, p, 150.0 * k, 0.8)
		if chasm:
			var n := roundi((box.size.x + box.size.y) / 17.0)
			for k in n:
				var a := TAU * k / n
				var o := Vector2(cos(a), sin(a))
				o /= pow(pow(absf(o.x), 4.0) + pow(absf(o.y), 4.0), 0.25)
				var q := box.get_center() + o * (box.size * 0.5 - Vector2(4, 4))
				put.call(("b%d" if built else "r%d") % (rng.randi() % 4), q, 4.0, Vector3(34.0, 15.0, 19.0) if built else Vector3.ONE * rng.randf_range(24.0, 38.0), -atan2(o.x * box.size.y, -o.y * box.size.x) if built else rng.randf() * TAU)
				_blot(_under, q, 34.0, 0.5)
		var great: String = of[(turn + i) % of.size()]
		var foot := box.get_center() + Vector2(0, box.size.y * 0.13)
		var flanked := box.size.x >= box.size.y * 1.55
		set_.call(great, foot, box.size.x * (0.94 if not flanked else 0.62))
		var by: Array = fd.get("beside", ["stub"])
		if flanked: for s in [-1.0, 1.0]: set_.call(by[rng.randi() % by.size()], foot + Vector2(box.size.x * 0.37 * s, 4.0), 150.0)
		for k in 5:
			var p := box.position + Vector2(rng.randf(), rng.randf_range(0.55, 0.95)) * box.size
			if map.marked.has(map.cell_of(p)): _part("gravel" if k % 2 == 0 else "flags", p, STEP_UP - 1.0, Vector3.ONE * rng.randf_range(0.5, 0.9), rng.randf() * TAU, put)

## The largest place without a notch in a block.
func _widest(all: Rect2i) -> Rect2i:
	var best := Rect2i(all.position, Vector2i.ZERO)
	for y in range(all.position.y, all.end.y):
		for x in range(all.position.x, all.end.x):
			var w := all.end.x - x
			for y2 in range(y, all.end.y):
				var k := 0
				while k < w and map.marked.has(Vector2i(x + k, y2)): k += 1
				w = k
				if w * (y2 - y + 1) > best.get_area(): best = Rect2i(x, y, w, y2 - y + 1)
	return best

## What lies and grows on the floor (FloorsData "strew": [what, of a hundred cells how many, how large, 1: only by the walls, -1: only away from them]). It is low, and nobody stumbles over it.
func _strewn(rng: RandomNumberGenerator, put: Callable) -> void:
	for s: Array in fd.get("strew", []):
		var thick := FastNoiseLite.new()      # in patches, not evenly
		thick.seed = rng.randi() % 9999
		thick.frequency = 0.0032
		for y in range(1, map.rows - 1):
			for x in range(1, map.w - 1):
				var c := Vector2i(x, y)
				if map.at(c) == 0 or map.wood.has(c): continue
				var walls: int = 8 - range(9).reduce(func(sum: int, k: int) -> int: return sum + (map.at(c + Vector2i(k % 3 - 1, k / 3 - 1)) if k != 4 else 0), 0)
				var many := (s[1] as float) / 100.0 * (1.0 if map.open() else 1.6) * clampf(0.5 + thick.get_noise_2dv(map.pos_of(c)) * 2.6, 0.06, 2.0)
				if s.size() > 3 and (s[3] as int) != 0: many *= (2.2 if walls > 0 else 0.12) if (s[3] as int) > 0 else (1.0 if walls == 0 else 0.1)
				else: many *= 1.0 + 0.25 * walls
				while rng.randf() < many:
					many -= 1.0
					var p := map.pos_of(c) + Vector2(rng.randf_range(-29, 29), rng.randf_range(-29, 29))
					if map.solid_at(p) or map.solid_at(p + Vector2(0, -20)): continue
					var big := (s[2] as float) * rng.randf_range(0.7, 1.25)
					_part(s[0], p, -0.5, Vector3(big, big * rng.randf_range(0.8, 1.15), big), rng.randf() * TAU, put)
					if not s[0] in ["turf", "fern", "gravel"]: _blot(_under, p, 46.0 * big, 0.4)

const BOULDERS := 11              ## art/models/stones, from scanned rocks (tools/scan_rocks.gd)
static var _shapes: Dictionary = {}
## "b<n>": a hewn block with worn edges, one unit each way about its middle ("w<n>" of wood, "g<n>" a lit window); "r<n>" and "t<n>": a boulder, one wide, on its foot.
static func _stone(kind: String) -> Mesh:
	if _shapes.has(kind): return _shapes[kind]
	var m: Mesh
	if kind[0] == "k": m = load("res://art/models/kit/%s_%s.res" % [kind.substr(3), kind[1]]) as Mesh
	elif kind[0] in ["r", "t"]: m = load("res://art/models/stones/%s.res" % kind.substr(1)) as Mesh
	else:
		var w := FastNoiseLite.new()
		w.seed = int(kind.substr(1))
		w.frequency = 0.9
		var b := BoxMesh.new()
		b.subdivide_width = 4
		b.subdivide_height = 3
		b.subdivide_depth = 3
		var st := SurfaceTool.new()
		st.create_from(b, 0)
		var a := st.commit_to_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size():      # a corner is worn round, a face is not quite flat
			var p := v[i]
			var far := maxf(p.length() - 0.56, 0.0)
			v[i] = p * (1.0 - far * 0.42) + Vector3(w.get_noise_3dv(p * 3.0), w.get_noise_3dv(p * 3.0 + Vector3(9, 0, 0)), w.get_noise_3dv(p * 3.0 + Vector3(0, 9, 0))) * 0.07
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_TANGENT] = null
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		st.clear()
		st.create_from(am, 0)
		st.index()
		st.generate_normals()
		m = st.commit()
	_shapes[kind] = m
	return m

## A built wall: a course of stones along its crown, some fallen out; buttresses at even steps; what fell lies at its foot.
func _masonry(line: Dictionary, at: PackedVector2Array, nn: PackedVector2Array, rng: RandomNumberGenerator, put: Callable) -> void:
	var n := at.size()
	var next := 0.0
	var gone := 0.0
	var rib := rng.randf_range(60.0, 140.0)
	var course := "w" if fd.get("wood", false) else "b"
	var timber: bool = fd.get("timber", false)
	var bay := 0
	for i in n:
		var d := at[(i + 1) % n] - at[i]
		var turn := -atan2(d.y / sin(Stage.PITCH), d.x)
		var h: float = 0.0 if chasm else line.h[i]
		var far := d.length()
		while next < far:
			var p := at[i] + d * (next / maxf(far, 0.01))
			var long := rng.randf_range(20.0, 40.0)
			gone = maxf(gone - 1.0, 0.0)
			if gone == 0.0 and rng.randf() < 0.07: gone = rng.randi_range(1, 3)
			var up := rng.randf_range(9.0, 15.0) * (1.0 if h > 40.0 else 0.6)
			if gone == 0.0: put.call("%s%d" % [course, rng.randi() % 4], p + nn[i] * (5.0 if not chasm else -6.0), h + up * 0.35, Vector3(long * 1.04, up * 1.55, rng.randf_range(17.0, 23.0) if not chasm else 15.0), turn + rng.randf_range(-0.05, 0.05), rng.randf_range(-0.03, 0.03))
			elif rng.randf() < 0.6 and not chasm and course == "b": _fallen(at[i] - nn[i] * rng.randf_range(12.0, 24.0), rng, put)
			next += long
		next -= far
		rib -= far
		if rib < 0.0 and h > 70.0 and absf(d.x * d.y) < 1.0:
			rib = 236.0 if not timber else 74.0
			var foot := at[i] + nn[i] * 1.0
			if timber:      # a house front: posts and beams, and now and then a window
				bay += 1
				put.call("w1", foot, h * 0.5, Vector3(11.0, h * 1.62, 9.0), turn)
				for y in [0.06, 0.5, 0.95]: put.call("w2", foot + d.normalized() * 37.0, h * (y as float), Vector3(80.0, 13.0, 8.0), turn)
				put.call("w3", foot + d.normalized() * 37.0, h * 0.27, Vector3(7.0, h * 0.86, 7.0), turn, 0.0 if bay % 2 == 0 else 0.0)
				if bay % 3 == 1:
					put.call("g1", foot + d.normalized() * 37.0, h * 0.73, Vector3(34.0, h * 0.42, 8.0), turn)
					for x in [20.0, 37.0, 54.0]: put.call("w2", foot + d.normalized() * (x as float), h * 0.73, Vector3(4.0, h * 0.44, 11.0), turn)
				continue
			if course == "w": continue
			put.call("b1", foot, h * 0.46, Vector3(34.0, h * 1.62, 17.0), turn)
			put.call("b2", foot, 9.0, Vector3(42.0, 30.0, 24.0), turn)
			put.call("b3", foot + nn[i] * 3.0, h * 0.98, Vector3(44.0, 21.0, 27.0), turn)

## Along the brink: a course of stones (boulders, where nobody built), and what carries the halls, down into the depth, where we look at it from the front.
func _ledge(line: Dictionary, at: PackedVector2Array, nn: PackedVector2Array, rng: RandomNumberGenerator, put: Callable) -> void:
	var next := 0.0
	var rib := 90.0
	var down := _depth()
	for i in at.size():
		var d := at[(i + 1) % at.size()] - at[i]
		var turn := -atan2(d.y / sin(Stage.PITCH), d.x)
		var h: float = line.h[i]
		while next < d.length():
			var p := at[i] + d * (next / maxf(d.length(), 0.01))
			if not built:
				var big := rng.randf_range(24.0, 62.0)
				put.call("r%d" % (rng.randi() % BOULDERS), p + nn[i] * rng.randf_range(-12.0, 6.0), h - big * 0.35, Vector3.ONE * big, rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
				if nn[i].y > 0.5: put.call("r%d" % (rng.randi() % BOULDERS), p + nn[i] * rng.randf_range(10.0, 30.0), -rng.randf_range(40.0, down), Vector3.ONE * big * 1.5, rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
				next += big * rng.randf_range(0.5, 1.1)
				continue
			var long := rng.randf_range(26.0, 48.0)
			if rng.randf() > 0.08: put.call("b%d" % (rng.randi() % 4), p - nn[i] * 5.0, h + 4.0, Vector3(long * 1.03, rng.randf_range(15.0, 21.0), 21.0), turn)
			next += long
		next -= d.length()
		rib -= d.length()
		if built and rib < 0.0 and nn[i].y > 0.9 and not (fd.get("kit", {}) as Dictionary).has("drop"):
			rib = 200.0
			put.call("b1", at[i] + nn[i] * 9.0, -down * 0.5, Vector3(46.0, down * 1.62, 34.0), turn)
			put.call("b2", at[i] + nn[i] * 12.0, -10.0, Vector3(60.0, 24.0, 46.0), turn)
			put.call("b3", at[i] + nn[i] * 16.0, -down * 0.62, Vector3(64.0, down * 1.0, 52.0), turn)

func _fallen(p: Vector2, rng: RandomNumberGenerator, put: Callable) -> void:
	if map.solid_at(p): return
	var s := rng.randf_range(7.0, 17.0)
	put.call("b%d" % (rng.randi() % 4), p, s * 0.3, Vector3(s * 1.5, s, s * 1.1), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))

## Living rock: boulders sunk in its face and lying on its crown, never higher than it; stones at its foot.
func _boulders(line: Dictionary, at: PackedVector2Array, nn: PackedVector2Array, rng: RandomNumberGenerator, put: Callable) -> void:
	var n := at.size()
	var next := rng.randf_range(0.0, 60.0)
	for i in n:
		next -= at[(i + 1) % n].distance_to(at[i])
		if next > 0.0: continue
		var h: float = 14.0 if chasm else line.h[i]
		var big := rng.randf_range(0.7, 1.25) * clampf(h * 0.62 + 16.0, 24.0, 86.0)
		next = big * rng.randf_range(0.35, 0.95)
		if chasm:
			put.call("r%d" % (rng.randi() % BOULDERS), at[i] - nn[i] * -rng.randf_range(4.0, 14.0), rng.randf_range(-16.0, -5.0), Vector3.ONE * big * 0.9, rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
			continue
		var up := h * rng.randf_range(0.0, 0.8) if h > 40.0 else 0.0
		put.call("r%d" % (rng.randi() % BOULDERS), at[i] + nn[i] * (big * 0.5 - 22.0 + up * 0.14), up - big * 0.12, Vector3(big, big * rng.randf_range(0.9, 1.3), big) * 1.15, rng.randf() * TAU, rng.randf_range(-0.25, 0.25))
		if h > 60.0 and rng.randf() < 0.6: put.call("r%d" % (rng.randi() % BOULDERS), at[i] + nn[i] * rng.randf_range(14.0, 44.0), h - big * 0.22, Vector3.ONE * big * 0.8, rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
		for q in rng.randi_range(0, 3):
			var p := at[i] - nn[i] * rng.randf_range(8.0, 34.0) + Vector2(rng.randf_range(-20, 20), rng.randf_range(-10, 10))
			var s := rng.randf_range(7.0, 20.0)
			if not map.solid_at(p): put.call("r%d" % (rng.randi() % BOULDERS), p, -s * 0.1, Vector3.ONE * s, rng.randf() * TAU)

## Boulders on the crown of the rock, as far in as light reaches, where they hide no floor behind them.
func _strew(rng: RandomNumberGenerator, put: Callable) -> void:
	for y in range(1, map.h - 1):
		for x in range(1, map.w - 1):
			var c := Vector2i(x, y)
			if map.at(c) == 1 or rng.randf() > 0.4: continue
			var near := false
			for q in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(-2, -2)]: near = near or map.at(c + q) == 1
			if not near: continue
			var p := map.pos_of(c) + Vector2(rng.randf_range(-16, 16), rng.randf_range(-16, 16))
			var h := _tall(p)
			var big := rng.randf_range(34.0, 104.0)
			if h < 40.0 or _rise(p) < h + big * 0.5: continue
			var wild: Array = (fd.get("kit", {}) as Dictionary).get("wild", []) + (fd.get("marks", []) as Array)
			if not wild.is_empty() and rng.randf() < 0.45:
				var what: String = wild[rng.randi() % wild.size()]
				var size := rng.randf_range(0.7, 1.25)
				if _rise(p) > h + (HIGH[what] as float) * size:
					_part(what, p, h - 8.0, Vector3.ONE * size, rng.randf() * TAU, put)
					continue
			put.call("t%d" % (rng.randi() % BOULDERS), p, h - big * 0.2, Vector3(big, big * rng.randf_range(0.8, 1.2), big), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))

func _pic(what: String) -> Texture2D:
	return WeaponArt.world(what)

static func _bump(what: String, deep: float) -> Texture2D:
	return WeaponArt.bump(what, deep)

static func _mat(kind: String, code: String, with: Dictionary) -> ShaderMaterial:
	if not _shaders.has(kind):
		_shaders[kind] = Shader.new()
		(_shaders[kind] as Shader).code = code
	var m := ShaderMaterial.new()
	m.shader = _shaders[kind]
	for k in with: m.set_shader_parameter(k, with[k])
	return m

func _sheet(span: Vector2, up: float, mat: Material, more: float) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2((span.x + more * 2.0) * Stage.U, (span.y + more * 2.0) * Stage.U / sin(Stage.PITCH))
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Stage.at(span * 0.5, up)
	return mi

static func _mesh(b: Dictionary, whole: bool) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = b.v
	a[Mesh.ARRAY_NORMAL] = b.n
	a[Mesh.ARRAY_COLOR] = b.c
	a[Mesh.ARRAY_INDEX] = b.i
	if whole:
		a[Mesh.ARRAY_TANGENT] = b.t
		a[Mesh.ARRAY_TEX_UV] = b.uv
		a[Mesh.ARRAY_TEX_UV2] = b.uv2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## How far into the rock and how high each step of the wall is at a point of a line.
func _step(line: Dictionary, i: int, r: int) -> Vector2:
	if line.has("deep"):
		var d: Array = _drop[r]
		var q := (line.at as PackedVector2Array)[i]
		var off: float = 0.0 if built or r < 2 else _wob.get_noise_3d(q.x * 1.6, q.y * 1.6, (d[1] as float) * 1.1) * 30.0
		return Vector2((d[0] as float) + off, maxf((line.h[i] as float) + d[1] if r < 4 else d[1] as float, -_depth() - 8.0))
	if chasm:
		var c: Array = _cliff[r]
		var rough: float = 0.0 if built or r < 3 else _wob.get_noise_3d((line.at as PackedVector2Array)[i].x * 1.6, (line.at as PackedVector2Array)[i].y * 1.6, (c[1] as float) * 1.1) * 26.0
		return Vector2(c[0] + rough, c[1])
	var h: float = line.h[i]
	var s: Array = (BUILT if built else ROCK)[r]
	var low := clampf(h / 46.0, 0.3, 1.0)       # a kerb is as narrow as it is low
	var out: float = s[0] * low
	if not built and r > 0: out += _wob.get_noise_3d((line.at as PackedVector2Array)[i].x * 2.2, (line.at as PackedVector2Array)[i].y * 2.2, r * 31.0) * 9.0 * low
	return Vector2(clampf(out, -OFF, 12.0), h * (s[1] as float))

func _wall(line: Dictionary) -> void:
	var at: PackedVector2Array = line.at
	var nn: PackedVector2Array = line.n
	var n := at.size()
	var deep := line.has("deep")
	if not chasm:
		var hs := PackedFloat32Array()
		hs.resize(n)
		for i in n: hs[i] = minf(_tall(at[i] + nn[i] * 11.0), _tall(at[i] + nn[i] * 24.0) + 26.0) if not deep else _high[map._i(map.cell_of(at[i] - nn[i] * 24.0))]
		for go in [1, -1]:        # it never rises faster along its line than a cut wall may: no spikes
			var j := 0
			for i in n * 2:
				var k := posmod(j + go, n)
				hs[k] = minf(hs[k], hs[j] + at[j].distance_to(at[k]) * (3.0 if built else 0.55))
				j = k
		if not built:
			var soft := hs.duplicate()
			for i in n:
				var sum := 0.0
				for d in range(-4, 5): sum += hs[posmod(i + d, n)]
				soft[i] = sum / 9.0
			hs = soft
		for i in n: hs[i] = maxf(hs[i], 13.0 if built else 9.0 + 6.0 * absf(_wob.get_noise_2dv(at[i] * 3.0)))
		line["h"] = hs
	var steps := (_cliff if chasm else (_drop if deep else (BUILT if built else ROCK))).size()
	var long := PackedFloat32Array()       # how far along the line, as it is on the ground
	long.resize(n + 1)
	for i in n:
		var d := at[(i + 1) % n] - at[i]
		long[i + 1] = long[i] + Vector2(d.x, d.y / sin(Stage.PITCH)).length()
	var full := WALL / cos(Stage.PITCH)
	var whole: float = fd.get("whole_wall", 0.0)       # its painting shows the wall from foot to crown: so many times as wide as high
	var wide := full * whole if whole > 0.0 else fd.get("cliff", 430.0) as float
	wide = long[n] / maxf(roundf(long[n] / wide), 1.0)      # it meets itself without a seam
	var P := func(i: int, r: int) -> Vector3:
		var s := _step(line, i, r)
		return Stage.at(at[i] + nn[i] * s.x, s.y)
	var grid: Array[PackedVector3Array] = []
	for r in steps:
		var row := PackedVector3Array()
		row.resize(n)
		for i in n: row[i] = P.call(i, r)
		grid.append(row)
	line["crown"] = grid[steps - 1]
	var way := PackedFloat32Array([0.0])       # along the profile itself, for a ledge has no height to lay a picture by
	for r in range(1, steps):
		var a := _step(line, 0, r - 1)
		var z := _step(line, 0, r)
		way.append(way[r - 1] + Vector2(z.x - a.x, (z.y - a.y) / cos(Stage.PITCH)).length())
	var from := 0
	while from < n:
		var to := mini(from + 40, n)
		var b := _bin("drop" if deep else "wall", at[from])
		var base := (b.v as PackedVector3Array).size()
		for i in range(from, to + 1):
			var k := i % n
			for r in steps:
				var here := grid[r][k]
				var along := (grid[r][(k + 1) % n] - grid[r][(k - 1 + n) % n]).normalized()
				var up := (grid[mini(r + 1, steps - 1)][k] - grid[maxi(r - 1, 0)][k]).normalized()
				var s := _step(line, k, r)
				var out := up.cross(along).normalized() * (-1.0 if chasm or deep else 1.0)
				if out.dot(Vector3(-nn[k].x, 0.35, -nn[k].y) if not deep else Vector3(nn[k].x, 0.35, nn[k].y)) < 0.0: out = -out
				b.v.append(here)
				b.n.append(out)
				b.t.append_array([-along.x, -along.y, -along.z, 1.0])
				b.uv.append(Vector2(-long[i] / wide, way[r] / wide if deep or chasm else ((-s.y / cos(Stage.PITCH)) / wide if whole <= 0.0 else 1.0 - s.y / (WALL * 1.02))))
				b.uv2.append(Vector2(long[i], maxf(-s.y, 0.0)))
				var lift := s.y / WALL
				b.c.append(Color(lerpf(0.42, 1.0, smoothstep(0.0, 0.3, lift)) if not chasm and not deep else 1.0, 0, 0))
		for i in to - from:
			for r in steps - 1:
				var q := base + i * steps + r
				b.i.append_array([q, q + 1, q + steps, q + 1, q + steps + 1, q + steps])
		from = to

## A fan over the corners given: [where, colour] each, in order.
func _fan(kind: String, pts: PackedVector3Array, rims: PackedFloat32Array, mid: Vector2, mid_up: float, leans: PackedVector3Array = PackedVector3Array()) -> void:
	var b := _bin(kind, mid)
	var base := (b.v as PackedVector3Array).size()
	var c := Stage.at(mid, mid_up)
	b.v.append(c)
	var lean := Vector3.ZERO
	for l in leans: lean += l
	b.n.append(lean.normalized() if not leans.is_empty() else Vector3.UP)
	b.c.append(Color(0, 0, 0))
	var n := pts.size()
	for i in n:
		b.v.append(pts[i])
		b.c.append(Color(rims[i], 0, 0))
		b.i.append_array([base, base + 1 + i, base + 1 + (i + 1) % n])
		b.n.append(leans[i] if not leans.is_empty() else Vector3.UP)

## The rock's top: every dual cell that has rock in it, from the crown of its wall inward.
func _tops() -> void:
	var g := map.grid
	var w := map.w
	for y in map.h - 1:
		for x in w - 1:
			var i := y * w + x
			var c := [g[i], g[i + 1], g[i + w + 1], g[i + w]]
			if c[0] + c[1] + c[2] + c[3] == 4: continue
			if not _firm.is_empty() and _firm[i] + _firm[i + 1] + _firm[i + w + 1] + _firm[i + w] < 4:
				_brink(x, y)
				continue
			var cs := _corners(x, y)
			var pts := PackedVector3Array()
			var rims := PackedFloat32Array()
			var leans := PackedVector3Array()
			var sum := Vector2.ZERO
			for k in 4:
				if c[k] == 0:
					var p := map.pos_of(cs[k])
					pts.append(Stage.at(p, _high[map._i(cs[k])]))
					rims.append(0.0)
					leans.append(_lean(cs[k]))
					sum += p
					if c[(k + 1) % 4] == 1:       # the line cuts across to where rock begins again
						var cut: Array = _cut[_edge(x, y, k)]
						var crown: PackedVector3Array = _lines[cut[0]].crown
						for j in range(cut[1], cut[2] + 1):
							pts.append(crown[j % crown.size()])
							rims.append(1.0)
							var out: Vector2 = -(_lines[cut[0]].n as PackedVector2Array)[j % crown.size()]
							leans.append(Vector3(out.x, 1.6, out.y).normalized())
			var rocks: int = 4 - c[0] - c[1] - c[2] - c[3]
			var mid: Vector2 = sum / rocks
			var up := _tall(mid)
			if map.at(map.cell_of(mid)) == 1:       # two rocks corner to corner: the pass between them is no pit
				for k in 4: if c[k] == 0: up = maxf(up, _high[map._i(cs[k])] * 0.7)
			if map.marked.has(cs[0]) or map.marked.has(cs[1]) or map.marked.has(cs[2]) or map.marked.has(cs[3]): _fan("floor", pts, rims, mid, minf(up, STEP_UP))
			else: _fan("top", pts, rims, mid, up, leans)

func _depth() -> float:
	return (fd.below as Dictionary).get("down", 300.0) as float

## The rock's top where it ends at a drop.
func _brink(x: int, y: int) -> void:
	var i := y * map.w + x
	var c := [_firm[i], _firm[i + 1], _firm[i + map.w + 1], _firm[i + map.w]]
	var cs := _corners(x, y)
	for k in 4:
		if c[k] == 1 or c[(k + 1) % 4] == 0: continue
		var pts := PackedVector3Array()
		var rims := PackedFloat32Array()
		var sum := Vector2.ZERO
		var up := 0.0
		var j := (k + 1) % 4
		while c[j] == 1:
			var h := _high[map._i(cs[j])]
			pts.append(Stage.at(map.pos_of(cs[j]), h))
			rims.append(0.35)
			sum += map.pos_of(cs[j])
			up += h
			j = (j + 1) % 4
		var many := pts.size()
		var cut: Array = _drop_cut[_edge(x, y, k)]
		var line: Dictionary = _drops[cut[0]]
		for q in range(cut[2], cut[1] - 1, -1):
			var z: int = q % (line.at as PackedVector2Array).size()
			pts.append(Stage.at((line.at as PackedVector2Array)[z] - (line.n as PackedVector2Array)[z] * 12.0, line.h[z]))
			rims.append(1.0)
		_fan("top", pts, rims, sum / many, up / many)

## The islands' ground, for there is none in between.
func _isles() -> void:
	var g := _ground_of
	var w := map.w
	for y in map.h - 1:
		for x in w - 1:
			var i := y * w + x
			var c := [g[i], g[i + 1], g[i + w + 1], g[i + w]]
			var n: int = c[0] + c[1] + c[2] + c[3]
			if n == 0: continue
			var cs := _corners(x, y)
			if n == 4:
				var all := PackedVector3Array()
				for k in 4: all.append(Stage.at(map.pos_of(cs[k])))
				_fan("floor", all, PackedFloat32Array([0, 0, 0, 0]), map.pos_of(cs[0]) + Vector2(CELL, CELL) * 0.5, 0.0)
				continue
			for k in 4:
				if c[k] == 0 and c[(k + 1) % 4] == 1:
					var pts := PackedVector3Array()
					var sum := Vector2.ZERO
					var j := (k + 1) % 4
					var many := 0
					while c[j] == 1:
						pts.append(Stage.at(map.pos_of(cs[j])))
						sum += map.pos_of(cs[j])
						many += 1
						j = (j + 1) % 4
						if many == 3: break
					var cut: Array = _cut[_edge(x, y, k)]
					var at: PackedVector2Array = _lines[cut[0]].at
					for q in range(cut[2], cut[1] - 1, -1): pts.append(Stage.at(at[q % at.size()]))
					var rims := PackedFloat32Array()
					rims.resize(pts.size())
					_fan("floor", pts, rims, sum / many, 0.0)
