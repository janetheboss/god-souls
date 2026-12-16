class_name Hud
extends CanvasLayer
## Health bar, dash cooldown, pause and defeat overlays. Built in code (UI shell).

signal restart_requested

var _player: Player
var _hp: ProgressBar
var _dash: ProgressBar
var _overlay: Label

func bind(player: Player) -> void:
	_player = player
	player.health.died.connect(func() -> void: _show("DEFEATED\nPress R to restart"))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_hp = _bar(Vector2(20, 20), Color(0.8, 0.1, 0.1))
	_dash = _bar(Vector2(20, 46), Color(0.4, 0.7, 1.0))
	_dash.custom_minimum_size.y = 10
	_overlay = Label.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_overlay.add_theme_font_size_override("font_size", 40)
	_overlay.visible = false
	add_child(_overlay)

func _bar(pos: Vector2, col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = pos
	b.custom_minimum_size = Vector2(220, 18)
	b.show_percentage = false
	b.add_theme_stylebox_override("fill", _flat(col))
	add_child(b)
	return b

func _flat(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	return s

func _show(text: String) -> void:
	_overlay.text = text
	_overlay.visible = true

func _process(_d: float) -> void:
	if _player == null:
		return
	_hp.max_value = _player.health.max_health
	_hp.value = _player.health.current
	_dash.max_value = _player.stats.dash_cooldown
	_dash.value = _player.stats.dash_cooldown - _player.dash_cooldown_left

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") and not _player.health.is_dead():
		get_tree().paused = not get_tree().paused
		_overlay.visible = get_tree().paused
		_overlay.text = "PAUSED"
	elif e.is_action_pressed("restart") and _player.health.is_dead():
		restart_requested.emit()
