class_name SkillTree
extends HBoxContainer
## One weapon's skill tree (GemData): the trunk across the top, six branches hanging from it. Every node is a button, so mouse, keys
## and gamepad all walk it; pressing one learns it, raises its rank, or puts a learned rune in use. The panel beside it says what
## the node gives now, what the next rank gives, and its price. The pictures are painted (tools/comfy/gen_tree_icons.py) and still.

const VIEW := Vector2(760, 548)
const SIZE: Dictionary = {"heart": 58.0, "small": 42.0, "skill": 62.0, "rune": 38.0, "notable": 62.0, "great": 58.0}
const GOLD := Color(0.95, 0.76, 0.36)

var save: Dictionary
var weapon: String
var changed: Callable            ## after a purchase
var _view: Control
var _side: VBoxContainer
var _on: String = "c"

func setup(save_data: Dictionary, weapon_id: String, on_change: Callable) -> void:
	save = save_data
	weapon = weapon_id
	changed = on_change
	add_theme_constant_override("separation", 14)
	_view = Control.new()
	_view.custom_minimum_size = VIEW
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_view.draw.connect(_draw_tree)
	add_child(_view)
	_side = VBoxContainer.new()
	_side.custom_minimum_size = Vector2(300, 0)
	_side.add_theme_constant_override("separation", 6)
	add_child(_side)
	var tree := GemData.web(weapon)
	for id in tree:
		var s: float = SIZE[tree[id].kind]
		var b := Button.new()
		b.name = id as String
		b.flat = true
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.size = Vector2(s, s)
		b.position = _at(id as String) - b.size * 0.5
		b.focus_entered.connect(func() -> void: _look(id as String))
		b.mouse_entered.connect(b.grab_focus)
		b.pressed.connect(func() -> void: _press(id as String))
		_view.add_child(b)
	(_view.get_node("c") as Button).grab_focus.call_deferred()
	_look("c")

func _mine() -> Dictionary:
	return (save.gems as Dictionary).get(weapon, {}) as Dictionary

func _at(id: String) -> Vector2:
	return VIEW * (GemData.web(weapon)[id].pos as Vector2)

func icon_of(id: String) -> Texture2D:
	var n: String = GemData.web(weapon)[id].icon
	return WeaponArt.pick(weapon) if n == "weapon" else WeaponArt._load("res://art/icons/%s.png" % n)

func _press(id: String) -> void:
	var kind: String = GemData.web(weapon)[id].kind
	if kind == "rune" and _mine().has(id):   # learned already: use it
		GemData.pick(save, weapon, id)
	elif not GemData.buy(save, weapon, id):
		return
	SaveService.save_data(save)
	Sfx.play("special_sword")
	_look(id)
	changed.call()

func _in_use(id: String) -> bool:
	return id.begins_with("u") and SkillsData.rune_of(int(id.substr(1, 1)), _mine()) == int(id.substr(3, 1)) and _mine().has(id)

func _look(id: String) -> void:
	_on = id
	_view.queue_redraw()
	for c in _side.get_children():
		c.queue_free()
	var g: Dictionary = GemData.web(weapon)[id]
	var kind: String = g.kind
	var rank := int(_mine().get(id, 0))
	var most := GemData.most(weapon, id)
	var open := GemData.can_set(weapon, _mine(), id)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_side.add_child(head)
	var ic := TextureRect.new()
	ic.texture = icon_of(id)
	ic.custom_minimum_size = Vector2(76, 76)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(ic)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	_text(g.name as String, (g.color as Color).lightened(0.35), 22, names)
	var i := int(id.substr(1, 1)) if id != "c" else -1
	var sk: Dictionary = SkillsData.of(weapon)[i] if kind in ["skill", "rune"] else {}
	_text({"heart": "The heart of the tree", "small": "Passive", "skill": "Ability on %s" % ("QWER"[i] if kind == "skill" else ""), "rune": "Rune of %s" % sk.get("name", ""), "notable": "Passive", "great": "Great power"}[kind] + ("" if kind == "rune" else "   rank %d of %d" % [rank, most]), Color(0.72, 0.66, 0.58), 15, names)
	if kind == "skill":
		_text(sk.text as String, UiTheme.INK, 16)
		_text("%s   %d Power   %s s cooldown" % [(sk.get("el", "") as String).capitalize(), int(sk.cost), GemData.num(sk.cd as float)], Color(0.7, 0.8, 1.0), 14)
		if rank > 0:
			_text("Now: +%s%% damage" % GemData.num(rank * SkillsData.MASTERY * 100.0), Screens.STAT_BLUE, 17)
		if rank < most:
			_text("%s+%s%% damage" % ["Next rank: " if rank > 0 else "", GemData.num((rank + 1) * SkillsData.MASTERY * 100.0)], Color(0.65, 0.9, 0.65) if open else Color(0.6, 0.56, 0.5), 17)
		_text("The ability is yours from the start. Its runes hang below: learn as many as you like, use one at a time.", Color(0.66, 0.62, 0.56), 14)
	elif kind == "rune":
		var say: String = (sk.runes as Array)[int(id.substr(3, 1))].say
		_text(say.left(1).to_upper() + say.substr(1) + ".", UiTheme.INK, 17)
		if rank > 0:
			_text("In use" if _in_use(id) else "Learned. Click to use this one.", GOLD if _in_use(id) else Color(0.65, 0.9, 0.65), 17)
	else:
		if rank > 0:
			_text("Now: " + RelicsData.describe(_times(g.mods as Dictionary, rank)), Screens.STAT_BLUE, 17)
		if rank < most:
			_text(("Next rank: " if rank > 0 else "") + RelicsData.describe(_times(g.mods as Dictionary, rank + 1)), Color(0.65, 0.9, 0.65) if open else Color(0.6, 0.56, 0.5), 17)
	if rank < most:
		var price := GemData.cost(weapon, id, rank)
		if not open:
			_text("Learn what it hangs from first.", Color(0.95, 0.5, 0.4), 15)
		else:
			_text("%s for %d shards" % ["Learn" if rank == 0 else "Raise", price], GOLD if (save.shards as int) >= price else Color(0.95, 0.5, 0.4), 18)
	elif kind != "rune":
		_text("Mastered", GOLD, 17)
	_text(" ", Color.WHITE, 6)
	var tot := GemData.mods_for(_mine(), weapon)
	if not tot.is_empty():
		_text("The whole tree gives", GOLD, 16)
		_text(RelicsData.describe(tot), Color(0.8, 0.77, 0.7), 13)

static func _times(m: Dictionary, n: int) -> Dictionary:
	var out: Dictionary = {}
	for k in m:
		out[k] = (m[k] as float) * n
	return out

func _text(s: String, c: Color, size: int, to: Control = null) -> void:
	var l := Label.new()
	l.text = s
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	(to if to != null else _side as Control).add_child(l)

func _draw_tree() -> void:
	var tree := GemData.web(weapon)
	var mine := _mine()
	_view.draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.028, 0.022, 0.026, 0.96))
	var pk := WeaponArt.pick(weapon)   # the weapon itself, faint, behind its tree
	if pk != null:
		var z := pk.get_size() * minf(VIEW.x * 0.8 / pk.get_width(), VIEW.y * 0.8 / pk.get_height())
		_view.draw_texture_rect(pk, Rect2((VIEW - z) * 0.5 + Vector2(0, 40), z), false, Color(1, 0.9, 0.8, 0.055))
	for i in 6:   # a tablet for each branch
		var r := Rect2(VIEW.x * i / 6.0 + 5.0, VIEW.y * 0.17, VIEW.x / 6.0 - 10.0, VIEW.y * 0.82)
		_view.draw_rect(r, Color(0.075, 0.058, 0.052, 0.9))
		_view.draw_rect(r, Color(0.5, 0.38, 0.2, 0.9), false, 1.5)
		_view.draw_rect(r.grow(-3.0), Color(0.0, 0.0, 0.0, 0.5), false, 1.0)
	for id in tree:
		for l in tree[id].links as Array:
			_link(_at(l as String), _at(id as String), mine.has(id) and mine.has(l), mine.has(l))
	for id in tree:
		_draw_node(tree[id] as Dictionary, mine)
	for i in 6:
		_view.draw_string(_view.get_theme_default_font(), Vector2(VIEW.x * i / 6.0 + 12.0, VIEW.y * 0.17 + 38.0), ["Q", "W", "E", "R", "D", "»"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, GOLD)

## A groove from a node to what hangs from it: down, across, down.
func _link(a: Vector2, b: Vector2, lit: bool, near: bool) -> void:
	var pts := PackedVector2Array([a, b])
	if absf(a.x - b.x) > 2.0 and absf(a.y - b.y) > 2.0:
		var y := lerpf(a.y, b.y, 0.5)
		pts = PackedVector2Array([a, Vector2(a.x, y), Vector2(b.x, y), b])
	_view.draw_polyline(pts, Color(0, 0, 0, 0.9), 6.0)
	_view.draw_polyline(pts, GOLD if lit else (Color(0.5, 0.39, 0.23) if near else Color(0.22, 0.19, 0.17)), 2.5 if lit else 2.0)

func _draw_node(g: Dictionary, mine: Dictionary) -> void:
	var id: String = g.id
	var kind: String = g.kind
	var p := _at(id)
	var r := (SIZE[kind] as float) * 0.5
	var rank := int(mine.get(id, 0))
	var open := GemData.can_set(weapon, mine, id)
	var used := kind != "rune" or _in_use(id)
	var light := 1.0 if rank > 0 and used else (0.86 if rank > 0 or kind == "skill" else (0.74 if open else 0.52))
	var rim := GOLD if rank > 0 and used else (Color(0.62, 0.49, 0.29) if open or rank > 0 else Color(0.4, 0.33, 0.25))
	var tex := icon_of(id)
	var pic := Color(light, light, light)
	if kind in ["rune", "heart", "great"]:   # round, eight-sided
		var n := 40 if kind != "great" else 8
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		for i in n:
			var d := Vector2.from_angle(TAU * (i + 0.5) / n)
			pts.append(p + d * r)
			uv.append(Vector2(0.5, 0.5) + d * 0.5)
		_view.draw_circle(p + Vector2(2, 3), r + 4.0, Color(0, 0, 0, 0.6))
		_view.draw_colored_polygon(pts, Color(0.05, 0.04, 0.045))
		if tex != null:
			if kind == "heart":
				var z := tex.get_size() * (r * 1.5 / maxf(tex.get_width(), tex.get_height()))
				_view.draw_texture_rect(tex, Rect2(p - z * 0.5, z), false, pic)
			else:
				_view.draw_polygon(pts, PackedColorArray([pic]), uv, tex)
		pts.append(pts[0])
		_view.draw_polyline(pts, Color(0, 0, 0, 0.9), 6.0, true)
		_view.draw_polyline(pts, rim, 3.0, true)
	else:   # square, bevelled
		var q := Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0)
		_view.draw_rect(q.grow(4.0), Color(0, 0, 0, 0.75))
		if tex != null:
			_view.draw_texture_rect(tex, q, false, pic)
		var edge := UiTheme._art("rim")
		if edge != null: _view.draw_texture_rect(edge, q.grow(r * 0.26), false, rim.lightened(0.35) if rank > 0 or kind == "skill" else Color(0.72, 0.68, 0.66))
	var foot := func() -> void:   # its rank on a plate at the foot; a rune's number
		var f := _view.get_theme_default_font()
		var most := GemData.most(weapon, id)
		var t: String = "%d/%d" % [rank, most] if kind != "rune" else ["I", "II", "III"][int(id.substr(3, 1))]
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 8.0
		var plate := Rect2(p.x - w * 0.5, p.y + r - 6.0, w, 15.0)
		_view.draw_rect(plate, Color(0.03, 0.025, 0.03, 0.95))
		_view.draw_rect(plate, rim, false, 1.0)
		_view.draw_string(f, plate.position + Vector2(4, 12), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD if rank >= most else (Color(0.9, 0.86, 0.78) if rank > 0 else Color(0.55, 0.5, 0.46)))
	foot.call()
	if id == _on:       # a light behind the one he looks at
		_view.draw_texture_rect(WeaponArt.glow(), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0).grow(r * 0.9), false, Color(1.0, 0.6, 0.2, 0.5))
