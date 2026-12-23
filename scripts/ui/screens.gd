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

func pause(on_resume: Callable, on_settings: Callable, on_hub: Callable, rs: RunState = null) -> void:
	_panel("Paused", 900.0 if rs != null else 560.0)
	if rs != null:
		_box.add_child(relic_doll(rs))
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

const STAT_BLUE := Color(0.5, 0.62, 1.0)
const MUTED := Color(0.62, 0.58, 0.52)

func reward(choices: Array[String], rs: RunState, on_pick: Callable) -> void:
	_panel("Choose a Relic", 1060.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_box.add_child(row)
	for id in choices:
		row.add_child(relic_card(id, rs, on_pick))

## An item card: icon, name in its rarity colour, type, stats, set progress, myth, what it replaces, and take buttons.
func relic_card(id: String, rs: RunState, on_pick: Callable) -> Control:
	var d := RelicsData.get_def(id)
	var col: Color = RelicsData.RARITY_COLOR[d.rarity]
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(330, 0)
	var cb := UiTheme.panel_box(28.0)
	if cb is StyleBoxTexture:
		(cb as StyleBoxTexture).modulate_color = col.lerp(Color.WHITE, 0.55)   # an item card framed in its rarity's metal
	pc.add_theme_stylebox_override("panel", cb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	pc.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	var ic := TextureRect.new()
	ic.texture = WeaponArt.relic_icon(id)
	ic.custom_minimum_size = Vector2(84, 84)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(ic)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	names.add_child(_line(d.name as String, col, 20))
	var kind := RelicsData.KIND_NAME[d.kind] as String
	if d.kind == "weapon":
		kind = (WeaponsData.get_def(d.weapon as String).family as String)
	names.add_child(_line("%s %s" % [("Set" if d.rarity == "set" else (d.rarity as String).capitalize()), kind], MUTED, 15))
	for part in RelicsData.describe(d.mods).split(", "):
		v.add_child(_line(part.left(1).to_upper() + part.substr(1), STAT_BLUE, 16))
	if d.set != "":
		var st: Dictionary = RelicsData.SETS[d.set]
		var have := RelicsData.set_count(rs.relics, d.set as String) + 1
		var size := RelicsData.set_size(d.set as String)
		v.add_child(_line("%s - %d/%d with this piece" % [(st.name as String).to_upper(), mini(have, size), size], RelicsData.RARITY_COLOR.set, 16))
		for ln in _set_lines(d.set as String, have):
			v.add_child(_line(ln[0], RelicsData.RARITY_COLOR.set if ln[1] else MUTED, 14))
	v.add_child(_line(d.myth as String, Color(0.78, 0.6, 0.36), 14))
	var slots := rs.slots_for(id)
	var full := slots.all(func(sl: String) -> bool: return rs.relics.has(sl))
	if not full:
		v.add_child(_line("Fills an empty %s slot" % (RelicsData.SLOT_NAME[slots[0]] as String).to_lower(), Color(0.6, 0.85, 0.6), 14))
		_take(v, "Take", func() -> void: on_pick.call(id, rs.auto_slot(id)))
	else:
		for sl in slots:   # two rings or two arms: the player picks which one goes
			var old := RelicsData.get_def(rs.relics[sl] as String)
			v.add_child(_line("Replaces %s (%s)" % [old.name, RelicsData.describe(old.mods)], Color(0.95, 0.45, 0.4), 14))
			_take(v, "Take" if slots.size() == 1 else "Replace %s" % old.name, func() -> void: on_pick.call(id, sl))
	return pc

func _take(v: VBoxContainer, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func() -> void:
		close()
		cb.call())
	v.add_child(b)

func _line(text: String, col: Color, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

## The worn relics around the hero (Esc during a run): hover a slot for its stats; set bonuses listed beside.
func relic_doll(rs: RunState) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	hb.add_child(grid)
	for sl in ["weapon", "head", "amulet", "arm_l", "torso", "arm_r", "ring_1", "pants", "ring_2", "", "legs", ""]:
		grid.add_child(_slot_box(rs, sl))
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(450, 0)
	side.add_theme_constant_override("separation", 4)
	hb.add_child(side)
	side.add_child(_line("Relics %d/10" % rs.relics.size(), UiTheme.GOLD, 20))
	var shown := {}
	for sl in rs.relics:
		var sid: String = RelicsData.get_def(rs.relics[sl] as String).set
		if sid != "" and not shown.has(sid):
			shown[sid] = true
			var st: Dictionary = RelicsData.SETS[sid]
			var n := RelicsData.set_count(rs.relics, sid)
			side.add_child(_line("%s - %d/%d" % [(st.name as String).to_upper(), n, RelicsData.set_size(sid)], RelicsData.RARITY_COLOR.set, 17))
			for ln in _set_lines(sid, n):
				side.add_child(_line(ln[0], RelicsData.RARITY_COLOR.set if ln[1] else MUTED, 14))
			var missing := missing_pieces(rs, sid)
			if not missing.is_empty():
				side.add_child(_line("Missing: " + ", ".join(missing), Color(0.75, 0.68, 0.55), 13))
	var tot := {}
	for sl in rs.relics:
		var m: Dictionary = RelicsData.get_def(rs.relics[sl] as String).mods
		for k in m: tot[k] = (tot.get(k, 0.0) as float) + (m[k] as float)
	var sm := RelicsData.set_mods(rs.relics)
	for k in sm: tot[k] = (tot.get(k, 0.0) as float) + (sm[k] as float)
	if not tot.is_empty():
		side.add_child(_line("Relic powers", UiTheme.GOLD, 17))
		side.add_child(_line(RelicsData.describe(tot), STAT_BLUE, 14))   # one wrapped line: two sets' text already fills the screen
	return hb

func _slot_box(rs: RunState, sl: String) -> Control:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(92, 92)
	if sl == "":
		pc.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		return pc
	var id: String = rs.relics.get(sl, "")
	var d := RelicsData.get_def(id)
	var col: Color = RelicsData.RARITY_COLOR.get(d.get("rarity", ""), Color(0.3, 0.26, 0.22))
	var sb := UiTheme.tex_box("slot", 12, Vector2(4, 4), UiTheme.box(Color(0.05, 0.04, 0.04, 0.95), col.darkened(0.2), 2, 2, 0))
	if sb is StyleBoxTexture and id != "":
		(sb as StyleBoxTexture).modulate_color = col.lerp(Color.WHITE, 0.45)   # the bronze rim takes the rarity's hue
	pc.add_theme_stylebox_override("panel", sb)
	if id == "":
		var l := _line(RelicsData.SLOT_NAME[sl] as String, Color(0.4, 0.36, 0.32), 13)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pc.add_child(l)
		return pc
	var ic := TextureRect.new()
	ic.texture = WeaponArt.relic_icon(id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.tooltip_text = "%s\n%s %s\n%s\n%s" % [d.name, (d.rarity as String).capitalize(), RelicsData.SLOT_NAME[sl], RelicsData.describe(d.mods), d.myth]
	pc.add_child(ic)
	return pc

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

## "(2) ...", "(4) ...", "(6) ..." for a set's tiers (pairs have only the first), each with whether `have` pieces earn it.
## One line per tier: "2/6 The Unburied: ACTIVE - what it does", or LOCKED with how many pieces are still needed.
static func _set_lines(sid: String, have: int) -> Array:
	var st: Dictionary = RelicsData.SETS[sid]
	var size := RelicsData.set_size(sid)
	var out := []
	var i := 0
	for tier in [["two", 2], ["four", 4], ["six", 6]]:
		var m: Dictionary = st[tier[0]]
		if not m.is_empty():
			var need: int = tier[1]
			var what := ((RelicsData.TIER_TEXT[sid] as Array)[i] as String) if RelicsData.TIER_TEXT.has(sid) else RelicsData.describe(m)
			var title := "%d/%d %s" % [need, size, ((st.names as Array)[i] as String) if st.has("names") else "bonus"]
			var state := "ACTIVE" if have >= need else "LOCKED (%d more)" % (need - have)
			var next_locked: bool = have < need and (out.is_empty() or bool(out[-1][1]))   # the tier the next piece works toward
			out.append(["%s: %s - %s" % [title, state, what] if have >= need or next_locked else "%s: %s" % [title, state], have >= need])
		i += 1
	return out

## Names of a set's pieces the hero is not wearing (the equipment screen shows what would complete the next tier).
static func missing_pieces(rs: RunState, sid: String) -> Array[String]:
	var out: Array[String] = []
	for id in RelicsData.all():
		var d := RelicsData.get_def(id)
		if d.set == sid and not rs.relics.values().has(id):
			out.append(d.name as String)
	return out

## The hub's Reliquary: enshrine (once, for shards) a relic found in a run, and choose one to wear into every run.
func reliquary(save: Dictionary, on_done: Callable) -> void:
	_panel("Reliquary", 900.0)
	_label("Enshrine a relic you have found and you begin every run wearing it. One at a time; a weapon or set relic only with its weapon.  Shards: %d" % save.shards)
	var kept: String = save.get("start_relic", "")
	_label("Worn into every run: " + (RelicsData.get_def(kept).name as String if kept != "" else "nothing"), 18)
	var found: Array = (save.get("relics_found", []) as Array).duplicate()
	if found.is_empty():
		_label("No relics found yet: clear rooms in a run to find them.")
	found.sort_custom(func(a: String, b: String) -> bool:
		return RelicsData.RARITY_RANK[RelicsData.get_def(a).rarity] > RelicsData.RARITY_RANK[RelicsData.get_def(b).rarity])
	var grid := GridContainer.new()
	grid.columns = 10
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var scroll := ScrollContainer.new()   # 172 relics can be found; the screen holds about 50
	scroll.custom_minimum_size.y = minf(ceilf(found.size() / 10.0) * 94.0, 440.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.add_child(grid)
	_box.add_child(scroll)
	var shrined: Array = save.get("relics_shrined", [])
	for id in found:
		var d: Dictionary = RelicsData.get_def(id)
		var cost: int = RelicsData.ENSHRINE_COST[d.rarity]
		var cell := VBoxContainer.new()
		var b := Button.new()
		b.icon = WeaponArt.relic_icon(id)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(68, 68)
		b.tooltip_text = "%s (%s)\n%s" % [d.name, d.rarity, RelicsData.describe(d.mods)]
		var state := "Worn" if id == kept else ("Wear" if shrined.has(id) else "%d shards" % cost)
		b.disabled = id != kept and not shrined.has(id) and (save.shards as int) < cost
		b.pressed.connect(func() -> void:
			enshrine(save, id)
			reliquary(save, on_done))
		cell.add_child(b)
		cell.add_child(_line(state, RelicsData.RARITY_COLOR[d.rarity] if id == kept else MUTED, 13))
		grid.add_child(cell)
	if kept != "":
		_button("Wear nothing", func() -> void:
			save.start_relic = ""
			SaveService.save_data(save)
			reliquary(save, on_done))
	_button("Back", on_done)

## Wear `id` into every run, paying its shards the first time. Returns false when it can't be afforded.
static func enshrine(save: Dictionary, id: String) -> bool:
	var shrined: Array = save.get("relics_shrined", [])
	if not shrined.has(id):
		var cost: int = RelicsData.ENSHRINE_COST[RelicsData.get_def(id).rarity]
		if (save.shards as int) < cost:
			return false
		save.shards = (save.shards as int) - cost
		shrined.append(id)
		save["relics_shrined"] = shrined
	save.start_relic = id
	SaveService.save_data(save)
	return true
