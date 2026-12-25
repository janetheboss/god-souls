class_name Loot
extends Node2D
## An item on the ground under a pillar of light in its colour: orange for a legendary, green for a set, gold for an ancient one, red for a
## primal. A click looks at it (Room.things). Plain things only gleam, and he picks them up as he passes.

var id: String
var great: bool = false
var item: Dictionary              ## this copy (ItemData)
var _t: float = 0.0
var _from: Vector2
var _fall: float = 0.0
var _solid: bool = false        ## the item itself is there in 3D

## great: a piece his set was calling for, or a very lucky copy: the one worth stopping for.
static func drop(room: Room, relic: String, copy: Variant, from: Vector2, to: Vector2, great: bool = false) -> Loot:
	var l := Loot.new()
	l.id = relic
	l.great = great
	l.item = ItemData.of(copy, relic)
	l._from = from - to
	l.position = to
	room.add_child(l)
	var rar: String = RelicsData.get_def(relic).rarity
	var c := l._hue()
	if Fx.solid(room) != null:
		Auras.loot(l, Spells.now, c)
		l._solid = Auras.item(l, Spells.now)
	if great:   # the moment he came for
		Sfx.play("drop_great")
		Fx.ring(room, to, 260.0, c, 0.8)
		Fx.burst(room, to, c, 18, 120.0)
	else:
		Sfx.play("drop_epic" if rar in ["set", "legendary"] else "drop")
		Fx.ring(room, to, 70.0 if RelicsData.great(relic) else 34.0, c, 0.4)
	return l

func _hue() -> Color:
	return ItemData.RANK_COLOR[ItemData.rank_of(item)] if ItemData.rank_of(item) > 0 else ItemData.color(item)

func _process(delta: float) -> void:
	_t += delta
	_fall = minf(_fall + delta * 2.2, 1.0)
	queue_redraw()

func _draw() -> void:
	var c := _hue()
	var at := _from * (1.0 - _fall) + Vector2(0, -70.0 * sin(_fall * PI))
	if _fall >= 1.0 and Fx.solid(get_parent()) == null:
		var h := 260.0 if great else (140.0 if RelicsData.great(id) else 30.0)
		for i in 4:
			draw_colored_polygon(PackedVector2Array([Vector2(-11 + i * 2.5, 6), Vector2(11 - i * 2.5, 6), Vector2(5 - i, -h), Vector2(-5 + i, -h)]), Color(c.r, c.g, c.b, 0.10 + 0.03 * sin(_t * 3.0)))
		draw_set_transform(Vector2(0, 8), 0.0, Vector2(1.0, 0.4))
		draw_arc(Vector2.ZERO, 24.0 + 2.0 * sin(_t * 3.0), 0.0, TAU, 28, Color(c.r, c.g, c.b, 0.85), 2.5)
		draw_circle(Vector2.ZERO, 22.0, Color(c.r, c.g, c.b, 0.2))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var ic := WeaponArt.relic_icon(id) if not _solid else null
	if ic != null:
		draw_texture_rect(ic, Rect2(at + Vector2(-17, -26 + 2.0 * sin(_t * 2.2)), Vector2(34, 34)), false)
