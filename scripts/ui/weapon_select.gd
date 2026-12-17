class_name WeaponSelect
extends VBoxContainer
## Weapon Altar: left/right arrows (or A/D, arrow keys) cycle the eight weapons. Shows the weapon art and a short description; all are unlocked.

var save: Dictionary = {}
var on_done: Callable
var idx: int = 0
var _view: Control
var _name: Label
var _fam: Label
var _blurb: Label
var _action: Button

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
	_view.custom_minimum_size = Vector2(660, 300)
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.draw.connect(_draw_view)
	row.add_child(_view)
	row.add_child(_arrow("▶", 1))
	_blurb = Label.new()
	_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_blurb)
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
	var d := WeaponsData.get_def(_id())
	_name.text = (d.forms as Array)[0] as String
	_fam.text = str(d.family)
	_blurb.text = d.blurb as String
	var cur: bool = save.selected_weapon == _id()
	_action.text = "Equipped" if cur else "Equip"
	_action.disabled = cur
	if _view != null:
		_view.queue_redraw()   # the picker image must follow the selection

func _on_action() -> void:
	save.selected_weapon = _id()
	SaveService.save_data(save)
	_refresh()

func _draw_view() -> void:
	var S := _view.size
	var col: Color = WeaponsData.get_def(_id()).color
	_view.draw_rect(Rect2(Vector2.ZERO, S), Color(0.03, 0.02, 0.04, 0.92))
	_view.draw_rect(Rect2(Vector2.ZERO, S), Color(0.4, 0.3, 0.2), false, 2.0)
	# left: the weapon itself, large, on a soft glow in its colour
	var c := Vector2(S.x * 0.24, S.y * 0.5)
	for i in 6:
		_view.draw_circle(c, 120.0 - i * 18.0, Color(col.r, col.g, col.b, 0.045))
	var pk := WeaponArt.pick(_id())
	if pk != null:
		var box := Vector2(S.x * 0.4 - 20.0, S.y - 40.0)
		var sz := pk.get_size() * minf(box.x / pk.get_width(), box.y / pk.get_height())
		_view.draw_texture_rect(pk, Rect2(c - sz * 0.5, sz), false)
	# right: the hero swinging it (strike frame of the base form)
	var sh := WeaponArt.sheet(_id())
	if sh != null:
		var r := WeaponArt.frame_rect(_id(), 0, 2)
		var box2 := Vector2(S.x * 0.56 - 20.0, S.y - 40.0)
		var sz2 := r.size * minf(box2.x / r.size.x, box2.y / r.size.y)
		_view.draw_texture_rect_region(sh, Rect2(Vector2(S.x * 0.44, S.y * 0.5 - sz2.y * 0.5), sz2), r)
