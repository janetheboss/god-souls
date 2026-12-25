class_name PlaqueBox
extends StyleBox
## A button: an enamelled plaque between two pointed ends of gold; the piece between them grows with it. A short one is a plain gold rim.

var tex: Texture2D           ## the left end; the right one is its mirror. Its last column runs on between them
var small: Texture2D         ## a square rim for buttons not much wider than high
var tint := Color.WHITE
var glow := Color(0, 0, 0, 0)

func _draw(on: RID, r: Rect2) -> void:
	if glow.a > 0.0: RenderingServer.canvas_item_add_texture_rect(on, r.grow_individual(r.size.x * 0.06, r.size.y * 0.5, r.size.x * 0.06, r.size.y * 0.5), WeaponArt.glow().get_rid(), false, glow)
	if r.size.x < r.size.y * 3.4:
		RenderingServer.canvas_item_add_rect(on, r.grow(-3.0), Color(0.24, 0.03, 0.035) * tint)
		if small != null: RenderingServer.canvas_item_add_texture_rect(on, r, small.get_rid(), false, tint)
		return
	var s := tex.get_size()
	var b := r.grow_individual(0.0, r.size.y * 0.16, 0.0, r.size.y * 0.16)        # its thorns stand out over the edge
	var w := minf(s.x * b.size.y / s.y, b.size.x * 0.5)
	RenderingServer.canvas_item_add_texture_rect_region(on, Rect2(b.position.x + w - 0.5, b.position.y, b.size.x - w * 2.0 + 1.0, b.size.y), tex.get_rid(), Rect2(s.x - 2.0, 0, 1.0, s.y), tint)
	RenderingServer.canvas_item_add_texture_rect_region(on, Rect2(b.position, Vector2(w, b.size.y)), tex.get_rid(), Rect2(Vector2.ZERO, s), tint)
	RenderingServer.canvas_item_add_texture_rect_region(on, Rect2(b.end.x - w, b.position.y, -w, b.size.y), tex.get_rid(), Rect2(Vector2.ZERO, s), tint)
