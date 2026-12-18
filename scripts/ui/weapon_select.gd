class_name WeaponSelect
extends VBoxContainer
## Weapon Altar: left/right arrows (or A/D, arrow keys) cycle the eight weapons. Shows the weapon art and a short description; all are unlocked.

## Attack-sheet frame shown for each weapon: the hero in a readied pose with the weapon clearly visible [attack, frame].
const POSE: Dictionary = {"sword": ["light", 3], "spear": ["light", 1], "hammer": ["basic", 0], "bow": ["light", 0], "gun": ["light", 1],
	"daggers": ["light", 0], "claws": ["light", 1]}

var save: Dictionary = {}
var on_done: Callable
var idx: int = 0
var _view: Control
var _name: Label
var _fam: Label
var _blurb: Label
var _lore: Label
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
	_lore = Label.new()
	_lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lore.add_theme_color_override("font_color", Color(0.78, 0.68, 0.55))
	add_child(_lore)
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
	_lore.text = d.lore as String
	var cur: bool = save.selected_weapon == _id()
	_action.text = "Equipped" if cur else "Equip"
	_action.disabled = cur
	if _view != null:
		_view.queue_redraw()   # the picker image must follow the selection

func _on_action() -> void:
	save.selected_weapon = _id()
	SaveService.save_data(save)
	_refresh()

## Damage / speed / reach of weapon `id`, each 0-1 relative to the best of the eight (so the bars compare families fairly).
static func stats(id: String) -> Array[float]:
	var raw := _raw_stats(id)
	var best := [0.0, 0.0, 0.0]
	for w in WeaponsData.ORDER:
		var r := _raw_stats(w)
		for i in 3:
			best[i] = maxf(best[i], r[i])
	return [raw[0] / best[0], raw[1] / best[1], raw[2] / best[2]]

static func _raw_stats(id: String) -> Array[float]:
	var d := WeaponsData.get_def(id)
	var reach: float = d.range if d.has("range") else float(d.speed) * 0.25   # projectiles: bullet speed stands in for reach
	return [float(d.damage), 1.0 / float(d.cooldown), reach]

func _draw_view() -> void:
	var S := _view.size
	var col: Color = WeaponsData.get_def(_id()).color
	_view.draw_rect(Rect2(Vector2.ZERO, S), Color(0.03, 0.02, 0.04, 0.92))
	_view.draw_rect(Rect2(Vector2.ZERO, S), Color(0.4, 0.3, 0.2), false, 2.0)
	# the weapon itself, large, on a soft aura in its colour above a dais
	var c := Vector2(S.x * 0.36, S.y * 0.5)
	for i in 9:
		_view.draw_circle(c, 150.0 - i * 15.0, Color(col.r, col.g, col.b, 0.05))
	_view.draw_set_transform(c + Vector2(0, S.y * 0.4), 0.0, Vector2(1.0, 0.22))
	_view.draw_circle(Vector2.ZERO, 110.0, Color(0, 0, 0, 0.55))
	_view.draw_arc(Vector2.ZERO, 110.0, 0.0, TAU, 48, Color(col.r, col.g, col.b, 0.6), 3.0)
	_view.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var pk: Texture2D = WeaponArt.attack_frame(_id(), (POSE[_id()] as Array)[0] as String, (POSE[_id()] as Array)[1] as int)
	if pk == null:
		pk = WeaponArt.pick(_id())
	if pk != null:
		_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # keep the painted pixels crisp
		var box := Vector2(S.x * 0.62 - 20.0, S.y - 40.0)
		var sz := pk.get_size() * minf(box.x / pk.get_width(), box.y / pk.get_height())
		_view.draw_texture_rect(pk, Rect2(c - sz * 0.5, sz), false)
	# right: stat bars
	var st := stats(_id())
	var x0 := S.x * 0.68
	var bw := S.x * 0.28
	var font := ThemeDB.fallback_font
	for i in 3:
		var y := S.y * 0.3 + i * 52.0
		_view.draw_string(font, Vector2(x0, y), ["Damage", "Speed", "Reach"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 0.75, 0.6))
		_view.draw_rect(Rect2(x0, y + 8.0, bw, 10.0), Color(0.12, 0.09, 0.12))
		_view.draw_rect(Rect2(x0, y + 8.0, bw * st[i], 10.0), col)
		_view.draw_rect(Rect2(x0, y + 8.0, bw, 10.0), Color(0.4, 0.3, 0.2), false, 1.0)
