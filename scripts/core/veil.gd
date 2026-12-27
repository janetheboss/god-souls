class_name Veil
extends CanvasLayer
## Black over everything, for the moment in which one place becomes another (Game.behind). While it hangs there nothing can be pressed.

var _black := ColorRect.new()

## say: a word in the middle, for what takes seconds.
func _init(say: String = "") -> void:
	layer = 15       # over the menus, under the debug menu
	process_mode = Node.PROCESS_MODE_ALWAYS
	_black.color = Color(0, 0, 0, 0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_black)
	if say != "":
		var word := Label.new()
		word.text = say
		word.add_theme_font_override("font", UiTheme.display())
		word.add_theme_font_size_override("font_size", 26)
		word.add_theme_color_override("font_color", UiTheme.GOLD)
		word.set_anchors_preset(Control.PRESET_FULL_RECT)
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_black.add_child(word)
		word.modulate.a = 0.0
		tree_entered.connect(func() -> void: create_tween().tween_property(word, "modulate:a", 1.0, 0.1))

## Letting go is heard: or he would run on when it grows light.
func _input(e: InputEvent) -> void:
	if e.is_pressed(): get_viewport().set_input_as_handled()

func to(much: float, sec: float) -> void:
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(_black, "color:a", much, sec)
	for word in _black.get_children(): if much <= 0.0: t.parallel().tween_property(word, "modulate:a", 0.0, sec * 0.5)
	await t.finished
	if much >= 1.0: for i in 2: await get_tree().process_frame      # it must have been shown
