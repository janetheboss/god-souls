class_name Screens
extends CanvasLayer
## Modal screens built in code: menus, the rift gate, loot, gem web, reliquary, weapon select, dialogue, end screens.
## Opening a modal pauses the tree; closing resumes it.

var open: bool = false
var is_sheet: bool = false   ## the open screen is the character sheet (I closes it again)
var _sheet_done: Callable
var _title: String = ""
var _back: Callable          ## what Esc does here: the same as this screen's own way out ("" = nowhere to go)
var _box: VBoxContainer
var _card: HBoxContainer     ## the item card at the mouse

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10

func _input(e: InputEvent) -> void:
	InputSetup.heard(e)
	if open and InputSetup.pad and get_viewport().gui_get_focus_owner() == null:
		_focus()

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
	elif open and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")) and _back.is_valid():
		get_viewport().set_input_as_handled()
		_back.call()

func close() -> void:
	for c in get_children():
		c.queue_free()
	open = false
	is_sheet = false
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
	_button("Back", on_back)

func pause(on_resume: Callable, on_settings: Callable, on_hub: Callable, rs: RunState = null) -> void:
	_panel("Paused", 1220.0 if rs != null else 560.0, on_resume, "" if rs != null else "pause", 150.0)
	if rs != null:
		_box.add_child(relic_doll(rs, 820.0))
	_button("Resume", on_resume)
	_button("Settings", on_settings)
	_button("Abandon run / Return to hub" if rs != null else "Leave to the title screen", on_hub)

func weapon_select(save: Dictionary, on_done: Callable) -> void:
	_panel("Weapon Altar", 1000.0, on_done)
	var ws := WeaponSelect.new()
	_box.add_child(ws)
	ws.setup(save, on_done)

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

## The Wager Table: an item from everything he owns, one of its lines, and shards. Whatever the throw gives is saved at once.
func wager_table(save: Dictionary, on_done: Callable, id: String = "", said: String = "") -> void:
	_panel("The Wager Table", 1100.0, on_done, "table", 120.0)
	var items: Dictionary = save.items
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_box.add_child(row)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(500, 0)
	row.add_child(left)
	left.add_child(_line("Shards: %d" % save.shards, UiTheme.GOLD, 18))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(500, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	left.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 6
	scroll.add_child(grid)
	var ids := items.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ra: int = RelicsData.RARITY_RANK[RelicsData.get_def(a).rarity]
		var rb: int = RelicsData.RARITY_RANK[RelicsData.get_def(b).rarity]
		return ra > rb if ra != rb else a < b)
	for it in ids:
		var b := Button.new()
		b.set_meta("item", it)
		b.icon = WeaponArt.relic_icon(it)
		_tile(b, RelicsData.RARITY_COLOR[RelicsData.get_def(it).rarity])
		b.expand_icon = true
		b.custom_minimum_size = Vector2(74, 74)
		_hover(b, it, items[it])
		b.modulate = Color(0.55, 0.5, 0.5) if ItemData.of(items[it]).sealed else Color.WHITE
		b.pressed.connect(func() -> void: wager_table(save, on_done, it))
		grid.add_child(b)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(530, 440)
	right.add_theme_constant_override("separation", 8)
	row.add_child(right)
	if items.is_empty():
		right.add_child(_line("Nothing to stake. Bring back an item from the rifts.", MUTED, 17))
	elif not items.has(id):
		right.add_child(_line("Put an item on the table.\n\nStake shards on one of its lines and it is thrown again: another stat, another roll, better or worse. No take-backs.\n\nOr make the Last Bet, once for each item. Even odds: it gains a demonic line, stronger than any other, or loses a line for good. Then it is sealed, and never on this table again.", Color(0.8, 0.76, 0.68), 17))
	else:
		_stakes(save, id, right, said, on_done)
	_button("Leave the table", on_done)

func _stakes(save: Dictionary, id: String, v: VBoxContainer, said: String, on_done: Callable) -> void:
	var d := RelicsData.get_def(id)
	var item := ItemData.of(save.items[id])
	var cost := WagerData.stake(id, item)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# paid, thrown and on disk before he sees it: nothing to undo by quitting
	var settle := func(price: int, throw: Callable) -> void:
		if (save.shards as int) < price:
			return
		save.shards = (save.shards as int) - price
		var news: String = throw.call()
		(save.items as Dictionary)[id] = item
		SaveService.save_data(save)
		wager_table(save, on_done, id, news)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	var ic := TextureRect.new()
	ic.texture = WeaponArt.relic_icon(id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.add_child(socket(ic, 104.0, RelicsData.RARITY_COLOR[d.rarity] as Color))
	var nm := VBoxContainer.new()
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(nm)
	nm.add_child(_line(d.name as String, RelicsData.RARITY_COLOR[d.rarity], 22))
	nm.add_child(_line("Level %d    Luck %d%%%s" % [item.level, ItemData.luck_of(item), "    Sealed" if item.sealed else ""], MUTED, 15))
	nm.add_child(_line(RelicsData.describe(RiftData.item_mods(id, int(item.level))), STAT_BLUE, 14))
	var told := ItemData.describe(item)
	for i in told.size():
		v.add_child(_line(("Demonic: " if told[i][2] else "") + (told[i][0] as String), roll_color(told[i][1] as int, told[i][2] as bool), 17))
		if WagerData.can_stake(item, i):
			var b := Button.new()
			b.theme_type_variation = "PlateButton"
			b.text = "Stake %d shards on this line" % cost
			b.disabled = (save.shards as int) < cost
			_tip(b, "It could become: " + ", ".join(WagerData.open_stats(id, item, i).map(func(s: String) -> String: return (RelicsData.describe({s: ItemData.value([s, 50, 0], int(item.level))})))))
			b.pressed.connect(func() -> void: settle.call(cost, func() -> String:
				var was: String = (told[i][0] as String).get_slice("   [", 0)
				WagerData.restake(rng, id, item, i)
				return "The dice fall: %s became %s." % [was, (ItemData.describe(item)[i][0] as String).get_slice("   [", 0)]))
			v.add_child(b)
	if item.sealed:
		v.add_child(_line("Its last bet is made. Only a new copy could change it.", MUTED, 15))
	else:
		var last := cost * WagerData.LAST_BET
		var b := Button.new()
		b.text = "The Last Bet: %d shards" % last
		b.disabled = (save.shards as int) < last
		b.pressed.connect(func() -> void: settle.call(last, func() -> String:
			return "The demon pays: a demonic line." if WagerData.last_bet(rng, id, item) else "The demon laughs, and takes a line."))
		v.add_child(HSeparator.new())
		v.add_child(_line("Even odds: gain a demonic line, or lose one of these. Sealed for good either way.", Color(1.0, 0.45, 0.35), 15))
		v.add_child(b)
	if said != "":
		v.add_child(_line(said, UiTheme.GOLD, 18))

func _small(text: String, on: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.theme_type_variation = "PlateButton"
	b.text = text
	b.disabled = not on
	b.custom_minimum_size = Vector2(64, 0)
	b.pressed.connect(cb)
	return b

## The skill trees, one per weapon, with the armour smith behind the last tab.
func skill_tree(save: Dictionary, on_done: Callable, tab: String = "") -> void:
	if tab == "":
		tab = save.get("selected_weapon", "sword") as String
	_panel("", 1140.0, on_done)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	_box.add_child(top)
	for id in WeaponsData.ORDER + ["armor"]:
		var tb := Button.new()
		tb.theme_type_variation = "PlateButton"
		tb.text = "Armour" if id == "armor" else (WeaponsData.get_def(id).family as String).trim_prefix("Elemental ")
		tb.disabled = id == tab
		tb.pressed.connect(func() -> void: skill_tree(save, on_done, id))
		top.add_child(tb)
	var sh := _line("", UiTheme.GOLD, 19)
	sh.autowrap_mode = TextServer.AUTOWRAP_OFF
	sh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(sh)
	var count := func() -> void: sh.text = "Shards: %d" % save.shards
	count.call()
	if tab == "armor":
		_armor(save, func() -> void: skill_tree(save, on_done, tab))
	else:
		var gw := SkillTree.new()
		_box.add_child(gw)
		gw.setup(save, tab, count)
	_button("Close", on_done)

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

## An item found on the ground, to the left; to the right what he wears in its place; below, all of its set. Wear it, break it for
## shards, or leave it lying. own: the copy he owns already (null = none).
func loot(id: String, item: Dictionary, rs: RunState, own: Variant, on_take: Callable, on_salvage: Callable, on_leave: Callable) -> void:
	var leave := func() -> void:
		close()
		on_leave.call()
	_panel("", 0.0, leave)
	var row := _versus(id, item, rs, "You found", func(sl: String) -> void:
		close()
		on_take.call(sl, false))
	var slots := rs.slots_for(id)
	var full := slots.all(func(sl: String) -> bool: return rs.relics.has(sl))
	if own != null and not rs.relics.values().has(id):   # his own copy may be the better one
		var mine := _brief(id, own, "Your own copy", UiTheme.GOLD, true, false)
		row.add_child(mine)
		var wear_own := func(sl: String) -> void:
			close()
			on_take.call(sl, true)
		_take(mine.get_child(0), "Wear yours", func() -> void:
			if full and slots.size() > 1:   # which of the two goes?
				swap(id, own, rs, wear_own, func() -> void: loot(id, item, rs, own, on_take, on_salvage, on_leave))
			else:
				wear_own.call(slots[0]))
	_fit(row)
	_set_strip(id, rs)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	_box.add_child(foot)
	var worth: int = roundi((RelicsData.SALVAGE[RelicsData.get_def(id).rarity] as int) * RiftData.shard_mult(rs.level))
	_take(foot, "Break it down (+%d shards)" % worth, func() -> void:
		close()
		on_salvage.call())
	var stay := _take(foot, "Leave it", leave)
	for b in foot.get_children(): (b as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# a second press by mistake must not take off what he wears
	(stay if full else _box.find_children("*", "Button", true, false)[0] as Button).grab_focus.call_deferred()

## The slot is taken: the new one, and what he wears there, with its picture and all. on_yes(slot); keeping it goes back.
func swap(id: String, copy: Variant, rs: RunState, on_yes: Callable, on_no: Callable) -> void:
	_panel("Take off what you are wearing?", 0.0, on_no)
	_fit(_versus(id, copy, rs, "The new one", on_yes))
	_set_strip(id, rs)
	var keep := _button("Keep what I am wearing", on_no)
	keep.grab_focus.call_deferred()

## Side by side: what he could put on, to the left; to the right what he wears in its place, or the empty place.
## on_slot(slot): he puts it on there ("" = where another copy of it sits).
func _versus(id: String, copy: Variant, rs: RunState, head: String, on_slot: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_box.add_child(row)
	var new := _brief(id, copy, head, NEW_HUE, true, false)
	row.add_child(new)
	var on: Variant = rs.relics.find_key(id)
	var slots: Array = [on] if on != null else rs.slots_for(id) as Array
	var worn := slots.filter(func(sl: String) -> bool: return rs.relics.has(sl))
	var which := worn.size() == slots.size() and slots.size() > 1   # both fingers taken: he says which ring goes
	for sl in worn:
		var old: String = rs.relics[sl]
		var card := _brief(old, rs.items.get(old, 0), "You are wearing", WORN_HUE, true, false)
		row.add_child(card)
		var sid: String = RelicsData.get_def(old).set
		if sid != "" and old != id:
			var without := rs.relics.duplicate()
			without.erase(sl)
			card.get_child(0).add_child(_line("%s: %d of %d now, %d without it" % [RelicsData.SETS[sid].name, RelicsData.set_count(rs.relics, sid), RelicsData.set_size(sid), RelicsData.set_count(without, sid)], RelicsData.RARITY_COLOR.set, 14))
		if which: _take(card.get_child(0), "Take it off, wear the new one", func() -> void: on_slot.call(sl)).set_meta("slot", sl)
	for sl in slots:
		if worn.has(sl) or row.get_child_count() > 1 and worn.is_empty(): continue      # two empty fingers are one empty place
		var none := _card_box(Color(0.5, 0.46, 0.42))
		row.add_child(none)
		none.get_child(0).add_child(_line("You are wearing", WORN_HUE, 17))
		none.get_child(0).add_child(_line("Nothing. Your %s slot is empty." % (RelicsData.SLOT_NAME[sl] as String).to_lower(), MUTED, 16))
	if not which:
		var to: String = "" if on != null else slots[0]
		_take(new.get_child(0), "Wear it" if worn.size() < slots.size() else "Wear the new one", func() -> void: on_slot.call(to)).set_meta("slot", to)
	return row

## Four cards beside each other are narrower than two.
func _fit(row: HBoxContainer) -> void:
	for c in row.get_children(): (c as Control).custom_minimum_size.x = {2: 460.0, 3: 385.0}.get(row.get_child_count(), 296.0)

## The whole set, piece by piece: what he wears of it, this one, what is still missing; and what every step of it gives.
func _set_strip(id: String, rs: RunState) -> void:
	var sid: String = RelicsData.get_def(id).set
	if sid == "": return
	var green: Color = RelicsData.RARITY_COLOR.set
	var worn := rs.relics.values()
	var with := rs.relics.duplicate()   # as if it were on
	if not worn.has(id): with[rs.auto_slot(id)] = id
	var have := RelicsData.set_count(with, sid)
	var size := RelicsData.set_size(sid)
	_box.add_child(_line("%s - %d/%d with this piece" % [(RelicsData.SETS[sid].name as String).to_upper(), mini(have, size), size], green, 17))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_box.add_child(row)
	for pid in RelicsData.all():
		var d := RelicsData.get_def(pid)
		if d.set != sid: continue
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.set_meta("piece", pid)
		row.add_child(cell)
		var ic := TextureRect.new()
		ic.texture = WeaponArt.relic_icon(pid)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.modulate = Color.WHITE if worn.has(pid) or pid == id else Color(0.42, 0.42, 0.46)
		cell.add_child(socket(ic, 72.0, green))
		var state: Array = ["Worn", green] if worn.has(pid) else (["This one", UiTheme.GOLD] if pid == id else ["Missing", MUTED])
		for ln in [[d.name, 13], [state[0], 13]]:
			var l := _line(ln[0] as String, state[1] as Color, ln[1] as int)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.add_child(l)
		for c in cell.get_children(): (c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		if pid != id: _hover(cell, pid, rs.items.get(pid, 0))
	for i in size / 2:
		var need := (i + 1) * 2
		_box.add_child(_line("%d pieces%s: %s" % [need, "" if have >= need else " (%d more)" % (need - have), _tier_says(sid, i)], green if have >= need else MUTED, 14))

## What a set gives at its step i (0: two pieces, 1: four, 2: six).
static func _tier_says(sid: String, i: int) -> String:
	var says: Array = [(RelicsData.TIER_TEXT[sid] as Array)[i] if RelicsData.TIER_TEXT.has(sid) else RelicsData.describe(RelicsData.SETS[sid][["two", "four", "six"][i]] as Dictionary), LegendData.tier_text(sid, i)]
	return ". ".join(says.filter(func(t: String) -> bool: return t != ""))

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

## An item in short: a heading, its picture, name, stats and powers. whole: with every roll; sets: with what its set gives.
func _brief(id: String, copy: Variant, head: String, hue: Color, whole: bool = false, sets: bool = true) -> PanelContainer:
	var d := RelicsData.get_def(id)
	var col: Color = RelicsData.RARITY_COLOR[d.rarity]
	var pc := _card_box(col)
	var v := pc.get_child(0) as VBoxContainer
	if head != "":
		v.add_child(_line(head, hue, 17))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	v.add_child(hb)
	var ic := TextureRect.new()
	ic.texture = WeaponArt.relic_icon(id)
	ic.set_meta("icon", id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(socket(ic, 112.0, col))
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(names)
	names.add_child(_line(d.name as String, col, 20))
	names.add_child(_line("%s %s, level %d" % ["Set" if d.set != "" else "Legendary", RelicsData.KIND_NAME[d.kind], ItemData.level(copy)], MUTED, 14))
	if d.set != "":
		names.add_child(_line(RelicsData.SETS[d.set].name as String, col, 14))
	if not whole:
		v.add_child(_line(RelicsData.describe(ItemData.total(id, copy)), STAT_BLUE, 15))
	else:   # its own stats, then what was rolled on it
		for part in RelicsData.describe(RiftData.item_mods(id, ItemData.level(copy))).split(", "):
			v.add_child(_line(part.left(1).to_upper() + part.substr(1), STAT_BLUE, 15))
		for ln in ItemData.describe(ItemData.of(copy)):
			v.add_child(_line(("Demonic: " if ln[2] else "") + (ln[0] as String), roll_color(ln[1] as int, ln[2] as bool), 15))
		var it := ItemData.of(copy)
		if not (it.lines as Array).is_empty(): v.add_child(_line("Luck %d%%%s" % [ItemData.luck_of(it), "   Sealed" if it.sealed else ""], MUTED, 13))
	for txt in LegendData.item_text(id):
		v.add_child(_line(txt as String, RelicsData.RARITY_COLOR.legendary, 15))
	if whole and sets and d.set != "":
		for i in RelicsData.set_size(d.set as String) / 2:
			v.add_child(_line("%d pieces: %s" % [(i + 1) * 2, _tier_says(d.set as String, i)], RelicsData.RARITY_COLOR.set, 13))
	if whole:
		v.add_child(_line(d.myth as String, Color(0.78, 0.6, 0.36), 13))
	var gap := Control.new()   # the buttons line up at the foot
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)
	return pc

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

## The worn relics around the hero (Esc during a run): hover a slot for its stats; set bonuses listed beside.
func relic_doll(rs: RunState, side_w: float) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	hb.add_child(grid)
	for sl in ["shoulders", "head", "amulet", "arm_l", "torso", "arm_r", "ring_1", "pants", "ring_2", "weapon", "legs", ""]:
		grid.add_child(_slot_box(rs, sl))
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(side_w, 0)
	side.add_theme_constant_override("separation", 4)
	hb.add_child(side)
	side.add_child(_line("Worn %d of %d" % [rs.relics.size(), RelicsData.SLOTS.size()], UiTheme.GOLD, 20))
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
		var m := ItemData.total(rs.relics[sl] as String, rs.items.get(rs.relics[sl], 0))
		for k in m: tot[k] = (tot.get(k, 0.0) as float) + (m[k] as float)
	var sm := RelicsData.set_mods(rs.relics)
	for k in sm: tot[k] = (tot.get(k, 0.0) as float) + (sm[k] as float)
	if not tot.is_empty():
		side.add_child(_line("Relic powers", UiTheme.GOLD, 17))
		side.add_child(_line(RelicsData.describe(tot), STAT_BLUE, 14))   # one wrapped line: two sets' text already fills the screen
	return hb

const SHAPES: Dictionary = {"shoulders": "s_atlas", "head": "h_ajax", "amulet": "a_khepri", "arm_l": "m_heracles", "arm_r": "m_heracles", "torso": "t_beowulf", "ring_1": "r_tyr", "ring_2": "r_tyr", "pants": "p_orion", "legs": "l_vidar", "weapon": "w_sword_durendal"}
func _slot_box(rs: RunState, sl: String) -> Control:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(92, 92)
	if sl == "":
		pc.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		return pc
	var id: String = rs.relics.get(sl, "")
	var d := RelicsData.get_def(id)
	var col: Color = RelicsData.RARITY_COLOR.get(d.get("rarity", ""), Color(0.3, 0.26, 0.22))
	pc.add_theme_stylebox_override("panel", UiTheme.slot_box(13.0, col.lerp(Color.WHITE, 0.4) if id != "" else Color(0.72, 0.7, 0.7)))
	if id == "":        # empty: the shape of what belongs there, and its name
		var ghost := TextureRect.new()
		ghost.texture = WeaponArt.relic_icon(SHAPES[sl])
		ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ghost.modulate = Color(0.5, 0.46, 0.44, 0.5)
		pc.add_child(ghost)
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
	_hover(pc, id, rs.items.get(id, 0), rs)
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

## The card of whatever item the mouse (or the pad's focus) is on, at once: its picture, stats and powers, and beside it what he
## wears in that place. rs null: nothing to compare with (the wager table).
func _hover(c: Control, id: String, copy: Variant, rs: RunState = null) -> void:
	c.set_meta("hover", id)
	_card_on(c, func() -> void:
		_card.add_child(_brief(id, copy, "You are wearing this" if rs != null and rs.relics.values().has(id) else "", Color(0.6, 0.9, 0.6), true))
		if rs != null and not rs.relics.values().has(id):
			for sl in rs.slots_for(id):
				if rs.relics.has(sl):
					_card.add_child(_brief(rs.relics[sl] as String, rs.items.get(rs.relics[sl], 0), "You are wearing", Color(1.0, 0.62, 0.5), true)))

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

func end_screen(victory: bool, summary: Dictionary, gained: int, on_done: Callable) -> void:
	_panel("VICTORY" if victory else "DEFEATED", 860.0, on_done, "victory" if victory else "defeat", 330.0)
	var lv: int = summary.level
	_label(("Enhanced rift, level %d: " % lv if lv > 0 else "The dungeon: ") + ("closed" if victory else "you fell on floor %d of %d" % [(summary.floor as int) + 1, RiftData.FLOORS]), 20)
	if victory:
		_label("A keystone is yours. Take it to the Rift Gate." if lv == 0 else ("Your keystone comes back, and level %d stands open." % (lv + 1) if lv < RiftData.MAX_LEVEL else "There is nothing deeper than this."), 17)
	_label("Enemies slain: %d" % summary.kills)
	_label("Shards banked: +%d" % gained)
	if not (summary.found as Array).is_empty():
		_label("Items kept: " + ", ".join((summary.found as Array).map(func(i: String) -> String: return RelicsData.get_def(i).name as String)), 15)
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
		if not m.is_empty() or (i == 0 and LegendData.PAIRS.has(sid)):
			var need: int = tier[1]
			var says: Array[String] = []
			if RelicsData.TIER_TEXT.has(sid):
				says.append(((RelicsData.TIER_TEXT[sid] as Array)[i] as String).left(1).to_upper() + ((RelicsData.TIER_TEXT[sid] as Array)[i] as String).substr(1))
			else:
				says.append(RelicsData.describe(m))
			says.append(LegendData.tier_text(sid, i))
			says = says.filter(func(t: String) -> bool: return t != "")
			var what := ". ".join(says)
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

## The character sheet: what he wears, his numbers, his items and his skills. In the lobby (run = null) the items are everything
## he owns, and three may be chosen; in a rift they are those three and what he found there.
func sheet(save: Dictionary, p: Player, on_done: Callable, run: RunController = null) -> void:
	var w: String = p.weapons.weapon_id
	_panel("", 1220.0, on_done)
	is_sheet = true
	_sheet_done = on_done
	var rs: RunState
	if run != null:
		rs = run.rs
	else:
		rs = RunState.new()
		rs.weapon_id = w
		rs.relics = ((save.worn as Dictionary).get(w, {}) as Dictionary).duplicate()
		rs.items = save.items
	var again := func() -> void: sheet(save, p, on_done, run)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_box.add_child(row)
	var ds := ScrollContainer.new()   # a full set's text is longer than the screen
	ds.custom_minimum_size = Vector2(650, 560)
	ds.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ds.add_child(relic_doll(rs, 325.0))
	row.add_child(ds)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(505, 0)
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)
	right.add_child(_line("%s  -  %s" % [WeaponsData.get_def(w).name, "Rift %d" % run.rs.level if run != null and run.rs.level > 0 else ("The dungeon" if run != null else "The lobby")], UiTheme.GOLD, 22))
	right.add_child(_numbers(p))
	# items
	var mine: Array = []
	if run != null:
		mine = run.run_items.duplicate()
	else:
		mine = (save.items as Dictionary).keys().filter(func(i: String) -> bool:
			var iw: String = RelicsData.get_def(i).weapon
			return RelicsData.get_def(i).set == "" and (iw == "" or iw == w))
	mine.sort_custom(func(a: String, b: String) -> bool:
		var ra: int = RelicsData.RARITY_RANK[RelicsData.get_def(a).rarity]
		var rb: int = RelicsData.RARITY_RANK[RelicsData.get_def(b).rarity]
		return ra > rb if ra != rb else a < b)
	var full := run == null and rs.relics.size() >= RiftData.START_RELICS
	right.add_child(_line("In this rift: press an item to wear it or take it off." if run != null else "Chosen %d of %d: what this weapon begins every run with.%s" % [rs.relics.size(), RiftData.START_RELICS, "  Put one back to choose another." if full else "  Legendaries only: sets are won in the rift, and your best copy of a piece goes on when it falls."], Color(0.8, 0.76, 0.68), 15))
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 4)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(505, 246)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.add_child(grid)
	right.add_child(scroll)
	if mine.is_empty():
		grid.columns = 1
		var none := _line("Nothing yet. What you find in the rifts is yours to keep.", MUTED, 16)
		none.custom_minimum_size = Vector2(480, 0)       # alone in a grid it would be one letter wide
		grid.add_child(none)
	for id in mine:
		var d: Dictionary = RelicsData.get_def(id)
		var copy: Variant = rs.items.get(id, save.items.get(id, 0))
		var lvl := ItemData.level(copy)
		var on: bool = rs.relics.values().has(id)
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		var b := Button.new()
		b.set_meta("item", id)
		b.icon = WeaponArt.relic_icon(id)
		_tile(b, RelicsData.RARITY_COLOR[d.rarity], on)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(66, 66)
		_hover(b, id, copy, rs)
		b.disabled = full and not on and not rs.slots_for(id).all(func(sl: String) -> bool: return rs.relics.has(sl))
		b.pressed.connect(func() -> void:
			var taken := not on and rs.slots_for(id).all(func(sl: String) -> bool: return rs.relics.has(sl))
			if taken:   # something is there: ask, showing both
				swap(id, copy, rs, func(sl: String) -> void:
					if run != null:
						rs.equip(id, p, sl, copy)
					else:
						wear(save, id, sl)
						_redress(save, p, w)
					again.call(), again)
				return
			if run != null:
				if on: rs.take_off(rs.relics.find_key(id) as String, p)
				else: rs.equip(id, p, "", copy)
			else:
				wear(save, id)
				_redress(save, p, w)
			again.call())
		cell.add_child(b)
		cell.add_child(_line(("Worn" if run != null else "Chosen") if on else "%s%d%%" % ["L%d " % lvl if lvl > 0 else "", ItemData.luck_of(copy)], RelicsData.RARITY_COLOR[d.rarity] if on else MUTED, 12))
		grid.add_child(cell)
	# abilities
	right.add_child(_line("Abilities. Choose their runes in the skill tree.", Color(0.8, 0.76, 0.68), 15))
	var sr := HBoxContainer.new()
	sr.add_theme_constant_override("separation", 10)
	right.add_child(sr)
	var gems: Dictionary = (save.gems as Dictionary).get(w, {})
	for i in SkillsData.BAR:
		var s := p.skills.def(i)
		var cell := HBoxContainer.new()
		var ic := TextureRect.new()
		ic.set_meta("skill", s.id)
		ic.texture = WeaponArt.skill_icon(s.id as String)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var rn := SkillsData.rune_of(i, gems)
		_tip(ic, "%s%s\n%s\n%d Power, %.1f s cooldown\n%s" % [s.name, "  (%s)" % s.el if s.has("el") else "", s.text, roundi(p.skills.cost(i)), p.skills.cooldown(i),
			"Rune: %s, %s" % [s.runes[rn].name, s.runes[rn].say] if rn >= 0 else "No rune yet: learn one in the skill tree"])
		ic.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.add_child(socket(ic, 72.0, s.col as Color))
		var tl := _line("%s\n%s" % ["QWER"[i], "Rune" if rn >= 0 else ""], UiTheme.GOLD, 15)
		tl.custom_minimum_size = Vector2(44, 0)
		cell.add_child(tl)
		sr.add_child(cell)
	_button("Back", on_done)

## His numbers, two columns.
func _numbers(p: Player) -> Control:
	var w := p.weapons
	var hit := w._dmg()
	var rate := 1.0 / maxf(w._basic_cd(), 0.01)
	var combo: Array = w.def.get("combo", [1.0])
	var avg: float = combo.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / combo.size()
	var crit := p.mods.total("crit")
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 14)
	for pair in [["Damage a hit", "%.0f" % hit], ["Damage a second", "%.0f" % (hit * avg * rate * (1.0 + crit))], ["Attacks a second", "%.2f" % rate], ["Critical chance", "%.0f%%" % (crit * 100.0)],
			["Ability damage", "+%.0f%%" % (p.mods.total("skill_dmg") * 100.0)], ["Power gained", "+%.0f%%" % (p.mods.total("power_gain") * 100.0)], ["Life", "%.0f" % p.health.max_health], ["Damage taken", "-%.0f%%" % ((1.0 - (1.0 - minf(p.mods.total("armor"), 0.6)) * (1.0 - p.mods.total("guard"))) * 100.0)],
			["Life stolen", "%.1f%%" % (p.mods.total("lifesteal") * 100.0)], ["Move speed", "%.0f" % (p.stats.move_speed * (1.0 + p.mods.total("move_speed")))]]:
		var a := _line(pair[0] as String, MUTED, 15)
		a.custom_minimum_size = Vector2(130, 0)
		g.add_child(a)
		var b := _line(pair[1] as String, UiTheme.INK, 16)
		b.custom_minimum_size = Vector2(90, 0)
		g.add_child(b)
	return g

## The lobby's hero in what is now chosen, so his numbers show it at once.
func _redress(save: Dictionary, p: Player, w: String) -> void:
	var fresh := RunState.new()
	fresh.weapon_id = w
	RunController.dress(p, save, fresh)

## Chooses an item for the next run, or puts it back. slot: where, when that place is taken ("" = a free one).
static func wear(save: Dictionary, id: String, slot: String = "") -> void:
	var rs := RunState.new()
	rs.weapon_id = save.selected_weapon
	rs.relics = ((save.worn as Dictionary).get(rs.weapon_id, {}) as Dictionary).duplicate()
	if rs.relics.values().has(id):
		rs.relics.erase(rs.relics.find_key(id))
	elif (rs.relics.size() < RiftData.START_RELICS or rs.relics.has(slot)) and (save.items as Dictionary).has(id) and RelicsData.get_def(id).set == "" and rs.can_take(id):
		rs.relics[slot if slot != "" else rs.auto_slot(id)] = id
	(save.worn as Dictionary)[rs.weapon_id] = rs.relics
	SaveService.save_data(save)
