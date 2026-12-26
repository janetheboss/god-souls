class_name ChestUi
extends RefCounted
## The Chest of the lobby with the Wardrobe beside it: to the left what he wears, to the right everything he owns, searched, sorted, page by page.
## Its third page takes things apart for shards: he marks what may go (all he has twice, all of one worth, what is shown); the Altar of Powers and the end
## of a run open that page too. In a run it is the inventory (Esc, I): what he wears, what he has with him, and to the right the card of whatever he points at.
## Screens (s) lends it its panel, tiles and cards; what is done is done by Chest.

const COLS := 12
const COLS_RUN := 6
const ROWS := 5
const TILE := 70.0
const KINDS: Array = [["All", ""], ["Weapons", "weapon"], ["Helms", "head"], ["Shoulders", "shoulders"], ["Amulets", "amulet"], ["Armor", "torso"], ["Arms", "arm"], ["Rings", "ring"], ["Girdles", "pants"], ["Boots", "legs"]]

var s: Screens
var save: Dictionary
var p: Player
var run: RunController = null     ## null in the lobby
var done: Callable
var tab: String = "chest"         ## or "builds", or "break": taking things apart
var altar: Callable               ## the way back to the altar's powers, when it was opened from there
var last: Array = []              ## uids of what the last run brought home
var marked: Dictionary = {}       ## uid -> true: these may go
var only: String = ""             ## on that page: "double", "last" or everything
var want: Dictionary = {"text": "", "rarities": [], "ranks": [], "kind": "", "sort": 0, "mine": true}
var builds_text: String = ""
var page: int = 0
var said: String = ""             ## what just happened, in words
var _sure: String = ""            ## what a second press on the same button does
var _list: VBoxContainer          ## the part that is made anew as he types
var _foot: Array = []             ## [words, what it does]: the pause menu's own buttons
var _pages: int = 1

func open(to_save: Dictionary, player: Player, on_done: Callable, in_run: RunController = null, at: String = "", foot: Array = []) -> void:
	_foot = foot
	save = to_save
	p = player
	run = in_run
	done = on_done
	altar = Callable()
	marked.clear()
	only = ""
	if at != "": tab = at
	elif tab == "break" or run != null: tab = "chest"
	said = ""
	page = 0
	s.owned = Chest.ids(save)
	show()

func cols() -> int: return COLS if run == null else COLS_RUN

## The gamepad's shoulders turn the page, its Y changes between chest and wardrobe.
func turn(by: int) -> void:
	if tab == "builds" or page + by < 0 or page + by >= _pages: return
	page += by
	fill()
	for b in _list.find_children("*", "Button", true, false):
		if b.has_meta("item"): return (b as Button).grab_focus()

func other_tab() -> void:
	if run != null: return
	if altar.is_valid(): return altar.call()
	tab = {"chest": "builds", "builds": "break", "break": "chest"}[tab]
	marked.clear()
	said = ""
	show()

func cls() -> String:
	return run.rs.cls if run != null else save["class"] as String

## What this class wears now, as the cards want it.
func state() -> RunState:
	if run != null: return run.rs
	var rs := RunState.new()
	rs.cls = cls()
	for sl in Chest.worn(save, rs.cls):
		var it := Chest.get_item(save, Chest.worn(save, rs.cls)[sl])
		if it.is_empty(): continue
		rs.relics[sl] = it.id
		rs.items[sl] = it
	rs.cube = Cube.on(save, rs.cls).values()
	return rs

func show() -> void:
	s._panel("", 1200.0, done)
	s.is_sheet = true
	s._sheet_done = done
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	s._box.add_child(head)
	if run == null:
		for t in ([["chest", "The Chest"], ["builds", "The Wardrobe"], ["break", "Dismantle"]] if not altar.is_valid() else [["powers", "The Powers"], ["break", "Dismantle"]]):
			var b := s._plate(head, t[1], true, func() -> void:
				if t[0] == "powers": return altar.call()
				tab = t[0]
				marked.clear()
				said = ""
				show())
			b.set_meta("tab", t[0])
			b.custom_minimum_size = Vector2(150, 0)
			b.toggle_mode = true
			b.button_pressed = tab == t[0]
			if tab == t[0]: b.add_theme_color_override("font_pressed_color", UiTheme.GOLD)
	else: head.add_child(_free(s._line("%s  -  %s" % [ClassData.get_def(cls()).name, "Rift %d" % run.rs.level if run.rs.level > 0 else "The dungeon"], UiTheme.GOLD, 22)))
	var says := s._line(said, Color(0.86, 0.81, 0.72), 15)
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(says)
	if run == null: head.add_child(_free(s._line("%d shards     %d of %d items" % [save.shards, (save.items as Dictionary).size(), Chest.ROOM], UiTheme.GOLD, 16)))
	if _foot.is_empty(): s._plate(head, "Back", true, done)
	if tab == "builds": _builds()
	else: _items()
	if InputSetup.pad:
		var w := InputSetup.word
		s._box.add_child(s._line("%s: wear, take off    %s    %s, %s: pages    %s" % [w.call("ui_accept"), "%s: dismantle it" % w.call("ui_other") if run == null else "", w.call("ui_prev"), w.call("ui_next"), "%s: %s" % [w.call("ui_tab"), "wardrobe" if tab == "chest" else "chest"] if run == null else ""], Screens.MUTED, 14))
	if _foot.is_empty(): return
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 14)
	s._box.add_child(foot)
	for q in _foot: s._take(foot, q[0], q[1]).custom_minimum_size = Vector2(230, 0)

## A line that keeps to itself in a row.
func _free(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

# --- the chest -----------------------------------------------------------------------------------------------------
func _items() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	s._box.add_child(row)
	row.add_child(_doll() if tab != "break" else _marks())
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	right.add_child(top)
	var find := _search(top, "Search: a name, a stat, a set, \"ancient\"...", want.text as String, func(t: String) -> void:
		want.text = t
		page = 0
		fill())
	find.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	find.custom_minimum_size.x = 180.0
	var sort := OptionButton.new()
	for q in Chest.SORTS: sort.add_item(q)
	sort.selected = want.sort
	sort.item_selected.connect(func(i: int) -> void:
		want.sort = i
		page = 0
		fill())
	top.add_child(sort)
	if run == null: _chip(top, "Only for the %s" % ClassData.get_def(cls()).name, want.mine as bool, func() -> void: want.mine = not want.mine).set_meta("mine", true)
	var kinds := HBoxContainer.new()
	kinds.add_theme_constant_override("separation", 4)
	if run == null: right.add_child(kinds)
	for k in KINDS if run == null else []: _chip(kinds, k[0], want.kind == k[1], func() -> void: want.kind = k[1]).set_meta("kind", k[1])
	var worths := HBoxContainer.new()
	worths.add_theme_constant_override("separation", 4)
	if run == null: right.add_child(worths)
	for r in RelicsData.RARITY_NAME if run == null else {}:
		_chip(worths, RelicsData.RARITY_NAME[r], (want.rarities as Array).has(r), func() -> void: _flip(want.rarities as Array, r), RelicsData.RARITY_COLOR[r]).set_meta("rarity", r)
	for i in [1, 2] if run == null else []:
		_chip(worths, ItemData.RANKS[i].name, (want.ranks as Array).has(i), func() -> void: _flip(want.ranks as Array, i), ItemData.RANK_COLOR[i]).set_meta("rank", i)
	if tab == "break":
		var twice := Chest.doubles(save).size()
		for q in [["Everything", ""], ["Duplicates (%d)" % twice, "double"]] + ([["From the last run (%d)" % last.filter(func(u: String) -> bool: return (save.items as Dictionary).has(u)).size(), "last"]] if not last.is_empty() else []):
			_chip(worths, q[0], only == q[1], func() -> void: only = q[1]).set_meta("only", q[1])
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(cols() * TILE - 5.0, 0)
	_list.add_theme_constant_override("separation", 6)
	right.add_child(_list)
	if run != null: row.add_child(_look())
	fill()

## The place for the card of what he points at. Till he points at anything: the altar's powers that are with him.
func _look() -> Control:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(412, 500)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.set_meta("look", true)
	scroll.add_child(v)
	s._side = v
	v.add_child(s._line("Point at an item to see what it gives.", Screens.MUTED, 16))
	if not run.rs.cube.is_empty():
		v.add_child(s._line("Powers of the altar, for this whole run:", UiTheme.GOLD, 16))
		for id in run.rs.cube:
			v.add_child(s._line(RelicsData.get_def(id).name as String, RelicsData.RARITY_COLOR.legendary, 16))
			for q in LegendData.item_text(id): v.add_child(s._point(q, Color(0.85, 0.78, 0.68), 14))
	return scroll

func _flip(a: Array, v: Variant) -> void:
	if a.has(v): a.erase(v)
	else: a.append(v)

## A filter one presses in and out.
func _chip(v: Node, text: String, on: bool, cb: Callable, col: Color = UiTheme.GOLD) -> Button:
	var b := s._small(text, true, func() -> void:
		cb.call()
		page = 0
		show())
	b.add_theme_font_size_override("font_size", 14)
	b.custom_minimum_size = Vector2(0, 0)
	b.toggle_mode = true
	b.button_pressed = on
	for st in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]: b.add_theme_color_override(st, col if on else col.lerp(Color(0.45, 0.42, 0.4), 0.55))
	v.add_child(b)
	return b

func _search(v: Node, hint: String, text: String, cb: Callable) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.text = text
	e.clear_button_enabled = true
	e.custom_minimum_size = Vector2(300, 36)
	e.text_changed.connect(cb)
	e.focus_mode = Control.FOCUS_ALL if not InputSetup.pad else Control.FOCUS_NONE
	v.add_child(e)
	return e

## The items that fit, one page of them, and what can be done with many at once.
func fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	s._unhover()
	var rs := state()
	var from: Variant = null if run == null else run.bag.map(func(it: Dictionary) -> String: return it.get("uid", ""))
	var all := Chest.find(save, want.merged({"cls": cls() if want.mine else ""}, true) if run == null else {"text": want.text, "sort": want.sort}, from)
	var held := Chest.kept(save) if tab == "break" else {}
	var twice := {}
	if tab == "break":
		for u in Chest.doubles(save): twice[u] = true
		if only == "double": all = all.filter(func(u: String) -> bool: return twice.has(u))
		elif only == "last": all = all.filter(func(u: String) -> bool: return last.has(u))
	var many_of := cols() * ROWS
	var pages := maxi(ceili(all.size() / float(many_of)), 1)
	_pages = pages
	page = clampi(page, 0, pages - 1)
	var grid := GridContainer.new()
	grid.columns = cols()
	grid.custom_minimum_size = Vector2(0, ROWS * TILE - 5.0)
	for g in ["h_separation", "v_separation"]: grid.add_theme_constant_override(g, 5)
	_list.add_child(grid)
	for uid in all.slice(page * many_of, (page + 1) * many_of):
		var it := Chest.get_item(save, uid)
		var on := rs.items.values().any(func(o: Variant) -> bool: return is_same(o, it))
		var goes := marked.has(uid)
		var b := s._item_tile(it, "Goes" if goes else ("Worn" if on else ("Kept" if held.has(uid) else ("Twice" if twice.has(uid) else ("New" if it.get("new", false) else ("Lv %d" % it.level if int(it.level) > 0 else ""))))), on)
		if goes: _cross(b)
		elif held.has(uid): b.modulate = Color(0.55, 0.52, 0.52)
		b.custom_minimum_size = Vector2.ONE * (TILE - 5.0)
		s._hover(b, it, rs)
		b.pressed.connect(press.bind(it))
		b.mouse_exited.connect(func() -> void: it.erase("new"))
		b.gui_input.connect(func(e: InputEvent) -> void:
			if run == null and tab == "chest" and e.is_action_pressed("ui_other"): _break(it))
		grid.add_child(b)
	if all.is_empty():
		grid.columns = 1
		var none := s._line("Nothing here fits that." if not (save.items as Dictionary).is_empty() else "Empty. What you find in the rifts is yours to keep.", Screens.MUTED, 17)
		none.custom_minimum_size = Vector2(cols() * TILE - 20.0, 0)
		grid.add_child(none)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	_list.add_child(foot)
	var turn := func(by: int) -> void:
		page += by
		fill()
	foot.add_child(s._small("<", page > 0, turn.bind(-1)))
	foot.add_child(_free(s._line("Page %d of %d" % [page + 1, pages], UiTheme.GOLD, 15)))
	foot.add_child(s._small(">", page < pages - 1, turn.bind(1)))
	var many := _free(s._line("   %d item%s" % [all.size(), "" if all.size() == 1 else "s"], Screens.MUTED, 15))
	many.set_meta("count", all.size())
	many.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(many)
	if tab != "break": return
	var here := all.filter(func(u: String) -> bool: return not held.has(u) and not marked.has(u))
	var those := s._small("Mark all of these (%d)" % here.size(), not here.is_empty(), func() -> void: _mark(here))
	those.set_meta("mark", "shown")
	those.add_theme_font_size_override("font_size", 14)
	foot.add_child(those)

## A thing that is to go: crossed out.
func _cross(b: Button) -> void:
	b.modulate = Color(1.0, 0.55, 0.5)
	b.set_meta("goes", true)
	var x := Control.new()
	x.set_anchors_preset(Control.PRESET_FULL_RECT)
	x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	x.draw.connect(func() -> void:
		for q in [[Vector2(12, 12), x.size - Vector2(12, 22)], [Vector2(x.size.x - 12, 12), Vector2(12, x.size.y - 22)]]:
			x.draw_line(q[0], q[1], Color(0, 0, 0, 0.7), 8.0, true)
			x.draw_line(q[0], q[1], Color(0.95, 0.16, 0.1), 4.0, true))
	b.add_child(x)

func _mark(uids: Array, on: bool = true) -> void:
	var held := Chest.kept(save)
	for u in uids:
		if on and not held.has(u): marked[u] = true
		elif not on: marked.erase(u)
	_sure = ""
	said = ""
	show()

## To the left of that page: what can be marked at once, what the marked ones are worth, and the button that does it.
func _marks() -> Control:
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(262, 0)
	v.add_theme_constant_override("separation", 7)
	v.add_child(s._line("Press what may go; press it again and it stays. What any class wears, and what is part of a build, is safe.", Color(0.86, 0.81, 0.72), 15))
	var items: Dictionary = save.items
	var held := Chest.kept(save)
	var put := func(words: String, what: String, uids: Array, col: Color) -> void:
		var left := uids.filter(func(u: String) -> bool: return not marked.has(u))
		var b := s._small("%s (%d)" % [words, uids.size()], not left.is_empty(), func() -> void: _mark(uids))
		b.set_meta("mark", what)
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_color_override("font_color", col)
		v.add_child(b)
	put.call("Mark duplicates", "double", Chest.doubles(save), UiTheme.GOLD)
	for r in ["common", "rare", "epic"]:
		put.call("Mark all %s" % (RelicsData.RARITY_NAME[r] as String).to_lower(), r, items.keys().filter(func(u: String) -> bool: return RelicsData.get_def(items[u].id).rarity == r and not held.has(u)), RelicsData.RARITY_COLOR[r])
	var none := s._small("Unmark all", not marked.is_empty(), func() -> void: _mark(marked.keys(), false))
	none.set_meta("mark", "none")
	none.add_theme_font_size_override("font_size", 15)
	v.add_child(none)
	v.add_child(HSeparator.new())
	var worth: int = marked.keys().reduce(func(a: int, u: String) -> int: return a + ItemData.shards(items[u] as Dictionary), 0)
	var great := marked.keys().filter(func(u: String) -> bool: return RelicsData.great(items[u].id as String)).size()
	v.add_child(s._line("%d marked: +%d shards" % [marked.size(), worth], UiTheme.GOLD, 18))
	if great > 0: v.add_child(s._line("%d of them legendary or of a set" % great, Color(1.0, 0.6, 0.35), 15))
	var go := s._small("Sure? They are gone for good" if _sure == "melt" else "Dismantle them", not marked.is_empty(), func() -> void:
		if _sure != "melt":
			_sure = "melt"
			return show()
		_sure = ""
		var got := Chest.break_down(save, marked.keys())
		marked.clear()
		SaveService.save_data(save)
		said = "%d item%s dismantled: +%d shards" % [got[0], "" if got[0] == 1 else "s", got[1]]
		show())
	go.set_meta("melt", true)
	go.custom_minimum_size = Vector2(0, 46)
	if _sure == "melt": go.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
	v.add_child(go)
	return v

## An item pressed: worn, taken off, or broken down. Where something is worn already he sees both and says.
func press(it: Dictionary) -> void:
	if tab == "break":
		if Chest.kept(save).has(it.uid): said = "%s stays: it is %s." % [ItemData.title(it), " and ".join(Chest.held_by(save, it.uid as String))]
		else:
			_mark([it.uid], not marked.has(it.uid))
			return
		show()
		return
	var rs := state()
	for sl in rs.items:
		if is_same(rs.items[sl], it):
			_take_off(sl)
			return
	var id: String = it.id
	if not RelicsData.class_of(id) in ["", cls()]:
		said = "Only the %s can wear %s." % [ClassData.get_def(RelicsData.class_of(id)).name, ItemData.title(it)]
		show()
		return
	if RelicsData.great(id) and rs.relics.values().has(id) or rs.slots_for(id).all(func(sl: String) -> bool: return rs.relics.has(sl)):
		s.swap(it, rs, func(sl: String) -> void: _wear(it, sl), show)
		s.is_sheet = true
		s._sheet_done = done
	else: _wear(it, rs.auto_slot(id))

func _wear(it: Dictionary, sl: String) -> void:
	if run != null: run.wear(it, sl)
	else:
		Chest.wear(save, cls(), it.uid as String, sl)
		_dressed()
	said = "%s is worn." % ItemData.title(it)
	show()

func _take_off(sl: String) -> void:
	var it: Dictionary = state().items[sl]
	if run != null:
		run.rs.take_off(sl, p)
		run.remember()
	else:
		Chest.take_off(save, cls(), sl)
		_dressed()
	said = "%s is back in the %s." % [ItemData.title(it), "chest" if run == null else "bag"]
	show()

## The lobby's hero in what is now worn, so his numbers show it at once.
func _dressed() -> void:
	SaveService.save_data(save)
	var fresh := RunState.new()
	fresh.cls = cls()
	RunController.dress(p, save, fresh)

func _break(it: Dictionary) -> void:
	var held := Chest.held_by(save, it.uid as String)
	if not held.is_empty(): said = "%s stays: it is %s." % [ItemData.title(it), " and ".join(held)]
	elif RelicsData.great(it.id as String) and _sure != it.uid:
		_sure = it.uid
		said = "Dismantle %s for %d shards? Press it once more." % [ItemData.title(it), ItemData.shards(it)]
	else:
		_sure = ""
		var name := ItemData.title(it)
		said = "%s dismantled: +%d shards" % [name, Chest.break_down(save, [it.uid])[1]]
		SaveService.save_data(save)
	show()

## What he wears, whose chest it is, his sets and his numbers.
func _doll() -> Control:
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(292, 0)
	v.add_theme_constant_override("separation", 7)
	if run == null: v.add_child(s._faces(save, _changed))
	var rs := state()
	var grid := GridContainer.new()
	grid.columns = 3
	for g in ["h_separation", "v_separation"]: grid.add_theme_constant_override(g, 6)
	v.add_child(grid)
	for sl in ["shoulders", "head", "amulet", "arm_l", "torso", "arm_r", "ring_1", "pants", "ring_2", "weapon", "legs", ""]:
		var box := s._slot_box(rs, sl)
		box.custom_minimum_size = Vector2(93, 77)
		box.set_meta("slot", sl)
		if rs.relics.has(sl):
			box.gui_input.connect(func(e: InputEvent) -> void:
				if e.is_action_pressed("ui_accept") or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _take_off(sl))
		grid.add_child(box)
	var shown := {}
	for id in rs.relics.values():
		var sid: String = RelicsData.get_def(id as String).set
		if sid == "" or shown.has(sid): continue
		shown[sid] = true
		var n := RelicsData.set_count(rs.seen(), sid)
		var l := s._line("%s  %d/%d" % [RelicsData.SETS[sid].name, n, RelicsData.set_size(sid)], RelicsData.RARITY_COLOR.set, 14)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		s._tip(l, "\n".join(Screens._set_lines(sid, n).map(func(q: Array) -> String: return q[0])))
		v.add_child(l)
	v.add_child(s._numbers(p, 2, 6))
	return v

## Another class from now on.
func _changed(what: String) -> void:
	_dressed()
	said = what
	page = 0
	show()

# --- the wardrobe --------------------------------------------------------------------------------------------------
func _builds() -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	s._box.add_child(top)
	top.add_child(s._faces(save, _changed))
	var name := LineEdit.new()
	name.placeholder_text = "Name this build"
	name.max_length = Chest.NAME_LEN
	name.custom_minimum_size = Vector2(230, 36)
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name.set_meta("name", true)
	name.focus_mode = Control.FOCUS_ALL if not InputSetup.pad else Control.FOCUS_NONE
	top.add_child(name)
	var add := func(_t: String = "") -> void:
		said = "Saved." if Chest.save_build(save, name.text) else "The wardrobe is full: %d builds." % Chest.BUILDS
		SaveService.save_data(save)
		show()
	name.text_submitted.connect(add)
	s._plate(top, "Save what the %s wears now" % ClassData.get_def(cls()).name, true, add).set_meta("save", true)
	_search(top, "Search: a name, a class, an item, a spell", builds_text, func(t: String) -> void:
		builds_text = t
		fill_builds()).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1120, 480)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	s._box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 7)
	scroll.add_child(_list)
	fill_builds()

func fill_builds() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var words := builds_text.to_lower().split(" ", false)
	var n := 0
	for i in (save.builds as Array).size():
		var b: Dictionary = save.builds[i]
		var says := Chest.build_says(save, b)
		if not Array(words).all(func(w: String) -> bool: return says.contains(w)): continue
		n += 1
		_list.add_child(_build(i, b))
	if n == 0: _list.add_child(s._line("No build saved yet. Dress in the chest, choose your spells at the Altar of Paths, and save it here." if (save.builds as Array).is_empty() else "No build fits that.", Screens.MUTED, 17))

## One build: whose it is, everything it wears, its four spells with their enhancements.
func _build(i: int, b: Dictionary) -> Control:
	var c := ClassData.get_def(b["class"] as String)
	var now := Chest.build_of(save, cls(), b.name as String)
	var on: bool = b["class"] == cls() and now.worn == b.worn and now.cube == b.cube and now.bar == b.bar and now.pick == b.pick
	var plate := PanelContainer.new()
	plate.set_meta("build", i)
	plate.add_theme_stylebox_override("panel", UiTheme.box(Color(0.12, 0.08, 0.05, 0.92) if on else Color(0.07, 0.05, 0.05, 0.85), Color(1.0, 0.76, 0.34) if on else Color(0.5, 0.38, 0.22), 2 if on else 1, 10, 3))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	plate.add_child(h)
	var face := TextureRect.new()
	face.texture = WeaponArt.face(b["class"] as String)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	h.add_child(Screens.socket(face, 88.0, c.color as Color))
	var who := VBoxContainer.new()
	who.custom_minimum_size = Vector2(196, 0)
	who.add_theme_constant_override("separation", 1)
	h.add_child(who)
	var name := LineEdit.new()
	name.text = b.name
	name.max_length = Chest.NAME_LEN
	name.flat = true
	name.focus_mode = Control.FOCUS_ALL if not InputSetup.pad else Control.FOCUS_NONE
	name.add_theme_font_size_override("font_size", 19)
	name.add_theme_color_override("font_color", UiTheme.GOLD)
	var rename := func(_t: String = "") -> void:
		if name.text.strip_edges() == "" or name.text == b.name: return
		b["name"] = name.text.strip_edges()
		SaveService.save_data(save)
	name.text_submitted.connect(rename)
	name.focus_exited.connect(rename)
	who.add_child(name)
	who.add_child(s._line("%s%s" % [c.name, "  (worn now)" if on else ""], c.color as Color, 16))
	var rs := RunState.new()
	rs.cls = b["class"]
	rs.cube = (b.cube as Dictionary).values()
	for sl in b.worn:
		var it := Chest.get_item(save, b.worn[sl])
		if it.is_empty(): continue
		rs.relics[sl] = it.id
		rs.items[sl] = it
	var sets := {}
	for id in rs.relics.values(): if RelicsData.get_def(id as String).set != "": sets[RelicsData.get_def(id as String).set] = true
	for sid in sets: who.add_child(s._line("%s %d/%d" % [RelicsData.SETS[sid].name, RelicsData.set_count(rs.seen(), sid), RelicsData.set_size(sid)], RelicsData.RARITY_COLOR.set, 13))
	var grid := GridContainer.new()
	grid.columns = 6
	for g in ["h_separation", "v_separation"]: grid.add_theme_constant_override(g, 4)
	h.add_child(grid)
	for sl in RelicsData.SLOTS:
		var box := s._slot_box(rs, sl, true)
		box.custom_minimum_size = Vector2(52, 52)
		box.set_meta("piece", sl)
		grid.add_child(box)
	var powers := (b.cube as Dictionary).values().map(func(id: String) -> String: return RelicsData.get_def(id).name)
	if not powers.is_empty(): who.add_child(s._line("Altar: " + ", ".join(powers), RelicsData.RARITY_COLOR.legendary, 12))
	var spells := HBoxContainer.new()
	spells.add_theme_constant_override("separation", 4)
	spells.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(spells)
	for k in SkillsData.BAR:
		var sp := SkillsData.spell(b["class"] as String, b.bar[k] as String)
		var rn := int((b.pick as Dictionary).get(sp.id, -1))
		var v := VBoxContainer.new()
		v.custom_minimum_size = Vector2(76, 0)
		v.add_theme_constant_override("separation", 0)
		var ic := TextureRect.new()
		ic.texture = WeaponArt.skill_icon(sp.id as String)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.mouse_filter = Control.MOUSE_FILTER_STOP
		ic.set_meta("spell", sp.id)
		s._tip(ic, "%s: %s\n%s\n%s" % [InputSetup.word("skill_%d" % (k + 1)), sp.name, sp.text, "%s: %s" % [sp.runes[rn].name, sp.runes[rn].say] if rn >= 0 else "No enhancement"])
		v.add_child(Screens.socket(ic, 60.0, sp.col as Color))
		for q in [[sp.name, UiTheme.INK], [sp.runes[rn].name if rn >= 0 else "", Color(0.7, 0.62, 0.5)]]:
			var l := s._line(q[0], q[1], 11)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		spells.add_child(v)
	var does := VBoxContainer.new()
	does.custom_minimum_size = Vector2(112, 0)
	does.add_theme_constant_override("separation", 3)
	h.add_child(does)
	s._plate(does, "Wear it", not on, func() -> void:
		Chest.wear_build(save, i)
		_dressed()
		said = "%s: the %s wears it." % [b.name, c.name]
		show()).set_meta("wear", i)
	s._plate(does, "Save over it", b["class"] == cls() and not on, func() -> void:
		Chest.save_build(save, b.name as String, i)
		SaveService.save_data(save)
		said = "Saved over %s." % b.name
		show())
	var gone := "gone %d" % i
	s._plate(does, "Sure?" if _sure == gone else "Delete", true, func() -> void:
		if _sure != gone: _sure = gone
		else:
			_sure = ""
			(save.builds as Array).remove_at(i)
			SaveService.save_data(save)
		show())
	return plate
