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
	for i in 2:
		var y := r.position.y if i == 0 else r.end.y - c
		var x := r.position.x if i == 0 else r.end.x - c
		if long.x > 1.0:
			var n := maxi(roundi(long.x / (mid.x * k)), 1)
			for q in n: part.call(Rect2(r.position.x + c + long.x * q / n, y, long.x / n, c), Rect2(cut, 0.0 if i == 0 else s.y - cut, mid.x, cut))
		if long.y > 1.0:
			var n := maxi(roundi(long.y / (mid.y * k)), 1)
			for q in n: part.call(Rect2(x, r.position.y + c + long.y * q / n, c, long.y / n), Rect2(0.0 if i == 0 else s.x - cut, cut, cut, mid.y))
		for j in 2:
			part.call(Rect2(r.position.x if j == 0 else r.end.x - c, y, c, c), Rect2(0.0 if j == 0 else s.x - cut, 0.0 if i == 0 else s.y - cut, cut, cut))
