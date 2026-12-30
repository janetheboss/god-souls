class_name DebugMenu
extends CanvasLayer
## F1 developer panel: jump to a floor theme or its boss, spawn enemies, grant upgrades, god mode, reset save (2-click confirm).

var game: Game
var _panel: PanelContainer
var _floor: SpinBox
var _enemy: OptionButton
var _reset_armed: bool = false
var _reset_btn: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	_panel = PanelContainer.new()
	_panel.position = Vector2(20, 120)
	var v := VBoxContainer.new()
	_panel.add_child(v)
	add_child(v.get_parent())
	_label(v, "DEBUG (F1)")
	_floor = _spin(v, "Theme", 1, FloorsData.FLOORS.size())
	_btn(v, "Go to this theme", func() -> void: if game.run: game.run.jump(int(_floor.value) - 1))
	_btn(v, "Go to its boss", func() -> void: if game.run: game.run.jump(int(_floor.value) - 1, true))
	_btn(v, "Fill the rift bar", func() -> void: if game.run: game.run.room.fill_bar())
	_btn(v, "+1 keystone, all levels", func() -> void:
		game.save.keystones = (game.save.keystones as int) + 1
		game.save.rift_best = RiftData.MAX_LEVEL
		SaveService.save_data(game.save))
	_enemy = OptionButton.new()
	for id in EnemiesData.ENEMIES:
		_enemy.add_item(id as String)
	v.add_child(_enemy)
	_btn(v, "Spawn enemy near player", func() -> void:
		if game.run and game.run.room:
			game.run.room.add_enemy(_enemy.get_item_text(_enemy.selected), game.run.player.global_position + Vector2(160, -80)))
	_btn(v, "Grant random upgrade", func() -> void:
		if game.run:
			game.run._drop(game.run.player.global_position))
	_btn(v, "Drop a primal item", func() -> void:
		if game.run:
			var g := game.run
			g._fall(ItemData.roll(g.rng, RewardRoller.roll(g.rs.cls, g.rs.relics, g.rng), 0, 2), g.player.global_position, true))
	_btn(v, "Kill all enemies", func() -> void: if game.run and game.run.room: game.run.room.kill_all())
	_btn(v, "Toggle god mode", func() -> void: if game.run: game.run.player.health.god = not game.run.player.health.god)
	_btn(v, "+500 shards", func() -> void:
		game.save.shards = (game.save.shards as int) + 500
		SaveService.save_data(game.save))
	_reset_btn = _btn(v, "Reset save data", _on_reset)
	_panel.visible = false

func _label(v: Control, t: String) -> void:
	var l := Label.new()
	l.text = t
	v.add_child(l)

func _spin(v: Control, t: String, lo: int, hi: int) -> SpinBox:
	var s := SpinBox.new()
	s.prefix = t + " "
	s.min_value = lo
	s.max_value = hi
	s.value = lo
	v.add_child(s)
	return s

func _btn(v: Control, t: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.pressed.connect(func() -> void:
		if game.run and game.run.referee != null: game.run.referee.call_out("the workshop's menu was used")
		cb.call())
	v.add_child(b)
	return b

func _on_reset() -> void:
	if not _reset_armed:
		_reset_armed = true
		_reset_btn.text = "CONFIRM: really erase save?"
	else:
		_reset_armed = false
		_reset_btn.text = "Reset save data"
		game.save = SaveService.reset()
		game.go_hub()

func toggle() -> void:
	_panel.visible = not _panel.visible
	_reset_armed = false
	_reset_btn.text = "Reset save data"

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("debug"):
		toggle()
