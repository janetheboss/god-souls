class_name ChestUi
extends RefCounted
## The Chest of the lobby with the Wardrobe beside it: to the left what he wears, to the right everything he owns, searched, sorted, page by page.
## Its third page takes things apart for shards: he marks what may go (all he has twice, all of one worth, what is shown); the Altar of Powers and the end
## of a run open that page too. In a run it is the inventory (Esc, I). Always the same three fields: what he wears, his things, and the card of whatever he
## points at; none of them grows or covers another.
## Screens (s) lends it its panel, tiles and cards; what is done is done by Chest.

const COLS := 8
const ROWS := 7
const TILE := 50.0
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
var _sure: String = ""            ## what a second press on the same button does: the question that is on the screen now, and gone with whatever else he does
var _asks: bool = false
var _list: VBoxContainer          ## the part that is made anew as he types
var _foot: Array = []             ## [words, what it does]: the pause menu's own buttons
var _pages: int = 1

func open(to_save: Dictionary, player: Player, on_done: Callable, in_run: RunController = null, at: String = "", foot: Array = [], from: Callable = Callable()) -> void:
	_foot = foot
	save = to_save
	p = player
	run = in_run
	done = on_done
	altar = from
	marked.clear()
	only = ""
	if at != "": tab = at
	elif tab == "break" or run != null: tab = "chest"
	said = ""
	page = 0
	s.owned = Chest.ids(save)
	show()

## The gamepad's triggers turn the page.
func turn(by: int) -> void:
	if page + by < 0 or page + by >= _pages: return
	page += by
	fill()
	for b in _list.find_children("*", "Button", true, false):
		if b.has_meta("item"): return (b as Button).grab_focus()

func other_tab() -> void:
	if run != null:      # his things, or his spells
		tab = "chest" if tab == "spells" else "spells"
		return show()
	if altar.is_valid(): return altar.call("powers")
	tab = {"chest": "builds", "builds": "break", "break": "chest"}[tab]
	marked.clear()
	said = ""
	show()

func cls() -> String:
	return run.rs.cls if run != null else save["class"] as String

## What this class wears now, as the cards want it.
func state() -> RunState:
	if run != null: return run.rs
	var rs := Chest.state(save, cls())
	rs.hero = p      # the lobby's hero wears what this class wears
	return rs

func show() -> void:
	if not _asks: _sure = ""      # a question of long ago must not take the next press for a yes
	_asks = false
	if tab == "spells" and run != null: return s.altar(save, done, "", "", run)
	var tabs: Array = [["chest", "Equipment", true, show], ["spells", "Spells", false, other_tab]] if run != null else []
	for t in ([["chest", "The Chest"], ["builds", "The Wardrobe"], ["break", "Dismantle"]] if not altar.is_valid() else [["powers", "The Powers"], ["melt", "Transmute"], ["break", "Dismantle"]]) if run == null else []:
		tabs.append([t[0], t[1], tab == t[0], func() -> void:
			if t[0] in ["powers", "melt"]: return altar.call(t[0])
			tab = t[0]
			marked.clear()
			said = ""
			show()])
	var title: String = {"chest": "The Chest", "builds": "The Wardrobe", "break": "Dismantle"}[tab]
	if run != null: title = "%s, %s" % [ClassData.get_def(cls()).name, "keystone rift %d" % run.rs.level if run.rs.level > 0 else "normal rift"]
	var purse: Array = [[Screens.SHARD, "%d shards" % (save.shards if run == null else run.rs.shards)]] if run == null or run.rs.level > 0 else []
	if run == null: purse.append([Color(0.95, 0.7, 0.2), "%d items" % (save.items as Dictionary).size()])
	var row := s._page(title, done, tabs, purse, not _foot.is_empty())
	s.is_sheet = true
	s._sheet_done = done
	if tab == "builds": _builds(row)
	else:
		_items(row)
		s._turn = turn
	for q in _foot: s._take(s._foot, q[0], q[1]).custom_minimum_size = Vector2(230 if _foot.size() < 5 else 218, 0)
	if not _foot.is_empty(): s._foot.get_child(0).set_meta("first", true)      # Start, and A: on he goes

# --- the chest -----------------------------------------------------------------------------------------------------
func _items(row: HBoxContainer) -> void:
	var tall := Screens.PAGE.y - (Screens.FOOT if not _foot.is_empty() else 0.0)
	if tab == "break": _marks(s._pane(row, Vector2(300, tall), "forge"))
	else: _doll(s._pane(row, Vector2(300, tall), "doll"))
	var v := s._pane(row, Vector2(456, tall))
	v.add_theme_constant_override("separation", 8 if run == null else 6)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	v.add_child(top)
	var find := _search(top, "Search: name, stat, set", want.text as String, func(t: String) -> void:
		want.text = t
		page = 0
		fill())
	find.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	find.custom_minimum_size.x = 150.0
	var sort := OptionButton.new()
	for q in Chest.SORTS: sort.add_item(q)
	sort.selected = want.sort
	sort.custom_minimum_size = Vector2(140, 0)
	sort.item_selected.connect(func(i: int) -> void:
		want.sort = i
		page = 0
		fill())
	top.add_child(sort)
	if run == null:
		var mine := _chip(top, "Only mine", want.mine as bool, func() -> void: want.mine = not want.mine)
		mine.set_meta("mine", true)
		s._tip(mine, "Only what the %s can wear" % ClassData.get_def(cls()).name)
		var kinds := HBoxContainer.new()
		kinds.add_theme_constant_override("separation", 6)
		v.add_child(kinds)
		for k in KINDS:
			var b := _chip(kinds, k[0] if k[1] == "" else "", want.kind == k[1], func() -> void: want.kind = k[1])
			b.theme_type_variation = "IconButton"
			b.set_meta("kind", k[1])
			b.custom_minimum_size = Vector2(37, 36)
			if k[1] == "": continue
			b.icon = WeaponArt.relic_icon(Screens.SHAPES[{"arm": "arm_l", "ring": "ring_1"}.get(k[1], k[1])] as String)
			b.expand_icon = true
			b.add_theme_color_override("icon_normal_color", Color(0.72, 0.68, 0.64))
			s._tip(b, k[0])
		var worths := HBoxContainer.new()
		worths.add_theme_constant_override("separation", 3)
		v.add_child(worths)
		if tab == "chest":
			for r in RelicsData.RARITY_NAME:
				_chip(worths, RelicsData.RARITY_NAME[r], (want.rarities as Array).has(r), func() -> void: _flip(want.rarities as Array, r), RelicsData.RARITY_COLOR[r]).set_meta("rarity", r)
			for i in [1, 2]:
				_chip(worths, ItemData.RANKS[i].name, (want.ranks as Array).has(i), func() -> void: _flip(want.ranks as Array, i), ItemData.RANK_COLOR[i]).set_meta("rank", i)
		else:
			var twice := Chest.doubles(save).size()
			for q in [["Everything", ""], ["Duplicates (%d)" % twice, "double"]] + ([["From the last run (%d)" % last.filter(func(u: String) -> bool: return (save.items as Dictionary).has(u)).size(), "last"]] if not last.is_empty() else []):
				_chip(worths, q[0], only == q[1], func() -> void: only = q[1]).set_meta("only", q[1])
	for b in v.find_children("*", "Button", true, false): if b.has_meta("rarity") or b.has_meta("rank") or b.has_meta("only"): b.add_theme_font_size_override("font_size", 13)      # one row of them, no wider than the grid
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(428, 0)
	_list.add_theme_constant_override("separation", 7)
	v.add_child(_list)
	s._down(v)
	var words := said
	if words == "" and tab == "chest" and not InputSetup.pad: words = "Left click: compare, then choose.  Right click: put it on at once."
	v.add_child(UiTheme.fit(words, Color(1.0, 0.86, 0.55) if said != "" else Screens.MUTED, 15, Vector2(428, 24), true))
	_look(s._pane(row, Vector2(416, tall)))
	fill()

## The place for the card of what he points at. Till he points at anything: his numbers, and what the altar's powers do for him.
func _look(v: VBoxContainer) -> void:
	var side := s._reading(v, v.size)
	side.set_meta("look", true)
	side.add_child(UiTheme.fit("Point at an item to see what it gives.", Screens.MUTED, 16, Vector2(330, 24)))
	if tab == "break":
		side.add_child(UiTheme.head("What it is worth"))
		side.add_child(UiTheme.fit("An ancient thing is worth %d times as many shards, a primal one %d times." % [ItemData.RANKS[1].shards, ItemData.RANKS[2].shards], Color(0.88, 0.82, 0.73), 15, Vector2(340, 62)))
		for i in 3:
			var h := HBoxContainer.new()
			side.add_child(h)
			for q in [["Legendary or set" if i == 0 else ItemData.RANKS[i].name, 150.0], [str(ItemData.shards({"id": "r_tyr", "rank": i})), 60.0]]: h.add_child(UiTheme.fit(q[0], RelicsData.RARITY_COLOR.legendary if i == 0 else ItemData.RANK_COLOR[i], 16, Vector2(q[1], 22)))
		return
	if p != null:
		side.add_child(UiTheme.head("Your numbers"))
		side.add_child(s._numbers(p, 2))
	var rs := state()
	if rs.cube.is_empty(): return
	side.add_child(UiTheme.head("From the altar"))
	var gifts := VBoxContainer.new()
	gifts.add_theme_constant_override("separation", 0)
	side.add_child(gifts)
	for id in rs.cube:
		gifts.add_child(s._line(RelicsData.get_def(id).name as String, RelicsData.RARITY_COLOR.legendary, 16))
		for q in LegendData.of_item(id): gifts.add_child(s._words("◆ " + LegendData.brief(LegendData.marked(q)), Color(0.88, 0.82, 0.73), 14, (side.get_meta("field") as Vector2).x))      # its stone to the left tells the rest

func _flip(a: Array, v: Variant) -> void:
	if a.has(v): a.erase(v)
	else: a.append(v)

## A filter one presses in and out.
func _chip(v: Node, text: String, on: bool, cb: Callable, col: Color = Color(1.0, 0.89, 0.58)) -> Button:
	var b := s._small(text, true, func() -> void:
		cb.call()
		page = 0
		show())
	b.theme_type_variation = "ChipButton"
	b.custom_minimum_size = Vector2(0, 28)
	b.toggle_mode = true
	b.button_pressed = on
	for st in ["font_color", "font_hover_color", "font_focus_color"]: b.add_theme_color_override(st, col if on else col.lerp(Color(0.45, 0.42, 0.4), 0.4))
	for st in ["font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(st, col.lerp(Color.WHITE, 0.2))
	v.add_child(b)
	return b

func _search(v: Node, hint: String, text: String, cb: Callable) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.text = text
	e.clear_button_enabled = true
	e.custom_minimum_size = Vector2(300, 34)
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
	var many_of := COLS * ROWS
	var pages := maxi(ceili(all.size() / float(many_of)), 1)
	_pages = pages
	page = clampi(page, 0, pages - 1)
	var grid := GridContainer.new()
	grid.columns = COLS
	grid.custom_minimum_size = Vector2(0, ROWS * (TILE + 4.0) - 4.0)
	for g in ["h_separation", "v_separation"]: grid.add_theme_constant_override(g, 4)
	_list.add_child(grid)
	for uid in all.slice(page * many_of, (page + 1) * many_of):
		var it := Chest.get_item(save, uid)
		var on := rs.items.values().any(func(o: Variant) -> bool: return is_same(o, it))
		var goes := marked.has(uid)
		var b := s._item_tile(it, "Goes" if goes else ("Worn" if on else ("Kept" if held.has(uid) else ("Twice" if twice.has(uid) else ("New" if it.get("new", false) else ("Spare" if rs.relics.values().has(it.id) else ""))))), on, TILE)
		if goes: _cross(b)
		elif held.has(uid): b.modulate = Color(0.55, 0.52, 0.52)
		if tab == "chest" and not on and rs.wants(it.id as String, it): _better(b)
		s._hover(b, it, rs)
		b.set_meta("does", ("Keep it" if goes else "Mark it") if tab == "break" else ("Take it off" if on else "Put it on"))
		if run == null and tab == "chest" and not held.has(uid): b.set_meta("also", "Dismantle it")
		if grid.get_child_count() == 0 and _foot.is_empty(): b.set_meta("first", true)
		b.pressed.connect(press.bind(it))
		for q in [b.mouse_exited, b.focus_exited]: q.connect(func() -> void: it.erase("new"))
		b.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton:      # the right button does it at once: on with it, or off
				if e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: press(it, true)
			elif run == null and tab == "chest" and e.is_action_pressed("ui_other"): _break(it))
		grid.add_child(b)
	if all.is_empty():
		grid.columns = 1
		var none := s._line("Nothing here fits that." if not (save.items as Dictionary).is_empty() else "Empty. What you find in the rifts is yours to keep.", Screens.MUTED, 17)
		none.custom_minimum_size = Vector2(420, 0)
		grid.add_child(none)
	var foot := s._leaves(page, pages, all.size(), func(by: int) -> void:
		page += by
		fill())
	_list.add_child(foot)
	if tab != "break": return
	var here := all.filter(func(u: String) -> bool: return not held.has(u) and not marked.has(u))
	var those := s._small("Mark all of these (%d)" % here.size(), not here.is_empty(), func() -> void: _mark(here))
	those.set_meta("mark", "shown")
	those.theme_type_variation = "ChipButton"
	foot.add_child(those)

## A thing that is to go: crossed out.
func _cross(b: Button) -> void:
	b.modulate = Color(1.0, 0.55, 0.5)
	b.set_meta("goes", true)
	var x := Control.new()
	x.set_anchors_preset(Control.PRESET_FULL_RECT)
	x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	x.draw.connect(func() -> void:
		for q in [[Vector2(11, 9), x.size - Vector2(11, 20)], [Vector2(x.size.x - 11, 9), Vector2(11, x.size.y - 20)]]:
			x.draw_line(q[0], q[1], Color(0, 0, 0, 0.7), 7.0, true)
			x.draw_line(q[0], q[1], Color(0.95, 0.16, 0.1), 3.5, true))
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
func _marks(v: VBoxContainer) -> void:
	s._down(v)
	v.add_child(UiTheme.fit("Press what may go; press it again and it stays. What any class wears, and what is part of a build, is safe.", Color(0.9, 0.84, 0.75), 16, Vector2(272, 76)))
	var items: Dictionary = save.items
	var held := Chest.kept(save)
	var put := func(words: String, what: String, uids: Array, col: Color) -> void:
		var left := uids.filter(func(u: String) -> bool: return not marked.has(u))
		var b := s._small("%s (%d)" % [words, uids.size()], not left.is_empty(), func() -> void: _mark(uids))
		b.set_meta("mark", what)
		b.theme_type_variation = "ChipButton"
		b.custom_minimum_size = Vector2(272, 32)
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", col)
		v.add_child(b)
	put.call("Mark duplicates", "double", Chest.doubles(save), UiTheme.GOLD)
	for q in [["Mark all legendaries", "legendary"], ["Mark all pieces of sets", "set"]]:      # nothing ancient or primal: that one looks at first
		put.call(q[0], q[1], items.keys().filter(func(u: String) -> bool: return RelicsData.get_def(items[u].id).rarity == q[1] and ItemData.rank_of(items[u]) == 0 and not held.has(u)), RelicsData.RARITY_COLOR[q[1]])
	var none := s._small("Unmark all", not marked.is_empty(), func() -> void: _mark(marked.keys(), false))
	none.set_meta("mark", "none")
	none.theme_type_variation = "ChipButton"
	none.custom_minimum_size = Vector2(272, 32)
	none.add_theme_font_size_override("font_size", 16)
	v.add_child(none)
	var worth: int = marked.keys().reduce(func(a: int, u: String) -> int: return a + ItemData.shards(items[u] as Dictionary), 0)
	var old := marked.keys().filter(func(u: String) -> bool: return ItemData.rank_of(items[u]) > 0).size()
	v.add_child(UiTheme.fit(said if said != "" and marked.is_empty() else "%d marked: +%d shards" % [marked.size(), worth], UiTheme.GOLD, 20, Vector2(272, 30), true))
	v.add_child(UiTheme.fit("%d of them ancient or primal" % old if old > 0 else "", Color(1.0, 0.6, 0.35), 15, Vector2(272, 20)))
	var go := s._take(v, "Gone for good: sure?" if _sure == "melt" else "Dismantle them", func() -> void:
		if _sure != "melt":
			_ask("melt")
			return show()
		_sure = ""
		var got := Chest.break_down(save, marked.keys())
		marked.clear()
		SaveService.save_data(save)
		said = "%d item%s dismantled: +%d shards" % [got[0], "" if got[0] == 1 else "s", got[1]]
		show())
	go.disabled = marked.is_empty()
	go.set_meta("melt", true)
	go.custom_minimum_size = Vector2(272, 46)
	if _sure == "melt": go.add_theme_color_override("font_color", Color(1.0, 0.75, 0.4))

## A green arrow: he would be better off with it on.
static func _better(b: Button) -> void:
	b.set_meta("better", true)
	b.draw.connect(func() -> void:
		var m := Vector2(b.size.x - 11.0, 11.0)
		for q in [[8.0, Color(0, 0, 0, 0.85)], [5.6, Color(0.35, 0.95, 0.35)]]:
			var r: float = q[0]
			b.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -r), m + Vector2(r, r * 0.75), m + Vector2(-r, r * 0.75)]), q[1]))

## An item pressed: worn, taken off, or broken down. Where something is worn already he sees both and says; at_once: he has said so already.
func press(it: Dictionary, at_once: bool = false) -> void:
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
	if at_once: _wear(it, rs.relics.find_key(id) if rs.relics.values().has(id) else rs.auto_slot(id))
	elif rs.relics.values().has(id) or rs.slots_for(id).all(func(sl: String) -> bool: return rs.relics.has(sl)):
		s.swap(it, rs, func(sl: String) -> void: _wear(it, sl), show)
		s.is_sheet = true
		s._sheet_done = done
	else: _wear(it, rs.auto_slot(id))

func _wear(it: Dictionary, sl: String) -> void:
	if _sealed(): return
	if run != null: run.wear(it, sl)
	else:
		Chest.wear(save, cls(), it.uid as String, sl)
		_dressed()
	said = "%s is worn." % ItemData.title(it)
	show()

func _take_off(sl: String) -> void:
	if _sealed(): return
	var it: Dictionary = state().items[sl]
	if run != null:
		run.rs.take_off(sl, p)
		run.remember()
	else:
		Chest.take_off(save, cls(), sl)
		_dressed()
	said = "%s is back in the %s." % [ItemData.title(it), "chest" if run == null else "bag"]
	show()

## What was in the right hand goes into the left, and the other way round.
func _swap() -> void:
	if _sealed(): return
	if run != null:
		run.rs.swap_hands(p)
		run.remember()
	else:
		Chest.swap_hands(save, cls())
		_dressed()
	said = "%s is in the left hand now." % ItemData.title(state().items.weapon)
	show()

## The lobby's hero in what is now worn, so his numbers show it at once.
func _dressed() -> void:
	SaveService.save_data(save)
	var fresh := RunState.new()
	fresh.cls = cls()
	RunController.dress(p, save, fresh)

## In a keystone rift he goes on as he came.
func _sealed() -> bool:
	if run == null or not run.sealed or run.rs.won: return false
	said = "In a keystone rift nobody changes what he wears or can do."
	show()
	return true

func _ask(what: String) -> void:
	_sure = what
	_asks = true

func _break(it: Dictionary) -> void:
	var held := Chest.held_by(save, it.uid as String)
	if not held.is_empty(): said = "%s stays: it is %s." % [ItemData.title(it), " and ".join(held)]
	elif _sure != it.uid:
		_ask(it.uid as String)
		said = "Dismantle %s for %d shards? Press it once more." % [ItemData.title(it), ItemData.shards(it)]
	else:
		_sure = ""
		var name := ItemData.title(it)
		said = "%s dismantled: +%d shards" % [name, Chest.break_down(save, [it.uid])[1]]
		SaveService.save_data(save)
	show()

## Whose it is, what he wears, what the altar gives him beside it, and his sets.
func _doll(v: VBoxContainer) -> void:
	if run == null: v.add_child(s._faces(save, _changed))
	var rs := state()
	var grid := GridContainer.new()
	grid.columns = 3
	for g in ["h_separation", "v_separation"]: grid.add_theme_constant_override(g, 7)
	v.add_child(grid)
	for sl in ["shoulders", "head", "amulet", "arm_l", "torso", "arm_r", "ring_1", "pants", "ring_2", "weapon", "legs", "weapon_2"]:
		var box := s._slot_box(rs, sl)
		box.custom_minimum_size = Vector2(86, 80)
		box.set_meta("slot", sl)
		if rs.relics.has(sl):
			box.set_meta("does", "Take it off")
			Screens._lit(box)
			box.gui_input.connect(func(e: InputEvent) -> void:
				if e.is_action_pressed("ui_accept") or e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]: _take_off(sl))
		grid.add_child(box)
	var line := HBoxContainer.new()
	v.add_child(line)
	var said_ := UiTheme.head("From the altar", 15)
	said_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(said_)
	var swap := s._small("Swap hands", rs.relics.has("weapon_2"), _swap)      # he is seen with what is in the left one, and strikes with it
	swap.set_meta("swap", true)
	line.add_child(swap)
	var stones := HBoxContainer.new()
	stones.add_theme_constant_override("separation", 7)
	v.add_child(stones)
	for i in Cube.PLACES.size(): stones.add_child(s.power_box(Cube.PLACES[i], rs.cube[i] if i < rs.cube.size() else "", 56.0))
	stones.add_child(UiTheme.fit("Effect only: not worn, not in your %s" % ("bag" if run != null else "chest") if not rs.cube.is_empty() else "No power chosen", Screens.MUTED, 14, Vector2(80, 56), true))
	var shown := {}
	for id in rs.relics.values():
		var sid: String = RelicsData.get_def(id as String).set
		if sid == "" or shown.has(sid) or shown.size() == 3: continue
		shown[sid] = true
		var worn := RelicsData.set_count(rs.relics, sid)
		var n := RelicsData.set_count(rs.seen(), sid)
		var l := UiTheme.fit("%s  %d/%d%s" % [RelicsData.SETS[sid].name, n, RelicsData.set_size(sid), "\n%d worn, and %d from the altar" % [worn, n - worn] if n > worn else ""], RelicsData.RARITY_COLOR.set, 15, Vector2(272, 37 if n > worn else 19))
		l.set_meta("of_set", [sid, worn, n])
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.focus_mode = Control.FOCUS_ALL
		s._card_on(l, func() -> void: s._card.add_child(s._set_sheet(sid, rs, s._side.get_meta("field") as Vector2)))
		v.add_child(l)

## Another class from now on.
func _changed(what: String) -> void:
	_dressed()
	said = what
	page = 0
	show()

# --- the wardrobe --------------------------------------------------------------------------------------------------
func _builds(row: HBoxContainer) -> void:
	var v := s._pane(row, Screens.PAGE)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	top.add_child(s._faces(save, _changed, 300.0))
	var name := LineEdit.new()
	name.placeholder_text = "Name this build"
	name.max_length = Chest.NAME_LEN
	name.custom_minimum_size = Vector2(210, 36)
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name.set_meta("name", true)
	name.focus_mode = Control.FOCUS_ALL if not InputSetup.pad else Control.FOCUS_NONE
	top.add_child(name)
	var add := func(_t: String = "") -> void:
		said = "Saved." if Chest.save_build(save, name.text) else "The wardrobe is full: %d builds." % Chest.BUILDS
		SaveService.save_data(save)
		show()
	name.text_submitted.connect(add)
	s._plate(top, "Save what the %s wears" % ClassData.get_def(cls()).name, true, add).set_meta("save", true)
	var find := _search(top, "Search: name, class, item, spell", builds_text, func(t: String) -> void:
		builds_text = t
		fill_builds())
	find.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	find.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(UiTheme.fit(said if said != "" else "A build is everything at once: what is worn, the powers of the altar, the spells and their enhancements.", Color(1.0, 0.86, 0.55) if said != "" else Screens.MUTED, 15, Vector2(1172, 22)))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1172, 484)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	v.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	fill_builds()

func fill_builds() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var words := builds_text.to_lower().split(" ", false)
	var n := 0
	var at := range((save.builds as Array).size())
	for i in at.filter(func(k: int) -> bool: return save.builds[k]["class"] == cls()) + at.filter(func(k: int) -> bool: return save.builds[k]["class"] != cls()):      # his own first
		var b: Dictionary = save.builds[i]
		var says := Chest.build_says(save, b)
		if not Array(words).all(func(w: String) -> bool: return says.contains(w)): continue
		n += 1
		_list.add_child(_build(i, b))
	if n == 0: _list.add_child(s._line("No build saved yet. Dress in the chest, choose your spells at the Altar of Paths, and save it here." if (save.builds as Array).is_empty() else "No build fits that.", Screens.MUTED, 17))

## One build: whose it is, everything it wears, the altar's powers, its four spells and the dash with their enhancements.
func _build(i: int, b: Dictionary) -> Control:
	var c := ClassData.get_def(b["class"] as String)
	var now := Chest.build_of(save, cls(), b.name as String)
	var on: bool = b["class"] == cls() and now.worn == b.worn and Cube.same(now.cube, b.cube) and now.bar == b.bar and now.pick == b.pick
	var plate := PanelContainer.new()
	plate.set_meta("build", i)
	var frame := UiTheme.pane_box(9.0, Color(0.95, 0.74, 0.36) if on else Color(0.38, 0.29, 0.18))
	frame.top = Color(0.16, 0.105, 0.052, 0.95) if on else Color(0.078, 0.061, 0.06, 0.95)
	plate.add_theme_stylebox_override("panel", frame)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.custom_minimum_size = Vector2(0, 96)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 2)
	plate.add_child(all)
	var face := TextureRect.new()
	face.texture = WeaponArt.face(b["class"] as String)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	h.add_child(Screens.socket(face, 96.0, c.color as Color))
	var who := VBoxContainer.new()
	who.custom_minimum_size = Vector2(196, 0)
	who.add_theme_constant_override("separation", 1)
	h.add_child(who)
	var name := LineEdit.new()
	name.text = b.name
	name.max_length = Chest.NAME_LEN
	name.flat = true
	name.focus_mode = Control.FOCUS_ALL if not InputSetup.pad else Control.FOCUS_NONE
	name.add_theme_font_size_override("font_size", 18)
	name.add_theme_color_override("font_color", UiTheme.GOLD)
	name.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	var rename := func(_t: String = "") -> void:
		if name.text.strip_edges() == "" or name.text == b.name: return
		b["name"] = name.text.strip_edges()
		SaveService.save_data(save)
	name.text_submitted.connect(rename)
	name.focus_exited.connect(rename)
	all.add_child(name)
	all.add_child(h)
	who.add_child(UiTheme.fit("%s%s" % [c.name, "  (worn now)" if on else ""], (c.color as Color).lerp(Color.WHITE, 0.15), 16, Vector2(196, 22)))
	var rs := Chest.state_of(save, b)
	var sets := {}
	for id in rs.relics.values(): if RelicsData.get_def(id as String).set != "": sets[RelicsData.get_def(id as String).set] = true
	for sid in sets.keys().slice(0, 2): who.add_child(UiTheme.fit("%s %d/%d" % [RelicsData.SETS[sid].name, RelicsData.set_count(rs.seen(), sid), RelicsData.set_size(sid)], RelicsData.RARITY_COLOR.set, 14, Vector2(196, 18)))
	var grid := GridContainer.new()
	grid.columns = 6
	for g in ["h_separation", "v_separation"]: grid.add_theme_constant_override(g, 4)
	h.add_child(grid)
	for sl in RelicsData.SLOTS:
		var box := s._slot_box(rs, sl, true)
		box.custom_minimum_size = Vector2(46, 46)
		box.set_meta("piece", sl)
		grid.add_child(box)
	var stones := VBoxContainer.new()
	stones.add_theme_constant_override("separation", 1)
	h.add_child(stones)
	for place in Cube.PLACES: stones.add_child(s.power_box(place, (b.cube as Dictionary).get(place, ""), 31.0, b["class"] as String))
	var spells := HBoxContainer.new()
	spells.add_theme_constant_override("separation", 2)
	spells.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(spells)
	for k in SkillsData.BAR + 1:
		var sp := SkillsData.spell(b["class"] as String, b.bar[k] as String if k < SkillsData.BAR else SkillsData.DASH[b["class"]])
		var rn := int((b.pick as Dictionary).get(sp.id, -1))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		var ic := TextureRect.new()
		ic.texture = WeaponArt.skill_icon(sp.id as String)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.mouse_filter = Control.MOUSE_FILTER_STOP
		ic.set_meta("spell", sp.id)
		s._tip(ic, "%s: %s\n%s\n%s" % [InputSetup.word(Screens._act_of(k)), sp.name, SpellWords.text(sp), "%s: %s" % [sp.runes[rn].name, SpellWords.says(sp, rn)] if rn >= 0 else "No enhancement"])
		v.add_child(Screens.socket(ic, 46.0, sp.col as Color))
		for q in [[sp.name, UiTheme.INK, 34.0], [sp.runes[rn].name if rn >= 0 else "", Color(0.75, 0.66, 0.53), 30.0]]:
			var l := UiTheme.fit(q[0], q[1], 12, Vector2(70, q[2]))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		spells.add_child(v)
	var does := VBoxContainer.new()
	does.custom_minimum_size = Vector2(112, 0)
	does.add_theme_constant_override("separation", 4)
	h.add_child(does)
	var press := func(words: String, can: bool, cb: Callable) -> Button:
		var q := s._small(words, can, cb)
		q.theme_type_variation = "ChipButton"
		q.custom_minimum_size = Vector2(112, 29)
		does.add_child(q)
		return q
	(press.call("Wear it", not on, func() -> void:
		Chest.wear_build(save, i)
		_dressed()
		said = "%s: the %s wears it." % [b.name, c.name]
		show()) as Button).set_meta("wear", i)
	press.call("Save over it", b["class"] == cls() and not on, func() -> void:
		Chest.save_build(save, b.name as String, i)
		SaveService.save_data(save)
		said = "Saved over %s." % b.name
		show())
	var gone := "gone %d" % i
	press.call("Sure?" if _sure == gone else "Delete", true, func() -> void:
		if _sure != gone: _ask(gone)
		else:
			_sure = ""
			(save.builds as Array).remove_at(i)
			SaveService.save_data(save)
		show())
	return plate
