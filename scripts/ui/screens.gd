class_name Screens
extends CanvasLayer
## Modal screens built in code: menus, the rift gate, loot, the altar, the wager table, dialogue, end screens. The chest and wardrobe: ChestUi.
## Opening a modal pauses the tree; closing resumes it.

var open: bool = false
var is_sheet: bool = false   ## the open screen is the character sheet (I closes it again)
var _sheet_done: Callable
var _title: String = ""
var _back: Callable          ## what Esc does here: the same as this screen's own way out ("" = nowhere to go)
var _box: VBoxContainer
var _card: HBoxContainer     ## the item card at the mouse
var owned: Dictionary = {}   ## what he has in his chest: id -> true. A set's card says of each piece whether he wears it, owns it or lacks it
var _side: Control = null    ## where the card of the item pointed at is shown, on screens that keep a place for it; else it floats beside the mouse
var chest_ui: ChestUi = null ## kept, so that a search and a page are still there when he comes back

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10

func _input(e: InputEvent) -> void:
	InputSetup.heard(e)
	if open and InputSetup.pad and get_viewport().gui_get_focus_owner() == null:
		_focus()
	if is_instance_valid(_side) and e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll_side(70.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -70.0)

## A long card in its place: the wheel moves it wherever the mouse is (on its way there it would point at other items), and the right stick.
func _scroll_side(by: float) -> void:
	(_side.get_parent() as ScrollContainer).scroll_vertical += roundi(by)

func _process(delta: float) -> void:
	if is_instance_valid(_side) and InputSetup.pad and absf(Input.get_axis("aim_up", "aim_down")) > 0.2: _scroll_side(Input.get_axis("aim_up", "aim_down") * 900.0 * delta)

## A gamepad has no pointer: something must have the focus. `at`: which button, counted from the first.
func _focus(at: int = 0) -> void:
	if not open or get_viewport().gui_get_focus_owner() != null:
		return
	var bs := _buttons()
	if not bs.is_empty():
		(bs[clampi(at, 0, bs.size() - 1)] as Button).grab_focus()

func _buttons() -> Array:
	var out: Array = []
	for c in get_children():
		if not c.is_queued_for_deletion():   # not those of the screen that is just going
			out.append_array(c.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled and b.focus_mode != Control.FOCUS_NONE))
	return out

func _unhandled_input(e: InputEvent) -> void:
	if is_sheet and e.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()   # or Game would open it again at once
		_sheet_done.call()
	elif is_sheet and chest_ui != null and InputSetup.pad and ["ui_prev", "ui_next", "ui_tab"].any(func(a: String) -> bool: return e.is_action_pressed(a)):
		get_viewport().set_input_as_handled()
		if e.is_action_pressed("ui_tab"): chest_ui.other_tab()
		else: chest_ui.turn(1 if e.is_action_pressed("ui_next") else -1)
	elif open and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")) and _back.is_valid():
		get_viewport().set_input_as_handled()
		_back.call()

func close() -> void:
	for c in get_children():
		c.queue_free()
	open = false
	is_sheet = false
	_side = null
	_back = Callable()
	get_tree().paused = false

## scene: a painting (art/ui/scene_<name>.jpg) across the top of the screen, `high` px of it.
func _panel(title: String, width: float = 560.0, back: Callable = Callable(), scene: String = "", high: float = 120.0) -> VBoxContainer:
	if InputSetup.pad:   # the same screen made anew after a press: he stays on the button he was on
		var held := _buttons().find(get_viewport().gui_get_focus_owner()) if open and title == _title else 0
		get_viewport().gui_release_focus()
		_focus.call_deferred(maxi(held, 0))
	_title = title
	for c in get_children():
		c.queue_free()
	open = true
	is_sheet = false
	_side = null
	_back = back
	get_tree().paused = true
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.7)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	if get_parent() is Game and (get_parent() as Game).scene == null:      # over the title: its painting stays, darker
		var far := TextureRect.new()
		far.texture = WeaponArt.world("title")
		far.set_anchors_preset(Control.PRESET_FULL_RECT)
		far.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		far.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(far)
		bg.color.a = 0.6
	add_child(bg)
	var pc := PanelContainer.new()
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.theme = UiTheme.get_theme()
	pc.custom_minimum_size = Vector2(width, 0)
	pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	pc.resized.connect(func() -> void:   # never past the screen's edge: a long text makes the whole panel a little smaller
		var room := get_viewport().get_visible_rect().size - Vector2(12, 12)
		pc.pivot_offset = pc.size / 2.0
		pc.scale = Vector2.ONE * minf(1.0, minf(room.x / pc.size.x, room.y / pc.size.y)))
	add_child(pc)
	var m := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 18)
	pc.add_child(m)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 8)
	m.add_child(_box)
	if scene != "": _box.add_child(_painting(scene, high))
	if title != "":
		_box.add_child(UiTheme.title_label(title))
		_box.add_child(UiTheme.flourish(minf(width * 0.6, 420.0)))
	return _box

## A wide painting whose lower edge goes down into the dark.
func _painting(scene: String, high: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, high)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.draw.connect(func() -> void:
		var tex := WeaponArt._load("res://art/ui/scene_%s.jpg" % scene)
		if tex == null: return
		var part := c.size / maxf(c.size.x / tex.get_width(), c.size.y / tex.get_height())
		c.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, c.size), Rect2((tex.get_size() - part) * Vector2(0.5, {"victory": 0.12, "table": 0.16, "defeat": 0.2}.get(scene, 0.42)), part))
		var dark := Color(0.05, 0.035, 0.035)
		var gone := Color(dark, 0.0)
		c.draw_polygon(PackedVector2Array([Vector2(0, c.size.y * 0.55), Vector2(c.size.x, c.size.y * 0.55), c.size, Vector2(0, c.size.y)]), PackedColorArray([gone, gone, dark, dark]))
		for side in 2:
			var a := 0.0 if side == 0 else c.size.x
			var b := c.size.x * (0.12 if side == 0 else 0.88)
			c.draw_polygon(PackedVector2Array([Vector2(a, 0), Vector2(b, 0), Vector2(b, c.size.y), Vector2(a, c.size.y)]), PackedColorArray([dark, gone, gone, dark])))
	return c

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
	b.custom_minimum_size = Vector2(320, 44)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_box.add_child(b)
	return b

# --- screens -------------------------------------------------------------------
func main_menu(has_save: bool, on_continue: Callable, on_new: Callable, on_settings: Callable, on_quit: Callable) -> void:
	for c in get_children():
		c.queue_free()
	open = true
	_back = Callable()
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
	_panel("Settings", 560.0, on_back)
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
	_button("Pictures a second: %s" % ("as many as the screen can show" if save.settings.fps == 1 else "%d, smooth and cool" % Game.calm(DisplayServer.screen_get_refresh_rate())), func() -> void:
		save.settings.fps = 1 - (save.settings.fps as int)
		Game.pace(save.settings as Dictionary)
		settings(save, on_back))
	_button("Back", on_back)

## Esc. In a run it is the inventory, with these three ways on at its foot (ChestUi); elsewhere a small menu.
func pause(on_resume: Callable, on_settings: Callable, on_hub: Callable, run: RunController = null, save: Dictionary = {}) -> void:
	if run != null:
		sheet(save, run.player, on_resume, run, [["Resume", on_resume], ["Settings", on_settings], ["Abandon the run", on_hub]])
		return
	_panel("Paused", 560.0, on_resume, "pause", 150.0)
	_button("Resume", on_resume)
	_button("Settings", on_settings)
	_button("Leave to the title screen", on_hub)

## The lobby's gate: the normal dungeon, or an enhanced rift at a chosen level for one keystone.
func rift_gate(save: Dictionary, on_enter: Callable, on_back: Callable, level: int = -1, terms: Array = []) -> void:
	_panel("The Rift Gate", 860.0, on_back)
	_button("Enter the dungeon", func() -> void: on_enter.call(0))
	_label("%d floors, each somewhere else and guarded by someone else. Closing it earns a keystone." % RiftData.FLOORS, 15)
	var keys: int = save.keystones
	var top := mini((save.rift_best as int) + 1, RiftData.MAX_LEVEL)
	var lv := clampi(level if level > 0 else top, 1, top)
	_box.add_child(UiTheme.title_label("Enhanced rift", 24))
	_label("Keystones: %d      Highest level closed: %d of %d" % [keys, save.rift_best, RiftData.MAX_LEVEL], 17)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	_box.add_child(row)
	var again := func(l: int, t: Array) -> void: rift_gate(save, on_enter, on_back, clampi(l, 1, top), t)
	for st in [["-10", -10], ["-1", -1]]:
		row.add_child(_small(st[0] as String, lv > 1, func() -> void: again.call(lv + (st[1] as int), terms)))
	var big := UiTheme.title_label("Level %d" % lv, 32)
	big.custom_minimum_size = Vector2(210, 0)
	row.add_child(big)
	for st in [["+1", 1], ["+10", 10]]:
		row.add_child(_small(st[0] as String, lv < top, func() -> void: again.call(lv + (st[1] as int), terms)))
	var ep := RiftData.powers(lv) + WagerData.plus(terms, "elite")
	_label("Enemies: x%.1f health, x%.1f damage.  Elites carry %d power%s, bosses %d.\nItems found here are level %d (+%d%%), shards +%d%%." % [
		RiftData.hp_mult(lv, 0) * WagerData.times(terms, "hp"), RiftData.dmg_mult(lv, 0) * WagerData.times(terms, "threat"), ep, "" if ep == 1 else "s", RiftData.boss_powers(lv) + WagerData.plus(terms, "boss"),
		lv, roundi((RiftData.item_mult(lv) - 1.0) * 100.0), roundi((RiftData.shard_mult(lv) * WagerData.pays(terms) - 1.0) * 100.0)], 15)
	var how := ["Accept up to three.", "1 accepted: every roll is thrown twice, the best kept.", "2 accepted: every roll is thrown three times, the best kept.", "3 accepted: every roll is thrown four times, the best kept."]
	_box.add_child(_line("The demon's terms. Each makes the rift crueller, pays more shards and gives luckier items.  %s" % how[terms.size()], UiTheme.GOLD, 15))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 4)
	_box.add_child(g)
	for t in WagerData.TERMS:
		var d: Dictionary = WagerData.TERMS[t]
		var on := terms.has(t)
		var b := Button.new()
		b.theme_type_variation = "PlateButton"
		b.add_theme_font_override("font", UiTheme.get_theme().default_font)       # two lines to read, not a name
		b.toggle_mode = true
		b.button_pressed = on
		b.set_meta("term", t)
		b.text = "%s%s  (+%d%% shards)\n%s" % ["ACCEPTED: " if on else "", d.name, roundi((d.pays as float) * 100.0), d.text]
		b.add_theme_font_size_override("font_size", 14)
		for st in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color"]:
			if on: b.add_theme_color_override(st, Color(1.0, 0.5, 0.35))
		b.custom_minimum_size = Vector2(396, 0)
		b.disabled = keys < 1 or (not on and terms.size() >= WagerData.MOST)
		b.pressed.connect(func() -> void: again.call(lv, terms.filter(func(o: String) -> bool: return o != t) if on else terms + [t]))
		g.add_child(b)
	var go := _button("Open the enhanced rift (1 keystone)" if keys > 0 else "You need a keystone: close the dungeon first", func() -> void: on_enter.call(lv, terms))
	go.disabled = keys < 1
	_label("Close it and the keystone comes back, with the next level open. Fall, and it is spent.", 14)
	_button("Back", on_back)

## The Wager Table: an item from everything he has found, and shards to throw its lines again. Whatever the throw gives is saved at once.
## said: what the last throw did, [text, 1 better / -1 worse] each.
var _wager: Dictionary = {"text": "", "page": 0}
func wager_table(save: Dictionary, on_done: Callable, uid: String = "", said: Array = []) -> void:
	_panel("The Wager Table", 1180.0, on_done, "table", 84.0)
	var items: Dictionary = save.items
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	_box.add_child(row)
	var left := VBoxContainer.new()
	row.add_child(left)
	left.add_child(_line("Your chest", UiTheme.GOLD, 19))
	var shelf := VBoxContainer.new()
	shelf.custom_minimum_size = Vector2(490, 0)
	var having := {}
	for it in items.values(): having[it.id] = it.id
	var fill := func(self_: Callable) -> void:
		for c in shelf.get_children():
			shelf.remove_child(c)
			c.queue_free()
		var all := Chest.find(save, {"text": _wager.text, "sort": 1})
		var pages := maxi(ceili(all.size() / 30.0), 1)
		_wager.page = clampi(_wager.page as int, 0, pages - 1)
		var grid := GridContainer.new()
		grid.columns = 6
		grid.custom_minimum_size = Vector2(0, 390)
		for g in ["h_separation", "v_separation"]: grid.add_theme_constant_override(g, 5)
		shelf.add_child(grid)
		for u in all.slice((_wager.page as int) * 30, ((_wager.page as int) + 1) * 30):
			var it: Dictionary = items[u]
			var b := _item_tile(it, "On the table" if u == uid else ("Sealed" if it.sealed else ""), u == uid)
			_hover(b, it, null, having)
			b.pressed.connect(func() -> void: wager_table(save, on_done, u))
			grid.add_child(b)
		var foot := HBoxContainer.new()
		shelf.add_child(foot)
		for q in [["<", -1, _wager.page > 0], [">", 1, _wager.page < pages - 1]]:
			foot.add_child(_small(q[0], q[2], func() -> void:
				_wager.page += q[1]
				self_.call(self_)))
		foot.add_child(_line("  Page %d of %d" % [_wager.page + 1, pages], MUTED, 15))
		(foot.get_child(2) as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	var find := LineEdit.new()
	find.placeholder_text = "Search: a name, a stat, a set"
	find.text = _wager.text
	find.text_changed.connect(func(x: String) -> void:
		_wager.text = x
		_wager.page = 0
		fill.call(fill))
	left.add_child(find)
	left.add_child(shelf)
	fill.call(fill)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(620, 0)
	right.add_theme_constant_override("separation", 7)
	row.add_child(right)
	right.add_child(_line("You have %d shards" % save.shards, UiTheme.GOLD, 19))
	if items.has(uid):
		_stakes(save, uid, right, said, on_done)
	else:
		for ln in ["1.  Choose an item from your chest.", "2.  Pay shards to reroll its stats. Each can come out better or worse, and there is no going back.", "3.  A primal item's stats stay perfect: only which stat it is changes."] if not items.is_empty() else ["Nothing to wager yet. Bring back an item from the rifts."]:
			right.add_child(_line(ln, Color(0.86, 0.81, 0.72), 18))
	_button("Leave the table", on_done)

func _stakes(save: Dictionary, uid: String, v: VBoxContainer, said: Array, on_done: Callable) -> void:
	var item: Dictionary = save.items[uid]
	var id: String = item.id
	var cost := WagerData.stake(id, item)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# paid, thrown and on disk before he sees it: nothing to undo by quitting
	var settle := func(price: int, throw: Callable) -> void:
		if (save.shards as int) < price:
			return
		save.shards = (save.shards as int) - price
		var news: Array = throw.call()
		SaveService.save_data(save)
		wager_table(save, on_done, uid, news)
	var again := func(which: Array) -> Array:      # these lines thrown again, and how each came out
		var out := []
		for i in which:
			var was: Array = item.lines[i]
			WagerData.restake(rng, id, item, i)
			var now: Array = item.lines[i]
			out.append(["%s  became  %s" % [_says(was, item), _says(now, item)], signi(int(now[1]) - int(was[1]))])
		return out
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	var ic := TextureRect.new()
	ic.texture = WeaponArt.relic_icon(id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.add_child(socket(ic, 84.0, ItemData.color(item)))
	var nm := VBoxContainer.new()
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(nm)
	nm.add_child(_line(ItemData.title(item), ItemData.color(item), 22))
	nm.add_child(_line("%s    Level %d    Luck %d%%%s" % [ItemData.sort_of(item), item.level, ItemData.luck_of(item), "    Sealed" if item.sealed else ""], MUTED if ItemData.rank_of(item) == 0 else ItemData.RANK_COLOR[ItemData.rank_of(item)], 15))
	nm.add_child(_line("Always: " + RelicsData.describe(ItemData.own(id, item)), STAT_BLUE, 14))
	var open := range((item.lines as Array).size()).filter(func(i: int) -> bool: return WagerData.can_stake(item, i))
	if (item.lines as Array).is_empty(): v.add_child(_line("This one has no stats that can be rerolled.", MUTED, 16))
	for i in (item.lines as Array).size():
		var ln: Array = item.lines[i]
		var plate := PanelContainer.new()
		plate.add_theme_stylebox_override("panel", UiTheme.box(Color(0.07, 0.05, 0.05, 0.85), Color(0.36, 0.28, 0.18), 1, 12, 3))
		v.add_child(plate)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 14)
		plate.add_child(r)
		var told: Array = ItemData.describe(item)[i]
		var txt := VBoxContainer.new()
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.add_theme_constant_override("separation", 0)
		r.add_child(txt)
		txt.add_child(_line(("Demonic: " if told[2] else "") + _says(ln, item), roll_color(ln[1] as int, told[2] as bool), 18))
		txt.add_child(_line("can be " + (told[0] as String).get_slice("   [", 1).trim_suffix("]"), MUTED, 13))
		var bar := Control.new()      # how good the throw was
		bar.custom_minimum_size = Vector2(110, 0)
		bar.draw.connect(func() -> void: UiTheme.bar(bar, Rect2(2, bar.size.y * 0.5 - 6, 106, 12), int(ln[1]) / 100.0, roll_color(ln[1] as int, told[2] as bool)))
		r.add_child(bar)
		if open.has(i):
			var b := _plate(r, "Reroll: %d shards" % cost, (save.shards as int) >= cost, func() -> void: settle.call(cost, again.bind([i])))
			b.custom_minimum_size = Vector2(186, 0)
			_tip(b, "It could become: " + ", ".join(WagerData.open_stats(id, item, i).map(func(s: String) -> String: return _says([s, 50, 0], item))))
	if open.size() > 1:
		_plate(v, "Reroll all %d stats: %d shards" % [open.size(), cost * open.size()], (save.shards as int) >= cost * open.size(), func() -> void: settle.call(cost * open.size(), again.bind(open)))
	for s in said: v.add_child(_line(("" if (s[0] as String).begins_with("The") or s[1] == 0 else ("Better roll:  " if s[1] > 0 else "Worse roll:  ")) + (s[0] as String), Color(0.45, 0.95, 0.4) if s[1] > 0 else (Color(1.0, 0.42, 0.32) if s[1] < 0 else UiTheme.GOLD), 16))
	if item.sealed:
		v.add_child(_line("Its last bet is made: it cannot be wagered again.", MUTED, 15))
		return
	var last := cost * WagerData.LAST_BET
	var bet := PanelContainer.new()
	bet.add_theme_stylebox_override("panel", UiTheme.box(Color(0.16, 0.025, 0.02, 0.9), Color(0.62, 0.16, 0.1), 1, 12, 3))
	v.add_child(bet)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 14)
	bet.add_child(bh)
	var bv := VBoxContainer.new()
	bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bv.add_theme_constant_override("separation", 1)
	bh.add_child(bv)
	bv.add_child(_line("Win (50%): one more stat, twice as strong", Color(0.45, 0.95, 0.4), 16))
	bv.add_child(_line("Lose (50%): one of its stats is gone", Color(1.0, 0.42, 0.32), 16))
	bv.add_child(_line("Once for each item: win or lose, it is sealed.", MUTED, 14))
	_plate(bh, "The Last Bet: %d shards" % last, (save.shards as int) >= last, func() -> void: settle.call(last, func() -> Array:
		var had: Array = (item.lines as Array).duplicate()
		if WagerData.last_bet(rng, id, item): return [["The demon pays: " + _says(item.lines[-1], item), 1]]
		var gone := had.filter(func(l: Array) -> bool: return not (item.lines as Array).has(l))
		return [["The demon takes " + (_says(gone[0], item) if not gone.is_empty() else "nothing: there was nothing left"), -1]])).custom_minimum_size = Vector2(230, 0)

## A rolled line in words, at its item's level.
static func _says(line: Array, item: Dictionary) -> String:
	return RelicsData.describe({line[0]: ItemData.value(line, item)})

func _plate(v: Node, text: String, on: bool, cb: Callable) -> Button:
	var b := _take(v, text, cb)
	b.theme_type_variation = "PlateButton"
	b.disabled = not on
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b

## An item one can press. says: a word over its foot; on: it is the chosen one, or worn. An ancient or primal one says so over its head.
func _item_tile(it: Dictionary, says: String, on: bool) -> Button:
	var b := Button.new()
	b.set_meta("item", it.get("uid", it.id))
	b.icon = WeaponArt.relic_icon(it.id as String)
	var rank := ItemData.rank_of(it)
	_tile(b, ItemData.RANK_COLOR[rank] if rank > 0 else ItemData.color(it), on)
	b.expand_icon = true
	b.custom_minimum_size = Vector2(67, 67)
	for q in [[says, Control.PRESET_BOTTOM_WIDE, UiTheme.GOLD if on else Color(0.8, 0.74, 0.7)], [ItemData.RANKS[rank].name, Control.PRESET_TOP_WIDE, ItemData.RANK_COLOR[rank]]]:
		if q[0] == "": continue
		var l := _line(q[0], q[2], 12)
		l.set_anchors_and_offsets_preset(q[1])
		l.grow_vertical = Control.GROW_DIRECTION_BEGIN if q[1] == Control.PRESET_BOTTOM_WIDE else Control.GROW_DIRECTION_END
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if q[1] == Control.PRESET_BOTTOM_WIDE: l.offset_bottom = -5.0
		else: l.offset_top = 3.0
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
	return b

func _small(text: String, on: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.theme_type_variation = "PlateButton"
	b.text = text
	b.disabled = not on
	b.custom_minimum_size = Vector2(64, 0)
	b.pressed.connect(cb)
	return b

## The Altar of Paths: who goes down, which four of his spells he takes, and how each is enhanced. spell: the one looked at;
## tab "armor": the armourer's things instead.
func altar(save: Dictionary, on_done: Callable, spell: String = "", tab: String = "") -> void:
	var cls: String = save["class"]
	var tree := GemData.of(save, cls)
	var c := ClassData.get_def(cls)
	ClassData.fuel = ClassData.fuel_of(cls)
	if SkillsData.spell(cls, spell).is_empty(): spell = tree.bar[0]
	_panel("", 1236.0, on_done)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	_box.add_child(top)
	for id in ClassData.ORDER:
		var b := Button.new()
		b.set_meta("class", id)
		b.clip_contents = true
		b.custom_minimum_size = Vector2(172, 96)
		var here: bool = id == cls and tab == ""
		_tile(b, ClassData.get_def(id).color as Color if here else Color(0.5, 0.45, 0.42), here)
		var pic := TextureRect.new()
		pic.texture = WeaponArt.face(id)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 9)
		pic.modulate = Color.WHITE if here else Color(0.5, 0.48, 0.5)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
		var l := _line(ClassData.get_def(id).name as String, UiTheme.GOLD if here else Color(0.85, 0.78, 0.68), 16)
		l.add_theme_font_override("font", UiTheme.display())
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.grow_vertical = Control.GROW_DIRECTION_BEGIN
		l.offset_bottom = -9.0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 8)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		b.pressed.connect(func() -> void:
			save["class"] = id
			SaveService.save_data(save)
			altar(save, on_done))
		top.add_child(b)
	var purse := VBoxContainer.new()
	purse.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	purse.alignment = BoxContainer.ALIGNMENT_CENTER
	purse.add_theme_constant_override("separation", 6)
	top.add_child(purse)
	var sh := _line("%d shards" % save.shards, UiTheme.GOLD, 20)
	sh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	purse.add_child(sh)
	_plate(purse, "Armour" if tab == "" else "Back to the spells", true, func() -> void: altar(save, on_done, spell, "armor" if tab == "" else ""))
	if tab == "armor":
		_armor(save, func() -> void: altar(save, on_done, spell, tab))
		_button("Close", on_done)
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	_box.add_child(row)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(566, 0)
	left.add_theme_constant_override("separation", 7)
	row.add_child(left)
	left.add_child(_line("%s, %s" % [c.name, (c.title as String).left(1).to_lower() + (c.title as String).substr(1)], c.color as Color, 21))
	left.add_child(_line(c.blurb as String, Color(0.86, 0.81, 0.72), 15))
	left.add_child(_line("He takes these four", UiTheme.GOLD, 17))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 14)
	left.add_child(bar)
	for i in SkillsData.BAR: bar.add_child(_spell_tile(save, on_done, SkillsData.spell(cls, tree.bar[i] as String), tree, 84.0, "QWER"[i], tree.bar[i] == spell))
	left.add_child(_line("All he knows", UiTheme.GOLD, 17))
	var grid := GridContainer.new()
	grid.columns = 6 if SkillsData.of(cls).size() <= 12 else 7
	grid.add_theme_constant_override("h_separation", 10 if grid.columns == 6 else 8)
	grid.add_theme_constant_override("v_separation", 8)
	left.add_child(grid)
	for s in SkillsData.of(cls): grid.add_child(_spell_tile(save, on_done, s as Dictionary, tree, 84.0 if grid.columns == 6 else 73.0, "", s.id == spell))
	_spell_side(save, on_done, spell, row)
	var many := (tree.own as Dictionary).size()
	left.add_child(_line("%d of %d enhancements learned%s" % [many, SkillsData.of(cls).size() * SkillsData.RUNES, ". For good: " + GemData.describe(GemData.mods_for(tree)) if many > 0 else ". Each one learned also makes the class a little stronger for good."], MUTED, 14))
	_button("Close", on_done)

## A spell in its socket: its key if it lies on the bar, and a stone for each enhancement learned.
func _spell_tile(save: Dictionary, on_done: Callable, s: Dictionary, tree: Dictionary, side: float, key: String, on: bool) -> Button:
	var b := Button.new()
	b.set_meta("spell", s.id)
	b.custom_minimum_size = Vector2(side, side)
	b.icon = WeaponArt.skill_icon(s.id as String)
	b.expand_icon = true
	_tile(b, s.col as Color, on)
	var at: int = (tree.bar as Array).find(s.id)
	var word := key if key != "" else ("QWER"[at] if at >= 0 else "")
	var rune := SkillsData.rune_of(s.id as String, tree)
	b.draw.connect(func() -> void:
		var f := UiTheme.display()
		if word != "":
			b.draw_rect(Rect2(side * 0.5 - 11, side - 13, 22, 16), Color(0.06, 0.04, 0.035))
			b.draw_rect(Rect2(side * 0.5 - 11, side - 13, 22, 16), GOLD_RIM, false, 1.0)
			b.draw_string(f, Vector2(side * 0.5 - 11, side), word, HORIZONTAL_ALIGNMENT_CENTER, 22, 12, UiTheme.GOLD)
		for k in SkillsData.RUNES:
			if GemData.has(tree, s.id as String, k): b.draw_circle(Vector2(16.0 + 11.0 * k, 15.0), 4.2, Color(0, 0, 0, 0.8))
			if GemData.has(tree, s.id as String, k): b.draw_circle(Vector2(16.0 + 11.0 * k, 15.0), 3.0, (s.runes[k].get("col", s.col) as Color).lightened(0.3) if k == rune else Color(0.55, 0.5, 0.45)))
	_tip(b, "%s\n%s" % [s.name, SkillsData.TAG_SAY[s.tag].left(1).to_upper() + (SkillsData.TAG_SAY[s.tag] as String).substr(1)])
	b.pressed.connect(func() -> void: altar(save, on_done, s.id as String))
	return b
const GOLD_RIM := Color(0.62, 0.47, 0.24)

## The spell looked at: what it does, where it lies, and its four enhancements.
func _spell_side(save: Dictionary, on_done: Callable, id: String, row: HBoxContainer) -> void:
	var cls: String = save["class"]
	var tree := GemData.of(save, cls)
	var raw := SkillsData.spell(cls, id)
	var rune := SkillsData.rune_of(id, tree)
	var s := SkillsData.with_rune(raw, rune)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(600, 0)
	v.add_theme_constant_override("separation", 7)
	row.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	v.add_child(head)
	var ic := TextureRect.new()
	ic.texture = WeaponArt.skill_icon(id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.add_child(socket(ic, 100.0, raw.col as Color))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 1)
	head.add_child(words)
	words.add_child(_line(raw.name as String, UiTheme.GOLD, 23))
	words.add_child(_line("%s   %s   Cooldown %s s%s" % [(SkillsData.TAG_SAY[raw.tag] as String).left(1).to_upper() + (SkillsData.TAG_SAY[raw.tag] as String).substr(1), ("Brings %d %s" % [s.gain, ClassData.fuel.name]) if s.has("gain") else ("%s %d" % [ClassData.fuel.name, s.cost]) if (s.cost as float) > 0.0 else "Costs nothing", GemData.num(s.cd as float), "   Damage %d%%" % roundi((s.mult as float) * 100.0) if (s.get("mult", 0.0) as float) > 0.0 else ""], STAT_BLUE, 14))
	words.add_child(_line(raw.text as String, Color(0.88, 0.83, 0.75), 16))
	var lay := HBoxContainer.new()
	lay.add_theme_constant_override("separation", 8)
	v.add_child(lay)
	var say := _line("Put it on", MUTED, 15)
	say.autowrap_mode = TextServer.AUTOWRAP_OFF
	say.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lay.add_child(say)
	for i in SkillsData.BAR:
		var b := _plate(lay, "QWER"[i], tree.bar[i] != id, func() -> void:
			GemData.lay(save, cls, id, i)
			SaveService.save_data(save)
			altar(save, on_done, id))
		b.set_meta("lay", i)
		b.custom_minimum_size = Vector2(64, 0)
	v.add_child(_line("Enhancements: one in use at a time", UiTheme.GOLD, 17))
	for k in SkillsData.RUNES:
		var r: Dictionary = raw.runes[k]
		var has := GemData.has(tree, id, k)
		var on := rune == k
		var plate := PanelContainer.new()
		plate.set_meta("rune", k)
		plate.add_theme_stylebox_override("panel", UiTheme.box(Color(0.12, 0.08, 0.05, 0.92) if on else Color(0.07, 0.05, 0.05, 0.85), Color(1.0, 0.76, 0.34) if on else (Color(0.5, 0.38, 0.22) if has else Color(0.27, 0.22, 0.18)), 2 if on else 1, 10, 3))
		v.add_child(plate)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		plate.add_child(h)
		h.add_child(_stone(k, r.get("col", raw.col) as Color, has))
		var t := VBoxContainer.new()
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.add_theme_constant_override("separation", 0)
		h.add_child(t)
		t.add_child(_line(r.name as String, UiTheme.GOLD if on else (UiTheme.INK if has else Color(0.72, 0.67, 0.62)), 17))
		t.add_child(_line((r.say as String).left(1).to_upper() + (r.say as String).substr(1), Color(0.8, 0.76, 0.7) if has else Color(0.62, 0.58, 0.55), 15))
		var price := GemData.cost(tree, id)
		var b := _plate(h, ("In use" if on else "Use") if has else "Unlock: %d" % price, not on and (has or (save.shards as int) >= price), func() -> void:
			if has: GemData.pick(save, cls, id, k)
			else: GemData.buy(save, cls, id, k)
			SaveService.save_data(save)
			altar(save, on_done, id))
		b.custom_minimum_size = Vector2(142, 0)

## The four marks an enhancement can bear, cut into a stone: blood, wind, rock, moon.
const MARKS: Array = [[[Vector2(0, -0.5), Vector2(0, 0.5)], [Vector2(0, -0.5), Vector2(0.32, -0.18), Vector2(0, 0.08)]], [[Vector2(-0.3, 0.5), Vector2(-0.3, -0.5), Vector2(0.3, 0.5), Vector2(0.3, -0.5)]],
	[[Vector2(-0.32, 0.5), Vector2(0, 0.05), Vector2(0.32, 0.5)], [Vector2(0, 0.05), Vector2(-0.3, -0.22), Vector2(0, -0.5), Vector2(0.3, -0.22), Vector2(0, 0.05)]], [[Vector2(0, 0.5), Vector2(0, -0.5)], [Vector2(-0.34, -0.42), Vector2(0, -0.05), Vector2(0.34, -0.42)]]]
func _stone(k: int, col: Color, lit: bool) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(48, 48)
	c.draw.connect(func() -> void:
		var m := c.size * 0.5
		var hexa := func(r: float) -> PackedVector2Array: return PackedVector2Array(range(6).map(func(i: int) -> Vector2: return m + Vector2.from_angle(TAU * i / 6.0 + 0.5236) * r))
		c.draw_colored_polygon(hexa.call(23.0), Color(0.5, 0.38, 0.2) if lit else Color(0.24, 0.2, 0.17))
		c.draw_colored_polygon(hexa.call(20.5), Color(0.1, 0.085, 0.09))
		c.draw_colored_polygon(hexa.call(17.0), Color(0.17, 0.15, 0.155))
		var g := col.lightened(0.25) if lit else Color(0.36, 0.33, 0.32)
		for l in MARKS[k]:
			var pts := PackedVector2Array((l as Array).map(func(p: Vector2) -> Vector2: return m + p * 22.0))
			if lit: c.draw_polyline(pts, Color(col, 0.35), 8.0, true)
			c.draw_polyline(pts, g, 3.0, true))
	return c

func _armor(save: Dictionary, again: Callable) -> void:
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
			b.theme_type_variation = "PlateButton"
			b.add_theme_font_override("font", UiTheme.get_theme().default_font)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_color_override("font_color", WeaponsData.TIER_COLORS[t] as Color)
			b.text = "%s\n%s\n%s" % [ArmorData.name_of(pid), GemData.describe(ArmorData.mods_of(pid)).replace(", ", "\n"), "(worn)" if worn else ("Equip" if has else "[%d]" % cost)]
			b.icon = WeaponArt._load("res://art/icons/armor/%s.png" % pid)
			b.add_theme_constant_override("icon_max_width", 58)
			b.disabled = worn or (not has and (save.shards as int) < cost)
			b.pressed.connect(func() -> void:
				if not has:
					save.shards = (save.shards as int) - cost
					(ar.owned as Array).append(pid)
				(ar.equipped as Dictionary)[slot] = pid
				SaveService.save_data(save)
				get_tree().call_group("player", "set_gear", ar.equipped)
				again.call())
			row.add_child(b)

const STAT_BLUE := Color(0.5, 0.62, 1.0)
const MUTED := Color(0.62, 0.58, 0.52)

const WORN_HUE := Color(1.0, 0.62, 0.5)
const NEW_HUE := Color(0.6, 0.9, 0.6)

## Something great on the ground: what he wears in its place to the left (nothing worn: nothing shown), the find to the right. Wear it, keep it
## for the chest, break it for shards, or leave it lying (it comes along anyway when he leaves the floor).
func loot(item: Dictionary, rs: RunState, on_take: Callable, on_keep: Callable, on_salvage: Callable, on_leave: Callable) -> void:
	var leave := func() -> void:
		close()
		on_leave.call()
	_panel("", 0.0, leave)
	_versus(item, rs, "You found", func(sl: String) -> void:
		close()
		on_take.call(sl))
	var full := rs.slots_for(item.id as String).all(func(sl: String) -> bool: return rs.relics.has(sl))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	_box.add_child(foot)
	var keep := _take(foot, "Keep it for the chest", func() -> void:
		close()
		on_keep.call())
	_take(foot, "Dismantle it (+%d shards)" % ItemData.shards(item), func() -> void:
		close()
		on_salvage.call())
	_take(foot, "Leave it", leave)
	for b in foot.get_children(): (b as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# a second press by mistake must not take off what he wears
	(keep if full else _box.find_children("*", "Button", true, false)[0] as Button).grab_focus.call_deferred()

## The slot is taken: the new one, and what he wears there, with its picture and all. on_yes(slot); keeping it goes back.
func swap(copy: Dictionary, rs: RunState, on_yes: Callable, on_no: Callable) -> void:
	_panel("Take off what you are wearing?", 0.0, on_no)
	_versus(copy, rs, "The new one", on_yes)
	var keep := _button("Keep what I am wearing", on_no)
	keep.grab_focus.call_deferred()

## Side by side: what he wears in its place, to the left; what he could put on, to the right. An empty place is not shown.
## on_slot(slot): he puts it on there.
func _versus(copy: Dictionary, rs: RunState, head: String, on_slot: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_box.add_child(row)
	var id: String = copy.id
	var on: Variant = rs.relics.find_key(id) if RelicsData.great(id) else null
	var slots: Array = [on] if on != null else rs.slots_for(id) as Array
	var worn := slots.filter(func(sl: String) -> bool: return rs.relics.has(sl))
	var which := worn.size() == slots.size() and slots.size() > 1   # both fingers taken: he says which ring goes
	for sl in worn:
		var old: String = rs.relics[sl]
		var card := _brief(ItemData.of(rs.items.get(sl, 0), old), "You are wearing", WORN_HUE)
		row.add_child(card)
		var sid: String = RelicsData.get_def(old).set
		if sid != "" and old != id:
			var without := rs.seen().duplicate()
			without.erase(sl)
			card.get_child(0).add_child(_line("%s: %d/%d now, %d/%d without it" % [RelicsData.SETS[sid].name, RelicsData.set_count(rs.seen(), sid), RelicsData.set_size(sid), RelicsData.set_count(without, sid), RelicsData.set_size(sid)], RelicsData.RARITY_COLOR.set, 14))
		if which: _take(card.get_child(0), "Take it off, wear the new one", func() -> void: on_slot.call(sl)).set_meta("slot", sl)
	var new := _brief(copy, head, NEW_HUE, rs.seen())
	row.add_child(new)
	if not which:
		var to: String = slots[0]
		_take(new.get_child(0), "Wear it" if worn.size() < slots.size() else "Wear the new one", func() -> void: on_slot.call(to)).set_meta("slot", to)
	for c in row.get_children(): (c as Control).custom_minimum_size.x = 430.0 if worn.size() < 2 else 310.0
	new.custom_minimum_size.x = 480.0 if RelicsData.get_def(id).set == "" else (620.0 if worn.size() < 2 else 520.0)      # a set has much to say

## What a set gives at its step i (0: two pieces, 1: four, 2: six).
static func _tier_says(sid: String, i: int) -> String:
	return ". ".join([RelicsData.describe(RelicsData.SETS[sid][["two", "four", "six"][i]] as Dictionary), LegendData.tier_text(sid, i)].filter(func(t: String) -> bool: return t != ""))

## An empty item card in a frame of that hue; its first child takes the lines.
func _card_box(hue: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(370, 0)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UiTheme.panel_box(26.0, true, hue.lerp(Color.WHITE, 0.45)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	pc.add_child(v)
	return pc

## An item's card: its name on a plate, its picture beside what it is, its stats, its power, its set piece by piece, its tale.
## having: what he has already (any key -> what it is), to count the set by; null: the set is only named.
func _brief(it: Dictionary, head: String, hue: Color, having: Variant = null) -> PanelContainer:
	var id: String = it.id
	var d := RelicsData.get_def(id)
	var rank := ItemData.rank_of(it)
	var col := ItemData.color(it)
	var rim: Color = ItemData.RANK_COLOR[rank] if rank > 0 else col
	var pc := _card_box(rim)
	var v := pc.get_child(0) as VBoxContainer
	if head != "":
		var h := _line(head, hue, 15)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(h)
	var plate := PanelContainer.new()
	var ps := UiTheme.box(Color(rim.r * 0.2, rim.g * 0.2, rim.b * 0.2, 0.92), Color(rim, 0.6), 1 + rank, 8, 2)
	plate.add_theme_stylebox_override("panel", ps)
	v.add_child(plate)
	var nl := _line(ItemData.title(it), col.lerp(Color.WHITE, 0.18), 20)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.add_theme_font_override("font", UiTheme.display())
	plate.add_child(nl)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	v.add_child(hb)
	var ic := TextureRect.new()
	ic.texture = WeaponArt.relic_icon(id)
	ic.set_meta("icon", id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(socket(ic, 104.0, col))
	var facts := VBoxContainer.new()
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.add_theme_constant_override("separation", 0)
	hb.add_child(facts)
	facts.add_child(_line("%s%s" % [ItemData.sort_of(it), "" if RelicsData.class_of(id) == "" else "  (%s)" % ClassData.get_def(RelicsData.class_of(id)).name], rim, 16))
	var lv := _line("Level %d" % it.level, Color.WHITE, 26)
	facts.add_child(lv)
	if not (it.lines as Array).is_empty(): facts.add_child(_line("Luck %d%%" % ItemData.luck_of(it), MUTED, 14))
	if it.sealed or it.get("wagered", false): facts.add_child(_line("Sealed by the Last Bet" if it.sealed else "Rerolled at the Wager Table", Color(1.0, 0.5, 0.36), 13))
	for part in RelicsData.describe(ItemData.own(id, it)).split(", "):      # its own stats, then what was rolled on it
		v.add_child(_point(part.left(1).to_upper() + part.substr(1), STAT_BLUE))
	for ln in ItemData.describe(it):
		v.add_child(_point(("Demonic: " if ln[2] else "") + (ln[0] as String), roll_color(ln[1] as int, ln[2] as bool)))
	for txt in LegendData.item_text(id):
		v.add_child(_point(txt as String, RelicsData.RARITY_COLOR.legendary))
	if d.set != "":
		if having == null: v.add_child(_line(RelicsData.SETS[d.set].name as String, col, 14))
		else:
			pc.custom_minimum_size.x = 540.0
			_set_says(v, id, having as Dictionary)
	if d.myth != "": v.add_child(_line(d.myth as String, Color(0.72, 0.58, 0.4), 13))
	var gap := Control.new()   # the buttons line up at the foot
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)
	return pc

## A line of a card with a small stone before it.
func _point(text: String, col: Color, size: int = 15) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	var dot := Control.new()
	dot.custom_minimum_size = Vector2(9, 0)
	dot.draw.connect(func() -> void: dot.draw_colored_polygon(PackedVector2Array([Vector2(0, 11), Vector2(4.5, 6.5), Vector2(9, 11), Vector2(4.5, 15.5)]), col.lerp(Color(0.8, 0.7, 0.5), 0.3)))
	h.add_child(dot)
	var l := _line(text, col, size)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h

## The set this item is of: how many of it he has (with this one), every piece by name, his in the light, and what each step gives.
func _set_says(v: VBoxContainer, id: String, having: Dictionary) -> void:
	var sid: String = RelicsData.get_def(id).set
	var green: Color = RelicsData.RARITY_COLOR.set
	var ids := having.values()
	var with := having.duplicate()
	if not ids.has(id): with["this"] = id
	var size := RelicsData.set_size(sid)
	var have := mini(RelicsData.set_count(with, sid), size)
	v.add_child(HSeparator.new())
	var title := _line("%s  (%d/%d)" % [RelicsData.SETS[sid].name, have, size], green, 17)
	title.set_meta("set", [have, size])
	v.add_child(title)
	var all_of := RelicsData.pieces(sid)
	v.add_child(_line("Any %d of its %d pieces make it whole. The places left over are free for a small set." % [size, all_of.size()] if size > 2 else "A small set: it goes with any great one.", Color(0.66, 0.72, 0.62), 13))
	var part := func(text: String, col: Color, size_: int, far: int) -> Label:
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", far)
		var l := _line(text, col, size_)
		m.add_child(l)
		v.add_child(m)
		return l
	var real := 0
	for pid in all_of:
		var d := RelicsData.get_def(pid)
		var his: bool = ids.has(pid) or pid == id
		var kept: bool = not his and owned.has(pid)
		real += int(his)
		part.call("%s%s" % [d.name, "" if his else ("  (in your chest)" if kept else ("  (%s)" if have >= size else "  (missing: %s)") % (RelicsData.KIND_NAME[d.kind] as String).to_lower())], Color(0.8, 0.95, 0.76) if his else (Color(0.95, 0.8, 0.45) if kept else Color(0.47, 0.45, 0.44)), 14, 14).set_meta("piece", [pid, his, kept])
	if have > real: part.call("%s: counts as one more" % RelicsData.get_def(RelicsData.JOKER).name, Color(0.8, 0.95, 0.76), 14, 14)
	for i in size / 2:
		var need := (i + 1) * 2
		var on := have >= need
		v.add_child(_line("(%d) Set:" % need, green if on else Color(0.55, 0.53, 0.5), 14))
		var says := _tier_says(sid, i)
		part.call(says.left(1).to_upper() + says.substr(1), Color(0.66, 0.88, 0.6) if on else Color(0.52, 0.5, 0.48), 13, 14)

## The colour of a roll: poor grey, fair white, good blue, great gold; a demonic line burns red.
static func roll_color(q: int, demon: bool) -> Color:
	if demon:
		return Color(1.0, 0.32, 0.22)
	return Color(0.62, 0.62, 0.66) if q < 35 else (Color(0.86, 0.86, 0.92) if q < 65 else (Color(0.5, 0.72, 1.0) if q < 90 else Color(1.0, 0.8, 0.3)))

func _take(v: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	v.add_child(b)
	return b

func _line(text: String, col: Color, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

const SHAPES: Dictionary = {"shoulders": "s_atlas", "head": "h_ajax", "amulet": "a_khepri", "arm_l": "m_heracles", "arm_r": "m_heracles", "torso": "t_beowulf", "ring_1": "r_tyr", "ring_2": "r_tyr", "pants": "p_orion", "legs": "l_vidar", "weapon": "w_sword_durendal"}
## small: for a row of them; an empty place is left without its name.
func _slot_box(rs: RunState, sl: String, small: bool = false) -> Control:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(92, 92)
	if sl == "":
		pc.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		return pc
	var id: String = rs.relics.get(sl, "")
	var d := RelicsData.get_def(id)
	var it := ItemData.of(rs.items.get(sl, 0), id)
	var rank := ItemData.rank_of(it)
	var col: Color = ItemData.RANK_COLOR[rank] if rank > 0 else RelicsData.RARITY_COLOR.get(d.get("rarity", ""), Color(0.3, 0.26, 0.22))
	pc.add_theme_stylebox_override("panel", UiTheme.slot_box(13.0 if not small else 7.0, col.lerp(Color.WHITE, 0.4) if id != "" else Color(0.72, 0.7, 0.7)))
	if id == "":        # empty: the shape of what belongs there, and its name
		var ghost := TextureRect.new()
		ghost.texture = WeaponArt.relic_icon(SHAPES[sl])
		ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ghost.modulate = Color(0.5, 0.46, 0.44, 0.5)
		pc.add_child(ghost)
		if small: return pc
		var l := _line(RelicsData.SLOT_NAME[sl] as String, Color(0.62, 0.55, 0.46), 12)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		l.size_flags_vertical = Control.SIZE_FILL
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		pc.add_child(l)
		return pc
	var ic := TextureRect.new()
	ic.texture = WeaponArt.relic_icon(id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(ic)
	pc.focus_mode = Control.FOCUS_ALL
	_hover(pc, it, rs)
	return pc

## A picture in a carved socket of that hue.
static func socket(ic: Control, side: float, hue: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(side, side)
	pc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", UiTheme.slot_box(side * 0.14, hue.lerp(Color.WHITE, 0.4)))
	pc.add_child(ic)
	return pc

## A button that is an item in its socket. on: he wears it.
static func _tile(b: Button, hue: Color, on: bool = false) -> void:
	var rest := hue.lerp(Color.WHITE, 0.6)
	b.add_theme_stylebox_override("normal", UiTheme.slot_box(8.0, rest if not on else rest * 1.5))
	b.add_theme_stylebox_override("hover", UiTheme.slot_box(8.0, rest * 1.7))
	b.add_theme_stylebox_override("pressed", UiTheme.slot_box(8.0, rest * 1.9))
	b.add_theme_stylebox_override("disabled", UiTheme.slot_box(8.0, Color(0.4, 0.4, 0.42)))
	b.add_theme_stylebox_override("focus", UiTheme.slot_box(8.0, Color(1.9, 1.6, 1.0, 0.55)))

## The card of whatever item the mouse (or the pad's focus) is on, at once, and to its left what he wears in that place. rs null: nothing to
## compare with (the wager table); having: the items to count a set by, instead of what he wears.
func _hover(c: Control, it: Dictionary, rs: RunState = null, having: Dictionary = {}) -> void:
	var id: String = it.id
	c.set_meta("hover", id)
	_card_on(c, func() -> void:
		var on := rs != null and rs.items.values().any(func(o: Variant) -> bool: return is_same(o, it))
		if rs != null and not on:
			var there: Array = [rs.relics.find_key(id)] if RelicsData.great(id) and rs.relics.values().has(id) else rs.slots_for(id)
			for sl in there:
				if rs.relics.has(sl): _card.add_child(_brief(ItemData.of(rs.items.get(sl, 0), rs.relics[sl] as String), "You are wearing", WORN_HUE))
		_card.add_child(_brief(it, "You are wearing this" if on else "", NEW_HUE, rs.seen() if rs != null else having)))

## A few lines in the same kind of card, wrapped (the engine's own tooltip runs off the screen).
func _tip(c: Control, text: String) -> void:
	_card_on(c, func() -> void:
		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(430, 0)
		pc.add_theme_stylebox_override("panel", UiTheme.panel_box(24.0, true))
		pc.add_child(_line(text, UiTheme.INK, 16))
		_card.add_child(pc))

## While the mouse or the focus is on c, a card beside it; fill puts what it says into _card.
func _card_on(c: Control, fill: Callable) -> void:
	var show_it := func() -> void:
		if is_instance_valid(_side):
			for n in _side.get_children(): n.queue_free()
			_card = HBoxContainer.new()
			fill.call()
			for n in _card.get_children().slice(0, -1): n.queue_free()      # what he wears there stands on the doll beside it
			_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			(_card.get_child(-1) as Control).custom_minimum_size.x = 0.0      # as wide as its place, however much a set has to say
			_side.add_child(_card)
			_card = null
			return
		_unhover()
		_card = HBoxContainer.new()
		_card.theme = UiTheme.get_theme()
		_card.add_theme_constant_override("separation", 6)
		_card.z_index = 100
		fill.call()
		for n in _card.find_children("*", "Control", true, false) + [_card]:
			(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE   # it never comes between the mouse and the items
		add_child(_card)
		_place.call_deferred(c)
	c.mouse_entered.connect(show_it)
	c.focus_entered.connect(show_it)
	c.mouse_exited.connect(_unhover)
	c.focus_exited.connect(_unhover)
	c.tree_exiting.connect(_unhover)

func _unhover() -> void:
	if is_instance_valid(_card):
		_card.queue_free()
	_card = null

## Beside the item, whichever side has room, and never off the screen.
func _place(c: Control) -> void:
	if not is_instance_valid(_card) or not is_instance_valid(c):
		return
	_card.reset_size()
	var at := c.get_global_rect()
	var view := get_viewport().get_visible_rect().size
	if _card.size.y > view.y - 12.0:   # a whole set's text: a little smaller rather than cut off
		_card.scale = Vector2.ONE * ((view.y - 12.0) / _card.size.y)
	var sz := _card.size * _card.scale
	var x := at.end.x + 10.0
	if x + sz.x > view.x - 6.0:
		x = at.position.x - sz.x - 10.0
	_card.position = Vector2(clampf(x, 6.0, maxf(view.x - sz.x - 6.0, 6.0)), clampf(at.position.y - 20.0, 6.0, maxf(view.y - sz.y - 6.0, 6.0)))

func event(options: Array, on_pick: Callable, on_leave: Callable) -> void:
	var leave := func() -> void:
		close()
		on_leave.call()
	_panel("The Wager Shrine", 640.0, leave, "shrine", 190.0)
	for o in options:
		var oid: String = (o as Dictionary).id
		_button((o as Dictionary).label as String, func() -> void:
			close()
			on_pick.call(oid))
	_button("Leave it for now", leave)

func dialogue(who: String, lines: Array, on_done: Callable, i: int = 0) -> void:
	_panel(who, 780.0, on_done)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_box.add_child(row)
	var face := WeaponArt._load("res://art/ui/face_%s.jpg" % who.get_slice(" ", 0).to_lower())
	if face != null:
		var fr := PanelContainer.new()
		fr.add_theme_stylebox_override("panel", UiTheme.panel_box(0.0, true))
		var ic := TextureRect.new()
		ic.texture = face
		ic.custom_minimum_size = Vector2(210, 210)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		fr.add_child(ic)
		row.add_child(fr)
	var says := _line(lines[i] as String, UiTheme.INK, 20)
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(says)
	var last := i >= lines.size() - 1
	_button("Close" if last else "Next", func() -> void:
		if last:
			on_done.call()
		else:
			dialogue(who, lines, on_done, i + 1))

func end_screen(victory: bool, summary: Dictionary, gained: int, on_done: Callable, save: Dictionary = {}) -> void:
	_panel("VICTORY" if victory else "DEFEATED", 860.0, on_done, "victory" if victory else "defeat", 330.0)
	var lv: int = summary.level
	_label(("Enhanced rift, level %d: " % lv if lv > 0 else "The dungeon: ") + ("closed" if victory else "you fell on floor %d of %d" % [(summary.floor as int) + 1, RiftData.FLOORS]), 20)
	if victory:
		_label("A keystone is yours. Take it to the Rift Gate." if lv == 0 else ("Your keystone comes back, and level %d stands open." % (lv + 1) if lv < RiftData.MAX_LEVEL else "There is nothing deeper than this."), 17)
	_label("Enemies slain: %d" % summary.kills)
	_label("Shards banked: +%d" % gained)
	var found: Array = (summary.found as Array).filter(func(it: Dictionary) -> bool: return save.is_empty() or (save.items as Dictionary).has(it.get("uid", "")))      # what he has taken apart since is gone
	if not found.is_empty(): _kept(found)
	if not found.is_empty() and not save.is_empty():
		if chest_ui == null:
			chest_ui = ChestUi.new()
			chest_ui.s = self
		chest_ui.last = found.map(func(it: Dictionary) -> String: return it.uid)
		_button("Dismantle what you do not need", func() -> void: dismantle(save, func() -> void: end_screen(victory, summary, gained, on_done, save), Callable(), true))
	_button("Return to hub", on_done)

## What this run put into the chest: how many of each worth, and the great ones to look at, best first.
func _kept(found: Array) -> void:
	var many := {}
	for it in found: many[RelicsData.get_def(it.id).rarity] = int(many.get(RelicsData.get_def(it.id).rarity, 0)) + 1
	_label("In your chest: " + ", ".join(RelicsData.RARITY_NAME.keys().filter(func(r: String) -> bool: return many.has(r)).map(func(r: String) -> String: return "%d %s" % [many[r], (RelicsData.RARITY_NAME[r] as String).to_lower()])), 17)
	var great := found.filter(func(it: Dictionary) -> bool: return RelicsData.great(it.id as String))
	great.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return ItemData.rank_of(a) > ItemData.rank_of(b))
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 5)
	_box.add_child(grid)
	for it in great.slice(0, 22):
		var b := _item_tile(it, "", false)
		_hover(b, it)
		grid.add_child(b)

## "(2) ...", "(4) ...", "(6) ..." for a set's tiers (pairs have only the first), each with whether `have` pieces earn it.
## One line per tier: "2/6 The Unburied: ACTIVE - what it does", or LOCKED with how many pieces are still needed.
static func _set_lines(sid: String, have: int) -> Array:
	var st: Dictionary = RelicsData.SETS[sid]
	var size := RelicsData.set_size(sid)
	var out := []
	var i := 0
	for tier in [["two", 2], ["four", 4], ["six", 6]]:
		var m: Dictionary = st[tier[0]]
		if not m.is_empty() or (i == 0 and LegendData.PAIRS.has(sid)):
			var need: int = tier[1]
			var what := _tier_says(sid, i)
			var title := "%d/%d %s" % [need, size, ((st.names as Array)[i] as String) if st.has("names") else "bonus"]
			var state := "ACTIVE" if have >= need else "LOCKED (%d more)" % (need - have)
			var next_locked: bool = have < need and (out.is_empty() or bool(out[-1][1]))   # the tier the next piece works toward
			out.append(["%s: %s - %s" % [title, state, what] if have >= need or next_locked else "%s: %s" % [title, state], have >= need])
		i += 1
	return out

## The chest and the wardrobe in the lobby; in a rift what he wears and what he has with him.
## foot: [words, what it does] for more buttons below (the pause menu).
func sheet(save: Dictionary, p: Player, on_done: Callable, run: RunController = null, foot: Array = []) -> void:
	if chest_ui == null:
		chest_ui = ChestUi.new()
		chest_ui.s = self
	chest_ui.open(save, p, on_done, run, "", foot)

## The page where things are taken apart, from somewhere else than the chest. altar: the way back to its powers. last: only what this run brought home.
func dismantle(save: Dictionary, on_done: Callable, altar: Callable = Callable(), last: bool = false) -> void:
	if chest_ui == null:
		chest_ui = ChestUi.new()
		chest_ui.s = self
	chest_ui.open(save, null, on_done, null, "break")
	chest_ui.altar = altar
	if last: chest_ui.only = "last"
	chest_ui.show()

## The Altar of Powers: to the left the three that will be with him, to the right every legendary power of his class, each to be unlocked for good
## with shards. Pressed: unlocked, chosen, or put back.
var _powers: Dictionary = {"place": "", "text": ""}
func cube(save: Dictionary, on_done: Callable, said: String = "") -> void:
	var cls: String = save["class"]
	_panel("The Altar of Powers", 1190.0, on_done)
	owned = Chest.ids(save)
	var again := func(what: String = "") -> void: cube(save, on_done, what)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 8)
	_box.add_child(tabs)
	for t in [["powers", "The Powers"], ["break", "Dismantle"]]:
		var b := _plate(tabs, t[1], true, func() -> void: if t[0] == "break": dismantle(save, on_done, again))
		b.set_meta("tab", t[0])
		b.custom_minimum_size = Vector2(190, 0)
		b.toggle_mode = true
		b.button_pressed = t[0] == "powers"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	_box.add_child(row)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(400, 0)
	left.add_theme_constant_override("separation", 8)
	row.add_child(left)
	left.add_child(_faces(save, again))
	left.add_child(_line("With the %s for the whole run, without wearing them:" % ClassData.get_def(cls).name, Color(0.86, 0.81, 0.72), 15))
	for place in Cube.PLACES:
		var id: String = Cube.on(save, cls).get(place, "")
		var plate := PanelContainer.new()
		plate.set_meta("place", place)
		plate.custom_minimum_size = Vector2(0, 118)
		plate.add_theme_stylebox_override("panel", UiTheme.box(Color(0.09, 0.06, 0.05, 0.9), Color(0.75, 0.48, 0.2) if id != "" else Color(0.3, 0.25, 0.2), 2 if id != "" else 1, 10, 3))
		left.add_child(plate)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		plate.add_child(h)
		var ic := TextureRect.new()
		ic.texture = WeaponArt.relic_icon(id if id != "" else {"weapon": "w_sword_durendal", "armor": "t_beowulf", "jewel": "r_tyr"}[place])
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		if id == "": ic.modulate = Color(0.5, 0.46, 0.44, 0.5)
		h.add_child(socket(ic, 84.0, RelicsData.RARITY_COLOR.legendary if id != "" else Color(0.5, 0.48, 0.46)))
		var txt := VBoxContainer.new()
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.add_theme_constant_override("separation", 1)
		h.add_child(txt)
		txt.add_child(_line(Cube.PLACES[place][0], UiTheme.GOLD, 16))
		if id == "": txt.add_child(_line("Empty. Choose one on the right.", MUTED, 15))
		else:
			txt.add_child(_line(RelicsData.get_def(id).name as String, RelicsData.RARITY_COLOR.legendary, 16))
			for q in LegendData.item_text(id): txt.add_child(_line(q, Color(0.8, 0.76, 0.7), 13))
	left.add_child(_line("They cannot be changed once you have gone down.", MUTED, 14))
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)
	var all := Cube.all_for(cls)
	right.add_child(_line("%d shards.  A power costs %d, once and for good.  %d of %d unlocked." % [save.shards, Cube.COST, all.filter(func(id: String) -> bool: return Cube.has(save, id)).size(), all.size()], UiTheme.GOLD, 17))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 5)
	right.add_child(bar)
	for q in [["All", ""]] + Cube.PLACES.keys().map(func(k: String) -> Array: return [Cube.PLACES[k][0], k]):
		var b := _small(q[0], true, func() -> void:
			_powers.place = q[1]
			again.call())
		b.toggle_mode = true
		b.button_pressed = _powers.place == q[1]
		b.set_meta("only", q[1])
		if _powers.place == q[1]: b.add_theme_color_override("font_pressed_color", UiTheme.GOLD)
		bar.add_child(b)
	var find := LineEdit.new()
	find.placeholder_text = "Search: a name or what it does"
	find.text = _powers.text
	find.custom_minimum_size = Vector2(290, 36)
	find.focus_mode = Control.FOCUS_ALL if not InputSetup.pad else Control.FOCUS_NONE
	bar.add_child(find)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(716, 430)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	right.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 9
	for g in ["h_separation", "v_separation"]: grid.add_theme_constant_override(g, 6)
	scroll.add_child(grid)
	for id in all:
		var mine := Cube.has(save, id)
		var chosen: bool = Cube.on(save, cls).values().has(id)
		var b := _item_tile(ItemData.of(0, id), "Chosen" if chosen else ("" if mine else "%d" % Cube.COST), chosen)
		b.custom_minimum_size = Vector2(72, 72)
		b.set_meta("power", id)
		if not mine:
			for st in ["icon_normal_color", "icon_hover_color", "icon_focus_color"]: b.add_theme_color_override(st, Color(0.32, 0.3, 0.32) if st == "icon_normal_color" else Color(0.6, 0.57, 0.57))
		_card_on(b, func() -> void: _card.add_child(_power_card(id, mine, chosen, save.shards as int)))
		b.pressed.connect(func() -> void:
			var name: String = RelicsData.get_def(id).name
			var now := "%s is chosen." % name
			if not mine:
				if not Cube.unlock(save, cls, id): return again.call("%d shards are needed for %s." % [Cube.COST, name])
				now = "%s is unlocked for good." % name
			else:
				Cube.choose(save, cls, id)
				if chosen: now = "%s is put back." % name
			SaveService.save_data(save)
			again.call(now))
		grid.add_child(b)
	var narrow := func(x: String) -> void:
		_powers.text = x
		for b in grid.get_children():
			var id: String = b.get_meta("power")
			var says: String = ("%s %s" % [RelicsData.get_def(id).name, " ".join(LegendData.item_text(id))]).to_lower()
			b.visible = (_powers.place == "" or Cube.place_of(id) == _powers.place) and Array(x.to_lower().split(" ", false)).all(func(w: String) -> bool: return says.contains(w))
	find.text_changed.connect(narrow)
	narrow.call(_powers.text)
	right.add_child(_line(said if said != "" else "Legendaries only: what a set does is won by wearing it.", UiTheme.GOLD if said != "" else MUTED, 15))
	_button("Back", on_done)

## What a power is: no stats, only what it does, and what a press would do.
func _power_card(id: String, mine: bool, chosen: bool, shards: int) -> Control:
	var pc := _card_box(RelicsData.RARITY_COLOR.legendary)
	pc.custom_minimum_size.x = 420.0
	var v := pc.get_child(0) as VBoxContainer
	var nl := _line(RelicsData.get_def(id).name as String, RelicsData.RARITY_COLOR.legendary, 20)
	nl.add_theme_font_override("font", UiTheme.display())
	v.add_child(nl)
	v.add_child(_line("Power of a %s%s" % [ItemData.sort_of(ItemData.of(0, id)), "" if RelicsData.class_of(id) == "" else "  (%s)" % ClassData.get_def(RelicsData.class_of(id)).name], MUTED, 14))
	for q in LegendData.item_text(id): v.add_child(_point(q, Color(1.0, 0.78, 0.5), 16))
	v.add_child(_line("Chosen. Press to put it back." if chosen else ("Unlocked. Press to choose it." if mine else ("Press to unlock it for %d shards." % Cube.COST if shards >= Cube.COST else "Locked: %d shards, and you have %d." % [Cube.COST, shards])), Color(0.6, 0.9, 0.6) if mine or shards >= Cube.COST else Color(1.0, 0.5, 0.4), 15))
	return pc

## The five, small: a press and it is that one's turn. then: what is shown anew.
func _faces(save: Dictionary, then: Callable) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	for c in ClassData.ORDER:
		var b := Button.new()
		b.icon = WeaponArt.face(c)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(54, 54)
		b.set_meta("class", c)
		_tile(b, ClassData.get_def(c).color, c == save["class"])
		if c != save["class"]: b.add_theme_color_override("icon_normal_color", Color(0.5, 0.47, 0.46))
		_tip(b, ClassData.get_def(c).name)
		b.pressed.connect(func() -> void:
			save["class"] = c
			SaveService.save_data(save)
			then.call("The %s." % ClassData.get_def(c).name))
		h.add_child(b)
	return h

## His numbers. most: only the first so many.
func _numbers(p: Player, columns: int = 4, most: int = 99) -> Control:
	var w := p.weapons
	var hit := w._dmg()
	var rate := 1.0 / maxf(w._basic_cd(), 0.01)
	var combo: Array = w.def.get("combo", [1.0])
	var avg: float = combo.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / combo.size()
	var crit := p.mods.total("crit")
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 14)
	for pair in ([["Damage a second", "%.0f" % (hit * avg * rate * (1.0 + crit))], ["Life", "%.0f" % p.health.max_health], ["Damage taken", "-%.0f%%" % ((1.0 - (1.0 - minf(p.mods.total("armor"), 0.6)) * (1.0 - p.mods.total("guard"))) * 100.0)],
			["Critical chance", "%.0f%%" % (crit * 100.0)], ["Spell damage", "+%.0f%%" % (p.mods.total("skill_dmg") * 100.0)], ["Attacks a second", "%.2f" % rate], ["Damage a hit", "%.0f" % hit], ["%s gained" % ClassData.fuel.name, "+%.0f%%" % (p.mods.total("power_gain") * 100.0)],
			["Life stolen", "%.1f%%" % (p.mods.total("lifesteal") * 100.0)], ["Move speed", "%.0f" % (p.stats.move_speed * (1.0 + p.mods.total("move_speed")))]] as Array).slice(0, most):
		var a := _line(pair[0] as String, MUTED, 15)
		a.custom_minimum_size = Vector2(130, 0)
		g.add_child(a)
		var b := _line(pair[1] as String, UiTheme.INK, 16)
		b.custom_minimum_size = Vector2(90, 0)
		g.add_child(b)
	return g
