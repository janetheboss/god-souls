class_name Surprises
extends Node
## What a floor may hold besides its packs: the demon at his table, a cursed chest, a crack in the wall with a hoard behind it. (The creatures with a sack: Debtor.) Dice of its
## own, so that everything else on the floor stays as it is with them or without. What has been used is told by name in `used`, and is not there when he comes back
## (RunState.used). In a keystone rift only the demon comes. When the guardian rises all of it is gone.

const CHEST := 0.3             ## that there is a cursed chest on a floor of a normal rift
const HOARD := 0.3             ## and a hidden room (where the rock has space for one)
const GOLD := Color(1.0, 0.72, 0.28)
const RED := Color(1.0, 0.2, 0.12)

var room: Room
var _of: Dictionary = {}       ## what it is -> [the thing one can use, its nodes]
var inside: bool = false       ## he is in it

func _init(r: Room) -> void: room = r

func _ready() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = (room.def.get("seed", 1) as int) + 177
	var normal: bool = (room.def.get("level", 0) as int) == 0
	var used: Array = room.def.get("used", [])
	var chest := dice.randf() < CHEST
	var at := room.map.spots(dice, 9.0, 14).map(room.map.pos_of).filter(func(p: Vector2) -> bool: return p.distance_to(room.entry) > 480.0 and p.distance_to(room.portal) > 300.0 and p.distance_to(room.shrine_at) > 260.0 \
		and not room.hazards.any(func(h: Dictionary) -> bool: return (h.rect as Rect2).grow(90.0).has_point(p)))
	if room.def.get("demon", false) and not used.has("demon") and not at.is_empty(): _demon(at.pop_front())
	if normal and chest and not used.has("curse") and not at.is_empty(): _chest(at.pop_at(at.size() / 2))
	if not normal or not room.map.secret.has_area() or used.has("hoard"): return
	for c in room.map.cracks:
		var p := room.map.pos_of(c)
		if room.things.any(func(t: Dictionary) -> bool: return (t.pos as Vector2).distance_to(p) < 230.0) or p.distance_to(room.portal) < 260.0: continue
		room.map.crack = c
		return _crack()

## Something one can use: it is gone once it is used, unless what it does gives it back.
func _offer(what: String, p: Vector2, label: String, act: Callable, light: Color, nodes: Array, body: Dictionary = {}) -> void:
	nodes.append(TexLayer.light(room, p, 230.0, light, 0.4 if Fx.solid(room) != null else 0.7, 0.2))
	var t := {"pos": p, "label": label, "act": act, "what": what}.merged(body)
	room.things.append(t)
	_of[what] = [t, nodes]

## It is used, or the guardian comes.
func spend(what: String) -> void:
	if not _of.has(what): return
	room.things.erase(_of[what][0])
	for n in _of[what][1]: if is_instance_valid(n): n.queue_free()
	_of.erase(what)

func again(what: String) -> void: if _of.has(what) and not room.things.has(_of[what][0]): room.things.append(_of[what][0])

func has(what: String) -> bool: return _of.has(what)

func clear() -> void:
	if inside: _step(false)
	for what in _of.keys():
		if what == "demon": Fx.burst(room, _of[what][0].pos as Vector2, RED, 24, 110.0)
		spend(what)

func _model(id: String, p: Vector2, tall: float) -> Array:
	if Fx.solid(room) == null: return []
	var n := Spells.now.statue(id, Spells.high(tall))
	n.position = Stage.at(p)
	room.stage.add_child(n)
	return [n]

# --- the demon -----------------------------------------------------------------------------------------------------
const TALL := 158.0
func _demon(p: Vector2) -> void:
	var n := Node2D.new()
	n.position = p + Vector2(0, -34)
	room.add_child(n)
	Puppets.expect(["brass_magistrate"])
	n.draw.connect(func() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		n.draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.28))
		for i in 3: n.draw_circle(Vector2.ZERO, 34.0 * (0.9 + i * 0.16), Color(0, 0, 0, 0.2))
		n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var to := room.player.global_position - n.position
		if Puppets.has("brass_magistrate"): Puppets.show_on(n, n, "brass_magistrate", "Idle", t, to if to.length() < 420.0 else Vector2(0, 1), TALL, Vector2.ZERO, t, Color(1.12, 1.02, 0.95)))
	if DisplayServer.get_name() != "headless": get_tree().process_frame.connect(n.queue_redraw)
	_offer("demon", p + Vector2(0, 92), "The Demon's Wager", func() -> void: if room.demon_asked.is_valid(): room.demon_asked.call(), RED, [n] + _model("wager", p + Vector2(0, 46), 72.0),
		{"round": Rect2(p + Vector2(-38, -52), Vector2(76, 112)), "box": Rect2(p + Vector2(-62, -34 - TALL), Vector2(124, TALL + 112))})      # he and his table: used from every side, and a click on either means him

# --- the cursed chest ------------------------------------------------------------------------------------------------
func _chest(p: Vector2) -> void:
	var n := Node2D.new()
	n.position = p
	room.add_child(n)
	var solid := Fx.solid(room) != null
	n.draw.connect(func() -> void:
		if not solid: n.draw_rect(Rect2(-26, -34, 52, 34), Color(0.4, 0.1, 0.08))
		var t := Time.get_ticks_msec() / 1000.0
		n.draw_set_transform(Vector2(0, 4), 0.0, Vector2(1.0, 0.45))
		for i in 2: n.draw_arc(Vector2.ZERO, 58.0 + 9.0 * i + 3.0 * sin(t * 2.2 + i), 0.0, TAU, 48, Color(RED, 0.5 - 0.18 * i), 3.0)
		n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE))
	if DisplayServer.get_name() != "headless": get_tree().process_frame.connect(n.queue_redraw)
	_offer("curse", p + Vector2(0, 26), "A cursed chest: slay all who guard it, in time", func() -> void: if room.curse_asked.is_valid(): room.curse_asked.call(), RED, [n] + _model("chest", p, 66.0),
		{"round": Rect2(p + Vector2(-40, -18), Vector2(80, 40)), "box": Rect2(p + Vector2(-48, -70), Vector2(96, 96))})

# --- the hidden room -------------------------------------------------------------------------------------------------
func _crack() -> void:
	var c := room.map.pos_of(room.map.crack)
	var n := Node2D.new()
	n.position = c + Vector2(0, -30)
	room.add_child(n)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	n.material = add
	n.draw.connect(func() -> void:      # light through a split in the rock, and on the floor before it
		var k := 0.8 + 0.2 * sin(Time.get_ticks_msec() / 420.0)
		var line := [Vector2(3, 2), Vector2(-8, -20), Vector2(4, -40), Vector2(-7, -62), Vector2(5, -84), Vector2(-1, -104)]
		for q in [[16.0, 0.16], [9.0, 0.3], [4.5, 0.9]]:      # broad in the middle, a point at both ends
			var left := PackedVector2Array()
			var right := PackedVector2Array()
			for i in line.size():
				var wide: float = (q[0] as float) * sin(PI * (i + 0.35) / (line.size() - 0.3))
				left.append(line[i] - Vector2(wide, 0))
				right.append(line[i] + Vector2(wide, 0))
			right.reverse()
			n.draw_colored_polygon(left + right, Color(1.0, 0.78, 0.4) * ((q[1] as float) * k))
		n.draw_colored_polygon(PackedVector2Array([Vector2(-6, 0), Vector2(8, 0), Vector2(46, 74), Vector2(-40, 74)]), Color(1.0, 0.75, 0.35) * 0.2 * k))
	if DisplayServer.get_name() != "headless": get_tree().process_frame.connect(n.queue_redraw)
	_offer("hoard", c, "A crack in the wall, and light behind it", func() -> void:
		_step(true)
		again("hoard"), GOLD, [n])
	var r := room.map.world_rect(room.map.secret)
	var chest := _model("chest", r.get_center() + Vector2(0, -40), 74.0)
	var light := TexLayer.light(room, r.get_center(), 300.0, GOLD, 0.4, 0.2)
	light.z_index = -5
	(_of.hoard[1] as Array).append_array(chest)
	var hoard := {"pos": r.get_center() + Vector2(0, -14), "label": "A forgotten hoard", "what": "hoard"}
	hoard["act"] = func() -> void:
		if room.hoard_opened.is_valid(): room.hoard_opened.call(hoard.pos)
	room.things.append(hoard)
	room.things.append({"pos": Vector2(r.position.x + 40.0, r.end.y - 30.0), "label": "Back through the crack", "act": func() -> void: _step(false), "stays": true, "what": "hoard"})

## In, or out again; those at his side come after him.
func _step(within: bool) -> void:
	inside = within
	var r := room.map.world_rect(room.map.secret)
	var to := Vector2(r.end.x - 60.0, r.end.y - 40.0) if within else room.map.pos_of(room.map.crack) + Vector2(0, 30)
	Fx.burst(room, room.player.global_position, Color(0.5, 0.45, 0.4), 12, 60.0)
	room.place(room.player, to)
	for a in room.player.helpers.allies: if is_instance_valid(a):
		a.global_position = room.beside(to, 1)
		Stage.jumped(a)
	room.player.health.grace(0.6)
	Sfx.play("hazard")
	room.look(within)
