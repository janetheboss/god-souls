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
	pc.theme = UiTheme.get_theme()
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
	if title != "":
		_box.add_child(UiTheme.title_label(title))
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
	for c in get_children():
		c.queue_free()
	open = true
	get_tree().paused = true
	var ts := TitleScreen.new()
	add_child(ts)
	ts.setup(has_save, on_continue, on_new, on_settings, on_quit)

func _apply_audio(save: Dictionary) -> void:
	var au := get_tree().get_first_node_in_group("audio") as Audio
	if au != null:
		au.apply_settings(save.settings as Dictionary)

func _slider(save: Dictionary, title: String, key: String) -> void:
	_label(title)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = (save.settings as Dictionary).get(key, 1.0) as float
	s.value_changed.connect(func(v: float) -> void:
		(save.settings as Dictionary)[key] = v
		_apply_audio(save)
		if key == "sfx":
			Sfx.play("hit"))   # audible preview while dragging
	_box.add_child(s)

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
		_apply_audio(save))
	_box.add_child(sl)
	_slider(save, "Music volume", "music")
	_slider(save, "Effects volume", "sfx")
	_label("Retro pixel filter (1 = off / crisp HD, 2 = fine, 4 = chunky)")
	var px := HSlider.new()
	px.min_value = 1
	px.max_value = 4
	px.step = 1
	px.value = int((save.settings as Dictionary).get("pixel", 1))
	px.value_changed.connect(func(v: float) -> void:
		(save.settings as Dictionary).pixel = int(v)
		var fx := get_tree().get_first_node_in_group("pixel_fx") as PixelFx
		if fx != null:
			fx.set_size_level(int(v)))
	_box.add_child(px)
	_button("Back", on_back)

func pause(on_resume: Callable, on_settings: Callable, on_hub: Callable) -> void:
	_panel("Paused")
	_button("Resume", on_resume)
	_button("Settings", on_settings)
	_button("Abandon run / Return to hub", on_hub)

func weapon_select(save: Dictionary, on_done: Callable) -> void:
	_panel("Weapon Altar", 860.0)
	var ws := WeaponSelect.new()
	_box.add_child(ws)
	ws.setup(save, on_done)

func perm_tree(save: Dictionary, on_done: Callable, tab: String = "") -> void:
	if tab == "":
		tab = save.get("selected_weapon", "sword") as String
	_panel("Wager Tree", 900.0)
	_label("Shards: %d" % save.shards)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	_box.add_child(tabs)
	for id in ["general", "armor"] + WeaponsData.ORDER:
		var tb := Button.new()
		tb.text = "General" if id == "general" else ("Armor" if id == "armor" else (WeaponsData.get_def(id).family as String))
		tb.disabled = id == tab
		tb.pressed.connect(func() -> void: perm_tree(save, on_done, id))
		tabs.add_child(tb)
	if tab == "general":
		_label("Permanent boosts for every weapon.", 14)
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
					perm_tree(save, on_done, tab))
			b.disabled = maxed or (save.shards as int) < cost
	elif tab == "armor":
		_label("Buy pieces, then equip one per slot. Armor applies to every weapon.", 14)
		var ar: Dictionary = save.armor
		for slot in ArmorData.SLOTS:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			_box.add_child(row)
			var sl := Label.new()
			sl.text = (slot as String).capitalize()
			sl.custom_minimum_size = Vector2(70, 0)
			row.add_child(sl)
			for t in 4:
				var pid := ArmorData.piece_id(slot, t)
				var has: bool = (ar.owned as Array).has(pid)
				var worn: bool = (ar.equipped as Dictionary).get(slot, "") == pid
				var cost: int = ArmorData.COST[t]
				var b := Button.new()
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.add_theme_color_override("font_color", WeaponsData.TIER_COLORS[t] as Color)
				b.text = "%s\n%s  %s" % [ArmorData.name_of(pid), TreeData.describe(ArmorData.mods_of(pid)), "(worn)" if worn else ("Equip" if has else "[%d]" % cost)]
				b.disabled = worn or (not has and (save.shards as int) < cost)
				b.pressed.connect(func() -> void:
					if not has:
						save.shards = (save.shards as int) - cost
						(ar.owned as Array).append(pid)
					(ar.equipped as Dictionary)[slot] = pid
					SaveService.save_data(save)
					get_tree().call_group("player", "set_gear", ar.equipped)
					perm_tree(save, on_done, tab))
				row.add_child(b)
	else:
		var owned: Array = (save.tree as Dictionary).get(tab, [])
		_label("%s - each tier opens once you own one node of the tier before it." % WeaponsData.get_def(tab).name, 14)
		for t in 4:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			_box.add_child(row)
			var open_t := TreeData.tier_open(owned, tab, t)
			var tl := Label.new()
			tl.text = TreeData.TIER_NAMES[t]
			tl.custom_minimum_size = Vector2(90, 0)
			tl.add_theme_color_override("font_color", WeaponsData.TIER_COLORS[t] as Color)
			row.add_child(tl)
			for slot in 2:
				var nd := TreeData.node(tab, t, slot)
				var nid := TreeData.node_id(tab, t, slot)
				var has := owned.has(nid)
				var cost: int = TreeData.TIER_COST[t]
				var b := Button.new()
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.text = "%s\n%s  %s" % [nd[0], TreeData.describe(nd[1] as Dictionary), "(owned)" if has else ("[%d]" % cost if open_t else "(locked)")]
				b.disabled = has or not open_t or (save.shards as int) < cost
				b.pressed.connect(func() -> void:
					save.shards = (save.shards as int) - cost
					var arr: Array = (save.tree as Dictionary).get(tab, [])
					arr.append(nid)
					(save.tree as Dictionary)[tab] = arr
					SaveService.save_data(save)
					perm_tree(save, on_done, tab))
				row.add_child(b)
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
