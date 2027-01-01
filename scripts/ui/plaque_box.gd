class_name PlaqueBox
extends StyleBox
## A button: enamel in a bevelled rim of metal with its corners cut, drawn, so that it is sharp at any size. Light falls on it from above. gems: a stone at each end, if it
## is wide enough for them. leaf: the top of a page's leaf, open towards the page below. A fill one can see through lies over the button as it is, with its rim: that is how the focus looks.

var top := Color(0.4, 0.05, 0.045)
var low := Color(0.15, 0.014, 0.02)
var hue := Color(0.72, 0.54, 0.28)            ## of its metal
var glow := Color(0, 0, 0, 0)                 ## round it
var cut := 9.0
var wide := 2.0                               ## of the rim
var gems := false
var leaf := false

func _shape(r: Rect2, c: float) -> PackedVector2Array:
	c = minf(c, minf(r.size.x, r.size.y) * 0.45)
	var a := r.position
	var b := r.end
	if leaf: return PackedVector2Array([Vector2(a.x, b.y), Vector2(a.x, a.y + c), Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), b])
	return PackedVector2Array([Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), Vector2(b.x, b.y - c), Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c), Vector2(a.x, a.y + c)])

## Filled from one colour above to another below.
func _fill(on: RID, r: Rect2, c: float, up: Color, down: Color) -> void:
	var p := _shape(r, c)
	var cols := PackedColorArray()
	for q in p: cols.append(up.lerp(down, clampf((q.y - r.position.y) / maxf(r.size.y, 1.0), 0.0, 1.0)))
	RenderingServer.canvas_item_add_polygon(on, p, cols)

func _line(on: RID, r: Rect2, c: float, col: Color, w: float) -> void:
	var p := _shape(r, c)
	if not leaf: p.append(p[0])
	RenderingServer.canvas_item_add_polyline(on, p, PackedColorArray([col]), w, true)

func _draw(on: RID, r: Rect2) -> void:
	if glow.a > 0.0: RenderingServer.canvas_item_add_texture_rect(on, r.grow_individual(r.size.x * 0.07 + 10.0, r.size.y * 0.55, r.size.x * 0.07 + 10.0, r.size.y * 0.55), WeaponArt.glow().get_rid(), false, glow)
	if top.a < 1.0:
		_fill(on, r.grow(-1.0 - wide), cut - 1.5, top, low)
		_line(on, r.grow(-1.0), cut, hue, wide)
		return
	if not leaf: _fill(on, Rect2(r.position + Vector2(0, 2.0), r.size), cut, Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.55))
	_fill(on, r, cut, Color(0.03, 0.018, 0.015), Color(0.012, 0.008, 0.008))
	_fill(on, r.grow(-1.0), cut - 0.5, hue.lightened(0.38), hue.darkened(0.5))
	var i := r.grow(-1.0 - wide)
	if leaf: i.size.y += 1.0 + wide
	_fill(on, i, cut - 1.5, Color(0.02, 0.01, 0.01), Color(0.02, 0.01, 0.01))
	i = i.grow(-1.0)
	if leaf: i.size.y += 1.0
	_fill(on, i, cut - 2.0, top, low)
	_sheen(on, i)
	if i.size.y > 24.0 and not leaf: _line(on, i.grow(-3.0), cut - 3.5, Color(hue.lightened(0.15), 0.3), 1.0)
	if not gems or r.size.x < r.size.y * 3.0: return
	for x: float in [r.position.x + 1.0, r.end.x - 1.0]:
		var c := Vector2(x, r.get_center().y)
		for q in [[8.5, Color(0.03, 0.015, 0.012)], [7.0, hue.lightened(0.25)], [4.6, Color(0.05, 0.01, 0.01)], [3.8, top.lightened(0.28)]]:
			var s: float = q[0]
			RenderingServer.canvas_item_add_polygon(on, PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)]), PackedColorArray([(q[1] as Color).lightened(0.2), q[1], (q[1] as Color).darkened(0.35), q[1]]))

## What lies on the enamel's upper half.
func _sheen(on: RID, i: Rect2) -> void:
	var c := maxf(cut - 2.0, 0.0)
	var a := i.position
	var h := i.size.y * 0.46
	RenderingServer.canvas_item_add_polygon(on, PackedVector2Array([Vector2(a.x + c, a.y), Vector2(i.end.x - c, a.y), Vector2(i.end.x, a.y + minf(c, h)), Vector2(i.end.x, a.y + h), Vector2(a.x, a.y + h), Vector2(a.x, a.y + minf(c, h))]),
		PackedColorArray([Color(1, 0.88, 0.75, 0.13), Color(1, 0.88, 0.75, 0.13), Color(1, 0.88, 0.75, 0.1), Color(1, 0.88, 0.75, 0.025), Color(1, 0.88, 0.75, 0.025), Color(1, 0.88, 0.75, 0.1)]))
