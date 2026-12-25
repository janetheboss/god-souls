class_name TexLayer
extends Node2D
## Draws one texture over a rect (tiled or stretched), optionally additive and pulsing. Used for glow and vignette.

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
