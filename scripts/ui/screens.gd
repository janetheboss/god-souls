class_name Screens
extends CanvasLayer
## Modal screens built in code: menus, reward/event choice, weapon select, perm tree, dialogue, end screens.
## Opening a modal pauses the tree; closing resumes it.

var open: bool = false
var _box: VBoxContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10

func close() -> void:
	for c in get_children():
		c.queue_free()
	open = false
	get_tree().paused = false

func _panel(title: String, width: float = 560.0) -> VBoxContainer:
	for c in get_children():
		c.queue_free()
	open = true
	get_tree().paused = true
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.7)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var pc := PanelContainer.new()
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.custom_minimum_size = Vector2(width, 0)
	pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(pc)
	var m := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 18)
	pc.add_child(m)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 8)
	m.add_child(_box)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 28)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(t)
	return _box

func _label(text: String, size: int = 16) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	_box.add_child(l)
	return l

func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	_box.add_child(b)
	return b

# --- screens -------------------------------------------------------------------
func main_menu(has_save: bool, on_continue: Callable, on_new: Callable, on_settings: Callable, on_quit: Callable) -> void:
	_panel("DEMON'S WAGER")
	var tex := WeaponArt.hero(15)
	if tex != null:   # hero power-up frame from the supplied character gif
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(0, 170)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_box.add_child(tr)
	if has_save:
		_button("Continue", on_continue)
	_button("New Game" + (" (erases save)" if has_save else ""), on_new)
	_button("Settings", on_settings)
	_button("Quit", on_quit)

func settings(save: Dictionary, on_back: Callable) -> void:
	_panel("Settings")
	_label("Master volume")
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = (save.settings as Dictionary).volume as float
	sl.value_changed.connect(func(v: float) -> void:
		(save.settings as Dictionary).volume = v
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.001))))
	_box.add_child(sl)
	_button("Back", on_back)

func pause(on_resume: Callable, on_settings: Callable, on_hub: Callable) -> void:
	_panel("Paused")
	_button("Resume", on_resume)
	_button("Settings", on_settings)
	_button("Abandon run / Return to hub", on_hub)

func weapon_select(save: Dictionary, on_done: Callable) -> void:
	_panel("Weapon Altar", 760.0)
	_label("Shards: %d    Selected: %s" % [save.shards, WeaponsData.get_def(save.selected_weapon as String).name])
	for id in WeaponsData.ORDER:
		var d := WeaponsData.get_def(id)
		var unlocked: bool = (save.unlocked as Array).has(id)
		var txt := "%s - %s\n%s" % [d.family, d.name, d.blurb]
		if not unlocked:
			txt += "\nLOCKED: %d shards" % d.unlock
		var b := _button(txt, func() -> void:
			if (save.unlocked as Array).has(id):
				save.selected_weapon = id
			elif (save.shards as int) >= (d.unlock as int):
				save.shards = (save.shards as int) - (d.unlock as int)
				(save.unlocked as Array).append(id)
				save.selected_weapon = id
			SaveService.save_data(save)
			weapon_select(save, on_done))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.modulate = Color.WHITE if unlocked else Color(0.7, 0.7, 0.7)
	_button("Close", on_done)

func perm_tree(save: Dictionary, on_done: Callable) -> void:
	_panel("Wager Tree")
	_label("Shards: %d" % save.shards)
	for id in ProgressionData.PERM:
		var d: Dictionary = ProgressionData.PERM[id]
		var lvl: int = (save.perm as Dictionary).get(id, 0)
		var maxed: bool = lvl >= (d.max as int)
		var cost := 0 if maxed else ProgressionData.perm_cost(id as String, lvl)
		var b := _button("%s  Lv %d/%d - %s  %s" % [d.name, lvl, d.max, d.desc, "(MAX)" if maxed else "[%d shards]" % cost], func() -> void:
			if not maxed and (save.shards as int) >= cost:
				save.shards = (save.shards as int) - cost
				(save.perm as Dictionary)[id] = lvl + 1
				SaveService.save_data(save)
				perm_tree(save, on_done))
		b.disabled = maxed or (save.shards as int) < cost
	_button("Close", on_done)

func reward(choices: Array[String], rs: RunState, on_pick: Callable) -> void:
	_panel("Choose a Boon")
	var cols := {"common": Color(0.85, 0.85, 0.9), "rare": Color(0.4, 0.7, 1.0), "epic": Color(0.75, 0.4, 1.0), "legendary": Color(1.0, 0.8, 0.3)}
	for id in choices:
		var d := UpgradesData.get_def(id)
		var owned := rs.owned.get(id, 0) as int
		var b := _button("[%s] %s%s\n%s" % [(d.rarity as String).to_upper(), d.name, " (x%d)" % owned if owned > 0 else "", d.desc], func() -> void:
			close()
			on_pick.call(id))
		b.add_theme_color_override("font_color", cols[d.rarity] as Color)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT

func event(options: Array, on_pick: Callable) -> void:
	_panel("A Quiet Shrine")
	for o in options:
		var oid: String = (o as Dictionary).id
		_button((o as Dictionary).label as String, func() -> void:
			close()
			on_pick.call(oid))

func dialogue(who: String, lines: Array, on_done: Callable, i: int = 0) -> void:
	_panel(who)
	_label(lines[i] as String, 18)
	var last := i >= lines.size() - 1
	_button("Close" if last else "Next", func() -> void:
		if last:
			on_done.call()
		else:
			dialogue(who, lines, on_done, i + 1))

func end_screen(victory: bool, summary: Dictionary, gained: int, on_done: Callable) -> void:
	_panel("VICTORY" if victory else "DEFEATED")
	_label("Reached floor %d, room %d" % [(summary.floor as int) + 1, (summary.room as int) + 1])
	_label("Enemies slain: %d" % summary.kills)
	_label("Shards banked: +%d (permanent progress is kept)" % gained)
	_button("Return to hub", on_done)
