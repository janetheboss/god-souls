class_name WeaponSelect
extends VBoxContainer
## Weapon Altar: left/right arrows (or A/D, arrow keys) cycle the eight weapon families. Shows the base-design icon,
## animated attack preview, stats and the 8 forms (click one to preview it). Equip or unlock at the bottom.

var save: Dictionary = {}
var on_done: Callable
var idx: int = 0
var form: int = 0
var _t: float = 0.0
var _view: Control
var _name: Label
var _fam: Label
var _blurb: Label
var _stats: Label
var _forms: HBoxContainer
var _action: Button
var _status: Label
var _counter: Label

func setup(save_data: Dictionary, done: Callable) -> void:
	save = save_data
	on_done = done
	idx = maxi(WeaponsData.ORDER.find(save.selected_weapon as String), 0)
	custom_minimum_size = Vector2(820, 0)
	add_theme_constant_override("separation", 8)
	_name = UiTheme.title_label("", 34)
	add_child(_name)
	_fam = Label.new()
	_fam.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fam.add_theme_color_override("font_color", Color(0.75, 0.6, 0.5))
	add_child(_fam)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	row.add_child(_arrow("◀", -1))
	_view = Control.new()
	_view.custom_minimum_size = Vector2(620, 250)
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.draw.connect(_draw_view)
	row.add_child(_view)
	row.add_child(_arrow("▶", 1))
	_counter = Label.new()
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_counter)
	_blurb = Label.new()
	_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_blurb)
	_stats = Label.new()
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats.add_theme_color_override("font_color", UiTheme.GOLD)
	add_child(_stats)
	_forms = HBoxContainer.new()
	_forms.alignment = BoxContainer.ALIGNMENT_CENTER
	_forms.add_theme_constant_override("separation", 6)
	add_child(_forms)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_status)
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 12)
	add_child(bottom)
	_action = Button.new()
	_action.custom_minimum_size = Vector2(260, 46)
	_action.pressed.connect(_on_action)
	bottom.add_child(_action)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(160, 46)
	close.pressed.connect(done)
	bottom.add_child(close)
	_refresh()

func _arrow(txt: String, dir: int) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(64, 120)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 34)
	b.pressed.connect(func() -> void: _step(dir))
	return b

func _step(dir: int) -> void:
	idx = (idx + dir + WeaponsData.ORDER.size()) % WeaponsData.ORDER.size()
	form = 0
	_t = 0.0
	_refresh()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("move_left") or e.is_action_pressed("ui_left"):
		_step(-1)
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("move_right") or e.is_action_pressed("ui_right"):
		_step(1)
		get_viewport().set_input_as_handled()

func _id() -> String:
	return WeaponsData.ORDER[idx]

func _unlocked() -> bool:
	return (save.unlocked as Array).has(_id())

func _refresh() -> void:
	var id := _id()
	var d := WeaponsData.get_def(id)
	_name.text = (d.forms as Array)[form] as String
	_fam.text = "%s  -  %s" % [d.family, ["Common", "Common", "Rare", "Rare", "Epic", "Epic", "Legendary", "Legendary"][form]]
	_counter.text = "%d / %d      Shards: %d" % [idx + 1, WeaponsData.ORDER.size(), save.shards]
	_blurb.text = d.blurb as String
	var sp: Dictionary = d.special
	_stats.text = "Damage %d   Speed %.1f/s   Special: %s   Dash bonus x%.1f" % [d.damage, 1.0 / (d.cooldown as float), (sp.type as String).replace("_", " "), (d.dash as Dictionary).get("mult", 1.0)]
	for c in _forms.get_children():
		c.queue_free()
	for i in 8:
		var b := Button.new()
		b.icon = WeaponArt.icon(id, i)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(70, 70)
		b.tooltip_text = (d.forms as Array)[i] as String
		var tc := WeaponsData.TIER_COLORS[i / 2]
		b.add_theme_stylebox_override("normal", UiTheme.box(Color(0.06, 0.05, 0.07), tc.darkened(0.3 if i != form else 0.0), 3 if i == form else 1, 4))
		b.add_theme_stylebox_override("hover", UiTheme.box(Color(0.15, 0.08, 0.08), tc, 2, 4))
		b.pressed.connect(func() -> void:
			form = i
			_t = 0.0
			_refresh())
		_forms.add_child(b)
	if _unlocked():
		var cur: bool = save.selected_weapon == id
		_action.text = "Equipped" if cur else "Equip"
		_action.disabled = cur
		_status.text = "Unlocked"
		_status.add_theme_color_override("font_color", Color(0.5, 0.9, 0.5))
	else:
		var cost: int = d.unlock
		_action.text = "Unlock (%d shards)" % cost
		_action.disabled = (save.shards as int) < cost
		_status.text = "LOCKED"
		_status.add_theme_color_override("font_color", Color(0.9, 0.4, 0.3))

func _on_action() -> void:
	var id := _id()
	var d := WeaponsData.get_def(id)
	if not _unlocked():
		if (save.shards as int) < (d.unlock as int):
			return
		save.shards = (save.shards as int) - (d.unlock as int)
		(save.unlocked as Array).append(id)
	save.selected_weapon = id
	SaveService.save_data(save)
	_refresh()

func _process(delta: float) -> void:
	_t += delta
	_view.queue_redraw()

func _draw_view() -> void:
	var id := _id()
	var S := _view.size
	var tint := Color.WHITE if _unlocked() else Color(0.45, 0.45, 0.5)
	var tc := WeaponsData.TIER_COLORS[form / 2]
	_view.draw_rect(Rect2(Vector2.ZERO, S), Color(0.03, 0.02, 0.04, 0.9))
	_view.draw_rect(Rect2(Vector2.ZERO, S), tc.darkened(0.4), false, 2.0)
	_view.draw_circle(Vector2(S.x * 0.27, S.y * 0.5), 110.0 + 8.0 * sin(_t * 2.0), Color(tc.r, tc.g, tc.b, 0.06))
	var ic := WeaponArt.icon(id, form)
	if ic.atlas != null:   # base design, large
		var r := ic.region
		var k := minf(200.0 / r.size.x, 210.0 / r.size.y)
		var sz := r.size * k
		_view.draw_texture_rect(ic, Rect2(Vector2(S.x * 0.27, S.y * 0.5) - sz * 0.5 + Vector2(0, sin(_t * 1.6) * 4.0), sz), false, tint)
	# animated attack preview: idle beat then the weapon's basic chain, flipped as in-game
	var seq: Dictionary = WeaponArt.SEQ[id]
	var chain: Array = (seq.basic as Array)[0] as Array
	var tex := WeaponArt.sheet(id)
	var cell: Vector2 = WeaponArt.CELL[id]
	var cyc := 0.5 + chain.size() * 0.16 + 0.35
	var ph := fmod(_t, cyc)
	var col: int = seq.hold as int
	if ph > 0.5 and ph < 0.5 + chain.size() * 0.16:
		col = chain[int((ph - 0.5) / 0.16)] as int
	if tex != null:
		var sc := 230.0 / cell.y
		_view.draw_texture_rect_region(tex, Rect2(S.x * 0.52, S.y * 0.5 - cell.y * sc * 0.5 + 10.0, cell.x * sc, cell.y * sc), WeaponArt.frame_rect(id, form, col), tint)
