class_name SocketBox
extends StyleBox
## A thin bevelled rim round something small: an item, a spell, the words of a button. Light falls on it from the upper left.

var hue := Color(0.5, 0.4, 0.26)                 ## of its metal
var top := Color(0.13, 0.1, 0.095)               ## what lies in it
var low := Color(0.06, 0.047, 0.05)
var wide := 2.0
var glow := Color(0, 0, 0, 0)                     ## light along the rim, from within
var studs := false                                ## a gold stud at each corner: chosen, or worn

func _draw(on: RID, r: Rect2) -> void:
	var quad := func(a: Vector2, b: Vector2, c: Vector2, d: Vector2, one: Color, two: Color) -> void: RenderingServer.canvas_item_add_polygon(on, PackedVector2Array([a, b, c, d]), PackedColorArray([one, one, two, two]))
	RenderingServer.canvas_item_add_rect(on, r, Color(0.012, 0.009, 0.011, minf(1.0, top.a * 1.4)))
	var o := r.grow(-1.0)
	var i := o.grow(-wide)
	var tr := Vector2(o.end.x, o.position.y)
	var bl := Vector2(o.position.x, o.end.y)
	var itr := Vector2(i.end.x, i.position.y)
	var ibl := Vector2(i.position.x, i.end.y)
	var light := hue.lightened(0.28)
	var shade := hue.darkened(0.5)
	quad.call(o.position, tr, itr, i.position, light, hue)
	quad.call(o.position, bl, ibl, i.position, light, hue)
	quad.call(tr, o.end, i.end, itr, hue, shade)
	quad.call(bl, o.end, i.end, ibl, hue.darkened(0.25), shade)
	quad.call(i.position, itr, i.end, ibl, top, low)
	if glow.a > 0.0:
		var g := minf(12.0, minf(i.size.x, i.size.y) * 0.45)
		var none := Color(glow, 0.0)
		quad.call(i.position, itr, itr + Vector2(-g, g), i.position + Vector2(g, g), glow, none)
		quad.call(i.position, ibl, ibl + Vector2(g, -g), i.position + Vector2(g, g), glow, none)
		quad.call(itr, i.end, i.end - Vector2(g, g), itr + Vector2(-g, g), glow, none)
		quad.call(ibl, i.end, i.end - Vector2(g, g), ibl + Vector2(g, -g), glow, none)
	if not studs: return
	for c in [o.position, tr, o.end, bl]:
		for q in [[5.0, Color(0.05, 0.03, 0.02)], [3.6, UiTheme.GOLD]]:
			var s: float = q[0]
			quad.call(c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0), q[1], (q[1] as Color).darkened(0.35))
