class_name TitleScreen
extends Control
## The start page: one picture (art/ui/title.jpg, the user's own), to the left the name of the game and what one can do. Who goes down is chosen in the town.
## A game that is there is never thrown away with one press (anew).

signal built                         ## its pictures are read: now others may read theirs (Game.show_menu)

const MENU := Rect2(76, 300, 360, 380)

var save: Dictionary = {}
var cls: String = "knight"
var has_save: bool = false
var _on: Array = []                  ## what the buttons do: go on, begin anew (which class), settings, quit
var _picture: Texture2D
var _menu: VBoxContainer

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
	_choices()
	if DisplayServer.get_name() == "headless": return
	_picture = WeaponArt._load("res://art/ui/title.jpg")
	built.emit.call_deferred()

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
	_menu.add_child(UiTheme.fit("Your %d items, %d builds, %d shards and all you have learned and unlocked would be gone. You begin with nothing." % [(save.items as Dictionary).size(), (save.builds as Array).size(), save.shards], UiTheme.INK, 18, Vector2(MENU.size.x, 104)))
	var keep := _button("Keep my game", _choices, 60.0)
	_button("Erase it and begin", func() -> void: _on[1].call(cls), 48.0, true)
	keep.grab_focus()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.012))
	if _picture != null:      # it covers the page whatever its shape
		var part := size / maxf(size.x / _picture.get_width(), size.y / _picture.get_height())
		draw_texture_rect_region(_picture, Rect2(Vector2.ZERO, size), Rect2((_picture.get_size() - part) * Vector2(0.5, 0.0), part))
	var dark := Color(0.02, 0.008, 0.01, 0.62)      # the menu's side stays readable
	var none := Color(dark, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.5, 0), Vector2(size.x * 0.44, size.y), Vector2(0, size.y)]), PackedColorArray([dark, none, none, dark]))
