class_name GemWeb
extends HBoxContainer
## One weapon's web of gems (GemData). Every socket is a button, so mouse, keys and gamepad all walk it; pressing one sets the
## gem or raises its rank. The panel beside it says what the focused gem gives now, what the next rank gives, and its price.

const VIEW := Vector2(610, 520)
const R := 246.0                 ## the web's radius on screen
const SIZE: Dictionary = {"heart": 58.0, "small": 30.0, "notable": 42.0, "great": 54.0}

var save: Dictionary
var weapon: String
var changed: Callable            ## after a purchase
var _view: Control
var _side: VBoxContainer
var _on: String = "c"
var _t: float = 0.0
var _burst: Dictionary = {}      ## gem id -> flash left

func setup(save_data: Dictionary, weapon_id: String, on_change: Callable) -> void:
	save = save_data
	weapon = weapon_id
	changed = on_change
	add_theme_constant_override("separation", 14)
	_view = Control.new()
	_view.custom_minimum_size = VIEW
	_view.draw.connect(_draw_web)
	add_child(_view)
	_side = VBoxContainer.new()
	_side.custom_minimum_size = Vector2(300, 0)
	_side.add_theme_constant_override("separation", 6)
	add_child(_side)
	var web := GemData.web(weapon)
	for id in web:
		var s: float = SIZE[web[id].kind]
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
	return VIEW * 0.5 + (GemData.web(weapon)[id].pos as Vector2) * R

func _press(id: String) -> void:
	if GemData.buy(save, weapon, id):
		_burst[id] = 0.5
		SaveService.save_data(save)
		Sfx.play("special_sword")
		_look(id)
		changed.call()

func _look(id: String) -> void:
	_on = id
	for c in _side.get_children():
		c.queue_free()
	var g: Dictionary = GemData.web(weapon)[id]
	var rank := int(_mine().get(id, 0))
	var open := GemData.can_set(weapon, _mine(), id)
	_text(g.name as String, (g.color as Color).lightened(0.25), 24)
	_text(["", "Heart of the web", "Gem", "Notable gem", "Great gem"][["", "heart", "small", "notable", "great"].find(g.kind)] + "   %d / %d" % [rank, GemData.MAX_RANK], Color(0.7, 0.65, 0.58), 15)
	var arm := int(id.substr(1, 1)) if id.begins_with("a") else 9
	if (g.kind == "notable" or g.kind == "great") and arm < SkillsData.BAR:
		var sk: Dictionary = SkillsData.of(weapon)[arm]
		var row := HBoxContainer.new()
		var ic := TextureRect.new()
		ic.texture = WeaponArt.skill_icon(sk.id as String)
		ic.custom_minimum_size = Vector2(52, 52)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		row.add_child(ic)
		var tl := Label.new()
		tl.text = "Rune of %s (%s)" % [sk.name, "QWER"[arm]] if g.kind == "notable" else "Strengthens %s (%s)" % [sk.name, "QWER"[arm]]
		tl.add_theme_color_override("font_color", (sk.col as Color).lightened(0.3))
		row.add_child(tl)
		_side.add_child(row)
		_text(("%s Then +%d%% damage a rank." % [((sk.rune.say as String).left(1).to_upper() + (sk.rune.say as String).substr(1) + "."), roundi(SkillsData.RUNE_BONUS * 100.0)]) if g.kind == "notable" else "+%d%% damage a rank." % roundi(SkillsData.GREAT_BONUS * 100.0), Color(0.75, 0.72, 0.66), 14)
	if rank > 0:
		_text("Now: " + RelicsData.describe(_times(g.mods as Dictionary, rank)), Screens.STAT_BLUE, 17)
	if rank < GemData.MAX_RANK:
		_text(("Next rank: " if rank > 0 else "") + RelicsData.describe(_times(g.mods as Dictionary, rank + 1)), Color(0.65, 0.9, 0.65) if open else Color(0.6, 0.56, 0.5), 17)
		var price := GemData.cost(weapon, id, rank)
		if not open:
			_text("Set a gem that touches it first.", Color(0.95, 0.5, 0.4), 15)
		else:
			_text("%s for %d shards" % ["Upgrade" if rank > 0 else "Set", price], UiTheme.GOLD if (save.shards as int) >= price else Color(0.95, 0.5, 0.4), 17)
	else:
		_text("Fully upgraded", UiTheme.GOLD, 17)
	_text(" ", Color.WHITE, 8)
	var tot := GemData.mods_for(_mine(), weapon)
	if not tot.is_empty():
		_text("The whole web gives", UiTheme.GOLD, 17)
		_text(RelicsData.describe(tot), Color(0.8, 0.77, 0.7), 14)

static func _times(m: Dictionary, n: int) -> Dictionary:
	var out: Dictionary = {}
	for k in m:
		out[k] = (m[k] as float) * n
	return out

func _text(s: String, c: Color, size: int) -> void:
	var l := Label.new()
	l.text = s
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	_side.add_child(l)

func _process(delta: float) -> void:
	_t += delta
	for k in _burst.keys():
		_burst[k] = (_burst[k] as float) - delta
		if (_burst[k] as float) <= 0.0:
			_burst.erase(k)
	_view.queue_redraw()

func _draw_web() -> void:
	var web := GemData.web(weapon)
	var mine := _mine()
	var mid := VIEW * 0.5
	_view.draw_circle(mid, R * 1.04, Color(0.03, 0.025, 0.035, 0.85))
	for r in [0.37, 0.74, 1.04]:
		_view.draw_arc(mid, R * (r as float), 0.0, TAU, 96, Color(0.5, 0.38, 0.2, 0.22 if r < 1.0 else 0.7), 1.5 if r < 1.0 else 3.0, true)
	for id in web:   # threads: dark where nothing is set, molten between two set gems
		for l in web[id].links as Array:
			if (l as String) < (id as String):
				var a := _at(id as String)
				var b := _at(l as String)
				var both: bool = mine.has(id) and mine.has(l)
				var one: bool = mine.has(id) or mine.has(l)
				_view.draw_line(a, b, Color(0, 0, 0, 0.8), 7.0, true)
				_view.draw_line(a, b, Color(1.0, 0.7, 0.28) if both else (Color(0.62, 0.47, 0.25) if one else Color(0.27, 0.23, 0.2)), 3.5 if both else 2.5, true)
	for id in web:
		_draw_gem(web[id] as Dictionary, int(mine.get(id, 0)), GemData.can_set(weapon, mine, id as String), id == _on)

## A cut stone in an iron socket: lit by its rank, dark until it can be reached, with a pip for each rank.
func _draw_gem(g: Dictionary, rank: int, open: bool, sel: bool) -> void:
	var p := _at(g.id as String)
	var r := (SIZE[g.kind] as float) * 0.5
	var col: Color = g.color
	var on := rank > 0
	if on:
		_view.draw_circle(p, r * 1.5, Color(col.r, col.g, col.b, 0.10 + 0.05 * sin(_t * 2.0 + p.x)))
	_view.draw_circle(p, r, Color(0.02, 0.02, 0.025))
	_view.draw_arc(p, r - 1.0, 0.0, TAU, 40, Color(0.72, 0.56, 0.3) if on else (Color(0.5, 0.42, 0.3) if open else Color(0.24, 0.22, 0.21)), 3.0, true)
	var n: int = {"small": 6, "notable": 8, "great": 8, "heart": 10}[g.kind]
	var k := 1.0 if on else (0.42 if open else 0.2)
	var q := r * 0.68
	var rim := PackedVector2Array()
	var table := PackedVector2Array()
	for i in n:
		var d := Vector2.from_angle(TAU * (i + 0.5) / n - PI * 0.5)
		if g.kind == "great":
			d.x *= 0.8 if i % 2 == 0 else 1.0
		rim.append(p + d * q)
		table.append(p + d * q * 0.52)
	for i in n:   # facets, lit from the upper left
		var j := (i + 1) % n
		var face := ((rim[i] + rim[j]) * 0.5 - p).normalized().dot(Vector2(-0.6, -0.8))
		var c := col.darkened(0.45 - 0.4 * maxf(face, 0.0)) if face < 0.35 else col.lightened(0.25 * face)
		_view.draw_colored_polygon(PackedVector2Array([rim[i], rim[j], table[j], table[i]]), Color(c.r * k, c.g * k, c.b * k))
	_view.draw_colored_polygon(table, Color(col.r * k, col.g * k, col.b * k).lightened(0.12 if on else 0.0))
	if on:
		_view.draw_line(p + Vector2(-q * 0.3, -q * 0.35), p + Vector2(q * 0.05, -q * 0.42), Color(1, 1, 1, 0.7), 1.5, true)
	if g.kind == "notable" and int((g.id as String).substr(1, 1)) < SkillsData.BAR:   # the ability whose rune it is, set in the stone
		var ic := WeaponArt.skill_icon(SkillsData.of(weapon)[int((g.id as String).substr(1, 1))].id as String)
		if ic != null:
			_view.draw_texture_rect(ic, Rect2(p - Vector2(r, r) * 0.66, Vector2(r, r) * 1.32), false, Color(1, 1, 1) if on else Color(k, k, k))
	for i in rank:
		var a := PI * 0.5 + (i - (rank - 1) * 0.5) * -0.42
		_view.draw_circle(p + Vector2.from_angle(a) * (r + 3.0), 2.6, Color(1.0, 0.88, 0.5))
	if sel:
		_view.draw_arc(p, r + 6.0 + sin(_t * 5.0), 0.0, TAU, 40, Color(1.0, 0.93, 0.7), 2.0, true)
	if _burst.has(g.id):
		var f := 1.0 - (_burst[g.id] as float) / 0.5
		_view.draw_arc(p, r + 46.0 * f, 0.0, TAU, 48, Color(col.r, col.g, col.b, 1.0 - f), 4.0, true)
