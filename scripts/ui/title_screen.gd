class_name TitleScreen
extends Control
## The start page: the Rift Gate and before it the hero who was played last (TitleScene), to the left the name of the game and what one can do, to the right who he is
## and how far he has come, and the five faces: another one steps forward when it is pressed. Without a save the faces choose who begins.
## A game that is there is never thrown away with one press (anew).

signal built                         ## its pictures are read: now others may read theirs (Game.show_menu)

const MENU := Rect2(76, 300, 360, 380)
const CARD := Rect2(900, 462, 340, 200)

var save: Dictionary = {}
var cls: String = "knight"
var has_save: bool = false
var _on: Array = []                  ## what the buttons do: go on, begin anew (which class), settings, quit
var _scene: TitleScene = null
var _menu: VBoxContainer
var _card: Control
var _t: float = 0.0

func setup(the_save: Dictionary, there: bool, on_continue: Callable, on_new: Callable, on_settings: Callable, on_quit: Callable) -> void:
	theme = UiTheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # already in the tree: the plain preset keeps its zero size
	save = the_save
	has_save = there
	cls = save.get("class", "knight")
	_on = [on_continue, on_new, on_settings, on_quit]
	_name()
	_menu = VBoxContainer.new()
	_menu.position = MENU.position
	_menu.size = MENU.size
	_menu.add_theme_constant_override("separation", 14)
	add_child(_menu)
	_card = Control.new()
	_card.position = CARD.position
	_card.size = CARD.size
	add_child(_card)
	_choices()
	_who()
	if DisplayServer.get_name() == "headless": return
	_begin.call_deferred()      # the root is still being set up: the bodies' own viewport could not be hung in it yet

func _begin() -> void:
	_scene = TitleScene.new()
	add_child(_scene)
	_fit()
	resized.connect(_fit)
	_scene.hero(save, cls)
	built.emit()

## As many pixels as the screen has, not as the page is reckoned in.
func _fit() -> void: _scene.size = Vector2i(Vector2(get_viewport().get_screen_transform().get_scale() * size).max(Vector2(64, 64)))

func _name() -> void:
	var a := UiTheme.title_label("DEMON'S", 62)
	var b := UiTheme.title_label("WAGER", 104)
	for q in [[a, Rect2(66, 46, 470, 76)], [b, Rect2(66, 104, 470, 124)]]:
		(q[0] as Label).position = (q[1] as Rect2).position
		(q[0] as Label).size = (q[1] as Rect2).size
		(q[0] as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		add_child(q[0])
	var says := UiTheme.fit("Every floor is a bet against the gods", Color(0.88, 0.72, 0.6), 18, Vector2(420, 28), false, UiTheme.display())
	says.position = Vector2(72, 236)
	add_child(says)

func _button(words: String, does: Callable, high: float = 52.0, quiet: bool = false) -> Button:
	var b := Button.new()
	b.text = words
	b.custom_minimum_size = Vector2(MENU.size.x, high)
	if quiet:
		b.theme_type_variation = "PlateButton"
		b.add_theme_font_size_override("font_size", 18)
	else: b.add_theme_font_size_override("font_size", 23)
	b.pressed.connect(does)
	_menu.add_child(b)
	return b

func _clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

func _choices() -> void:
	_clear(_menu)
	var first: Button
	if has_save:
		first = _button("Continue", func() -> void: _on[0].call(), 64.0)
		_button("New Game", _anew, 48.0, true)
	else: first = _button("New Game", func() -> void: _on[1].call(cls), 64.0)
	_button("Settings", func() -> void: _on[2].call(), 48.0, true)
	_button("Quit", func() -> void: _on[3].call(), 48.0, true)
	first.grab_focus()

## He has a game, and wants another: what he would lose is told, and the way back is what the focus is on.
func _anew() -> void:
	_clear(_menu)
	_menu.add_child(UiTheme.fit("Begin anew?", UiTheme.GOLD, 26, Vector2(MENU.size.x, 36), false, UiTheme.display()))
	_menu.add_child(UiTheme.fit("Your %d items, %d builds, %d shards and all you have learned and unlocked would be gone. The %s begins with nothing." % [(save.items as Dictionary).size(), (save.builds as Array).size(), save.shards, ClassData.get_def(cls).name], UiTheme.INK, 18, Vector2(MENU.size.x, 104)))
	var keep := _button("Keep my game", _choices, 60.0)
	_button("Erase it and begin", func() -> void: _on[1].call(cls), 48.0, true)
	keep.grab_focus()

## Who stands there, how far he has come, and the others.
func _who() -> void:
	_clear(_card)
	var d := ClassData.get_def(cls)
	var rs := Chest.state(save, cls) if has_save else null
	var by := RelicsData.counts(rs.seen()) if rs != null else {}
	var sets: Array = by.keys().filter(func(sid: String) -> bool: return RelicsData.set_size(sid) > 2 and by[sid] >= 2)
	var wears: String = "%s, %d of %d" % [(RelicsData.SETS[sets[0]].name as String).get_slice(":", 0), by[sets[0]], RelicsData.set_size(sets[0])] if not sets.is_empty() else ("The Dream of Morpheus" if rs != null and rs.dream() > 0.0 else d.title as String)
	var y := 0.0
	for q in [[d.name, (d.color as Color).lerp(Color.WHITE, 0.2), 32, 42.0, UiTheme.display()], [wears, Color(0.94, 0.86, 0.74), 18, 27.0, null],
			["Keystone rift %d closed   ·   %d guardians slain" % [save.rift_best, save.stats.wins] if has_save and (save.rift_best as int) > 0 else ("%d guardians slain" % save.stats.wins if has_save else "Choose who goes down"), Color(0.8, 0.71, 0.6), 16, 25.0, null]]:
		var l := UiTheme.fit(q[0], q[1], q[2], Vector2(CARD.size.x, q[3]), true, q[4])
		l.position = Vector2(0, y)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_card.add_child(l)
		y += q[3]
	var row := HBoxContainer.new()
	row.position = Vector2(0, y + 16.0)
	row.size = Vector2(CARD.size.x, 60)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 7)
	_card.add_child(row)
	for c in ClassData.ORDER:
		var b := Button.new()
		b.custom_minimum_size = Vector2(60, 60)
		b.set_meta("class", c)
		b.set_meta("does", "The %s" % ClassData.get_def(c).name)
		b.tooltip_text = ClassData.get_def(c).name
		Screens._tile(b, ClassData.get_def(c).color as Color if c == cls else Color(0.42, 0.34, 0.24), c == cls)
		var pic := TextureRect.new()
		pic.texture = WeaponArt.face(c)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
		pic.modulate = Color.WHITE if c == cls else Color(0.6, 0.56, 0.56)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
		b.pressed.connect(func() -> void: _step(c))
		row.add_child(b)

## Another one steps forward.
func _step(c: String) -> void:
	if c == cls: return
	cls = c
	save["class"] = c
	if has_save: SaveService.save_data(save)
	_who()
	for b in _card.find_children("*", "Button", true, false): if b.get_meta("class") == c: (b as Button).grab_focus()
	if _scene != null: _scene.hero(save, cls)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.012))
	if _scene != null: draw_texture_rect(_scene.get_texture(), Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, clampf(_t * 1.2, 0.0, 1.0)))
	var dark := Color(0.02, 0.008, 0.01, 0.9)      # the menu's side, and the foot, stay readable
	var none := Color(dark, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.5, 0), Vector2(size.x * 0.44, size.y), Vector2(0, size.y)]), PackedColorArray([dark, none, none, dark]))
	draw_polygon(PackedVector2Array([Vector2(size.x * 0.6, size.y * 0.45), Vector2(size.x, size.y * 0.45), size, Vector2(size.x * 0.6, size.y)]), PackedColorArray([none, none, Color(dark, 0.88), none]))
	draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.8), Vector2(size.x, size.y * 0.8), size, Vector2(0, size.y)]), PackedColorArray([none, none, Color(dark, 0.6), Color(dark, 0.6)]))
