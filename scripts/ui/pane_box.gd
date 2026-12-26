class_name PaneBox
extends StyleBox
## A calm dark field for what is read: near black, a thin line of bronze round it, gold at its corners. With a painting behind it, that sinks into the dark
## towards its foot, where the words stand.

var art: Texture2D
var line := Color(0.34, 0.26, 0.16)
var top := Color(0.082, 0.064, 0.062, 0.97)
var low := Color(0.036, 0.029, 0.033, 0.98)
var sink := 0.5              ## how far down the painting is still seen, 0-1
var zoom := 1.0              ## how near one stands to it
var high := 0.0              ## 0: its upper edge is kept, 1: its lower one
var bright := 0.9            ## and how well
var corner := 13.0           ## how long the gold at its corners is, 0: none

func _draw(on: RID, r: Rect2) -> void:
	var q := func(a: Rect2, up: Color, down: Color) -> void: RenderingServer.canvas_item_add_polygon(on, PackedVector2Array([a.position, Vector2(a.end.x, a.position.y), a.end, Vector2(a.position.x, a.end.y)]), PackedColorArray([up, up, down, down]))
	RenderingServer.canvas_item_add_rect(on, r, Color(0.01, 0.008, 0.01))
	var i := r.grow(-1.0)
	q.call(i, top, low)
	if art != null:
		var s := art.get_size()
		var part := i.size / (maxf(i.size.x / s.x, i.size.y / s.y) * zoom)
		RenderingServer.canvas_item_add_texture_rect_region(on, i, art.get_rid(), Rect2((s - part) * Vector2(0.5, high), part), Color(bright, bright, bright))
		var from := 0.0
		for z in [[0.62 * sink, 0.0, 0.0], [sink, 0.0, 0.86], [1.0, 0.86, 0.96]]:
			q.call(Rect2(i.position + Vector2(0, i.size.y * from), Vector2(i.size.x, i.size.y * ((z[0] as float) - from))), Color(low, z[1]), Color(low, z[2]))
			from = z[0]
	else:
		q.call(Rect2(i.position, Vector2(i.size.x, 14.0)), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.0))      # it lies a little deeper than the page
	RenderingServer.canvas_item_add_polyline(on, PackedVector2Array([i.position + Vector2(0.5, 0.5), Vector2(i.end.x - 0.5, i.position.y + 0.5), i.end - Vector2(0.5, 0.5), Vector2(i.position.x + 0.5, i.end.y - 0.5), i.position + Vector2(0.5, 0.0)]), PackedColorArray([line]), 1.0)
	if corner <= 0.0: return
	var gold := line.lerp(UiTheme.GOLD, 0.75)
	for x in 2: for y in 2:
		var c := Vector2(i.position.x + 0.5 if x == 0 else i.end.x - 0.5, i.position.y + 0.5 if y == 0 else i.end.y - 0.5)
		RenderingServer.canvas_item_add_line(on, c, c + Vector2(corner if x == 0 else -corner, 0), gold, 1.6)
		RenderingServer.canvas_item_add_line(on, c, c + Vector2(0, corner if y == 0 else -corner), gold, 1.6)
