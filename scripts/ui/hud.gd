class_name Hud
extends CanvasLayer
## In-game HUD: health, dash, weapon, floor/room, shards, upgrades, boss bar, hub prompts.

var player: Player
var rs: RunState
var save: Dictionary = {}
var run: RunController
var _hp: ProgressBar
var _dash: ProgressBar
var _info: Label
var _ups: Label
var _boss: ProgressBar
var _boss_label: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_hp = _bar(Vector2(20, 18), Vector2(260, 20), Color(0.8, 0.1, 0.1))
	_dash = _bar(Vector2(20, 44), Vector2(260, 8), Color(0.4, 0.7, 1.0))
	_info = Label.new()
	_info.position = Vector2(20, 58)
	_info.add_theme_color_override("font_outline_color", Color.BLACK)
	_info.add_theme_constant_override("outline_size", 4)
	add_child(_info)
	_ups = Label.new()
	_ups.position = Vector2(1010, 18)
	_ups.add_theme_font_size_override("font_size", 12)
	_ups.add_theme_constant_override("outline_size", 3)
	_ups.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(_ups)
	_boss = _bar(Vector2(340, 670), Vector2(600, 18), Color(0.7, 0.1, 0.3))
	_boss_label = Label.new()
	_boss_label.position = Vector2(340, 646)
	_boss_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_boss_label.add_theme_constant_override("outline_size", 4)
	add_child(_boss_label)
	_boss.visible = false
	visible = false

func _bar(pos: Vector2, size: Vector2, col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = pos
	b.custom_minimum_size = size
	b.size = size
	b.show_percentage = false
	var s := StyleBoxFlat.new()
	s.bg_color = col
	b.add_theme_stylebox_override("fill", s)
	b.add_theme_stylebox_override("background", UiTheme.box(Color(0.05, 0.03, 0.04, 0.85), Color(0.55, 0.4, 0.2), 1, 0, 2))
	add_child(b)
	return b

func bind(p: Player, save_data: Dictionary, run_state: RunState = null, run_ctrl: RunController = null) -> void:
	player = p
	save = save_data
	rs = run_state
	run = run_ctrl
	visible = true

func _process(_d: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_hp.max_value = player.health.max_health
	_hp.value = player.health.current
	_dash.max_value = maxf(player.dash_cooldown(), 0.01)
	_dash.value = _dash.max_value - player.dash_cooldown_left
	var w := player.weapons
	var line := "%s (%s)" % [w.form_name(), (w.def.get("family", "") as String)]
	if w.def.has("mag"):
		line += "   Ammo %d/%d%s" % [w.ammo, w.def.mag, "  RELOADING" if w.reload_left > 0.0 else ""]
	if rs != null:
		line += "\nFloor %d/5 - Room %d/5   Shards: %d" % [rs.floor_i + 1, rs.room_i + 1, rs.shards]
		var names: Array[String] = []
		for id in rs.owned:
			names.append("%s x%d" % [UpgradesData.get_def(id as String).name, rs.owned[id]])
		_ups.text = "Boons:\n" + "\n".join(names)
	else:
		line += "\nShards: %d    [E] interact" % (save.get("shards", 0) as int)
		_ups.text = ""
	_info.text = line
	var boss: Boss = run.room.boss if run != null and run.room != null and is_instance_valid(run.room) else null
	_boss.visible = boss != null and is_instance_valid(boss) and not boss.health.is_dead()
	_boss_label.visible = _boss.visible
	if _boss.visible:
		_boss.max_value = boss.health.max_health
		_boss.value = boss.health.current
		_boss_label.text = "%s  (Phase %d)" % [boss.title, boss.phase + 1]
