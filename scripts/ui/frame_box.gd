class_name FrameBox
extends StyleBox
## A carved frame round something of any size: corners as they are, the ornament between them repeated whole along the edges, never smeared.
## The picture is finer than it is drawn (k), so it stays crisp when the window is larger than 1280 x 720.

var tex: Texture2D
var cut := 60.0              ## corner, in the picture's px
var rim := 30.0              ## how thick the frame is, in the picture's px: the filling starts under it
var k := 0.5
var fill: Texture2D          ## laid in tiles behind the frame, or null
var under := Color.WHITE     ## the filling's tint, or its colour when there is no picture
var tint := Color.WHITE
var bars := false            ## the edges plain bars of iron between two lines of gold, one ornament in the middle of each: for a whole page, where the carving repeated all along was more than the eye wanted

func _draw(on: RID, r: Rect2) -> void:
	var inner := r.grow(-rim * k * 0.7)
	if fill != null: RenderingServer.canvas_item_add_texture_rect(on, inner, fill.get_rid(), true, under)
	else: RenderingServer.canvas_item_add_rect(on, inner, under)
	if tex == null: return
	var s := tex.get_size()
	var c := minf(cut * k, minf(r.size.x, r.size.y) * 0.5)
	var part := func(to: Rect2, from: Rect2) -> void: RenderingServer.canvas_item_add_texture_rect_region(on, to, tex.get_rid(), from, tint)
	var mid := s - Vector2(cut, cut) * 2.0
	var long := r.size - Vector2(c, c) * 2.0
	if bars:
		var t := rim * k
		var strip := func(a: float, b: float, one: Color, two: Color) -> void:      # a band round the whole, from a to b px in from the rim, lighter above and to the left
			var o := r.grow(-a)
			var n := r.grow(-b)
			for e in [[o.position, Vector2(o.end.x, o.position.y), Vector2(n.end.x, n.position.y), n.position, one], [o.position, Vector2(o.position.x, o.end.y), Vector2(n.position.x, n.end.y), n.position, one],
					[Vector2(o.end.x, o.position.y), o.end, n.end, Vector2(n.end.x, n.position.y), two], [Vector2(o.position.x, o.end.y), o.end, n.end, Vector2(n.position.x, n.end.y), two]]:
				RenderingServer.canvas_item_add_polygon(on, PackedVector2Array([e[0], e[1], e[2], e[3]]), PackedColorArray([e[4]]))
		strip.call(1.0, t, Color(0.012, 0.01, 0.012), Color(0.012, 0.01, 0.012))
		strip.call(2.0, 4.5, Color(0.62, 0.48, 0.27) * tint, Color(0.33, 0.24, 0.13) * tint)
		strip.call(5.5, t - 5.0, Color(0.13, 0.115, 0.115) * tint, Color(0.075, 0.065, 0.068) * tint)
		strip.call(t - 4.0, t - 2.0, Color(0.42, 0.32, 0.18) * tint, Color(0.6, 0.46, 0.25) * tint)
		for i in 2:
			var w := 76.0
			part.call(Rect2(r.get_center().x - w * k * 0.5, r.position.y if i == 0 else r.end.y - c, w * k, c), Rect2((s.x - w) * 0.5, 0.0 if i == 0 else s.y - cut, w, cut))
			part.call(Rect2(r.position.x if i == 0 else r.end.x - c, r.get_center().y - w * k * 0.5, c, w * k), Rect2(0.0 if i == 0 else s.x - cut, (s.y - w) * 0.5, cut, w))
	for i in 2:
		var y := r.position.y if i == 0 else r.end.y - c
		var x := r.position.x if i == 0 else r.end.x - c
		if long.x > 1.0 and not bars:
			var n := maxi(roundi(long.x / (mid.x * k)), 1)
			for q in n: part.call(Rect2(r.position.x + c + long.x * q / n, y, long.x / n, c), Rect2(cut, 0.0 if i == 0 else s.y - cut, mid.x, cut))
		if long.y > 1.0 and not bars:
			var n := maxi(roundi(long.y / (mid.y * k)), 1)
			for q in n: part.call(Rect2(x, r.position.y + c + long.y * q / n, c, long.y / n), Rect2(0.0 if i == 0 else s.x - cut, cut, cut, mid.y))
		for j in 2:
			part.call(Rect2(r.position.x if j == 0 else r.end.x - c, y, c, c), Rect2(0.0 if j == 0 else s.x - cut, 0.0 if i == 0 else s.y - cut, cut, cut))
