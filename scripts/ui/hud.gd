class_name Hud
extends CanvasLayer
## In-game HUD: health, dash, weapon, floor/room, shards, upgrades, boss bar, hub prompts.

var player: Player
var rs: RunState
var save: Dictionary = {}
var run: RunController
var _hp: HudBar
var _dash: HudBar
var _info: Label
var _ups: Label
var _ups_panel: PanelContainer
var _boss: HudBar
var _boss_label: Label
var _icon: TextureRect
var _icon_id: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	var panel := Panel.new()
	panel.position = Vector2(12, 10)
	panel.size = Vector2(356, 96)
	panel.add_theme_stylebox_override("panel", UiTheme.box(Color(0.045, 0.035, 0.055, 0.82), Color(0.6, 0.45, 0.22), 2, 0, 6))
	add_child(panel)
	_icon = TextureRect.new()
	_icon.position = Vector2(20, 18)
	_icon.size = Vector2(72, 80)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # the new weapon art is drawn well under its pixel size here
	add_child(_icon)
	_hp = HudBar.new()
	_hp.position = Vector2(100, 20)
	_hp.size = Vector2(256, 22)
	_hp.fill = Color(0.78, 0.12, 0.14)
	_hp.tick = 10.0
	_hp.show_text = true
	add_child(_hp)
	_dash = HudBar.new()
	_dash.position = Vector2(100, 46)
	_dash.size = Vector2(256, 7)
	_dash.fill = Color(0.35, 0.72, 1.0)
	add_child(_dash)
	_info = _label(Vector2(100, 56), 15)
	_ups_panel = PanelContainer.new()
	_ups_panel.position = Vector2(1060, 10)
	_ups_panel.custom_minimum_size = Vector2(208, 0)
	_ups_panel.add_theme_stylebox_override("panel", UiTheme.box(Color(0.045, 0.035, 0.055, 0.82), Color(0.6, 0.45, 0.22), 2, 10, 6))
	add_child(_ups_panel)
	_ups = Label.new()
	_ups.add_theme_font_size_override("font_size", 15)
	_ups_panel.add_child(_ups)
	_boss = HudBar.new()
	_boss.position = Vector2(340, 668)
	_boss.size = Vector2(600, 20)
	_boss.fill = Color(0.72, 0.1, 0.34)
	_boss.tick = 100.0
	add_child(_boss)
	_boss_label = _label(Vector2(340, 642), 18)
	_boss_label.add_theme_color_override("font_color", UiTheme.GOLD)
	_boss.visible = false
	_ups_panel.visible = false
	visible = false

func _label(pos: Vector2, fs: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	add_child(l)
	return l

func bind(p: Player, save_data: Dictionary, run_state: RunState = null, run_ctrl: RunController = null) -> void:
	player = p
	save = save_data
	rs = run_state
	run = run_ctrl
	visible = true

func _process(_d: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_hp.set_values(player.health.current, player.health.max_health)
	_dash.set_values(maxf(player.dash_cooldown(), 0.01) - player.dash_cooldown_left, player.dash_cooldown())
	var w := player.weapons
	var key := "%s_%d" % [w.weapon_id, w.form_index]
	if key != _icon_id:
		_icon_id = key
		_icon.texture = WeaponArt.icon(w.weapon_id, w.form_index)
	var line := "%s (%s)" % [w.form_name(), (w.def.get("family", "") as String)]
	if w.def.has("mag"):
		line += "   Ammo %d/%d%s" % [w.ammo, w.def.mag, "  RELOADING" if w.reload_left > 0.0 else ""]
	if rs != null:
		line += "\nFloor %d/5 - Room %d/5   Shards %d" % [rs.floor_i + 1, rs.room_i + 1, rs.shards]
		var names: Array[String] = []
		for s in RelicsData.SLOTS:
			if rs.relics.has(s):
				names.append(RelicsData.get_def(rs.relics[s] as String).name as String)
		_ups.text = "Relics\n" + "\n".join(names)
		_ups_panel.visible = not names.is_empty()
	else:
		_ups_panel.visible = false
		line += "\nShards: %d    [E] interact" % (save.get("shards", 0) as int)
		_ups.text = ""
	_info.text = line
	var boss: Boss = run.room.boss if run != null and run.room != null and is_instance_valid(run.room) else null
	_boss.visible = boss != null and is_instance_valid(boss) and not boss.health.is_dead()
	_boss_label.visible = _boss.visible
	if _boss.visible:
		_boss.set_values(boss.health.current, boss.health.max_health)
		_boss_label.text = "%s  (Phase %d)" % [boss.title, boss.phase + 1]
