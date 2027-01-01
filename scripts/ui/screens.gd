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
var _his: String = ""        ## whose things are pointed at, where that may be another than who stands there: a build in the wardrobe
var _over: Control = null    ## what has a card and the mouse on it
var _trail: Array = []        ## [milliseconds, place] of the mouse, of late
var _side: Control = null    ## where the card of the item pointed at is shown, on screens that keep a place for it; else it floats beside the mouse
var guide_ui: GuideUi = null ## what the Keeper and the Ferryman explain
var _reads: ScrollContainer = null   ## a long text on a page, that the right stick moves too
var party_ui: PartyUi = null ## who plays with him; what they trade
var chest_ui: ChestUi = null ## kept, so that a search and a page are still there when he comes back

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_shade = Control.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade, false, Node.INTERNAL_MODE_BACK)      # over every page, and none of its things

func _input(e: InputEvent) -> void:
	if _caught(e): return
	InputSetup.heard(e)
	_steered(e)
	if e is InputEventMouseMotion: _trail.append([Time.get_ticks_msec(), e.position])
	if _trail.size() > 200: _trail = _trail.slice(-100)      # one a picture, or a thousand a second
	if open and InputSetup.pad and get_viewport().gui_get_focus_owner() == null:
		_focus()
	if is_instance_valid(_side) and e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll_side(70.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -70.0)

## A long card in its place: the wheel moves it wherever the mouse is (on its way there it would point at other items), and the right stick.
func _scroll_side(by: float) -> void:
	(_side.get_parent() as ScrollContainer).scroll_vertical += roundi(by)

# One thing is lit at a time: what the mouse is on, or, once he goes on with the arrows or a gamepad, what those have brought him to.
var _by_keys := false        ## it is the arrows
var _shade: Control          ## keeps the mouse, wherever it lies, off the page meanwhile
const STEPS: Array[String] = ["ui_up", "ui_down", "ui_left", "ui_right", "ui_focus_next", "ui_focus_prev"]
func _steers() -> bool: return InputSetup.pad or _by_keys
func _steered(e: InputEvent) -> void:
	if e is InputEventMouseButton or e is InputEventMouseMotion and not InputSetup.pad:
		_by_keys = false
		_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE      # (the next move of the mouse finds what is under it; a press at once)
	elif open and e is InputEventKey and STEPS.any(func(a: String) -> bool: return e.is_action_pressed(a)):
		var on := get_viewport().gui_get_focus_owner()
		if on is LineEdit: return
		_by_keys = true
		if on == null:      # the first step only shows where he is: where the mouse was
			var at := _pressable(get_viewport().gui_get_hovered_control())
			if at != null and _stands().has(at): at.grab_focus()
			else: _focus()
			get_viewport().set_input_as_handled()
		_keep_off()

func _keep_off() -> void:
	var to := Control.MOUSE_FILTER_STOP if open and _steers() else Control.MOUSE_FILTER_IGNORE
	if _shade.mouse_filter == to: return
	_shade.mouse_filter = to
	get_viewport().update_mouse_cursor_state()

## What a press there would press.
static func _pressable(c: Control) -> Control:
	while c != null and not (c is BaseButton and not (c as BaseButton).disabled) and c.focus_mode != Control.FOCUS_ALL: c = c.get_parent() as Control
	return c

func _let_go() -> void:
	var on := get_viewport().gui_get_focus_owner()
	if on == null or on is LineEdit: return
	var at := _pressable(get_viewport().gui_get_hovered_control())
	if at != null and at != on: get_viewport().gui_release_focus()

func _process(delta: float) -> void:
	_keep_off()
	if not open: return
	if not _steers(): _let_go()
	if _held_on: _held_on = Input.is_action_pressed("ui_leaf_prev") or Input.is_action_pressed("ui_leaf_next")
	else: for by in [-1, 1]: if Input.is_action_just_pressed("ui_leaf_prev" if by < 0 else "ui_leaf_next") and _turn.is_valid(): _turn.call(by)
	if not InputSetup.pad: return
	var stick := Input.get_axis("aim_up", "aim_down")
	if absf(stick) > 0.2:
		if is_instance_valid(_side): _scroll_side(stick * 900.0 * delta)
		elif is_instance_valid(_reads): _reads.scroll_vertical += roundi(stick * 900.0 * delta)
	_go_on(delta)

## What is held goes on by itself: a direction (the engine takes one step for each press), and the triggers.
const HELD := 0.36           ## s until it does
const AGAIN := 0.09          ## and from one step to the next
var _held_t := 0.0
var _held_on := false        ## the trigger that opened this page is still down: here it means nothing until he lets it go
func _go_on(delta: float) -> void:
	var c := get_viewport().gui_get_focus_owner()
	var way := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	var leaf := signf(Input.get_axis("ui_leaf_prev", "ui_leaf_next")) if not _held_on else 0.0
	if way.length() < 0.55 and leaf == 0.0 or c is OptionButton and (c as OptionButton).get_popup().visible:
		_held_t = 0.0
		return
	_held_t += delta
	if _held_t < HELD: return
	_held_t -= AGAIN * (1.0 if leaf == 0.0 or way.length() >= 0.55 else 2.0)
	if way.length() < 0.55:
		if _turn.is_valid(): _turn.call(int(leaf))
	elif c is Slider and absf(way.x) > absf(way.y): (c as Slider).value += (c as Slider).step * signf(way.x)
	elif c != null:
		var to := c.find_valid_focus_neighbor((SIDE_RIGHT if way.x > 0.0 else SIDE_LEFT) if absf(way.x) > absf(way.y) else (SIDE_BOTTOM if way.y > 0.0 else SIDE_TOP))
		if to != null: to.grab_focus()

## What the buttons do now, for the thing he stands on (PadBar). A thing says so itself: "does" for the first button, "also" for the second.
func told(c: Control) -> Array:
	var out: Array = []
	if c is Slider: out.append(["ui_side", "Change"])
	elif c != null and (c is BaseButton or c.has_meta("does")): out.append(["ui_accept", c.get_meta("does", "Open" if c is OptionButton else "Choose")])
	if c != null and c.has_meta("also"): out.append(["ui_other", c.get_meta("also")])
	var long: Control = _side if is_instance_valid(_side) else (_reads.get_child(0) as Control if is_instance_valid(_reads) else null)
	if long != null and long.size.y > (long.get_parent() as Control).size.y + 2.0: out.append(["ui_read", "Read on"])
	if _back.is_valid(): out.append(["ui_cancel", "Back" if _title != "Paused" else "Resume"])
	return out

## A gamepad has no pointer: something must have the focus. was: what he stood on before the page was made anew: [what it was, where it was].
## Else what the page puts first ("first"), or the first thing that stands on it: its head holds the way out.
var _land: Array = []        ## where he shall stand on the page that is made next, as _focus wants it
func _focus(was: Array = []) -> void:
	if not open or get_viewport().gui_get_focus_owner() != null: return
	var all := _stands()
	if all.is_empty(): return
	var i := -1
	if not was.is_empty():
		i = all.find_custom(func(c: Control) -> bool: return was[0] != "" and _who(c) == was[0])
		if i < 0:      # it is gone: what is nearest to where it was
			i = 0
			for k in all.size(): if _middle(all[k]).distance_to(was[1] as Vector2) < _middle(all[i]).distance_to(was[1] as Vector2): i = k
	if i < 0: i = all.find_custom(func(c: Control) -> bool: return c.has_meta("first"))
	if i < 0 and is_instance_valid(_main) and not all.any(func(c: Control) -> bool: return _main.is_ancestor_of(c)): i = all.find_custom(func(c: Control) -> bool: return c.has_meta("tab") and (c as Button).button_pressed)      # nothing to press on it: its own tab
	if i < 0: i = maxi(all.find_custom(func(c: Control) -> bool: return c is Button and (not is_instance_valid(_main) or _main.is_ancestor_of(c))), 0)
	(all[i] as Control).grab_focus()

static func _middle(c: Control) -> Vector2: return c.get_global_rect().get_center()

## All that a gamepad can stand on, in the order of the page (not of the screen that is just going).
func _stands() -> Array:
	var out: Array = []
	for c in get_children():
		if not c.is_queued_for_deletion():
			out.append_array(c.find_children("*", "Control", true, false).filter(func(b: Control) -> bool: return b.focus_mode == Control.FOCUS_ALL and b.is_visible_in_tree() and not (b is BaseButton and (b as BaseButton).disabled)))
	return out

func _buttons() -> Array: return _stands().filter(func(c: Control) -> bool: return c is Button)

## What a thing on a page is, so that it is found again when the page is made anew.
static func _who(c: Control) -> String:
	for k in ["slot", "item", "place_on", "spell", "stat", "take", "power", "place", "recipe", "class", "tab", "only", "kind", "rarity", "rank", "term", "mark", "mine", "by", "point"]:
		if c.has_meta(k): return "%s %s %s" % [k, c.get_meta(k), c.get_meta("from", "")]
	return ""

func _unhandled_input(e: InputEvent) -> void:
	if is_sheet and (e.is_action_pressed("inventory") or e.is_action_pressed("spells")):
		get_viewport().set_input_as_handled()   # or Game would open it again at once
		var to := "spells" if e.is_action_pressed("spells") else "chest"
		if chest_ui.run != null and chest_ui.tab != to: chest_ui.other_tab()      # the other half of it
		else: _sheet_done.call()
	elif open and InputSetup.pad and ["ui_prev", "ui_next", "ui_tab"].any(func(a: String) -> bool: return e.is_action_pressed(a)):
		get_viewport().set_input_as_handled()
		var by := -1 if e.is_action_pressed("ui_prev") else 1
		var here := _tabs.find_custom(func(t: Array) -> bool: return t[2])
		if _tabs.size() > 1 and here >= 0: (_tabs[posmod(here + by, _tabs.size())][3] as Callable).call()
		elif _jump.is_valid(): _jump.call(by)
		elif _turn.is_valid() and not e.is_action_pressed("ui_tab"): _turn.call(by)
	elif open and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")) and _back.is_valid():
		get_viewport().set_input_as_handled()
		_back.call()

static var live: bool = false      ## the game goes on behind the pages (OpenRift)
func close() -> void:
	var was_open := open
	_wants = []
	for c in get_children():
		c.queue_free()
	open = false
	is_sheet = false
	_side = null
	_back = Callable()
	get_tree().paused = false
	if live and was_open: for p in Player.here: if p.lead: p.notification(NOTIFICATION_UNPAUSED)      # what is still held was meant for the page

## What every screen begins with: the last one gone, the game held, the world dark behind it.
func _begin(title: String, back: Callable) -> void:
	if _steers():   # the same screen made anew after a press: he stays on what he was on
		var on := get_viewport().gui_get_focus_owner()
		var held: Array = [_who(on), _middle(on)] if open and title == _title and on != null and is_ancestor_of(on) else []
		if not _land.is_empty(): held = _land
		get_viewport().gui_release_focus()
		_focus.call_deferred(held)
	_land = []
	_title = title
	for c in get_children():
		c.queue_free()
	if not open: _held_on = true
	open = true
	is_sheet = false
	_side = null
	_reads = null
	_main = null
	_turn = Callable()
	_jump = Callable()
	_tabs = []
	_back = back
	get_tree().paused = not live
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
	add_child(PadBar.new(self))

const PAGE := Vector2(1200.0, 594.0)      ## what is under the head of a page
const FOOT := 56.0                        ## what a row of great buttons below takes of it
var _foot: HBoxContainer
var _main: Control           ## what stands between the head and the foot of a page
## One of the great pages. All of them are of one size, whatever stands on them: nothing on a page can make it grow, so nothing moves or shrinks when something
## else is looked at. tabs: [id, words, open now, what a press does] each; purse: [colour of its stone, words] each; feet: with a row for great buttons below
## (_foot), its panes are lower by FOOT then. Returned: the row its panes stand in.
func _page(title: String, back: Callable, tabs: Array = [], purse: Array = [], feet: bool = false) -> HBoxContainer:
	_begin(title, back)
	var frame := Panel.new()
	frame.theme = UiTheme.get_theme()
	frame.add_theme_stylebox_override("panel", UiTheme.panel_box())
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.custom_minimum_size = PAGE + Vector2(68, 114)
	frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
	frame.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(frame)
	_box = VBoxContainer.new()
	_box.position = Vector2(34, 28)
	_box.size = PAGE + Vector2(0, 56)
	_box.add_theme_constant_override("separation", 8)
	frame.add_child(_box)
	var head := Control.new()
	head.custom_minimum_size = Vector2(PAGE.x, 48)
	_box.add_child(head)
	head.draw.connect(func() -> void: UiTheme.band(head))
	var name := UiTheme.title_label(title, 30)
	name.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(name)
	var left := HBoxContainer.new()
	left.add_theme_constant_override("separation", 2)
	left.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	head.add_child(left)
	_tabs = tabs
	if tabs.size() > 1: left.add_child(PadSign.Mark.new("ui_prev"))
	for t in tabs:
		var b := Button.new()
		b.theme_type_variation = "TabButton"
		b.text = t[1]
		b.toggle_mode = true
		b.button_pressed = t[2]
		b.size_flags_vertical = Control.SIZE_SHRINK_END      # it stands on the line of the head
		b.set_meta("tab", t[0])
		b.pressed.connect(t[3])
		left.add_child(b)
	if tabs.size() > 1: left.add_child(PadSign.Mark.new("ui_next"))
	var right := HBoxContainer.new()
	right.add_theme_constant_override("separation", 7)
	right.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	head.add_child(right)
	for q in purse:
		var stone := TextureRect.new()
		stone.texture = UiTheme.gem(q[0])
		stone.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		right.add_child(stone)
		var l := _line(q[1], UiTheme.INK, 17)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		right.add_child(l)
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(9, 0)
		right.add_child(gap)
	_plate(right, "Back", true, back)
	var ends := left.get_combined_minimum_size().x + 14.0
	var f := name.get_theme_font("font")
	if ends > (PAGE.x - f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, name.get_theme_font_size("font_size")).x) * 0.5:      # many tabs: the title stands in the middle of what they leave
		name.offset_left = ends
		name.offset_right = -right.get_combined_minimum_size().x - 14.0
	var body := Control.new()
	body.custom_minimum_size = PAGE - Vector2(0, FOOT if feet else 0.0)
	body.clip_contents = true
	_box.add_child(body)
	var row := HBoxContainer.new()
	row.size = body.custom_minimum_size
	row.add_theme_constant_override("separation", 14)
	body.add_child(row)
	_main = body
	if feet:
		var below := Control.new()
		below.custom_minimum_size = Vector2(PAGE.x, FOOT - 8.0)
		_box.add_child(below)
		_foot = HBoxContainer.new()
		_foot.size = below.custom_minimum_size
		_foot.alignment = BoxContainer.ALIGNMENT_CENTER
		_foot.add_theme_constant_override("separation", 26)
		below.add_child(_foot)
		_fit_foot.call_deferred(_foot)      # when all its buttons hang there
	return row

## However many buttons hang below a page, they stay on it: what is too much is taken from the room beside their words.
func _fit_foot(foot: HBoxContainer) -> void:
	if not is_instance_valid(foot) or foot.is_queued_for_deletion(): return
	var all := foot.get_children()
	var room := PAGE.x - 26.0 * (all.size() - 1)
	var wide := 0.0
	var words := 0.0
	for b: Control in all:
		wide += b.get_combined_minimum_size().x
		words += b.get_minimum_size().x
	if wide > room:
		for b: Control in all: b.custom_minimum_size.x = floorf(b.get_minimum_size().x + maxf(room - words, 0.0) / all.size())
	foot.size.x = PAGE.x
	foot.position.x = 0.0

const SHARD := Color(0.95, 0.12, 0.08)
const KEY := Color(0.35, 0.6, 1.0)
## How each painting hangs behind its pane (PaneBox): how far down it is seen, how near, which end of it is kept, how bright.
const HANGS: Dictionary = {"gate": [0.58, 1.25, 0.9, 1.0], "powers": [0.4, 1.3, 1.0, 1.0], "forge": [0.36, 1.25, 0.3, 1.0], "doll": [1.3, 1.0, 0.0, 0.42], "scene_victory": [0.92, 1.0, 0.0, 1.0], "scene_defeat": [0.92, 1.0, 0.0, 1.0]}
## A field of a page: its size is its own, not that of what stands in it. art: a painting behind it (art/ui/pane_<art>.jpg, or scene_...). Returned: the column within, 14 px in.
func _pane(row: Node, field: Vector2, art: String = "", hue: Color = Color(0.34, 0.26, 0.16)) -> VBoxContainer:
	var pc := Panel.new()
	pc.custom_minimum_size = field
	pc.clip_contents = true
	pc.set_meta("pane", field)
	var face := UiTheme.pane_box(0.0, hue, WeaponArt._load("res://art/ui/%s.jpg" % (art if art.contains("_") else "pane_" + art)) if art != "" else null)
	if HANGS.has(art):
		face.sink = HANGS[art][0]
		face.zoom = HANGS[art][1]
		face.high = HANGS[art][2]
		face.bright = HANGS[art][3]
	pc.add_theme_stylebox_override("panel", face)
	row.add_child(pc)
	var v := VBoxContainer.new()
	v.position = Vector2(14, 12)
	v.size = field - Vector2(28, 24)
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)
	return v

## What follows stands at the foot of its pane.
func _down(v: VBoxContainer) -> void:
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(gap)

## One number and what it is, in a field of its own.
func _fact(what: String, much: String, field: Vector2, col: Color = UiTheme.GOLD) -> Control:
	var pc := Panel.new()
	pc.custom_minimum_size = field
	var face := UiTheme.pane_box(0.0, Color(0.27, 0.21, 0.14))
	face.corner = 0.0
	pc.add_theme_stylebox_override("panel", face)
	var a := UiTheme.fit(what, MUTED, 15, Vector2(field.x * 0.62 - 12.0, field.y), true)
	a.position = Vector2(12, 0)
	pc.add_child(a)
	var b := UiTheme.fit(much, col, 20, Vector2(field.x * 0.38 - 12.0, field.y), true)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.position = Vector2(field.x * 0.62, 0)
	pc.add_child(b)
	return pc

## A question, or a page with little on it, in the middle of the screen. scene: a painting (art/ui/scene_<name>.jpg) across its top, `high` px of it.
func _panel(title: String, width: float = 560.0, back: Callable = Callable(), scene: String = "", high: float = 120.0) -> VBoxContainer:
	_begin(title, back)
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
	l.add_theme_font_size_override("font_size", Looks.words(size))
	_box.add_child(l)
	return l

func _button(text: String, cb: Callable, on: Node = null) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	b.custom_minimum_size = Vector2(320, 44)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	(on if on != null else _box).add_child(b)
	return b

# --- screens -------------------------------------------------------------------
## on_new: with the class that begins.
func main_menu(save: Dictionary, has_save: bool, on_continue: Callable, on_new: Callable, on_settings: Callable, on_quit: Callable) -> TitleScreen:
	for c in get_children():
		c.queue_free()
	open = true
	_back = Callable()
	get_tree().paused = true
	var ts := TitleScreen.new()
	add_child(ts)
	ts.setup(save, has_save, on_continue, on_new, on_settings, on_quit)
	return ts

func _apply_audio(save: Dictionary) -> void:
	var au := get_tree().get_first_node_in_group("audio") as Audio
	if au != null:
		au.apply_settings(save.settings as Dictionary)

## One setting: what it is, a slider, and how it stands. tell: that in words.
func _slider(save: Dictionary, title: String, key: String, rest: float, low: float, top: float, step: float, tell: Callable, done: Callable, on: Node) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.custom_minimum_size = Vector2(0, 42)
	on.add_child(h)
	h.add_child(UiTheme.fit(title, UiTheme.INK, 18, Vector2(210, 40), true))
	var s := HSlider.new()
	s.min_value = low
	s.max_value = top
	s.step = step
	s.value = (save.settings as Dictionary).get(key, rest) as float
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)
	var now := UiTheme.fit(tell.call(s.value) as String, UiTheme.GOLD, 17, Vector2(90, 40), true)
	now.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(now)
	s.value_changed.connect(func(v: float) -> void:
		(save.settings as Dictionary)[key] = v if step < 1.0 else int(v)
		now.text = tell.call(v)
		done.call(v))

## Four leaves: what is heard, what is seen, how it is told, and where each action lies.
func settings(save: Dictionary, on_back: Callable, leaf: String = "sound") -> void:
	_wants = []
	var st: Dictionary = save.settings
	var again := func(id: String = leaf) -> void: settings(save, on_back, id)
	var row := _page("Settings", on_back, [["sound", "Sound"], ["picture", "Picture"], ["words", "Text and shake"], ["keys", "Keys"]].map(func(t: Array) -> Array: return [t[0], t[1], leaf == t[0], again.bind(t[0])]))
	var part := func(v: float) -> String: return "%d%%" % roundi(v * 100.0)
	if leaf == "keys": return _keys(save, row, again)
	var v := _pane(row, Vector2(PAGE.x, PAGE.y))
	v.add_theme_constant_override("separation", 14)
	var seen := func(_q: Variant = null) -> void: Looks.apply(st, get_tree())
	match leaf:
		"sound":
			v.add_child(UiTheme.head("How loud", 19))
			var loud := func(_v: float) -> void: _apply_audio(save)
			_slider(save, "Everything", "volume", 0.8, 0.0, 1.0, 0.05, part, loud, v)
			_slider(save, "Music", "music", 1.0, 0.0, 1.0, 0.05, part, loud, v)
			_slider(save, "Effects", "sfx", 1.0, 0.0, 1.0, 0.05, part, func(q: float) -> void:
				loud.call(q)
				Sfx.play("hit"), v)   # audible preview while dragging
		"picture":
			v.add_child(UiTheme.head("The window", 19))
			var shown := func(_q: Variant = null) -> void:
				Looks.window(st)
				again.call()
			_choice(save, "Shown as", "window", Looks.WINDOWS, shown, v)
			if st.window == 2: _choice(save, "Size of the window", "size", Looks.room(), shown, v)
			else: v.add_child(UiTheme.fit("On the full screen the picture has as many points as your screen has. If the game runs slowly, make the 3D world coarser below.", MUTED, 16, Vector2(PAGE.x - 28, 44), true))
			v.add_child(UiTheme.head("How fine it is", 19))
			_choice(save, "Quality", "quality", Looks.QUALITY, seen, v)
			_slider(save, "3D world, sharpness", "sharp", 1.0, 0.5, 1.0, 0.05, part, seen, v)
			_choice(save, "Pictures a second", "fps", [[0, "%d, smooth and cool" % Game.calm(DisplayServer.screen_get_refresh_rate())], [1, "as many as run evenly, up to %d" % roundi(maxf(DisplayServer.screen_get_refresh_rate(), 60.0))]], func(_q: Variant) -> void: Game.pace(st), v)
			_choice(save, "Pixel filter", "pixel", [[1, "Off"], [2, "Fine"], [3, "Medium"], [4, "Coarse"]], func(q: Variant) -> void:
				var fx := get_tree().get_first_node_in_group("pixel_fx") as PixelFx
				if fx != null: fx.set_size_level(int(q)), v)
		"words":
			v.add_child(UiTheme.head("Text", 19))
			_choice(save, "Size of the text", "text", Looks.TEXT, func(_q: Variant) -> void:
				seen.call()
				again.call(), v)
			v.add_child(UiTheme.fit("Every text grows as far as its field has room, so that nothing leaves its place.", MUTED, 16, Vector2(PAGE.x - 28, 44), true))
			v.add_child(UiTheme.head("Shaking", 19))
			_slider(save, "The picture shakes", "shake", 1.0, 0.0, 1.0, 0.1, func(q: float) -> String: return "never" if q <= 0.0 else part.call(q), seen, v)
	_down(v)
	var back := _button("As it was at first", func() -> void:
		for k in {"sound": ["volume", "music", "sfx"], "picture": ["window", "size", "quality", "sharp", "fps", "pixel"], "words": ["text", "shake"]}[leaf]: st[k] = SaveService.defaults().settings[k]
		_apply_audio(save)
		Looks.window(st)
		seen.call()
		Game.pace(st)
		var fx := get_tree().get_first_node_in_group("pixel_fx") as PixelFx
		if fx != null: fx.set_size_level(int(st.pixel))
		again.call(), v)
	back.theme_type_variation = "PlateButton"

## One of a few, side by side.
func _choice(save: Dictionary, title: String, key: String, all: Array, done: Callable, on: Node) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.custom_minimum_size = Vector2(0, 42)
	on.add_child(h)
	h.add_child(UiTheme.fit(title, UiTheme.INK, 18, Vector2(210, 40), true))
	var them: Array[Button] = []
	for q in all:
		var b := Button.new()
		b.theme_type_variation = "PlateButton"
		b.toggle_mode = true
		b.text = q[1]
		b.button_pressed = is_equal_approx(float((save.settings as Dictionary)[key]), float(q[0]))
		b.custom_minimum_size = Vector2(120, 40)
		b.set_meta("mark", "%s %s" % [key, q[0]])
		them.append(b)
		b.pressed.connect(func() -> void:
			for o in them: o.set_pressed_no_signal(o == b)
			(save.settings as Dictionary)[key] = q[0]
			done.call(q[0]))
		h.add_child(b)

## Where each action lies: a press on it, and the next key or button is its own from then on.
var _wants: Array = []      ## [action, is it the gamepad's, what to do when it is there]
var _wants_from: int = 0
func _keys(save: Dictionary, row: Node, again: Callable) -> void:
	var st: Dictionary = save.settings
	var half := ceili(InputSetup.FREE.size() / 2.0)
	for side in 2:
		var v := _pane(row, Vector2((PAGE.x - 14.0) * 0.5, PAGE.y))
		v.add_theme_constant_override("separation", 4)
		var top := HBoxContainer.new()
		v.add_child(top)
		for q in [["What", 220.0], ["Keyboard, mouse", 158.0], ["Gamepad", 158.0]]:
			var l := UiTheme.fit(q[0], UiTheme.GOLD, 16, Vector2(q[1], 26), true)
			if q[0] != "What": l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			top.add_child(l)
		for q in InputSetup.FREE.slice(half * side, half * (side + 1)):
			var h := HBoxContainer.new()
			h.custom_minimum_size = Vector2(0, 46)
			v.add_child(h)
			h.add_child(UiTheme.fit(q[1], UiTheme.INK, 17, Vector2(220, 40), true))
			for of_pad in [false, true]:
				if not q[3 if of_pad else 2]:
					var none := Control.new()
					none.custom_minimum_size = Vector2(158, 40)
					h.add_child(none)
					continue
				var code := InputSetup.now_on(q[0], of_pad)
				var b := _small(InputSetup.SONY.get(code, code) if of_pad and InputSetup.sony else code if of_pad else InputSetup.key_word(q[0]), true, Callable())
				b.custom_minimum_size = Vector2(154, 38)
				b.set_meta("mark", "%s %s" % [q[0], of_pad])
				if (InputSetup.pads if of_pad else InputSetup.keys).has(q[0]): b.add_theme_color_override("font_color", UiTheme.GOLD)
				b.pressed.connect(func() -> void:
					again.call()      # another one that waited does so no longer
					var it: Button = _buttons().filter(func(o: Button) -> bool: return o.get_meta("mark", "") == b.get_meta("mark"))[0]
					it.text = "Press a button" if of_pad else "Press a key"
					_wants_from = Time.get_ticks_msec()
					_wants = [q[0], of_pad, func() -> void:
						st["keys"] = InputSetup.keys.duplicate()
						st["pads"] = InputSetup.pads.duplicate()
						again.call()])
				h.add_child(b)
		_down(v)
		if side == 0: v.add_child(UiTheme.fit("Press a field, then the key you want. If something lies there already, the two change places. Esc: leave it as it was.", MUTED, 15, Vector2(550, 44), true))
		else:
			var first := _button("As it was at first", func() -> void:
				st["keys"] = {}
				st["pads"] = {}
				InputSetup.apply(st)
				again.call(), v)
			first.theme_type_variation = "PlateButton"

## The next key is meant for the action that waits for one, and for nothing else.
func _caught(e: InputEvent) -> bool:
	if _wants.is_empty() or not open: return false
	if e is InputEventMouseMotion or e is InputEventJoypadMotion and (e as InputEventJoypadMotion).axis_value <= 0.6: return false
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec() - _wants_from < 200: return true      # (the press that asked for it)
	var code := InputSetup.code_of(e, _wants[1])
	var off: bool = e is InputEventKey and e.pressed and (e as InputEventKey).physical_keycode == KEY_ESCAPE
	if code == "" and not off: return true
	var job := _wants
	_wants = []
	if code != "": InputSetup.lay(job[0], code, job[1])
	(job[2] as Callable).call()
	return true

## Esc. In a run it is the inventory, with these three ways on at its foot (ChestUi); elsewhere a small menu.
func pause(on_resume: Callable, on_settings: Callable, on_hub: Callable, run: RunController = null, save: Dictionary = {}, more: Array = []) -> void:
	if run != null:
		sheet(save, run.player, on_resume, run, [["Resume", on_resume], ["Settings", on_settings], ["Back to the town", on_hub]] + more)
		return
	_panel("Paused", 900.0, on_resume)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	_box.add_child(row)
	var picture := _painting("pause", 330.0)      # to the left the rest he takes, and who he is; to the right the ways on
	picture.custom_minimum_size.x = 460.0
	row.add_child(picture)
	if not save.is_empty():
		var d := ClassData.get_def(save["class"] as String)
		for q in [[d.name, (d.color as Color).lerp(Color.WHITE, 0.2), 28, 250.0, 38.0, UiTheme.display()], ["Keystone rift %d closed, %d shards" % [save.rift_best, save.shards], Color(0.88, 0.8, 0.7), 17, 290.0, 26.0, null]]:
			var l := UiTheme.fit(q[0], q[1], q[2], Vector2(436, q[4]), true, q[5])
			l.position = Vector2(12, q[3])
			picture.add_child(l)
	var ways := VBoxContainer.new()
	ways.add_theme_constant_override("separation", 12)
	ways.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(ways)
	for q in [["Resume", on_resume], ["Settings", on_settings]] + more + [["Leave to the title screen", on_hub]]:
		var b := _button(q[0], q[1], ways)
		b.custom_minimum_size = Vector2(366, 54)
		if q[0] == "Resume": continue
		b.theme_type_variation = "PlateButton"
		b.add_theme_font_size_override("font_size", 18)

## His stats in what he wears, without him: for pages that only want to know what he is worth.
func _as_worn(save: Dictionary, cls: String) -> Modifiers:
	var rs := Chest.state(save, cls)
	var m := Modifiers.new()
	m.add_all(GemData.mods_for(GemData.of(save, cls), cls))
	m.add_all(StoryData.gift_mods(save))
	m.add_all(ParagonData.mods(save))
	m.set_layer("class", ClassData.get_def(cls).mods as Dictionary)
	m.set_layer("relics", RunState.stats_of(rs.relics, rs.items, rs.cube))
	return m

static func _about(sec: float) -> String:
	return "a second" if sec < 1.5 else ("%d s" % roundi(sec) if sec < 100.0 else ("%d minutes" % roundi(sec / 60.0) if sec < 1800.0 else "forever"))

## The lobby's gate: to the left a normal rift, as hard as he likes, to the right a keystone rift at a chosen level for one keystone, on the demon's terms or without them.
func rift_gate(save: Dictionary, on_enter: Callable, on_back: Callable, level: int = -1, terms: Array = [], tier: int = -1) -> void:
	var keys: int = save.keystones
	var top := Game.opened(save)
	var lv := clampi(level if level > 0 else top, 1, top)
	var cls: String = save["class"]
	var worn := Chest.state(save, cls)
	var deals := RiftData.known((save.get("deals", {}) as Dictionary).get(cls, {}) as Dictionary, RiftData.guess(worn.seen(), worn.dream()))
	var best_tier := TierData.fits(deals, RunState.numbers(_as_worn(save, cls))[1])
	var at := clampi(tier if tier >= 0 else (save.get("tier", {}) as Dictionary).get(cls, best_tier) as int, 0, TierData.NAMES.size() - 1)
	var again := func(l: int, t: Array, q: int = at) -> void: rift_gate(save, on_enter, on_back, clampi(l, 1, top), t, q)
	var sure := _sure_of == "anew"      # asked just now, and gone with whatever else he does
	_sure_of = ""
	var row := _page("The Rift Gate", on_back, [], [[KEY, "%d keystone%s" % [keys, "" if keys == 1 else "s"]]])
	var left := _pane(row, Vector2(380, PAGE.y), "gate")
	_down(left)
	left.add_child(UiTheme.head("Normal rift", 19))
	left.add_child(UiTheme.fit("Slay until the bar is full, then its guardian comes: on whichever of %d floors you are." % RiftData.FLOORS, Color(0.88, 0.83, 0.75), 16, Vector2(352, 44)))
	var tiers := HBoxContainer.new()
	tiers.add_theme_constant_override("separation", 6)
	left.add_child(tiers)
	for by in [-1, 0, 1]:
		if by == 0:
			var called := UiTheme.fit(TierData.NAMES[at], UiTheme.GOLD.lerp(Color(1.0, 0.25, 0.1), at / 12.0), 22, Vector2(240, 36), true, UiTheme.display())
			called.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tiers.add_child(called)
			continue
		var step := _point_press("<" if by < 0 else ">", at + by >= 0 and at + by < TierData.NAMES.size(), func() -> void: again.call(lv, terms, at + by))
		step.custom_minimum_size = Vector2(50, 36)
		step.set_meta("point", "tier %d" % by)
		tiers.add_child(step)
	var flames := Control.new()
	flames.custom_minimum_size = Vector2(352, 26)
	flames.draw.connect(func() -> void:      # one for each tier, lit as far as this one; beneath the one that fits him, a mark
		for i in TierData.NAMES.size():
			var c := Vector2(26.0 + i * 33.3, 12.0)
			var on := i <= at
			flames.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -11), c + Vector2(5.5, -1), c + Vector2(4, 6), c + Vector2(0, 8), c + Vector2(-4, 6), c + Vector2(-5.5, -1)]), UiTheme.GOLD.lerp(Color(1.0, 0.16, 0.05), i / 9.0) if on else Color(0.2, 0.17, 0.16))
			if on: flames.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3), c + Vector2(2.4, 3), c + Vector2(0, 6.5), c + Vector2(-2.4, 3)]), Color(1.0, 0.95, 0.7))
			if i == best_tier: flames.draw_rect(Rect2(c + Vector2(-9, 11), Vector2(18, 2)), Color(0.5, 1.0, 0.55)))
	left.add_child(flames)
	var lasts := func(kind: String) -> float: return (RiftData.LASTS[kind] as float) * TierData.asks(at) / maxf(minf(deals.elite as float, (deals.boss as float) * 1.6) if kind != "boss" else deals.boss as float, 1.0)
	var fits_him := "It fits you as you are." if at == best_tier else ("%s would fit you." % TierData.NAMES[best_tier])
	for q in [["A leader lasts you about %s, the guardian %s." % [_about(lasts.call("leader")), _about(lasts.call("boss"))], Color(1.0, 0.66, 0.5), 40.0], [fits_him, Color(0.55, 1.0, 0.6) if at == best_tier else Color(1.0, 0.82, 0.45), 21.0],
			["Things may fall anywhere, ancient ones %s. The guardian leaves %d more, %s and %d shards." % ["as ever" if TierData.luck(at) == 0 else "%d%% more often" % (25 * TierData.luck(at)), RiftData.guardian_items(0, at), "a keystone" if TierData.keys(at) == 1 else "%d keystones" % TierData.keys(at), roundi(RiftData.guardian_shards(0, at))], MUTED, 58.0]]:
		left.add_child(UiTheme.fit(q[0], q[1], 15, Vector2(352, q[2])))
	var waits: bool = save.has("down")
	var down := _button("Open the rift" if not waits else ("Sure? The other is lost" if sure else "Begin it anew"), func() -> void:
		if not waits or sure: return on_enter.call(0, [], at)
		_sure_of = "anew"
		again.call(lv, terms), left)
	down.set_meta("point", "anew")
	if save.has("down"):
		var goes_on := _button("Go on: floor %d, %s, %d%%" % [(save.down.floor as int) + 1, TierData.NAMES[save.down.tier], int((save.down.progress as float) * 100.0)], func() -> void: on_enter.call(0, [], -1, true), left)
		left.move_child(goes_on, down.get_index())
		down = goes_on
	var v := _pane(row, Vector2(806, PAGE.y))
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	v.add_child(top_row)
	var called_ := UiTheme.head("Keystone rift", 19)
	called_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(called_)
	var board := _small("Scoreboard", true, func() -> void: ladder(save, again.bind(lv, terms)))
	board.set_meta("point", "ladder")
	board.custom_minimum_size = Vector2(130, 30)
	top_row.add_child(board)
	var pick := HBoxContainer.new()
	pick.alignment = BoxContainer.ALIGNMENT_CENTER
	pick.add_theme_constant_override("separation", 6)
	v.add_child(pick)
	for st in [["-10", -10, "ui_prev"], ["-1", -1, "ui_leaf_prev"]]:
		pick.add_child(PadSign.Mark.new(st[2]))
		var less := _small(st[0] as String, lv > 1, func() -> void: again.call(lv + (st[1] as int), terms))
		less.set_meta("by", st[1])
		pick.add_child(less)
	var big := UiTheme.title_label("Level %d" % lv, 30)
	big.custom_minimum_size = Vector2(230, 0)
	pick.add_child(big)
	for st in [["+1", 1, "ui_leaf_next"], ["+10", 10, "ui_next"]]:
		var more := _small(st[0] as String, lv < top, func() -> void: again.call(lv + (st[1] as int), terms))
		more.set_meta("by", st[1])
		pick.add_child(more)
		pick.add_child(PadSign.Mark.new(st[2]))
	_turn = func(by: int) -> void: if clampi(lv + by, 1, top) != lv: again.call(lv + by, terms)
	_jump = func(by: int) -> void: if clampi(lv + by * 10, 1, top) != lv: again.call(lv + by * 10, terms)
	var best := UiTheme.fit("Open to you: level 1 to %d. Beat level %d in time, and the next one opens." % [top, top] if top < RiftData.MAX_LEVEL else "Open to you: all %d levels" % top, MUTED, 15, Vector2(778, 20))
	var mine := Ladder.best(save, cls, lv)
	if mine > 0.0: best.text += " Your best time at level %d: %s." % [lv, RiftData.says_time(mine)]
	best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(best)
	var facts := GridContainer.new()
	facts.columns = 3
	for g in ["h_separation", "v_separation"]: facts.add_theme_constant_override(g, 7)
	v.add_child(facts)
	var red := Color(1.0, 0.5, 0.38)
	for q in [["Enemies' health", "x" + _much(RiftData.hp_mult(lv) * WagerData.times(terms, "hp")), red], ["Enemies' damage", "x%.1f" % (RiftData.dmg_mult(lv) * WagerData.times(terms, "threat")), red], ["Ancient, primal", "%d%%, %s%%" % [roundi(ItemData.ancient_odds(lv, terms.size()) * 100.0), GemData.num(snappedf(ItemData.primal_odds(lv, terms.size()) * 100.0, 0.1))], UiTheme.GOLD],
			["Powers of elites", str(RiftData.powers(lv) + WagerData.plus(terms, "elite")), red], ["Guardian's powers", str(RiftData.boss_powers(lv) + WagerData.plus(terms, "boss")), red], ["Guardian's shards", str(roundi(RiftData.guardian_shards(lv) * WagerData.pays(terms))), UiTheme.GOLD]]:
		facts.add_child(_fact(q[0], q[1], Vector2(254, 40), q[2]))
	v.add_child(UiTheme.head("The demon's terms", 17))
	var how: Array = ["Each makes the rift crueller, pays more shards and gives luckier items. Accept up to three.", "1 accepted: every roll is thrown twice, the best kept.", "2 accepted: every roll is thrown three times, the best kept.", "3 accepted: every roll is thrown four times, the best kept."]
	v.add_child(UiTheme.fit(how[terms.size()], Color(0.86, 0.81, 0.72), 16, Vector2(778, 24)))
	var g := GridContainer.new()
	g.columns = 2
	for q in ["h_separation", "v_separation"]: g.add_theme_constant_override(q, 7)
	v.add_child(g)
	for t in WagerData.TERMS:
		var d: Dictionary = WagerData.TERMS[t]
		var on := terms.has(t)
		var b := Button.new()
		b.theme_type_variation = "PlateButton"
		b.toggle_mode = true
		b.button_pressed = on
		b.set_meta("term", t)
		b.custom_minimum_size = Vector2(385, 50)
		b.disabled = keys < 1 or (not on and terms.size() >= WagerData.MOST)
		var pale := b.disabled and not on
		b.draw.connect(func() -> void:      # a box to tick
			b.draw_rect(Rect2(14, 16, 18, 18), Color(0.02, 0.015, 0.015))
			b.draw_rect(Rect2(14, 16, 18, 18), UiTheme.GOLD if on else Color(0.45, 0.36, 0.24), false, 1.5)
			if on: b.draw_polyline(PackedVector2Array([Vector2(17, 25), Vector2(22, 30), Vector2(33, 13)]), UiTheme.GOLD, 3.0, true))
		for q in [[d.name as String, Color(1.0, 0.86, 0.55) if on else (Color(0.5, 0.47, 0.44) if pale else UiTheme.INK), 17, Vector2(44, 6), Vector2(230, 23)], [d.text as String, Color(0.92, 0.8, 0.66) if on else (Color(0.42, 0.4, 0.38) if pale else Color(0.7, 0.65, 0.58)), 14, Vector2(44, 27), Vector2(330, 20)],
				["+%d%% shards" % roundi((d.pays as float) * 100.0), UiTheme.GOLD if not pale else Color(0.5, 0.44, 0.34), 14, Vector2(272, 8), Vector2(98, 20)]]:
			var l := UiTheme.fit(q[0], q[1], q[2], q[4])
			l.position = q[3]
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if (q[3] as Vector2).x > 200.0: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			b.add_child(l)
		b.pressed.connect(func() -> void: again.call(lv, terms.filter(func(o: String) -> bool: return o != t) if on else terms + [t]))
		g.add_child(b)
	_down(v)
	var go := _button("Open the keystone rift (1 keystone)" if keys > 0 else "You need a keystone: the guardian of a normal rift has one", func() -> void: on_enter.call(lv, terms), v)
	go.disabled = keys < 1
	(go if keys > 0 else down).set_meta("first", true)
	var end := UiTheme.fit("%d minutes to fill the bar and kill the guardian. Nothing falls before him, then %d things. In time, the keystone comes back." % [int(RiftData.TIME) / 60, RiftData.guardian_items(lv)], MUTED, 15, Vector2(778, 22))
	end.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(end)

## A number in a narrow field: one place after the point while it is small.
static func _much(n: float) -> String: return "%.1f" % n if n < 1000.0 else Fx.short(n)

## The scoreboard: keystone rifts closed in time, of all classes or of one ("": all). lit: {cls, level}, the one that has just been written down.
const ROWS := 11
func ladder(save: Dictionary, on_back: Callable, cls: String = "", lit: Dictionary = {}) -> void:
	var tabs := [["", "All"]] + ClassData.ORDER.map(func(c: String) -> Array: return [c, ClassData.get_def(c).name]) + [["+", "Together"]]
	var row := _page("The Scoreboard", on_back, tabs.map(func(t: Array) -> Array: return [t[0], t[1], t[0] == cls, ladder.bind(save, on_back, t[0], lit)]))
	var v := _pane(row, PAGE)
	var all := Ladder.of(save, cls)
	var first: int = all[0].level if not all.is_empty() else 0
	v.add_child(UiTheme.fit("Highest level first, and at the same level the fastest. Only keystone rifts closed within %d minutes count." % (int(RiftData.TIME) / 60), MUTED, 15, Vector2(PAGE.x - 28, 22)))
	const WIDE: Array[float] = [70.0, 210.0, 110.0, 120.0, 90.0, 390.0, 130.0]
	var line := func(words: Array, cols: Array, size: int, tall: float, on: bool, faces: Array = []) -> void:
		var p := Panel.new()
		p.custom_minimum_size = Vector2(PAGE.x - 28, tall)
		p.add_theme_stylebox_override("panel", UiTheme.pane_box(0.0, UiTheme.GOLD if on else Color(0.27, 0.21, 0.14)) if not faces.is_empty() else StyleBoxEmpty.new())
		var x := 14.0
		for i in words.size():
			var in_ := 48.0 if i == 1 else 0.0      # the portrait
			var l := UiTheme.fit(words[i], cols[i], size, Vector2(WIDE[i] - in_ - 8.0, tall), true)
			l.position = Vector2(x + in_, 0)
			p.add_child(l)
			x += WIDE[i]
		for k in faces.size():
			var pic := TextureRect.new()
			pic.texture = faces[k]
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			pic.position = Vector2(14.0 + WIDE[0] + 46.0 * k, 3)
			pic.size = Vector2(40, tall - 6.0)
			p.add_child(pic)
			p.set_meta("row", words)
		v.add_child(p)
	if not all.is_empty(): line.call(["Place", "Class", "Level", "Time", "Falls", "Build", "Day"], range(7).map(func(_i: int) -> Color: return MUTED), 15, 24.0, false)
	for i in mini(all.size(), ROWS):
		var r: Dictionary = all[i]
		var c: Color = [Color(1.0, 0.82, 0.35), Color(0.82, 0.86, 0.92), Color(0.87, 0.58, 0.36)][i] if i < 3 else UiTheme.INK
		line.call([str(i + 1), ClassData.get_def(r.cls).name if cls != "+" else "", str(r.level), RiftData.says_time(r.time), str(r.falls), Ladder.says_build(r.build), r.day], [c, ClassData.get_def(r.cls).color, c, c, MUTED, UiTheme.INK, MUTED], 18, 40.0, r.cls == lit.get("cls", "") and r.level == lit.get("level", 0), ([r.cls] + r.with).map(func(c_: String) -> Texture2D: return WeaponArt.face(c_)))
	if all.is_empty(): _nothing(v, "shrine", 400.0, "Nobody stands here yet", "Close a keystone rift in time, and this is where it is written.", PAGE.x - 28)
	_down(v)
	if cls == "" and (save.rift_best as int) > first: v.add_child(UiTheme.fit("Highest level closed before the scoreboard hung here: %d. Its time was not kept." % save.rift_best, MUTED, 15, Vector2(PAGE.x - 28, 22)))

# --- altars: to the left what the altar does, to the right always the same: his things ---------------------------------
const WORK := Vector2(546.0, 594.0)
const BAG := Vector2(640.0, 594.0)
const DOLL: Array[String] = ["shoulders", "head", "amulet", "arm_l", "torso", "arm_r", "ring_1", "pants", "ring_2", "weapon", "legs", "weapon_2"]      ## as it hangs on him, three beside each other
var _shelf: Dictionary = {"text": "", "page": 0, "mine": true}
var _tabs: Array = []         ## the tabs of the page, as _page has them: a gamepad's shoulders go from one to the next
var _turn: Callable           ## its triggers: so many pages (or levels) on
var _jump: Callable           ## its shoulders, where a page has no tabs but something in greater steps
## What he wears, and what lies in the chest and nobody wears. A press and it goes onto the altar. on: the one that lies there; fits: does this altar take it
## (what it does not take is dark); lay: what a press does; again: the page anew, for another class or other things.
func _bag(row: Node, save: Dictionary, on: String, fits: Callable, lay: Callable, again: Callable) -> void:
	var items: Dictionary = save.items
	var cls: String = save["class"]
	var his := Chest.state(save, cls)
	var v := _pane(row, BAG)
	v.add_theme_constant_override("separation", 8)
	v.add_child(_faces(save, func(_said: String) -> void:
		_shelf.page = 0
		again.call(), 612.0))
	var two := HBoxContainer.new()
	two.add_theme_constant_override("separation", 16)
	v.add_child(two)
	var put := func(u: String, from: String) -> Button:
		var it: Dictionary = items[u]
		var b := _item_tile(it, "Here" if u == on else ("Sealed" if it.sealed else ("Choose" if it.has("offer") else "")), u == on)
		b.set_meta("from", from)
		b.set_meta("does", "Lay it there")
		b.disabled = not fits.call(it)
		if b.disabled: b.modulate = Color(0.46, 0.44, 0.45)
		_hover(b, it, null, his.seen())
		b.pressed.connect(lay.bind(u))
		b.gui_input.connect(func(e: InputEvent) -> void:      # either button
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and not b.disabled: lay.call(u))
		return b
	var him := VBoxContainer.new()
	him.custom_minimum_size = Vector2(172, 0)
	two.add_child(him)
	him.add_child(UiTheme.head("Worn", 17))
	var doll := GridContainer.new()
	doll.columns = 3
	him.add_child(doll)
	for sl in DOLL:
		var u: String = Chest.worn(save, cls).get(sl, "")
		if items.has(u):
			doll.add_child(put.call(u, "worn"))
			continue
		var bare := _slot_box(his, sl, true)
		bare.custom_minimum_size = Vector2(54, 54)
		doll.add_child(bare)
	var lies := VBoxContainer.new()
	lies.custom_minimum_size = Vector2(424, 0)
	lies.add_theme_constant_override("separation", 8)
	two.add_child(lies)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	lies.add_child(bar)
	var find := LineEdit.new()
	find.placeholder_text = "In your chest: a name, a stat, a set"
	find.text = _shelf.text
	find.clear_button_enabled = true
	find.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	find.focus_mode = Control.FOCUS_ALL if not InputSetup.pad else Control.FOCUS_NONE
	bar.add_child(find)
	var shelf := VBoxContainer.new()
	shelf.add_theme_constant_override("separation", 8)
	lies.add_child(shelf)
	var taken := {}      # worn by somebody: it does not lie in the chest
	for c in save.worn: for u in (save.worn[c] as Dictionary).values(): taken[u] = true
	const LOT := 49      # 7 beside each other, 7 rows
	var fill := func(self_: Callable) -> void:
		for c in shelf.get_children():
			shelf.remove_child(c)
			c.queue_free()
		var all := Chest.find(save, {"text": _shelf.text, "sort": 1, "cls": cls if _shelf.mine else ""}).filter(func(u: String) -> bool: return not taken.has(u))
		all = all.filter(func(u: String) -> bool: return fits.call(items[u])) + all.filter(func(u: String) -> bool: return not fits.call(items[u]))      # what it takes first
		var pages := maxi(ceili(all.size() / float(LOT)), 1)
		_shelf.page = clampi(_shelf.page as int, 0, pages - 1)
		var grid := GridContainer.new()
		grid.columns = 7
		grid.custom_minimum_size = Vector2(408, 408)
		for g in ["h_separation", "v_separation"]: grid.add_theme_constant_override(g, 5)
		shelf.add_child(grid)
		for u in all.slice((_shelf.page as int) * LOT, ((_shelf.page as int) + 1) * LOT): grid.add_child(put.call(u, "chest"))
		if grid.get_child_count() > 0: grid.get_child(0).set_meta("first", true)
		shelf.add_child(_leaves(_shelf.page as int, pages, all.size(), func(by: int) -> void:
			_shelf.page += by
			self_.call(self_)))
	for g in ["h_separation", "v_separation"]: doll.add_theme_constant_override(g, 5)
	var mine := _small("Only mine", true, func() -> void:
		_shelf.mine = not _shelf.mine
		_shelf.page = 0
		again.call())
	mine.theme_type_variation = "ChipButton"
	mine.toggle_mode = true
	mine.button_pressed = _shelf.mine
	mine.custom_minimum_size = Vector2(92, 32)
	_tip(mine, "Only what the %s can wear, or everything in the chest" % ClassData.get_def(cls).name)
	bar.add_child(mine)
	find.text_changed.connect(func(x: String) -> void:
		_shelf.text = x
		_shelf.page = 0
		fill.call(fill))
	fill.call(fill)
	_turn = func(by: int) -> void:
		_shelf.page += by      # (fill keeps it within what there is)
		fill.call(fill)
		var there := shelf.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.has_meta("item") and not b.disabled)
		if not there.is_empty(): (there[0] as Button).grab_focus()

## The Wager Table, where one stat becomes another: a thing is put on it, one of its stats chosen and paid for; the demon throws two others, and of the three he
## takes the one he likes, what it was among them. All of it is saved at once. said: what just happened, [text, 1 better / -1 worse] each.
var _staked: Variant = null      ## the stat that is meant (WagerData.places)
var _pay_next: bool = false      ## it was chosen this moment: the gamepad goes on to the button that pays
func wager_table(save: Dictionary, on_done: Callable, uid: String = "", said: Array = []) -> void:
	ClassData.fuel = ClassData.fuel_of(save["class"] as String)
	owned = Chest.ids(save)
	var row := _page("The Wager Table", on_done, _table_tabs(save, on_done, "stakes"), [[SHARD, "%d shards" % save.shards]])
	var left := _pane(row, WORK)
	var next: Control = null
	if (save.items as Dictionary).has(uid): next = _stakes(save, uid, left, said, on_done)
	else:
		var pic := _painting("table", 236.0)
		pic.custom_minimum_size = Vector2(518, 236)
		left.add_child(pic)
		left.add_child(UiTheme.head("How the demon plays", 19))
		for ln in ["1.  Press something you wear, or something from your chest: it goes onto the table.", "2.  Choose one of its stats and pay. The demon throws two others for it.",
				"3.  Take one of the two, or keep what it was. It can be any stat there is, but none the item already has.", "4.  A primal item's stats stay perfect: only which stat it is changes."]:
			left.add_child(UiTheme.fit(ln, Color(0.88, 0.83, 0.75), 17, Vector2(518, 50)))
	_bag(row, save, uid, func(_it: Dictionary) -> bool: return true, func(u: String) -> void:
		_staked = null
		wager_table(save, on_done, u), func() -> void: wager_table(save, on_done))
	_pay_next = false
	if next != null and InputSetup.pad: next.grab_focus.call_deferred()

func _table_tabs(save: Dictionary, on_done: Callable, at: String) -> Array:
	return [["stakes", "Another stat", at == "stakes", func() -> void: wager_table(save, on_done)], ["blind", "The unknown", at == "blind", func() -> void: blind_table(save, on_done)]]

## The unknown: to the left what came last, to the right the places on the body, each with its price. One press, and it lies in his chest.
func blind_table(save: Dictionary, on_done: Callable, uid: String = "") -> void:
	var cls: String = save["class"]
	ClassData.fuel = ClassData.fuel_of(cls)
	owned = Chest.ids(save)
	var row := _page("The Wager Table", on_done, _table_tabs(save, on_done, "blind"), [[SHARD, "%d shards" % save.shards]])
	var left := _pane(row, WORK)
	var pic := _painting("table", 236.0)
	pic.custom_minimum_size = Vector2(518, 236)
	left.add_child(pic)
	var it := Chest.get_item(save, uid)
	left.add_child(UiTheme.head("What the demon hid" if not it.is_empty() else "Something nobody has seen yet", 19))
	if it.is_empty():
		for ln in ["Say for which place on your body, and pay. The demon draws, and it is yours: always a legendary or a piece of a set that the %s can wear." % ClassData.get_def(cls).name,
				"One in %d is ancient and one in %d primal, as in the deepest rift you have closed (level %d)." % [roundi(1.0 / ItemData.ancient_odds(WagerData.blind_level(save))), roundi(1.0 / ItemData.primal_odds(WagerData.blind_level(save))), WagerData.blind_level(save)], "What you do not want you can dismantle at the chest. It will never bring back what it cost."]:
			left.add_child(UiTheme.fit(ln, Color(0.88, 0.83, 0.75), 17, Vector2(518, 66)))
	else:
		var field := Panel.new()
		field.custom_minimum_size = Vector2(518, 262)
		field.add_theme_stylebox_override("panel", UiTheme.pane_box(0.0, ItemData.RANK_COLOR[ItemData.rank_of(it)] if ItemData.rank_of(it) > 0 else ItemData.color(it)))
		left.add_child(field)
		var tile := _item_tile(it, "", true, 122.0)
		tile.position = Vector2(14, 14)
		tile.set_deferred("size", Vector2(122, 122))
		_hover(tile, it, null, Chest.state(save, cls).seen())
		field.add_child(tile)
		var told := VBoxContainer.new()
		told.position = Vector2(150, 10)
		told.size = Vector2(354, 246)
		told.add_theme_constant_override("separation", 1)
		field.add_child(told)
		told.add_child(UiTheme.fit(ItemData.title(it), ItemData.color(it).lerp(Color.WHITE, 0.15), 18, Vector2(354, 26)))
		told.add_child(UiTheme.fit("%s      Luck %d%%" % [ItemData.sort_of(it), ItemData.luck_of(it)], MUTED if ItemData.rank_of(it) == 0 else ItemData.RANK_COLOR[ItemData.rank_of(it)], 15, Vector2(354, 22)))
		var lines: Array = ItemData.describe_own(it) + ItemData.describe(it)
		for ln in lines: told.add_child(UiTheme.fit("•  " + (ln[0] as String).get_slice("   [", 0), STAT_BLUE if int(ln[1]) < 0 else roll_color(ln[1] as int, ln[2] as bool), 14, Vector2(354, minf(194.0 / maxi(lines.size(), 1), 23.0))))
	var v := _pane(row, BAG)
	v.add_theme_constant_override("separation", 8)
	v.add_child(_faces(save, func(_said: String = "") -> void: blind_table(save, on_done), 612.0))
	v.add_child(UiTheme.head("For which place?", 17))
	var g := GridContainer.new()
	g.columns = 3
	for q in ["h_separation", "v_separation"]: g.add_theme_constant_override(q, 8)
	v.add_child(g)
	for kind: String in WagerData.BLIND:
		var price := WagerData.blind_price(save, kind)
		var can: bool = (save.shards as int) >= price
		var b := Button.new()
		b.custom_minimum_size = Vector2(198, 112)
		b.set_meta("point", "blind " + kind)
		if kind == "weapon": b.set_meta("first", true)
		_tile(b, Color(0.95, 0.74, 0.36) if can else Color(0.3, 0.24, 0.18), false)
		if not can: b.modulate = Color(0.55, 0.52, 0.52)      # dark, but the thumb stays where it is (see _point_press)
		var from := WagerData.blind_pool(cls, kind)
		var ic := TextureRect.new()
		ic.texture = WeaponArt.relic_icon(from[0] as String)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.position = Vector2(10, 20)
		ic.size = Vector2(72, 72)
		ic.modulate = Color(0.34, 0.27, 0.23)      # hardly more than its shape
		var ask := UiTheme.fit("?", UiTheme.GOLD, 40, Vector2(72, 72), true, UiTheme.display())
		ask.position = Vector2(10, 20)
		ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var called := UiTheme.fit({"weapon": "Weapon", "arm": "Bracers"}.get(kind, RelicsData.KIND_NAME[kind]) as String, UiTheme.INK, 17, Vector2(106, 24))
		called.position = Vector2(88, 24)
		var costs := UiTheme.fit("%d shards" % price, UiTheme.GOLD if can else Color(1.0, 0.5, 0.4), 15, Vector2(106, 22))
		costs.position = Vector2(88, 50)
		var many := UiTheme.fit("one of %d" % from.size(), MUTED, 14, Vector2(106, 20))
		many.position = Vector2(88, 72)
		for n in [ic, ask, called, costs, many]:
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(n)
		b.pressed.connect(func() -> void:
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			var got := WagerData.blind(save, kind, rng)
			if got == "": return
			SaveService.save_data(save)
			Sfx.play("drop_great" if ItemData.rank_of(Chest.get_item(save, got)) > 0 else "drop_epic")
			blind_table(save, on_done, got))
		g.add_child(b)

## The foot of a page of items: back, which one it is, on, and how many there are.
func _leaves(page: int, pages: int, many: int, turn: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.custom_minimum_size = Vector2(0, 32)
	if pages > 1: h.add_child(PadSign.Mark.new("ui_leaf_prev"))
	h.add_child(_small("<", page > 0, turn.bind(-1)))
	for q in [["Page %d of %d" % [page + 1, pages], UiTheme.GOLD], ["%d item%s" % [many, "" if many == 1 else "s"], MUTED]]:
		var l := _line(q[0], q[1], 15)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
		if q[1] == MUTED:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.set_meta("count", many)
		else:
			h.add_child(_small(">", page < pages - 1, turn.bind(1)))
			if pages > 1: h.add_child(PadSign.Mark.new("ui_leaf_next"))
	for b in h.get_children(): if b is Button: b.custom_minimum_size = Vector2(44, 30)
	return h

## The thing on the table: what it is, all its stats to choose from, and under them what can be done now. Returned: where a gamepad goes on.
func _stakes(save: Dictionary, uid: String, v: VBoxContainer, said: Array, on_done: Callable) -> Control:
	var item: Dictionary = save.items[uid]
	var id: String = item.id
	var cost := WagerData.stake()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var again := func(news: Array = []) -> void: wager_table(save, on_done, uid, news)
	# paid, thrown and on disk before he sees it: nothing to undo by quitting
	var pay := func(price: int, what: Callable) -> void:
		if (save.shards as int) < price: return
		save.shards = (save.shards as int) - price
		var news: Array = what.call()
		SaveService.save_data(save)
		again.call(news)
	var bare := func(told: Array) -> String: return (told[0] as String).get_slice("   [", 0)
	var at := WagerData.places(id, item)      # its fixed stats, then the rolled ones, and each in words, in the same order
	var tells: Array = ItemData.describe_own(item) + ItemData.describe(item)
	var offer: Dictionary = item.get("offer", {})
	if not offer.is_empty(): _staked = offer.at
	var chosen := at.find_custom(func(p: Variant) -> bool: return is_same(p, _staked))
	var next: Control = null
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	v.add_child(head)
	var ic := TextureRect.new()
	ic.texture = WeaponArt.relic_icon(id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.add_child(socket(ic, 78.0, ItemData.color(item)))
	var nm := VBoxContainer.new()
	nm.add_theme_constant_override("separation", 1)
	head.add_child(nm)
	nm.add_child(UiTheme.fit(ItemData.title(item), ItemData.color(item).lerp(Color.WHITE, 0.15), 20, Vector2(426, 29)))
	nm.add_child(UiTheme.fit("%s      Luck %d%%%s" % [ItemData.sort_of(item), ItemData.luck_of(item), "      Sealed" if item.sealed else ""], MUTED if ItemData.rank_of(item) == 0 else ItemData.RANK_COLOR[ItemData.rank_of(item)], 15, Vector2(426, 21)))
	nm.add_child(UiTheme.fit("Its last bet is made: it cannot be wagered again." if item.sealed else ("Choose one of the three." if not offer.is_empty() else "Press the stat you want to replace."), Color(1.0, 0.86, 0.55), 15, Vector2(426, 21)))
	var rows := ceili(at.size() / 2.0)
	var high := 50.0 if rows < 5 else 46.0
	var between := 6 if rows < 5 else 4
	var grid := GridContainer.new()
	grid.columns = 2
	for g in ["h_separation", "v_separation"]: grid.add_theme_constant_override(g, between)
	v.add_child(grid)
	for i in at.size():
		var b := _stat_tile(tells[i], Vector2(256, high), i == chosen)
		b.set_meta("stat", at[i])
		b.disabled = not WagerData.can_stake(item, at[i])
		if tells[i][2]: _tip(b, "Demonic: it cannot be replaced")
		b.pressed.connect(func() -> void:
			_staked = at[i]
			_pay_next = true
			again.call())
		grid.add_child(b)
		if next == null and not b.disabled or i == chosen: next = b
	var left := v.size.y - 78.0 - rows * high - (rows - 1) * between - 12.0
	var may_bet: bool = not item.sealed and offer.is_empty()
	var field := VBoxContainer.new()
	field.custom_minimum_size = Vector2(518, left - (72.0 if may_bet else 0.0))
	field.add_theme_constant_override("separation", 5)
	v.add_child(field)
	if not offer.is_empty():
		field.add_child(UiTheme.head("As it was, or one of the new ones?"))
		for k in range(-1, WagerData.THROWN):
			var line: Array = tells[chosen] if k < 0 else ItemData.says_at(item, offer.at, (offer.new[k] as Array) + [0])
			var b := _stat_tile(line, Vector2(518, 44), false, "As it was" if k < 0 else "New")
			b.set_meta("take", k)
			b.pressed.connect(func() -> void:
				var was: String = bare.call(tells[chosen])
				WagerData.take(item, k)
				SaveService.save_data(save)
				again.call([["%s stays as it was." % was, 0]] if k < 0 else [["%s  became  %s" % [was, bare.call(line)], 0]]))
			field.add_child(b)
			if k < 0: next = b
		return next
	for s in said: field.add_child(UiTheme.fit(s[0], Color(0.45, 0.95, 0.4) if s[1] > 0 else (Color(1.0, 0.42, 0.36) if s[1] < 0 else UiTheme.GOLD), 16, Vector2(518, 44)))
	if chosen >= 0 and WagerData.can_stake(item, at[chosen]):
		var others := WagerData.open_stats(id, item, at[chosen])
		var its_own: bool = not ItemData.RANGE.has(WagerData.stat_at(item, at[chosen]))
		if said.is_empty(): field.add_child(UiTheme.fit(("Only this item can do that: once replaced it never comes back. " if its_own else "") + "It can become: " + ", ".join(others.map(func(st: String) -> String: return RelicsData.stat_name(st))),
			Color(1.0, 0.72, 0.5) if its_own else Color(0.82, 0.77, 0.7), 14, Vector2(518, minf(left - (72.0 if may_bet else 0.0) - 48.0, 66.0))))
		var go := _take(field, "Replace it: %d shards" % cost, func() -> void: pay.call(cost, func() -> Array:
			WagerData.offer(rng, id, item, at[chosen])
			return []))
		go.disabled = (save.shards as int) < cost
		go.set_meta("pay", true)
		go.custom_minimum_size = Vector2(300, 42)
		_tip(go, ("Only this item can do that: once replaced it never comes back.\n" if its_own else "") + "What it can become, from the worst throw to the best:\n" + "\n".join(others.map(func(st: String) -> String: return "%s   [%s" % [RelicsData.stat_name(st), (ItemData.says_at(item, at[chosen], [st, 50, 0])[0] as String).get_slice("   [", 1)])))
		if _pay_next and not go.disabled: next = go
	if not may_bet: return next
	_down(v)
	var last := cost * WagerData.LAST_BET
	var bet := Panel.new()
	bet.custom_minimum_size = Vector2(518, 66)
	var blood := UiTheme.pane_box(0.0, Color(0.7, 0.2, 0.13))
	blood.top = Color(0.2, 0.035, 0.03, 0.95)
	blood.low = Color(0.1, 0.018, 0.018, 0.95)
	bet.add_theme_stylebox_override("panel", blood)
	v.add_child(bet)
	for q in [["Win (50%): one more stat, twice as strong", Color(0.45, 0.95, 0.4), 15, 4.0], ["Lose (50%): one of its stats is gone", Color(1.0, 0.5, 0.4), 15, 23.0], ["Once for each item: win or lose, it is sealed.", Color(0.72, 0.6, 0.55), 13, 43.0]]:
		var l := UiTheme.fit(q[0], q[1], q[2], Vector2(306, 20))
		l.position = Vector2(12, q[3])
		bet.add_child(l)
	var throw := _small("The Last Bet: %d" % last, (save.shards as int) >= last, func() -> void: pay.call(last, func() -> Array:
		var had: Array = (item.lines as Array).duplicate()
		_staked = null
		if WagerData.last_bet(rng, id, item): return [["The demon pays: " + _says(item.lines[-1], item), 1]]
		var gone := had.filter(func(l: Array) -> bool: return not (item.lines as Array).has(l))
		return [["The demon takes " + (_says(gone[0], item) if not gone.is_empty() else "nothing: there was nothing left"), -1]]))
	throw.position = Vector2(326, 14)
	throw.size = Vector2(180, 38)
	bet.add_child(throw)
	return next

## A stat one can press: what it says, how good its throw was, and between what it lies. told: as ItemData.describe gives it; before: a word in front of it.
func _stat_tile(told: Array, field: Vector2, on: bool, before: String = "") -> Button:
	var b := Button.new()
	b.custom_minimum_size = field
	_tile(b, Color(0.95, 0.74, 0.36) if on else Color(0.42, 0.33, 0.2), on)
	var fixed: bool = int(told[1]) < 0
	var words := (told[0] as String).get_slice("   [", 0)
	var hue := STAT_BLUE if fixed else roll_color(told[1] as int, told[2] as bool)
	var from := 12.0
	if before != "":
		var l := UiTheme.fit(before, MUTED if before == "As it was" else UiTheme.GOLD, 15, Vector2(82, field.y), true)
		l.position = Vector2(12, 0)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		from = 100.0
	var wide := field.x - from - 12.0
	var alone: bool = fixed and UiTheme.tall(words, UiTheme.get_theme().default_font, 16, wide) > field.y - 24.0      # what only this item does takes a sentence: it has the whole tile
	var says := UiTheme.fit(("Demonic: " if told[2] else "") + words.left(1).to_upper() + words.substr(1), hue, 16, Vector2(wide, field.y - (4.0 if alone else 12.0)), true)
	says.position = Vector2(from, 2 if alone else 1)
	says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(says)
	if alone: return b
	var can := UiTheme.fit("as made" if fixed else (told[0] as String).get_slice("   [", 1).trim_suffix("]"), MUTED, 12, Vector2(84, 15))
	can.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	can.position = Vector2(field.x - 96.0, field.y - 16.0)
	can.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(can)
	if fixed: return b
	var good := Control.new()
	good.position = Vector2(from, field.y - 10.0)
	good.size = Vector2(field.x - from - 104.0, 4)
	good.mouse_filter = Control.MOUSE_FILTER_IGNORE
	good.draw.connect(func() -> void: UiTheme.bar(good, Rect2(Vector2.ZERO, good.size), int(told[1]) / 100.0, hue))
	b.add_child(good)
	return b

## A rolled line in words, as strong as its item makes it.
static func _says(line: Array, item: Dictionary) -> String:
	return RelicsData.describe({line[0]: ItemData.value(line, item)})

func _plate(v: Node, text: String, on: bool, cb: Callable) -> Button:
	var b := _take(v, text, cb)
	b.theme_type_variation = "PlateButton"
	b.disabled = not on
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b

## An item one can press. says: a word over its foot; on: it is the chosen one, or worn. An ancient one bears a star, a primal one two.
func _item_tile(it: Dictionary, says: String, on: bool, side: float = 54.0) -> Button:
	var b := Button.new()
	b.set_meta("item", it.get("uid", it.id))
	b.icon = WeaponArt.relic_icon(it.id as String)
	var rank := ItemData.rank_of(it)
	_tile(b, (ItemData.RANK_COLOR[rank] as Color) if rank > 0 else ItemData.color(it), on)
	b.expand_icon = true
	b.custom_minimum_size = Vector2(side, side)
	b.draw.connect(func() -> void:
		for i in rank:
			var m := Vector2(10.0 + 11.0 * i, 10.0)
			for q in [[6.2, Color(0, 0, 0, 0.85)], [4.6, ItemData.RANK_COLOR[rank]]]:
				b.draw_colored_polygon(PackedVector2Array(range(8).map(func(k: int) -> Vector2: return m + Vector2.from_angle(TAU * k / 8.0) * (q[0] as float) * (1.0 if k % 2 == 0 else 0.42))), q[1])
		if says == "": return
		b.draw_rect(Rect2(3, b.size.y - 17, b.size.x - 6, 14), Color(0, 0, 0, 0.72))
		b.draw_string(UiTheme.get_theme().default_font, Vector2(3, b.size.y - 6), says, HORIZONTAL_ALIGNMENT_CENTER, b.size.x - 6, 12, UiTheme.GOLD if on else Color(0.86, 0.8, 0.72)))
	return b

func _small(text: String, on: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.theme_type_variation = "PlateButton"
	b.text = text
	b.disabled = not on
	b.custom_minimum_size = Vector2(64, 0)
	b.pressed.connect(cb)
	return b

## The Altar of Paths: who goes down, and what he can do. A place on his bar is chosen, then a spell for it out of four kinds; to the right what it does, the one button
## that puts it there, and its enhancements. spell: the one looked at; tab "paragon": what stands beside it in the town, the Paragon Stone.
## run: he is on his way and changes his spells there: no other class, nothing to be learned, and not while somebody is upon him.
const SPELL_KINDS: Array = [["Strikes", ["strike"]], ["Powers", ["power"]], ["Guard and movement", ["guard", "move"]], ["Summons and great spells", ["summon", "great"]]]
var _place_on: int = 0        ## the place on the bar that is meant
func altar(save: Dictionary, on_done: Callable, spell: String = "", tab: String = "", run: RunController = null) -> void:
	var cls: String = save["class"] if run == null else run.rs.cls
	var tree := GemData.of(save, cls)
	var c := ClassData.get_def(cls)
	ClassData.fuel = ClassData.fuel_of(cls)
	if SkillsData.spell(cls, spell).is_empty(): spell = tree.bar[_place_on]
	var tabs: Array = [["spells", "Spells", tab == "", func() -> void: altar(save, on_done, spell)], ["paragon", "Paragon", tab == "paragon", func() -> void: altar(save, on_done, spell, "paragon")]] if run == null \
		else [["chest", "Equipment", false, chest_ui.other_tab], ["spells", "Spells", true, func() -> void: altar(save, on_done, spell, "", run)]]
	var row := _page(("The Paragon Stone" if tab == "paragon" else "The Altar of Paths") if run == null else "Your spells", on_done, tabs, [[SHARD, "%d shards" % (save.shards if run == null else run.rs.shards)]] if run == null or run.rs.level > 0 else [])
	if run != null:
		is_sheet = true
		_sheet_done = on_done
	if tab == "paragon": return _paragon(save, row, func() -> void: altar(save, on_done, spell, tab))
	var five := VBoxContainer.new()
	five.add_theme_constant_override("separation", 11)
	row.add_child(five)
	for id in ClassData.ORDER if run == null else [cls]:
		five.add_child(_portrait(id, id == cls, Vector2(200, 110), func() -> void:
			if run != null: return
			save["class"] = id
			SaveService.save_data(save)
			altar(save, on_done, "", tab)))
	if run != null:
		var calm := run.calm()
		var here := _pane(five, Vector2(200, PAGE.y - 121.0))
		here.add_child(UiTheme.fit("You can change your spells here." if calm else "Not now: they are upon you.", Color(0.6, 0.95, 0.55) if calm else Color(1.0, 0.5, 0.4), 17, Vector2(172, 70)))
		here.add_child(UiTheme.fit("Whenever nobody is near who has seen you. A spell that is new on the bar must first cool down.", MUTED, 15, Vector2(172, 130)))
		here.add_child(UiTheme.fit("Enhancements are learned at the Altar of Paths in the lobby.", MUTED, 15, Vector2(172, 90)))
	var look := func(id: String) -> void: altar(save, on_done, id, "", run)
	var v := _pane(row, Vector2(396, PAGE.y))
	v.add_theme_constant_override("separation", 8)
	v.add_child(UiTheme.fit("%s, %s" % [c.name, (c.title as String).left(1).to_lower() + (c.title as String).substr(1)], (c.color as Color).lerp(Color.WHITE, 0.15), 20, Vector2(368, 27)))
	v.add_child(UiTheme.fit(c.blurb as String, Color(0.84, 0.79, 0.71), 14, Vector2(368, 58)))
	v.add_child(UiTheme.head("Your bar: choose a place"))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 9)
	v.add_child(bar)
	for i in SkillsData.BAR:
		var b := _spell_tile(SkillsData.spell(cls, tree.bar[i] as String), tree, 66.0, i, i == _place_on, func() -> void:
			_place_on = i
			look.call(tree.bar[i]))
		b.set_meta("place_on", i)
		b.set_meta("does", "Choose this place")
		if i == _place_on: b.set_meta("first", true)
		bar.add_child(b)
	var dash: String = SkillsData.DASH[cls]
	var fifth := _spell_tile(SkillsData.spell(cls, dash), tree, 66.0, SkillsData.BAR, spell == dash, look.bind(dash))
	fifth.set_meta("does", "Its enhancements")
	bar.add_child(fifth)
	v.add_child(UiTheme.head("Then a spell for %s" % _key_of(_place_on)))
	for kind in SPELL_KINDS:
		var line := HBoxContainer.new()
		line.custom_minimum_size = Vector2(368, 56)
		line.add_theme_constant_override("separation", 5)
		v.add_child(line)
		line.add_child(UiTheme.fit(kind[0], UiTheme.GOLD, 14, Vector2(74, 56), true))
		for q: Dictionary in SkillsData.of(cls).filter(func(s: Dictionary) -> bool: return s.tag in kind[1]):
			var b := _spell_tile(q, tree, 53.0, -1, q.id == spell, look.bind(q.id))
			b.set_meta("does", "Look at it")
			line.add_child(b)
			if q.id == dash: continue
			b.set_meta("also", "Onto the bar")
			b.gui_input.connect(func(e: InputEvent) -> void:      # the right button: onto the chosen place at once
				if e.is_action_pressed("ui_other"): _lay(save, on_done, cls, q.id as String, run))
	var many := (tree.own as Dictionary).size()
	v.add_child(UiTheme.fit("100%% damage is what your plain attacks deal in one second. %d of %d enhancements learned%s" % [many, SkillsData.of(cls).size() * SkillsData.RUNES, ". For good: " + GemData.describe(GemData.mods_for(tree, cls)) if many > 0 else ". Each one learned also makes the class a little stronger."], MUTED, 14, Vector2(368, 68)))
	_spell_side(save, on_done, spell, _pane(row, Vector2(576, PAGE.y), "", (SkillsData.spell(cls, spell).col as Color).lerp(Color(0.34, 0.26, 0.16), 0.6)), cls, run)

## The key, or the gamepad's button, that casts what lies on place i.
func _key_of(i: int) -> String: return InputSetup.word(_act_of(i))
static func _act_of(i: int) -> String: return "skill_%d" % (i + 1) if i < SkillsData.BAR else "dash"

## That spell onto the chosen place (what lay there goes where it came from), written down, and in a run in his hands at once.
func _lay(save: Dictionary, on_done: Callable, cls: String, id: String, run: RunController) -> void:
	if run != null and not run.calm(): return
	GemData.lay(save, cls, id, _place_on)
	_changed(save, on_done, id, run)

func _changed(save: Dictionary, on_done: Callable, id: String, run: RunController) -> void:
	SaveService.save_data(save)
	if run != null: run.respell()
	altar(save, on_done, id, "", run)

## One of the five, painted, with the name below; a press and it is that one's turn.
func _portrait(id: String, on: bool, side: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.set_meta("class", id)
	b.custom_minimum_size = side
	b.clip_contents = true
	_tile(b, ClassData.get_def(id).color as Color if on else Color(0.4, 0.33, 0.24), on)
	var pic := TextureRect.new()
	pic.texture = WeaponArt.face(id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	pic.modulate = Color.WHITE if on else Color(0.5, 0.47, 0.48)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var dark := Control.new()      # the name stands on the dark
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.draw.connect(func() -> void: dark.draw_polygon(PackedVector2Array([Vector2(0, dark.size.y * 0.45), Vector2(dark.size.x, dark.size.y * 0.45), dark.size, Vector2(0, dark.size.y)]), PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.85), Color(0, 0, 0, 0.85)])))
	b.add_child(dark)
	var l := _line(ClassData.get_def(id).name as String, UiTheme.GOLD if on else Color(0.78, 0.7, 0.6), 16)
	l.add_theme_font_override("font", UiTheme.display())
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	l.offset_bottom = -7.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.pressed.connect(cb)
	return b

## A spell in its socket: its key or button if it lies on the bar (place: it stands for that place), and a stone for each enhancement learned.
func _spell_tile(s: Dictionary, tree: Dictionary, side: float, place: int, on: bool, then: Callable) -> Button:
	var b := Button.new()
	b.set_meta("spell", s.id)
	b.custom_minimum_size = Vector2(side, side)
	b.icon = WeaponArt.skill_icon(s.id as String)
	b.expand_icon = true
	_tile(b, (s.col as Color).lerp(Color(0.5, 0.4, 0.26), 0.35), on)
	var at: int = place if place >= 0 else SkillsData.BAR if SkillsData.DASH.values().has(s.id) else (tree.bar as Array).find(s.id)
	var rune := SkillsData.rune_of(s.id as String, tree)
	b.draw.connect(func() -> void:
		var f := UiTheme.display()
		if at >= 0 and InputSetup.pad: PadSign.draw(b, _act_of(at), Vector2(side * 0.5, side - 11.0), 9.0)
		elif at >= 0:
			var high := 13 if side >= 50.0 else 10
			var wide := maxf(f.get_string_size(_key_of(at), HORIZONTAL_ALIGNMENT_LEFT, -1, high).x + 6.0, 22.0)
			var r := Rect2((side - wide) * 0.5, side - 17, wide, 17)
			b.draw_rect(r, Color(0.045, 0.034, 0.034))
			b.draw_rect(r, GOLD_RIM, false, 1.0)
			b.draw_string(f, Vector2(r.position.x, side - 3.5), _key_of(at), HORIZONTAL_ALIGNMENT_CENTER, wide, high, UiTheme.GOLD)
		for k in SkillsData.RUNES:
			if not GemData.has(tree, s.id as String, k): continue
			var gap := minf(11.0, (side - 7.0) / 4.0)
			b.draw_circle(Vector2(gap + gap * k, gap), gap * 0.4, Color(0, 0, 0, 0.85))
			b.draw_circle(Vector2(gap + gap * k, gap), gap * 0.29, (s.runes[k].get("col", s.col) as Color).lightened(0.3) if k == rune else Color(0.55, 0.5, 0.45)))
	_tip(b, "%s\n%s" % [s.name, SkillsData.TAG_SAY[s.tag].left(1).to_upper() + (SkillsData.TAG_SAY[s.tag] as String).substr(1)])
	b.pressed.connect(then)
	return b
const GOLD_RIM := Color(0.62, 0.47, 0.24)

## Does he wear what makes the mage's spells blows of a chain?
static func _strikes_close(save: Dictionary, cls: String, run: RunController) -> bool:
	if run != null: return run.player.skills.close
	var rs := Chest.state(save, cls)
	return LegendData.worn(rs.seen()).values().any(func(p: Dictionary) -> bool: return p.has("close"))

## The spell looked at: what it does, where it lies, and its four enhancements, each in a field of its own.
func _spell_side(save: Dictionary, on_done: Callable, id: String, v: VBoxContainer, cls: String, run: RunController) -> void:
	var calm := run == null or run.calm()
	var tree := GemData.of(save, cls)
	var raw := SkillsData.spell(cls, id)
	if _strikes_close(save, cls, run) and CloseData.SPELLS.has(id):      # with that set on it is another spell, and so it is told
		raw = CloseData.of(raw)
	var rune := SkillsData.rune_of(id, tree)
	var s := SkillsData.with_rune(raw, rune)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	v.add_child(head)
	var ic := TextureRect.new()
	ic.texture = WeaponArt.skill_icon(id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.add_child(socket(ic, 80.0, raw.col as Color))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	head.add_child(words)
	var nm := UiTheme.fit(raw.name as String, UiTheme.GOLD, 23, Vector2(454, 30))
	nm.add_theme_font_override("font", UiTheme.display())
	nm.add_theme_font_size_override("font_size", 21)
	words.add_child(nm)
	words.add_child(UiTheme.fit(_spell_facts(s), STAT_BLUE, 15, Vector2(454, 20)))
	var dash: bool = id == SkillsData.DASH[cls]
	var there := (tree.bar as Array).find(id)
	var lay := _small("Always on %s" % _key_of(SkillsData.BAR).capitalize() if dash else "It lies on %s" % _key_of(there) if there == _place_on else ("Put it on %s" % _key_of(_place_on) if there < 0 else "Move it from %s to %s" % [_key_of(there), _key_of(_place_on)]), calm and not dash and there != _place_on, func() -> void: _lay(save, on_done, cls, id, run))
	lay.set_meta("lay", _place_on)
	lay.custom_minimum_size = Vector2(240, 30)
	lay.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(lay)
	v.add_child(UiTheme.fit(("With The Phoenix Ledger on: " if raw.get("close", false) else "") + SpellWords.text(raw) + (" With too little %s it still carries you, but strikes weaker." % ClassData.fuel.name if dash and (raw.mult as float) > 0.0 else ""), Color(0.9, 0.85, 0.77), 16, Vector2(548, 72), true))
	v.add_child(UiTheme.head("Enhancements: one in use at a time"))
	for k in SkillsData.RUNES:
		var r: Dictionary = raw.runes[k]
		var has := GemData.has(tree, id, k)
		var on := rune == k
		var plate := Panel.new()
		plate.custom_minimum_size = Vector2(548, 90)
		plate.set_meta("rune", k)
		var face := UiTheme.pane_box(0.0, Color(0.95, 0.74, 0.36) if on else (Color(0.42, 0.33, 0.2) if has else Color(0.23, 0.19, 0.15)))
		face.top = Color(0.17, 0.112, 0.055, 0.95) if on else Color(0.075, 0.059, 0.057, 0.95)
		face.low = Color(0.09, 0.058, 0.036, 0.95) if on else Color(0.05, 0.041, 0.043, 0.95)
		face.corner = 9.0 if on else 0.0
		plate.add_theme_stylebox_override("panel", face)
		v.add_child(plate)
		var stone := _stone(k, r.get("col", raw.col) as Color, has)
		stone.position = Vector2(10, 21)
		stone.size = Vector2(48, 48)
		plate.add_child(stone)
		var called := UiTheme.fit(r.name as String, UiTheme.GOLD if on else (UiTheme.INK if has else Color(0.74, 0.69, 0.63)), 17, Vector2(340, 24))
		called.position = Vector2(68, 5)
		plate.add_child(called)
		var does := UiTheme.fit(SpellWords.says(raw, k), Color(0.83, 0.78, 0.71) if has else Color(0.63, 0.59, 0.55), 15, Vector2(470, 52))
		does.position = Vector2(68, 35)
		plate.add_child(does)
		var price := GemData.cost(tree, id)
		var b := _small(("In use" if on else "Use it") if has else ("Unlock: %d" % price if run == null else "Not learned"), calm and not on and (has or run == null and (save.shards as int) >= price), func() -> void:
			if has: GemData.pick(save, cls, id, k)
			else: GemData.buy(save, cls, id, k)
			_changed(save, on_done, id, run))
		b.position = Vector2(428, 4)
		b.size = Vector2(114, 27)
		b.theme_type_variation = "ChipButton"
		plate.add_child(b)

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

## Paragon (ParagonData): to the left his level and what he is by it, to the right the four groups; every press is a point, or ten.
const POINT_ART: Dictionary = {"might": "stat_damage", "crit_dmg": "pow_sp_execute", "dodge": "stat_dash_cd", "regen": "pow_sp_mistletoe", "splash": "stat_special_dmg",
	"cost_red": "stat_skill_dmg", "shards": "rune_deep_pull_1"}
func _paragon(save: Dictionary, row: HBoxContainer, again: Callable) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:      # he has it at once, and his numbers say so
		var fresh := RunState.new()
		fresh.cls = save["class"]
		RunController.dress(p, save, fresh)
	var level := ParagonData.level(save)
	var v := _pane(row, Vector2(300, PAGE.y), "", Color(0.62, 0.47, 0.24))
	v.add_child(UiTheme.head("Paragon level"))
	var big := UiTheme.fit(str(level), UiTheme.GOLD, 58, Vector2(272, 72), true, UiTheme.display())
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(big)
	v.add_child(UiTheme.fit("Points of raw strength, for all five classes at once. Each one makes the next a little dearer.", Color(0.84, 0.79, 0.71), 15, Vector2(272, 64)))
	for many in [1, 10]: v.add_child(_fact("The next point" if many == 1 else "The next ten", str(ParagonData.price(save, many)), Vector2(272, 32), UiTheme.GOLD if (save.shards as int) >= ParagonData.price(save, many) else Color(1.0, 0.5, 0.4)))
	v.add_child(UiTheme.head("Your numbers"))
	if p != null: v.add_child(_numbers(p, 2, 6))
	_down(v)
	v.add_child(UiTheme.fit("Taking points back costs nothing: every shard returns.", MUTED, 14, Vector2(272, 40)))
	var g := GridContainer.new()
	g.columns = 2
	for q in ["h_separation", "v_separation"]: g.add_theme_constant_override(q, 14)
	row.add_child(g)
	for group: String in ParagonData.GROUPS:
		var f := _pane(g, Vector2(436, 290))
		f.add_theme_constant_override("separation", 5)
		var head := HBoxContainer.new()
		head.custom_minimum_size = Vector2(408, 32)
		f.add_child(head)
		var n := 0
		for r: Array in ParagonData.GROUPS[group]: n += ParagonData.points(save, r[0])
		head.add_child(UiTheme.fit("%s   %d" % [group, n] if n > 0 else group, UiTheme.GOLD, 19, Vector2(290, 32), true, UiTheme.display()))
		var back := _point_press("Take back", n > 0, func() -> void:
			ParagonData.take_back(save, group)
			SaveService.save_data(save)
			again.call())
		back.custom_minimum_size = Vector2(114, 30)
		back.set_meta("point", "back " + group)
		head.add_child(back)
		for r: Array in ParagonData.GROUPS[group]: f.add_child(_point_row(save, r, p, again))

## A button of this page. One that can do nothing now is dark, but a gamepad may still stand on it: a dead one would send the thumb that goes on pressing to its
## neighbour, and that takes all the points back.
func _point_press(text: String, can: bool, cb: Callable) -> Button:
	var b := _small(text, true, cb if can else func() -> void: pass)
	if not can: b.modulate = Color(0.5, 0.48, 0.48)
	return b

func _point_row(save: Dictionary, r: Array, p: Player, again: Callable) -> Control:
	var stat: String = r[0]
	var has := ParagonData.points(save, stat)
	var line := Panel.new()
	line.custom_minimum_size = Vector2(408, 53)
	var face := UiTheme.pane_box(0.0, Color(0.27, 0.21, 0.14))
	face.corner = 0.0
	line.add_theme_stylebox_override("panel", face)
	var ic := TextureRect.new()
	ic.texture = WeaponArt.tree_icon(POINT_ART.get(stat, "stat_" + stat))
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.position = Vector2(5, 5)
	ic.size = Vector2(43, 43)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(ic)
	var name := UiTheme.fit((r[1] as String).replace("Power", ClassData.fuel.name as String), UiTheme.INK, 17, Vector2(218, 24), true)
	name.position = Vector2(57, 3)
	line.add_child(name)
	var each := func(k: int) -> String: return "+%s%%" % String.num((r[2] as float) * k * 100.0, 2)
	var most: float = Modifiers.CAPS.get(stat, 0.0)
	var full: bool = r[3] > 0 and most > 0.0 and p != null and p.mods.total(stat) >= most - 0.0001
	var much := UiTheme.fit("%s     %s" % [each.call(has), ("%d of %d" % [has, r[3]] if r[3] > 0 else "%d points" % has)] if not full else "%s     more is not possible" % each.call(has), Color(1.0, 0.72, 0.36) if full else (STAT_BLUE if has > 0 else MUTED), 15, Vector2(218, 21), true)
	much.position = Vector2(57, 27)
	line.add_child(much)
	for many in [1, 10]:
		var n := maxi(ParagonData.room(save, stat, many), 1)
		var b := _point_press("+%d" % many, ParagonData.room(save, stat, many) > 0 and (save.shards as int) >= ParagonData.price(save, n), func() -> void:
			ParagonData.raise(save, stat, n)
			SaveService.save_data(save)
			again.call())
		b.set_meta("point", "%s %d" % [stat, many])
		if stat == "might" and many == 1: b.set_meta("first", true)
		b.position = Vector2(282 if many == 1 else 342, 11)
		b.size = Vector2(56 if many == 1 else 60, 31)
		b.custom_minimum_size = b.size
		_tip(b, "%s: %s for each point.%s" % [name.text, each.call(1), " You have %s%% in all; %s%% is the most there can be." % [String.num(p.mods.total(stat) * 100.0, 1), String.num(most * 100.0, 1)] if r[3] > 0 and most > 0.0 and p != null else ("" if r[3] > 0 else " There is no end to it, and it multiplies everything you wear.")])
		line.add_child(b)
	return line

const STAT_BLUE := Color(0.5, 0.62, 1.0)
const MUTED := Color(0.72, 0.67, 0.6)

const WORN_HUE := Color(1.0, 0.62, 0.5)
const NEW_HUE := Color(0.6, 0.9, 0.6)

## The slot is taken: the new one, and what he wears there, with its picture and all. on_yes(slot); keeping it goes back.
func swap(copy: Dictionary, rs: RunState, on_yes: Callable, on_no: Callable) -> void:
	var row := _page("Take off what you are wearing?", on_no, [], [], true)
	_versus(row, copy, rs, "The new one", on_yes)
	var keep := _take(_foot, "Keep what I am wearing", on_no)
	for b in _foot.get_children(): (b as Button).custom_minimum_size = Vector2(360, 46)
	keep.grab_focus.call_deferred()

## Side by side, each in a field of its own: what he wears in its place, to the left; what he could put on, to the right. An empty place is not shown.
## on_slot(slot): he puts it on there.
func _versus(row: HBoxContainer, copy: Dictionary, rs: RunState, head: String, on_slot: Callable) -> void:
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var tall := PAGE.y - FOOT
	var id: String = copy.id
	var on: Variant = rs.relics.find_key(id)
	var slots: Array = [on] if on != null else rs.slots_for(id) as Array
	var worn := slots.filter(func(sl: String) -> bool: return rs.relics.has(sl))
	var which := worn.size() == slots.size() and slots.size() > 1   # both fingers taken: he says which ring goes
	var much: bool = RelicsData.get_def(id).set != ""      # a set has much to say, and says it beside the item
	for sl in worn:
		var old: String = rs.relics[sl]
		var it := ItemData.of(rs.items.get(sl, 0), old)
		var wide := 420.0 if worn.size() < 2 else (252.0 if much else 390.0)
		var v := _pane(row, Vector2(wide, tall), "", _rim(it).lerp(Color(0.34, 0.26, 0.16), 0.55))
		_tell(v, it, "You are wearing", WORN_HUE, null, wide - 28.0, tall - 24.0 - (54.0 + 66.0 if which else 0.0))
		var sid: String = RelicsData.get_def(old).set
		_down(v)
		if sid != "" and old != id:
			var without := rs.seen().duplicate()
			without.erase(sl)
			v.add_child(_line("%s: %d/%d now, %d/%d without it" % [RelicsData.SETS[sid].name, RelicsData.set_count(rs.seen(), sid), RelicsData.set_size(sid), RelicsData.set_count(without, sid), RelicsData.set_size(sid)], RelicsData.RARITY_COLOR.set, 15))
		if which:
			var g := rs.would(copy, sl)
			if not g.is_empty():
				for q in range(3).map(func(i: int) -> Array: return [["Damage", "Toughness", "Healing"][i], snappedf((g[i] as float) * 100.0, 0.1)]):
					v.add_child(_line("%s %s%s%% with the new one" % [q[0], "+" if q[1] >= 0.0 else "", GemData.num(q[1])], Color(0.45, 0.95, 0.4) if q[1] > 0.0 else (Color(1.0, 0.45, 0.38) if q[1] < 0.0 else MUTED), 13))
			_take(v, "Take it off", func() -> void: on_slot.call(sl)).set_meta("slot", sl)
	var room := (766.0 if worn.size() < 2 else 668.0) if much else (420.0 if worn.size() < 2 else 390.0)
	_tell(_pane(row, Vector2(room, tall), "", _rim(copy)), copy, head, NEW_HUE, rs.seen(), room - 28.0, tall - 24.0, rs.would(copy) if not which else [])
	if not which:
		var to: String = slots[0]
		_take(_foot, "Wear it" if worn.size() < slots.size() else "Wear the new one", func() -> void: on_slot.call(to)).set_meta("slot", to)

## What a set gives at its step i (0: two pieces, 1: four, 2: six).
static func _tier_says(sid: String, i: int) -> String:
	return ". ".join([RelicsData.describe(RelicsData.SETS[sid][["two", "four", "six"][i]] as Dictionary), LegendData.tier_text(sid, i)].filter(func(t: String) -> bool: return t != ""))

## What he would gain and lose by putting it on (RunState.would), in one line.
func _gains(much: Array) -> Control:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	h.set_meta("gains", much)
	for i in 3:
		var pc := snappedf((much[i] as float) * 100.0, 0.1)
		var l := _line("%s %s%s%%" % [["Damage", "Toughness", "Healing"][i], "+" if pc >= 0.0 else "", GemData.num(pc)], Color(0.45, 0.95, 0.4) if pc > 0.0 else (Color(1.0, 0.45, 0.38) if pc < 0.0 else MUTED), 14)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		h.add_child(l)
	return h

## An empty item card in a frame of that hue; its first child takes the lines.
func _card_box(hue: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(370, 0)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UiTheme.pane_box(13.0, hue.lerp(Color(0.5, 0.4, 0.26), 0.35)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	pc.add_child(v)
	return pc

## The colour of its worth: of its rank, if it has one.
static func _rim(it: Dictionary) -> Color:
	return ItemData.RANK_COLOR[ItemData.rank_of(it)] if ItemData.rank_of(it) > 0 else ItemData.color(it)

## An item's card, to lie anywhere.
func _brief(it: Dictionary, head: String, hue: Color, having: Variant = null, gains: Array = []) -> PanelContainer:
	var pc := _card_box(_rim(it))
	if having != null and RelicsData.get_def(it.id as String).set != "": pc.custom_minimum_size.x = 540.0
	_tell(pc.get_child(0) as VBoxContainer, it, head, hue, having, pc.custom_minimum_size.x - 26.0, 640.0, gains)
	return pc

## An item: its name on a plate, its picture beside what it is and its stats, its power, its set, its tale.
## having: what he has already (any key -> what it is), to count the set by; null: the set is only named. wide: the room there is; with enough of it the set
## stands beside the item, not under it. tall: how high the place is, for the set's letters to be as large as it allows.
func _tell(v: VBoxContainer, it: Dictionary, head: String, hue: Color, having: Variant = null, wide: float = 344.0, tall: float = 520.0, gains: Array = []) -> void:
	var id: String = it.id
	var d := RelicsData.get_def(id)
	var rank := ItemData.rank_of(it)
	var col := ItemData.color(it)
	var rim := _rim(it)
	var fuel := ClassData.fuel      # what it is called by whoever wears this, not by who looks at it
	ClassData.fuel = ClassData.fuel_of(_whose(RelicsData.class_of(id)))
	v.add_theme_constant_override("separation", 3)
	if head != "":
		var h := _line(head, hue, 14)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(h)
	var plate := PanelContainer.new()
	var ps := UiTheme.box(Color(rim.r * 0.2, rim.g * 0.2, rim.b * 0.2, 0.92), Color(rim, 0.6), 1 + rank, 8, 2)
	plate.add_theme_stylebox_override("panel", ps)
	v.add_child(plate)
	var nl := UiTheme.fit(ItemData.title(it), col.lerp(Color.WHITE, 0.18), 19, Vector2(wide - 20.0, 24.0 if wide > 340.0 else 40.0), true, UiTheme.display())
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(nl)
	if not gains.is_empty():
		v.add_child(_gains(gains))
		tall -= 21.0
	var beside: VBoxContainer = null
	var left := tall - 50.0 - (18.0 if head != "" else 0.0)
	if wide >= 640.0 and d.set != "" and having != null:
		var two := HBoxContainer.new()
		two.add_theme_constant_override("separation", 20)
		v.add_child(two)
		var halves: Array = []
		for w in [wide * 0.37, wide * 0.63 - 20.0]:
			var half := VBoxContainer.new()
			half.custom_minimum_size = Vector2(w, 0)
			half.add_theme_constant_override("separation", 4)
			two.add_child(half)
			halves.append(half)
		v = halves[0]
		beside = halves[1]
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	v.add_child(hb)
	var ic := TextureRect.new()
	ic.texture = WeaponArt.relic_icon(id)
	ic.set_meta("icon", id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var roomy := beside == null and wide > 340.0      # its stats stand beside its picture, not under it
	var pic := VBoxContainer.new()
	pic.add_theme_constant_override("separation", 0)
	pic.add_child(socket(ic, 84.0, rim))
	hb.add_child(pic)
	var facts := VBoxContainer.new()
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.add_theme_constant_override("separation", 1 if roomy else 0)
	hb.add_child(facts)
	facts.add_child(_line("%s%s" % [ItemData.sort_of(it), "" if RelicsData.class_of(id) == "" else "  (%s)" % ClassData.get_def(RelicsData.class_of(id)).name], rim, 15))
	var under := pic if roomy else facts
	for q in [["Luck %d%%" % ItemData.luck_of(it) if not (it.lines as Array).is_empty() else "", MUTED, 14]]:
		if q[0] == "": continue
		var l := _line(q[0], q[1], q[2])
		if roomy: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		under.add_child(l)
	var stats := facts if roomy else v
	var broad := wide if beside == null else wide * 0.37
	var f := UiTheme.get_theme().default_font
	var small := 14 if broad > 230.0 else 13      # two worn rings beside a set: the narrowest there is
	var under_it := 0.0      # how much of its place its stats take
	if it.sealed or it.get("wagered", false):
		stats.add_child(_line("Sealed by the Last Bet" if it.sealed else "Rerolled at the Wager Table", Color(1.0, 0.5, 0.36), 13))
		under_it += f.get_height(13) + 3.0
	var points: Array = ItemData.describe_own(it).map(func(q: Array) -> Array: return [(q[0] as String).left(1).to_upper() + (q[0] as String).substr(1), STAT_BLUE if int(q[1]) < 0 else roll_color(q[1] as int, false)])      # its fixed stats, then what was rolled on it
	for q in points + ItemData.describe(it).map(func(ln: Array) -> Array: return [("Demonic: " if ln[2] else "") + (ln[0] as String), roll_color(ln[1] as int, ln[2] as bool)]):
		stats.add_child(_point(q[0], q[1], small))
		under_it += UiTheme.tall(q[0], f, small, broad - (112.0 if roomy else 16.0)) + (1.0 if roomy else 3.0)
	left -= maxf(84.0 + f.get_height(14), f.get_height(15) + 1.0 + under_it) if roomy else 88.0 + under_it
	var tale := UiTheme.tall(d.myth as String, f, 13, broad) + 6.0 if d.myth != "" else 0.0
	var told := true      # there is room for its tale too
	if not LegendData.of_item(id).is_empty(): told = _power_says(v, id, 15, broad, left, tale)
	if d.set != "":
		if having == null: v.add_child(_line(RelicsData.SETS[d.set].name as String, col, 14))
		else: _set_says(beside if beside != null else v, d.set as String, id, having as Dictionary, wide if beside == null else wide * 0.63 - 20.0, left if beside == null else tall - 50.0 - (18.0 if head != "" else 0.0) - 23.0 - 17.0 * RelicsData.pieces(d.set as String).size())
	if d.myth != "" and told: v.add_child(_line(d.myth as String, Color(0.72, 0.58, 0.4), 13))
	ClassData.fuel = fuel

## What a legendary does, to the end: each of its powers, with the spells it is about; then which of his spells are meant wherever it speaks of a kind of them;
## then every spell it names, explained: into a column of its own (spells) or under the rest, there only as many as fit, if the place cannot be scrolled.
## tall: the room there is; the letters grow smaller until the first two are read whole. True: and there is still room for so much (tale).
func _power_says(v: VBoxContainer, id: String, size: int, wide: float, tall: float, tale: float = 0.0, spells: VBoxContainer = null) -> bool:
	var fuel := ClassData.fuel
	ClassData.fuel = ClassData.fuel_of(_whose(RelicsData.class_of(id)))
	var told: Array = LegendData.of_item(id).map(LegendData.marked)
	ClassData.fuel = fuel
	var meant := _meant(told, _whose(RelicsData.class_of(id)))
	var need := func(z: int) -> float: return told.reduce(func(a: float, t: String) -> float: return a + 3.0 + _words_tall("◆ " + t, z, wide), 0.0) + meant.reduce(func(a: float, t: String) -> float: return a + 3.0 + _words_tall(t, z - 1, wide), 0.0)
	var room := tall - (tale if is_instance_valid(_side) else 0.0)
	if need.call(UiTheme.SMALLEST + 2) > room: _in_one(meant)
	while size > UiTheme.SMALLEST and need.call(size) > room: size -= 1
	for t in told:
		var says := _words("◆ " + t, RelicsData.RARITY_COLOR.legendary, size, wide)
		says.set_meta("does", id)
		v.add_child(says)
	for t in meant:
		var says := _words(t, Color(0.8, 0.76, 0.7), size - 1, wide)
		says.set_meta("meant", t)
		v.add_child(says)
	var left := tall - (need.call(size) as float) - tale
	var fits := left >= 0.0 or is_instance_valid(_side)
	var to := v if spells == null else spells
	var broad := wide if spells == null else spells.custom_minimum_size.x
	var lent := _lent(id)
	var head := UiTheme.head("Its spells" if _named(told).size() > 1 else "Its spell", 15)
	to.add_child(head)
	left -= 26.0
	var many := 0
	for sp in _named(told):
		var s := SkillsData.find(sp)
		left -= _row_tall(s, broad, sp in lent) + 3.0
		if left < 0.0 and not is_instance_valid(_side): break
		to.add_child(_spell_row(s, broad, sp in lent))
		many += 1
	if many == 0: head.free()
	return fits

## A line of a card with a small stone before it.
func _point(text: String, col: Color, size: int = 15) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	var dot := Control.new()
	dot.custom_minimum_size = Vector2(9, 0)
	var mid := size * 0.68      # of its first line
	dot.draw.connect(func() -> void: dot.draw_colored_polygon(PackedVector2Array([Vector2(0, mid), Vector2(4.5, mid - 4.5), Vector2(9, mid), Vector2(4.5, mid + 4.5)]), col.lerp(Color(0.8, 0.7, 0.5), 0.3)))
	h.add_child(dot)
	var l := _line(text, col, size)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h

const KIND_HUE := Color(1.0, 0.84, 0.5)
const APART := 3      ## px between one thing a set does and the next
## Words with spells in them (LegendData.marked): each with its picture and in its own colour, and pointed at it says what it does.
## lit: false for what is not at work.
func _words(t: String, col: Color, size: int, wide: float, lit: bool = true) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size = Vector2(wide, 0)
	r.size = Vector2(wide, 0)
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_color_override("default_color", col)
	r.add_theme_constant_override("paragraph_separation", APART)
	r.set_meta("marked", t)
	for q in LegendData.parts(t):
		var s := SkillsData.find(q[0])
		if s.is_empty():
			var kind: bool = q[0] in LegendData.KINDS_OF or q[0] == "rune"
			if kind: r.push_color(KIND_HUE if lit else KIND_HUE.darkened(0.45))
			r.add_text(q[1])
			if kind: r.pop()
			continue
		r.add_image(WeaponArt.skill_icon((q[0] as String).trim_prefix("close:")), size + 5, size + 5, Color.WHITE if lit else Color(0.55, 0.53, 0.53), INLINE_ALIGNMENT_CENTER)
		r.push_color((s.col as Color).lerp(Color.WHITE, 0.45) if lit else (s.col as Color).lerp(Color(0.5, 0.48, 0.46), 0.7))
		r.add_text("\u00a0" + (q[1] as String))
		r.pop()
	# the engine does not say where in them a picture stands: so they are laid out once more, and a field put over each picture and its name
	var laid := _laid_out(t, size, wide)
	var p: TextParagraph = laid[0]
	var y := 0.0
	for line in p.get_line_count():
		var high := p.get_line_size(line).y
		for key in p.get_line_objects(line):
			var id := (key as String).get_slice("#", 0)
			var x := p.get_line_object_rect(line, key).position.x
			var spot := Control.new()
			spot.position = Vector2(x, y)
			spot.size = Vector2(minf(size + 7.0 + UiTheme.get_theme().default_font.get_string_size(SkillsData.find(id).name as String, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, wide - x), high)
			spot.set_meta("tells", id)
			_card_on(spot, func() -> void: _card.add_child(_spell_card(id)), true)
			r.add_child(spot)
		y += high + (APART if (laid[1] as String)[p.get_line_range(line).y - 1] == "\n" else 0)
	return r

## The same in a field that never grows: written smaller until they fit, and without the pictures where there is no room for them.
func _fit_words(t: String, col: Color, size: int, field: Vector2) -> Control:
	while size > UiTheme.SMALLEST and _words_tall(t, size, field.x) > field.y: size -= 1
	if _words_tall(t, size, field.x) > field.y: return UiTheme.fit(LegendData.plain(t), col, 15, field)
	var r := _words(t, col, size, field.x)
	r.fit_content = false
	r.size = field
	return r

## Marked words as the engine lays them out: [the paragraph, its letters, one for a picture].
static func _laid_out(t: String, size: int, wide: float) -> Array:
	var p := TextParagraph.new()
	p.width = wide
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var f := UiTheme.get_theme().default_font
	var letters := ""
	for q in LegendData.parts(t):
		var words: String = q[1]
		if not SkillsData.find(q[0]).is_empty():
			p.add_object("%s#%d" % [q[0], letters.length()], Vector2.ONE * (size + 5), INLINE_ALIGNMENT_CENTER)
			letters += "\ufffc"
			words = "\u00a0" + words
		p.add_string(words, f, size)
		letters += words
	return [p, letters]

## How high they stand (the engine leaves the space between two paragraphs after the last one too).
static func _words_tall(t: String, size: int, wide: float) -> float:
	return (_laid_out(t, size, wide)[0] as TextParagraph).get_size().y + APART * (t.count("\n") + 1)

## What a spell is and does, on a card.
func _spell_card(id: String) -> Control:
	var s := SkillsData.find(id)
	var pc := _card_box(s.col as Color)
	pc.custom_minimum_size.x = 430.0
	pc.get_child(0).add_child(_spell_row(s, 404.0))
	return pc

## A spell in a few lines: its picture, its name, what it costs, what it does. whole: and what each of its enhancements does, for a set that lends all of them.
func _spell_row(s: Dictionary, wide: float, whole: bool = false) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var ic := TextureRect.new()
	ic.texture = WeaponArt.skill_icon(s.id as String)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	h.add_child(socket(ic, 46.0, s.col as Color))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.custom_minimum_size.x = wide - 56.0
	h.add_child(v)
	var called := HBoxContainer.new()
	called.add_theme_constant_override("separation", 10)
	v.add_child(called)
	var facts := _spell_facts(s).split("    ")
	for q in [[s.name, (s.col as Color).lerp(Color.WHITE, 0.45), 16], [facts[0].to_lower(), MUTED, 13]]:
		var l := _line(q[0], q[1], q[2])
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.size_flags_vertical = Control.SIZE_SHRINK_END
		called.add_child(l)
	v.add_child(UiTheme.fit("    ".join(facts.slice(1)), STAT_BLUE, 13, Vector2(wide - 56.0, 18)))
	v.add_child(_line(SpellWords.text(s), Color(0.86, 0.81, 0.73), 14))
	for k in SkillsData.RUNES if whole else 0: v.add_child(_words("⟦rune¦%s⟧: %s" % [s.runes[k].name, SpellWords.says(s, k)], Color(0.78, 0.74, 0.67), 13, wide - 56.0))
	return h

## How high that stands.
static func _row_tall(s: Dictionary, wide: float, whole: bool) -> float:
	var f := UiTheme.get_theme().default_font
	return maxf(46.0, f.get_height(16) + 18.0 + UiTheme.tall(SpellWords.text(s), f, 14, wide - 56.0) + (range(SkillsData.RUNES).reduce(func(a: float, k: int) -> float: return a + _words_tall("⟦rune¦%s⟧: %s" % [s.runes[k].name, SpellWords.says(s, k)], 13, wide - 56.0), 0.0) if whole else 0.0))

## Its kind, what it costs or brings, its cooldown, its damage.
static func _spell_facts(s: Dictionary) -> String:
	var fuel: String = ClassData.fuel_of(ClassData.ORDER.filter(func(c: String) -> bool: return not SkillsData.spell(c, s.id as String).is_empty())[0]).name      # whoever it belongs to, whoever stands there
	return "%s    %s    Cooldown %s s%s" % [(SkillsData.TAG_SAY[s.tag] as String).left(1).to_upper() + (SkillsData.TAG_SAY[s.tag] as String).substr(1), ("Brings %d %s" % [s.gain, fuel]) if s.has("gain") else ("%s %d" % [fuel, s.cost]) if (s.cost as float) > 0.0 else "Costs nothing",
		GemData.num(s.cd as float), "    Damage %d%%" % roundi((s.mult as float) * 100.0) if (s.get("mult", 0.0) as float) > 0.0 else ""]

## Which of a class's spells are meant wherever these marked texts speak of a kind of them: a line for each kind, with the enhancements it takes.
func _meant(texts: Array, cls: String) -> Array:
	var kinds: Array = []
	for t in texts: for q in LegendData.parts(t): if LegendData.KINDS_OF.has(q[0]) and not q[0] in kinds: kinds.append(q[0])
	return kinds.map(func(k: String) -> String:
		var them := LegendData.stands_for(k, cls).map(func(q: Dictionary) -> String: return "⟦%s¦%s⟧%s" % [q.id, q.name, " (%s)" % ", ".join(q.by) if q.has("by") else ""])
		if LegendData.besides(k, cls) != "": them.push_front(LegendData.besides(k, cls))
		return "" if them.is_empty() else "⟦%s¦%s⟧: %s" % [k, LegendData.KINDS_OF[k], ", ".join(them)]).filter(func(t: String) -> bool: return t != "")

## Those lines one after the other, where there is no room for each to begin anew.
static func _in_one(lines: Array) -> void:
	lines.assign([] if lines.is_empty() else ["    ".join(lines)])

## The spells a legendary lends with all their enhancements.
static func _lent(id: String) -> Array:
	return LegendData.of_item(id).filter(func(q: Dictionary) -> bool: return q.has("tune") and q.tune.get("all", false)).map(func(q: Dictionary) -> String: return q.tune.spell)

## The spells these texts name.
static func _named(texts: Array) -> Array:
	var its: Array = []
	for t in texts: for q in LegendData.parts(t): if not SkillsData.find(q[0]).is_empty() and not q[0] in its: its.append(q[0])
	return its

## Whose spells something for everyone means: his whose build it is, who stands in the lobby, or goes through the rift.
func _whose(cls: String) -> String:
	if cls != "" or _his != "": return cls if cls != "" else _his
	var g := get_parent() as Game
	return "" if g == null else (g.run.rs.cls if g.run != null else g.save.get("class", "knight") as String)

## A set, as a card tells it: how much of it he has (with this item, "" for none), then what each step gives, one thing to a line, with the spells it is about;
## below them which of his spells are meant wherever it speaks of a kind of them; then every piece by name, his in the light. wide, tall: its place; the letters
## are as large as let the steps be read without scrolling.
func _set_says(v: VBoxContainer, sid: String, id: String, having: Dictionary, wide: float, tall: float) -> void:
	var green: Color = RelicsData.RARITY_COLOR.set
	var ids := having.values()
	var with := having.duplicate()
	if id != "" and not ids.has(id): with["this"] = id
	var size := RelicsData.set_size(sid)
	var have := mini(RelicsData.set_count(with, sid), size)
	var title := _line("%s  (%d/%d)" % [RelicsData.SETS[sid].name, have, size], green, 17)
	title.set_meta("set", [have, size])
	v.add_child(title)
	var steps: Array = []
	for i in size / 2:
		var stat := RelicsData.describe(RelicsData.SETS[sid][["two", "four", "six"][i]] as Dictionary)
		var does: Array = ([] if stat == "" else [stat.left(1).to_upper() + stat.substr(1)]) + LegendData.tier_marked(sid, i)
		steps.append([(i + 1) * 2, does])
	var meant := _meant(steps.reduce(func(a: Array, q: Array) -> Array: return a + q[1], []), _whose(RelicsData.SETS[sid].cls as String))
	const PLACE := 34.0      # of the step's number
	var letters := 15
	var apart := "\n"      # each thing on a line of its own, unless that is more than there is room for
	var need := func(z: int, by: String) -> float: return 26.0 + steps.reduce(func(a: float, q: Array) -> float: return a + 5.0 + _words_tall(by.join(q[1]), z, wide - PLACE), 0.0) + meant.reduce(func(a: float, t: String) -> float: return a + 4.0 + _words_tall(t, z - 1, wide), 0.0)      # told both: a lambda keeps what a number was when it was made
	for way in 3:      # what is too much: first the things a step does stand one after the other, then the spells that are meant as well
		if way == 1: apart = ".  "
		if way == 2: _in_one(meant)
		letters = 15
		while need.call(letters, apart) > tall and letters > UiTheme.SMALLEST + (1 if way == 0 else 0): letters -= 1
		if need.call(letters, apart) <= tall: break
	for q in steps:
		var on: bool = have >= (q[0] as int)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		v.add_child(h)
		var mark := Control.new()
		mark.custom_minimum_size = Vector2(PLACE - 6.0, 22)
		mark.draw.connect(func() -> void:
			var m := Vector2(12, 12)
			for z in [[12.0, green if on else Color(0.36, 0.34, 0.32)], [10.0, Color(0.05, 0.13, 0.05) if on else Color(0.07, 0.06, 0.06)]]:
				mark.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -z[0]), m + Vector2(z[0], 0), m + Vector2(0, z[0]), m + Vector2(-z[0], 0)]), z[1])
			mark.draw_string(UiTheme.display(), Vector2(0, 17), str(q[0]), HORIZONTAL_ALIGNMENT_CENTER, 24, 14, green if on else Color(0.6, 0.57, 0.54)))
		h.add_child(mark)
		var says := _words(apart.join(q[1]), Color(0.8, 0.94, 0.75) if on else Color(0.6, 0.57, 0.54), letters, wide - PLACE, on)
		says.set_meta("step", [sid, q[0], on])
		h.add_child(says)
	for t in meant:
		var says := _words(t, Color(0.8, 0.76, 0.7), letters - 1, wide)
		says.set_meta("meant", t)
		v.add_child(says)
	var real := RelicsData.pieces(sid).filter(func(pid: String) -> bool: return ids.has(pid) or pid == id).size()
	v.add_child(UiTheme.fit(("Any %d of these %d%s:" % [size, RelicsData.pieces(sid).size(), ", the %s counts as one" % RelicsData.get_def(RelicsData.JOKER).name if have > real else " make it whole"]) if size > 2 else "A small set: it goes with any great one.", Color(0.66, 0.72, 0.62), 14, Vector2(wide, 19)))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	v.add_child(list)
	for pid in RelicsData.pieces(sid):
		var d := RelicsData.get_def(pid)
		var his: bool = ids.has(pid) or pid == id
		var kept: bool = not his and owned.has(pid)
		var l := UiTheme.fit("%s%s" % [d.name, "" if his else ("  (in your chest)" if kept else ("  (%s)" if have >= size else "  (missing: %s)") % (RelicsData.KIND_NAME[d.kind] as String).to_lower())], Color(0.8, 0.95, 0.76) if his else (Color(0.95, 0.8, 0.45) if kept else Color(0.5, 0.48, 0.47)), 13, Vector2(wide - 14.0, 17))
		l.set_meta("piece", [pid, his, kept])
		list.add_child(l)

## A whole set for itself: what his pieces of it give him, and each spell it is about, explained.
func _set_sheet(sid: String, rs: RunState, field: Vector2) -> Control:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = field.x
	v.add_theme_constant_override("separation", 5)
	var fuel := ClassData.fuel
	ClassData.fuel = ClassData.fuel_of(_whose(RelicsData.SETS[sid].cls as String))
	_set_says(v, sid, "", rs.seen(), field.x, field.y * 0.86)
	ClassData.fuel = fuel
	var its := _named(range(RelicsData.set_size(sid) / 2).reduce(func(a: Array, i: int) -> Array: return a + LegendData.tier_marked(sid, i), []))
	var lent: Array = []
	for t in LegendData.SETS.get(sid, []) + [LegendData.PAIRS.get(sid, [])]: for q in t: if q.has("tune") and q.tune.get("all", false): lent.append(q.tune.spell)
	if its.is_empty(): return v
	var at := v.get_children().filter(func(n: Node) -> bool: return n.has_meta("step") or n.has_meta("meant") or n is HBoxContainer).size() + 1      # the spells before the list of pieces
	var head := UiTheme.head("Its spells", 15)
	v.add_child(head)
	v.move_child(head, at)
	for i in its.size():
		var r := _spell_row(SkillsData.find(its[i]), field.x, its[i] in lent)
		v.add_child(r)
		v.move_child(r, at + 1 + i)
	return v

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

const SHAPES: Dictionary = {"shoulders": "s_atlas", "head": "h_ajax", "amulet": "a_khepri", "arm_l": "m_heracles", "arm_r": "m_heracles", "torso": "t_beowulf", "ring_1": "r_tyr", "ring_2": "r_tyr", "pants": "p_orion", "legs": "l_vidar", "weapon": "w_sword_durendal", "weapon_2": "w_shield_evalach"}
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
	pc.add_theme_stylebox_override("panel", UiTheme.slot_box(4.0, col.lerp(Color(0.5, 0.4, 0.26), 0.2) if id != "" else Color(0.32, 0.27, 0.21)))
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
	pc.add_theme_stylebox_override("panel", UiTheme.slot_box(4.0, hue.lerp(Color(0.5, 0.4, 0.26), 0.3)))
	pc.add_child(ic)
	return pc

## A button that is an item in its socket. on: he wears it.
static var _faces_of: Dictionary = {}      ## colour and whether it is chosen -> {state: its frame}: a chest page has hundreds, of ten kinds
static func _tile(b: Button, hue: Color, on: bool = false) -> void:
	var key := hue.to_html() + str(on)
	if not _faces_of.has(key):
		var hot := UiTheme.slot_box(4.0, UiTheme.HOT[2], on)
		hot.top = (UiTheme.HOT[0] as Color).darkened(0.25)
		hot.low = UiTheme.HOT[1]
		hot.glow = Color(1.0, 0.2, 0.1, 0.75)
		var held := UiTheme.slot_box(4.0, UiTheme.HOT[2])
		held.top = Color(UiTheme.HOT[0], 0.35)
		held.low = Color(UiTheme.HOT[1], 0.35)
		held.glow = hot.glow
		held.wide = 3.0
		_faces_of[key] = {"normal": UiTheme.slot_box(4.0, hue, on), "hover": hot, "pressed": hot, "hover_pressed": hot, "disabled": UiTheme.slot_box(4.0, hue if on else hue.darkened(0.45), on), "focus": held}
	b.begin_bulk_theme_override()
	for st in _faces_of[key]: b.add_theme_stylebox_override(st, _faces_of[key][st])
	b.end_bulk_theme_override()

## The card of whatever item the mouse (or the pad's focus) is on, at once, and to its left what he wears in that place. rs null: nothing to
## compare with (the wager table); having: the items to count a set by, instead of what he wears.
func _hover(c: Control, it: Dictionary, rs: RunState = null, having: Dictionary = {}) -> void:
	var id: String = it.id
	c.set_meta("hover", id)
	_card_on(c, func() -> void:
		_his = rs.cls if rs != null else ""
		var on := rs != null and rs.items.values().any(func(o: Variant) -> bool: return is_same(o, it))
		if rs != null and not on:
			var there: Array = [rs.relics.find_key(id)] if rs.relics.values().has(id) else rs.slots_for(id)
			for sl in there:
				if rs.relics.has(sl): _card.add_child(_laid(ItemData.of(rs.items.get(sl, 0), rs.relics[sl] as String), "You are wearing", WORN_HUE))
		_card.add_child(_laid(it, "You are wearing this" if on else "", NEW_HUE, rs.seen() if rs != null else having, rs.would(it) if rs != null and not on else []))
		_his = "")

## An item's card for beside the mouse, or without a frame for the place a page keeps for it.
func _laid(it: Dictionary, head: String, hue: Color, having: Variant = null, gains: Array = []) -> Control:
	if not is_instance_valid(_side): return _brief(it, head, hue, having, gains)
	var v := VBoxContainer.new()
	var field: Vector2 = _side.get_meta("field")
	_tell(v, it, head, hue, having, field.x, field.y, gains)
	return v

## A few lines in the same kind of card, wrapped (the engine's own tooltip runs off the screen).
func _tip(c: Control, text: String) -> void:
	_card_on(c, func() -> void:
		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(430, 0)
		pc.add_theme_stylebox_override("panel", UiTheme.pane_box(13.0, Color(0.6, 0.47, 0.27)))
		pc.add_child(_line(text, UiTheme.INK, 16))
		_card.add_child(pc), true)

## While the mouse or the focus is on c, a card in the place the page keeps for it, or beside c; fill puts what it says into _card. beside: there in any case.
func _card_on(c: Control, fill: Callable, beside: bool = false) -> void:
	var show_it := func() -> void:
		if is_instance_valid(_side) and not beside:
			for n in _side.get_children():
				_side.remove_child(n)
				n.queue_free()
			_card = HBoxContainer.new()
			fill.call()
			var all := _card.get_children()
			all.reverse()      # the thing itself first, under it what he wears in its place
			for n in all:
				_card.remove_child(n)
				(n as Control).custom_minimum_size.x = 0.0      # as wide as its place, however much a set has to say
				_side.add_child(n)
			_card.free()
			_card = null
			_side.set_meta("shown", c)
			(_side.get_parent() as ScrollContainer).scroll_vertical = 0
			return
		_unhover()
		_card = HBoxContainer.new()
		_card.theme = UiTheme.get_theme()
		_card.add_theme_constant_override("separation", 6)
		_card.z_index = 100
		_card.set_meta("of", c)
		fill.call()
		for n in _card.find_children("*", "Control", true, false) + [_card]:
			(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE   # it never comes between the mouse and the items
		add_child(_card)
		_place.call_deferred(c)
	c.mouse_entered.connect(func() -> void:
		_over = c
		if beside or not await _passes(c): show_it.call())
	c.focus_entered.connect(func() -> void:
		if (beside or c.has_meta("slow")) and InputSetup.pad:
			await get_tree().create_timer(0.6, true, false, true).timeout
			if not is_instance_valid(c) or not c.has_focus(): return
		show_it.call())
	c.mouse_exited.connect(func() -> void:
		if _over == c: _over = null
		_unhover(c))
	c.focus_exited.connect(_unhover.bind(c))
	c.tree_exiting.connect(_unhover.bind(c))

## What is pressed without being a button (a thing he wears, a power at the altar) lights up in red as one does.
static func _lit(c: Control) -> void:
	for n: Control in c.find_children("*", "Control", true, false): if n.mouse_filter == Control.MOUSE_FILTER_STOP: n.mouse_filter = Control.MOUSE_FILTER_PASS      # pressed on its picture or its words it is pressed as well
	for s: Signal in [c.mouse_entered, c.focus_entered]: s.connect(func() -> void: c.self_modulate = Color(2.3, 0.62, 0.5))
	c.mouse_exited.connect(func() -> void: if not c.has_focus(): c.self_modulate = Color.WHITE)
	c.focus_exited.connect(func() -> void: c.self_modulate = Color.WHITE)

## The mouse goes from a thing to its card, to point at a spell there, and crosses others on its way: as long as it heads for the card, that one stays.
## True: it has gone on, c was only crossed.
func _passes(c: Control) -> bool:
	var side := _side
	if not is_instance_valid(side) or not side.has_meta("shown"): return false
	await get_tree().process_frame      # the engine says what the mouse is on before it says how far it went
	for i in 8:
		if not is_instance_valid(side) or side != _side or not is_instance_valid(c) or _over != c or not c.is_inside_tree(): return true      # or the page is another one by now
		if i == 7 or not _heads_for((side.get_parent() as Control).get_global_rect()): return false      # a third of a second on one thing is no crossing
		await get_tree().create_timer(0.05, true, false, true).timeout
	return false

func _heads_for(place: Rect2) -> bool:
	const LATELY := 70
	var now := Time.get_ticks_msec()
	if _trail.size() < 2 or now - (_trail[-1][0] as int) > LATELY: return false      # it rests
	var at: Vector2 = _trail[-1][1]
	var from: Vector2 = _trail[mini(_trail.find_custom(func(q: Array) -> bool: return now - (q[0] as int) <= LATELY), _trail.size() - 2)][1]
	return at.distance_to(from) > 5.0 and (at - from).normalized().dot((at.clamp(place.position, place.end) - at).normalized()) > 0.5      # within sixty degrees: a hand goes in curves

## by: only if the card is that one's. (A card that goes takes the spells named on it along, and they must not close the next one.)
func _unhover(by: Control = null) -> void:
	if by != null and is_instance_valid(_card) and _card.get_meta("of", by) != by: return
	if is_instance_valid(_card):
		_card.queue_free()
	_card = null

## Beside the item, whichever side has room, and never off the screen. A spell named in a text: beside all of that text, or above it where it is as broad as the page.
func _place(c: Control) -> void:
	if not is_instance_valid(_card) or not is_instance_valid(c):
		return
	_card.reset_size()
	var at := c.get_global_rect()
	var view := get_viewport().get_visible_rect().size
	if _card.size.y > view.y - 12.0:   # a whole set's text: a little smaller rather than cut off
		_card.scale = Vector2.ONE * ((view.y - 12.0) / _card.size.y)
	var sz := _card.size * _card.scale
	var text: Node = c.get_parent() if c.has_meta("tells") else null
	while text != null and not text is ScrollContainer and not text.has_meta("pane"): text = text.get_parent()
	var field := (text as Control).get_global_rect() if text is Control else at
	var x := field.end.x + 10.0
	var y := at.position.y - 20.0
	if x + sz.x > view.x - 6.0:
		x = field.position.x - sz.x - 10.0
	if text != null and field.size.x > 640.0:
		x = at.position.x
		y = field.position.y - sz.y - 6.0
	_card.position = Vector2(clampf(x, 6.0, maxf(view.x - sz.x - 6.0, 6.0)), clampf(y, 6.0, maxf(view.y - sz.y - 6.0, 6.0)))

func event(options: Array, on_pick: Callable, on_leave: Callable) -> void:
	var leave := func() -> void:
		close()
		on_leave.call()
	_panel("The Burning Tree", 860.0, leave, "shrine", 210.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_child(row)
	for o in options:      # each a card: a picture, what it is, and the button that takes it
		var oid: String = (o as Dictionary).id
		var words: PackedStringArray = ((o as Dictionary).label as String).split(": ")
		var v := _pane(row, Vector2(390, 196), "", Color(0.5, 0.39, 0.22))
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 10)
		var ic := TextureRect.new()
		ic.texture = WeaponArt.tree_icon("stat_power_gain") if oid == "blessing" else WeaponArt.relic_icon("r_draupnir")
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var held := socket(ic, 58.0, UiTheme.GOLD)
		held.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(held)
		var says := UiTheme.fit((words[1].left(1).to_upper() + words[1].substr(1) if words.size() > 1 else ""), UiTheme.INK, 18, Vector2(362, 46), true)
		says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(says)
		_button(words[0], func() -> void:
			close()
			on_pick.call(oid), v).custom_minimum_size = Vector2(330, 48)
	var later := _button("Leave it for now", leave)
	later.theme_type_variation = "PlateButton"

## The demon in the rift: three bets, of which he takes one or none. on_pick: with the name of the bet.
func bet(ids: Array, rs: RunState, save: Dictionary, on_pick: Callable, on_leave: Callable) -> void:
	var leave := func() -> void:
		close()
		on_leave.call()
	_panel("The Demon's Wager", 1190.0, leave, "table", 150.0)
	var much := BetsData.stake(rs.level, rs.tier)
	var poor := (save.shards as int) < much
	var says := UiTheme.fit("“Sit down. Everybody bets, down here. Most of them do not know it.”", Color(0.86, 0.72, 0.6), 17, Vector2(1140, 28), true)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(says)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_child(row)
	for id: String in ids:
		var v := _pane(row, Vector2(374, 262), "", Color(0.55, 0.3, 0.16))
		for q in [[BetsData.BETS[id].name, UiTheme.GOLD, 21, 30.0, UiTheme.display()], [BetsData.text(id), UiTheme.INK, 17, 68.0, null],
				["You stake a quarter of your life, until the rift is over: you have too few shards" if poor else "You stake %d shards" % much, Color(1.0, 0.5, 0.38), 16, 42.0, null],
				["You win %d shards%s" % [BetsData.prize(id, rs.level, rs.tier), " and a thing for your chest" if BetsData.thing(id, rs.level) else ""], Color(0.6, 0.95, 0.55), 16, 42.0, null]]:
			var l := UiTheme.fit(q[0], q[1], q[2], Vector2(346, q[3]), true, q[4])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		var b := _button("Take the bet", func() -> void:
			close()
			on_pick.call(id), v)
		b.custom_minimum_size = Vector2(300, 42)
		b.set_meta("mark", "bet " + id)
	var foot := UiTheme.fit("If you leave the rift, a bet with a clock is lost. One that waits for the guardian waits for you too.", MUTED, 15, Vector2(1140, 24), true)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(foot)
	_button("Not today", leave).theme_type_variation = "PlateButton"

## The Keeper of Wagers or the Ferryman explains. words: what he says to begin with.
func guide(save: Dictionary, npc: String, words: String, on_done: Callable) -> void:
	if guide_ui == null:
		guide_ui = GuideUi.new()
		guide_ui.s = self
	guide_ui.open(save, npc, words, on_done)

## on_done: after the last word; leave: he has heard enough, where something else comes after it.
func dialogue(who: String, lines: Array, on_done: Callable, i: int = 0, leave: Callable = Callable()) -> void:
	_panel(who, 860.0, leave if leave.is_valid() else on_done)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	_box.add_child(row)
	var face := WeaponArt._load("res://art/ui/face_%s.jpg" % who.get_slice(" ", 0).to_lower())
	if face != null:
		var fr := PanelContainer.new()
		fr.add_theme_stylebox_override("panel", UiTheme.pane_box(3.0, Color(0.55, 0.43, 0.25)))
		var ic := TextureRect.new()
		ic.texture = face
		ic.custom_minimum_size = Vector2(250, 250)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		fr.add_child(ic)
		row.add_child(fr)
	row.add_child(UiTheme.fit(lines[i] as String, UiTheme.INK, 22, Vector2(530, 250), true))
	var last := i >= lines.size() - 1
	_button("Next" if not last else ("Teach me" if leave.is_valid() else "Close"), func() -> void:
		if last:
			on_done.call()
		else:
			dialogue(who, lines, on_done, i + 1, leave))

## next: straight into the next one (level, terms, tier), or nothing.
func end_screen(victory: bool, summary: Dictionary, gained: int, on_done: Callable, save: Dictionary = {}, next: Callable = Callable()) -> void:
	var tall := PAGE.y - FOOT
	var late: bool = summary.get("late", false)
	var row := _page(("Left" if summary.get("left", false) else "Defeated") if not victory else ("Too Late" if late else "Victory"), on_done, [], [[SHARD, "%d shards" % save.shards]] if save.has("shards") else [], true)
	var lv: int = summary.level
	var left := _pane(row, Vector2(560, tall), "scene_victory" if victory else "scene_defeat")
	_down(left)
	left.add_child(UiTheme.fit(("Keystone rift, level %d: " % lv if lv > 0 else "Normal rift, %s: " % TierData.NAMES[summary.get("tier", 0)]) + (("closed" + (" in %s" % RiftData.says_time(summary.time) if lv > 0 and summary.has("time") else "")) if victory else "left on floor %d" % ((summary.floor as int) + 1)), UiTheme.GOLD, 23, Vector2(532, 32)))
	var says := "Whatever you found is yours all the same."
	if summary.get("left", false) and lv > 0: says = "Its guardian lives, and he has everything it pays. The keystone is spent."
	elif lv == 0:
		var keys: int = summary.get("keys", 0)
		if keys > 0: says = "%s yours: open a keystone rift with %s." % ["A keystone is" if keys == 1 else "%d keystones are" % keys, "it" if keys == 1 else "them"]
	elif victory and late: says = "What the guardian had is yours. But the time was up: the keystone is spent, and no new level opens."
	elif victory and lv >= RiftData.MAX_LEVEL: says = "Your keystone comes back. There is nothing deeper than this."
	elif victory and summary.get("unfair", "") != "": says = "In time, and your keystone comes back. But it does not count: %s." % summary.unfair
	elif victory: says = "In time. Your keystone comes back, and level %d stands open." % (lv + 1)
	left.add_child(UiTheme.fit(says, Color(0.9, 0.85, 0.77) if summary.get("unfair", "") == "" else Color(1.0, 0.55, 0.42), 17, Vector2(532, 26)))
	var rank: Dictionary = summary.get("rank", {})
	if not rank.is_empty():
		var at_ := RiftData.says_time(summary.time)
		left.add_child(UiTheme.fit(("Place %d on the scoreboard, in %s" % [rank.place, at_] + (". Before: %s" % RiftData.says_time(rank.was) if rank.was > 0.0 else "")) if rank.place > 0 else "Your best time at this level stays %s" % RiftData.says_time(rank.was), Color(0.55, 1.0, 0.6) if rank.place > 0 else MUTED, 17, Vector2(532, 26)))
	var found: Array = (summary.found as Array).filter(func(it: Dictionary) -> bool: return save.is_empty() or (save.items as Dictionary).has(it.get("uid", "")))      # what he has taken apart since is gone
	var v := _pane(row, Vector2(626, tall))
	v.add_child(UiTheme.head("What it brought", 18))
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override("separation", 8)
	v.add_child(facts)
	for q in [["Slain", str(summary.kills)], ["Shards", "+%d" % gained], ["Keystones", "+%d" % (summary.get("keys", 0) as int)], ["Items", str(found.size())]].filter(func(q: Array) -> bool: return lv == 0 or q[0] != "Keystones"): facts.add_child(_fact(q[0], q[1], Vector2(194 if lv > 0 else 143, 46)))
	if found.is_empty(): _nothing(v, "table", 260.0, "Nothing found", "Fill the bar and slay the guardian: that is where the best things lie.", 598.0)
	else: _kept(found, v)
	if not found.is_empty() and not save.is_empty():
		if chest_ui == null:
			chest_ui = ChestUi.new()
			chest_ui.s = self
		chest_ui.last = found.map(func(it: Dictionary) -> String: return it.uid)
	if next.is_valid() and not save.is_empty():      # what he will most likely want now, without a walk through the town
		var keys_: int = save.keystones
		var to := mini(lv + 1, Game.opened(save)) if victory and not late else lv
		var go: Array = ["Keystone rift, level %d" % to, to] if lv > 0 and keys_ > 0 else (["Keystone rift, level %d" % Game.opened(save), Game.opened(save)] if lv == 0 and victory and keys_ > 0 else ["Another normal rift" if not save.has("down") else "On in the normal rift: floor %d" % ((save.down.floor as int) + 1), 0])
		var b := _button(go[0] as String, func() -> void: next.call(go[1], summary.get("terms", []) if lv > 0 and go[1] > 0 else [], summary.get("tier", -1) if lv == 0 else -1, go[1] == 0 and save.has("down")), _foot)
		b.custom_minimum_size = Vector2(300, 46)
		b.set_meta("first", true)
	if not rank.is_empty(): _button("Scoreboard", func() -> void: ladder(save, func() -> void: end_screen(victory, summary, gained, on_done, save, next), "+" if not summary.get("with", []).is_empty() else "", {"cls": summary["class"], "level": lv}), _foot)
	_button("To the town", on_done, _foot)

## A page with nothing on it yet: a painting, and how something comes to stand there.
func _nothing(v: VBoxContainer, scene: String, high: float, title: String, says: String, wide: float) -> void:
	v.add_child(_painting(scene, high))
	for q in [[title, UiTheme.GOLD, 26, 40.0, UiTheme.display()], [says, UiTheme.INK, 18, 30.0, null]]:
		var l := UiTheme.fit(q[0], q[1], q[2], Vector2(wide, q[3]), true, q[4])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)

## What this run put into the chest: how many of each sort, and the things to look at, best first.
func _kept(found: Array, v: VBoxContainer) -> void:
	v.add_child(UiTheme.head("Now in your chest", 18))
	var many := {}
	for it in found: many[RelicsData.get_def(it.id).rarity] = int(many.get(RelicsData.get_def(it.id).rarity, 0)) + 1
	var worths := HBoxContainer.new()
	worths.add_theme_constant_override("separation", 22)
	v.add_child(worths)
	for r in RelicsData.RARITY_NAME.keys().filter(func(q: String) -> bool: return many.has(q)):
		var l := _line("%d %s" % [many[r], (RelicsData.RARITY_NAME[r] as String).to_lower()], RelicsData.RARITY_COLOR[r], 17)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		worths.add_child(l)
	var best := found.duplicate()
	best.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return ItemData.rank_of(a) > ItemData.rank_of(b))
	var grid := GridContainer.new()
	grid.columns = 9
	for g in ["h_separation", "v_separation"]: grid.add_theme_constant_override(g, 5)
	v.add_child(grid)
	for it in best.slice(0, 45):
		var b := _item_tile(it, "", false, 62.0)
		_hover(b, it)
		grid.add_child(b)

## The chest and the wardrobe in the lobby; in a rift what he wears and what he has with him.
## foot: [words, what it does] for more buttons below (the pause menu).
func sheet(save: Dictionary, p: Player, on_done: Callable, run: RunController = null, foot: Array = [], at: String = "") -> void:
	if chest_ui == null:
		chest_ui = ChestUi.new()
		chest_ui.s = self
	chest_ui.open(save, p, on_done, run, at, foot)

## The page where things are taken apart, from somewhere else than the chest. altar: the way back to its powers.
func dismantle(save: Dictionary, on_done: Callable, altar: Callable = Callable()) -> void:
	if chest_ui == null:
		chest_ui = ChestUi.new()
		chest_ui.s = self
	chest_ui.open(save, null, on_done, null, "break", [], altar)

## The Altar of Powers: to the left the three that go with him, to the right every legendary power of his class, each to be unlocked for good with shards;
## below them what the one pointed at does. A place is pressed, then the power that goes there; one that lies there is put back by another press. The things themselves stay at the altar: he neither wears nor carries them.
var _powers: Dictionary = {"sort": "", "text": ""}
var _laying: Array = []      ## [class, place]: the one he has pressed; what he presses to the right goes there
func cube(save: Dictionary, on_done: Callable, said: String = "") -> void:
	var cls: String = save["class"]
	if not open or not _laying.is_empty() and _laying[0] != cls: _laying = []
	var at: String = _laying[1] if not _laying.is_empty() else ""
	ClassData.fuel = ClassData.fuel_of(cls)
	var again := func(what: String = "") -> void: cube(save, on_done, what)
	var tabs := _altar_tabs(save, on_done, "powers")
	var row := _page("The Altar of Powers", on_done, tabs, [[SHARD, "%d shards" % save.shards]])
	owned = Chest.ids(save)
	var shown := func(id: String) -> bool:
		var told: String = ("%s %s" % [RelicsData.get_def(id).name, " ".join(LegendData.item_text(id))]).to_lower()
		return (_powers.sort == "" or Cube.sort_of(id) == _powers.sort) and Array((_powers.text as String).to_lower().split(" ", false)).all(func(w: String) -> bool: return told.contains(w))
	var left := _pane(row, Vector2(392, PAGE.y), "powers")
	left.add_child(_faces(save, again, 364.0))
	_down(left)
	left.add_child(UiTheme.head("With the %s" % ClassData.get_def(cls).name))
	for place in Cube.PLACES:
		var id: String = Cube.on(save, cls).get(place, "")
		var plate := Panel.new()
		plate.set_meta("place", place)
		plate.set_meta("does", "Choose a power for it")
		if id != "": plate.set_meta("also", "Put it back")
		plate.focus_mode = Control.FOCUS_ALL
		plate.gui_input.connect(func(e: InputEvent) -> void:
			if id != "" and e.is_action_pressed("ui_other"):
				plate.accept_event()
				Cube.choose(save, cls, id)
				SaveService.save_data(save)
				again.call("%s is put back." % RelicsData.get_def(id).name)
			elif e.is_action_pressed("ui_accept") or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				plate.accept_event()
				_laying = [] if at == place and not _steers() else [cls, place]
				var next: Array = Cube.all_for(cls).filter(shown)      # on to the powers: the one that lies here, or the first
				if not next.is_empty(): _land = ["item %s " % (id if next.has(id) else next[0]), Vector2.ZERO]
				again.call())
		plate.custom_minimum_size = Vector2(364, 100)
		var face := UiTheme.pane_box(0.0, UiTheme.GOLD if at == place else Color(0.85, 0.55, 0.22) if id != "" else Color(0.3, 0.24, 0.16))
		if id == "" and at != place: face.corner = 0.0
		if at == place:
			face.corner = 30.0
			face.top = Color(0.46, 0.31, 0.11)
		face.top.a = 0.86
		face.low.a = 0.9
		plate.add_theme_stylebox_override("panel", face)
		left.add_child(plate)
		var box := power_box(place, id, 78.0)
		box.position = Vector2(11, 11)
		box.size = Vector2(78, 78)
		box.focus_mode = Control.FOCUS_NONE
		plate.focus_entered.connect(box.focus_entered.emit)      # its card, for the pad
		plate.focus_exited.connect(box.focus_exited.emit)
		plate.add_child(box)
		for q in [[RelicsData.get_def(id).name if id != "" else "Empty", RelicsData.RARITY_COLOR.legendary if id != "" else MUTED, 17, Rect2(100, 6, 196, 24)], [Cube.SORTS[Cube.sort_of(id)][0] if id != "" else "", UiTheme.GOLD, 14, Rect2(296, 7, 58, 22)],
				[". ".join(LegendData.of_item(id).map(func(p: Dictionary) -> String: return LegendData.brief(LegendData.marked(p)))) if id != "" else ("Now press a power on the right: it goes here." if at == place else "Press here, then any power on the right: of a weapon, of armour or of a jewel."), Color(0.85, 0.8, 0.73) if id != "" else MUTED, 15, Rect2(100, 31, 256, 66)]]:
			var l: Control = _fit_words(q[0], q[1], q[2], (q[3] as Rect2).size) if q[2] == 15 else UiTheme.fit(q[0], q[1], q[2], (q[3] as Rect2).size)
			l.position = (q[3] as Rect2).position
			if q[2] == 14: (l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			plate.add_child(l)
		_lit(plate)
	left.add_child(UiTheme.fit("Only their power goes with you, for the whole run. They themselves stay here: not worn, not in your bag.", Color(0.88, 0.8, 0.66), 14, Vector2(364, 38)))
	var right := _pane(row, Vector2(794, PAGE.y))
	var all := Cube.all_for(cls)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	right.add_child(bar)
	for q in [["All", ""]] + Cube.SORTS.keys().map(func(k: String) -> Array: return [Cube.SORTS[k][0], k]):
		var b := _small(q[0], true, func() -> void:
			_powers.sort = q[1]
			again.call())
		b.theme_type_variation = "ChipButton"
		b.toggle_mode = true
		b.button_pressed = _powers.sort == q[1]
		b.custom_minimum_size = Vector2(74, 32)
		b.set_meta("only", q[1])
		bar.add_child(b)
	var find := LineEdit.new()
	find.placeholder_text = "Search: a name or what it does"
	find.text = _powers.text
	find.clear_button_enabled = true
	find.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	find.focus_mode = Control.FOCUS_ALL if not InputSetup.pad else Control.FOCUS_NONE
	bar.add_child(find)
	var many := _line("%d of %d unlocked" % [all.filter(func(id: String) -> bool: return Cube.has(save, id)).size(), all.size()], MUTED, 15)
	many.autowrap_mode = TextServer.AUTOWRAP_OFF
	many.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(many)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(766, 6 * 48 - 6)      # six rows hold every power of a class (96)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	right.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 16
	for g in ["h_separation", "v_separation"]: grid.add_theme_constant_override(g, 6)
	scroll.add_child(grid)
	var says := _reading(right, Vector2(766, 244))
	says.add_child(UiTheme.fit(said if said != "" else ("%s Press the power that shall lie there%s." % [["The first place.", "The second place.", "The third place."][int(at) - 1], " instead of %s" % RelicsData.get_def(Cube.on(save, cls)[at]).name if Cube.on(save, cls).has(at) else ""]) if at != "" else "Press one of the three places on the left, then the power that shall lie there; press a power that is on to put it back. Each costs %d shards, once and for good. Legendaries only: what a set does is won by wearing it." % Cube.COST, UiTheme.GOLD if said != "" else MUTED, 17, Vector2(740, 80), true))
	for id in all:
		var mine := Cube.has(save, id)
		var chosen: bool = Cube.on(save, cls).values().has(id)
		var b := _item_tile(ItemData.of(0, id), "On" if chosen else ("" if mine else "%d" % Cube.COST), chosen, 42.0)
		b.set_meta("power", id)
		b.set_meta("does", "Unlock it: %d shards" % Cube.COST if not mine else ("Put it back" if chosen and (at == "" or Cube.on(save, cls).get(at, "") == id) else "Take it along" if at == "" else "Lay it there"))
		if not mine:
			for st in ["icon_normal_color", "icon_hover_color", "icon_focus_color"]: b.add_theme_color_override(st, Color(0.34, 0.32, 0.34) if st == "icon_normal_color" else Color(0.62, 0.59, 0.59))
			b.add_theme_stylebox_override("normal", UiTheme.slot_box(4.0, Color(0.3, 0.24, 0.17)))
		_card_on(b, func() -> void: _card.add_child(_power_card(id, 0 if not mine else (2 if chosen else 1), save.shards as int)))
		b.pressed.connect(func() -> void:
			var name: String = RelicsData.get_def(id).name
			var now := "%s is chosen." % name
			var old: String = Cube.on(save, cls).get(at, "")
			if not mine:
				if not Cube.unlock(save, cls, id, at): return again.call("%d shards are needed for %s." % [Cube.COST, name])
				now = "%s is unlocked for good.%s" % [name, "" if Cube.on(save, cls).values().has(id) else " All three places are taken: press the one that shall change, then this power."]
			elif not Cube.choose(save, cls, id, at): return again.call("All three places are taken. Press the one on the left that shall change, then the power.")
			elif not Cube.on(save, cls).values().has(id): now = "%s is put back." % name
			elif old != "": now = "%s lies there now, instead of %s." % [name, RelicsData.get_def(old).name]
			if at != "": _land = ["place %s " % at, Vector2.ZERO]      # back to the place, for the next one
			SaveService.save_data(save)
			again.call(now))
		grid.add_child(b)
	var narrow := func(x: String) -> void:
		_powers.text = x
		for b in grid.get_children(): b.visible = shown.call(b.get_meta("power"))
	find.text_changed.connect(narrow)
	narrow.call(_powers.text)
	for b in grid.get_children(): if b.visible: return b.set_meta("first", true)

## The altar's three pages. Y on a gamepad goes from one to the next.
func _altar_tabs(save: Dictionary, on_done: Callable, at: String) -> Array:
	var go := func(which: String) -> void:
		if which == "melt": transmute(save, on_done)
		else: cube(save, on_done)
	return [["powers", "The Powers", at == "powers", go.bind("powers")], ["melt", "Transmute", at == "melt", go.bind("melt")], ["break", "Dismantle", false, func() -> void: dismantle(save, on_done, go)]]

## The altar as a cube: to the left what it can do and what lies in it, to the right his things, dark what it does not take. uid: what lies in it; came_out: it is what
## came out this moment. The first press on the button asks, the second does it, and it is on disk before he sees it.
var _recipe: String = "reforge"
var _sure_of: String = ""      ## what a second press does: on the altar, at the gate
func transmute(save: Dictionary, on_done: Callable, uid: String = "", came_out: bool = false) -> void:
	var cls: String = save["class"]
	ClassData.fuel = ClassData.fuel_of(cls)
	owned = Chest.ids(save)
	var held := Chest.kept(save)
	var it := Chest.get_item(save, uid)
	var tabs := _altar_tabs(save, on_done, "melt")
	var row := _page("The Altar of Powers", on_done, tabs, [[SHARD, "%d shards" % save.shards]])
	var v := _pane(row, WORK, "powers")
	for k: String in Cube.RECIPES:
		var r: Dictionary = Cube.RECIPES[k]
		var b := Button.new()
		b.set_meta("recipe", k)
		b.custom_minimum_size = Vector2(518, 80)
		_tile(b, Color(0.95, 0.74, 0.36) if k == _recipe else Color(0.42, 0.33, 0.2), k == _recipe)
		for q in [[r.name, UiTheme.GOLD if k == _recipe else UiTheme.INK, 18, Rect2(14, 5, 490, 25)], [r.say, Color(0.86, 0.81, 0.74), 14, Rect2(14, 31, 490, 44)]]:
			var l := UiTheme.fit(q[0], q[1], q[2], (q[3] as Rect2).size)
			l.position = (q[3] as Rect2).position
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(l)
		b.pressed.connect(func() -> void:
			_recipe = k
			_sure_of = ""
			transmute(save, on_done, uid if not it.is_empty() and Cube.takes(k, it, held) else ""))
		v.add_child(b)
	v.add_child(UiTheme.head("Out of the altar came" if came_out else "On the altar", 17))
	var field := Panel.new()
	field.custom_minimum_size = Vector2(518, 216)
	var face := UiTheme.pane_box(0.0, Color(0.95, 0.66, 0.26) if came_out else Color(0.3, 0.24, 0.16))
	face.top.a = 0.86
	face.low.a = 0.92
	field.add_theme_stylebox_override("panel", face)
	v.add_child(field)
	var next: Control = null
	if it.is_empty():
		var hint := UiTheme.fit("Press %s on the right: it goes onto the altar.%s" % [Cube.RECIPES[_recipe].takes, "" if _recipe == "reforge" else "\nWhat is worn, or part of a build, is safe: it stays dark."], MUTED, 17, Vector2(478, 190), true)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.position = Vector2(20, 13)
		field.add_child(hint)
	else:
		if came_out:
			var shine := TextureRect.new()
			shine.texture = WeaponArt.glow()
			shine.modulate = Color(ItemData.color(it), 0.55)
			shine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			shine.position = Vector2(-28, -28)
			shine.size = Vector2(210, 210)
			shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
			field.add_child(shine)
		var stone := _item_tile(it, "", true, 122.0)
		stone.position = Vector2(16, 16)
		stone.set_deferred("size", Vector2(122, 122))
		stone.set_meta("laid", uid)
		_hover(stone, it, null, Chest.state(save, cls).seen())
		field.add_child(stone)
		if came_out: next = stone
		var told := VBoxContainer.new()
		told.position = Vector2(154, 10)
		told.size = Vector2(350, 200)
		told.add_theme_constant_override("separation", 1)
		field.add_child(told)
		told.add_child(UiTheme.fit(ItemData.title(it), ItemData.color(it).lerp(Color.WHITE, 0.15), 18, Vector2(350, 26)))
		told.add_child(UiTheme.fit("%s      Luck %d%%" % [ItemData.sort_of(it), ItemData.luck_of(it)], MUTED if ItemData.rank_of(it) == 0 else ItemData.RANK_COLOR[ItemData.rank_of(it)], 14, Vector2(350, 20)))
		var lines: Array = ItemData.describe_own(it) + ItemData.describe(it)
		for ln in lines: told.add_child(UiTheme.fit("•  " + (ln[0] as String).get_slice("   [", 0), STAT_BLUE if int(ln[1]) < 0 else roll_color(ln[1] as int, ln[2] as bool), 14, Vector2(350, minf(19.0, 148.0 / lines.size()))))
	var cost := Cube.price(_recipe, WagerData.blind_level(save)) if not it.is_empty() else 0
	var may := not it.is_empty() and Cube.takes(_recipe, it, held) and (save.shards as int) >= cost
	var sure := may and _sure_of == uid + _recipe
	var go := _take(v, "Press on something first" if it.is_empty() else (("Sure? Every stat is thrown anew" if _recipe == "reforge" else "Sure? This one is gone for good") if sure else "%s: %d shards" % [Cube.RECIPES[_recipe].name, cost]), func() -> void:
		if _sure_of != uid + _recipe:
			_sure_of = uid + _recipe
			return transmute(save, on_done, uid)
		_sure_of = ""
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var out := Cube.transmute(save, _recipe, uid, cls, rng)
		SaveService.save_data(save)
		transmute(save, on_done, out, true))
	go.disabled = not may
	go.set_meta("melt", true)
	go.custom_minimum_size = Vector2(518, 46)
	if sure: go.add_theme_color_override("font_color", Color(1.0, 0.75, 0.4))
	if next == null and may: next = go
	_bag(row, save, uid, func(q: Dictionary) -> bool: return Cube.takes(_recipe, q, held), func(u: String) -> void:
		_sure_of = ""
		transmute(save, on_done, u), func() -> void: transmute(save, on_done))
	if next != null and InputSetup.pad: next.grab_focus.call_deferred()

## A place on a page for what is pointed at (_side): it stays where it is and scrolls if it must.
func _reading(v: Node, field: Vector2) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = field
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_side = VBoxContainer.new()
	_side.set_meta("field", field - Vector2(10, 0))      # beside the bar that scrolls it
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 6)
	scroll.add_child(_side)
	return _side

## What a power is: no stats, only what it does, all of it. state: 0 locked, 1 unlocked, 2 chosen, 3 with him in this run. A press does the rest.
## In a broad place the spells it is about stand beside it, else under it; without a place for cards it has a frame of its own.
func _power_card(id: String, state: int, shards: int = 0) -> Control:
	var gold: Color = RelicsData.RARITY_COLOR.legendary
	var kept := is_instance_valid(_side)
	var field: Vector2 = _side.get_meta("field") if kept else Vector2(430, 560)
	var spells: VBoxContainer = null
	if field.x > 640.0 and not _named(LegendData.of_item(id).map(LegendData.marked)).is_empty():
		spells = VBoxContainer.new()
		spells.custom_minimum_size.x = 420.0 if not _lent(id).is_empty() else 350.0
		spells.add_theme_constant_override("separation", 3)
	var wide := field.x - (spells.custom_minimum_size.x + 18.0 if spells != null else 0.0)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	var ic := TextureRect.new()
	ic.texture = WeaponArt.relic_icon(id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	h.add_child(socket(ic, 78.0, gold))
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = wide - 92.0
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)
	var nl := UiTheme.fit(RelicsData.get_def(id).name as String, gold, 18, Vector2(v.custom_minimum_size.x, 25), false, UiTheme.display())
	v.add_child(nl)
	v.add_child(_line("Power of a %s%s" % [ItemData.sort_of(ItemData.of(0, id)), "" if RelicsData.class_of(id) == "" else "  (%s)" % ClassData.get_def(RelicsData.class_of(id)).name], MUTED, 14))
	var now := _line("From the altar: its effect only. It is not worn and not in your bag." if state == 3 else ("Chosen. Press to put it back." if state == 2 else ("Unlocked. Press to choose it." if state == 1 else ("Press to unlock it for %d shards." % Cube.COST if shards >= Cube.COST else "Locked: %d shards, and you have %d." % [Cube.COST, shards]))),
		Color(0.6, 0.9, 0.6) if state > 0 or shards >= Cube.COST else Color(1.0, 0.5, 0.4), 14)
	v.add_child(now)
	if field.x > 640.0 and spells == null:      # nothing beside it: all of it to the right of its picture
		_power_says(v, id, 16, wide - 92.0, field.y - 70.0)
		return h
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 3)
	all.add_child(h)
	_power_says(all, id, 16 if spells != null else 15, wide, field.y - 82.0, 0.0, spells)
	if spells != null:
		var two := HBoxContainer.new()
		two.add_theme_constant_override("separation", 18)
		two.add_child(all)
		two.add_child(spells)
		return two
	if kept: return all
	var pc := _card_box(gold)
	pc.custom_minimum_size.x = field.x + 26.0
	pc.get_child(0).add_child(all)
	return pc

## A place of the altar, and the power that lies in it, "" for none: a round stone, so that nobody takes it for something worn. cls: whose it is.
func power_box(place: String, id: String, side: float, cls: String = "") -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(side, side)
	c.set_meta("altar", [place, id])
	var tex := WeaponArt.relic_icon(id if id != "" else {"1": "w_sword_durendal", "2": "t_beowulf", "3": "r_tyr"}[place])
	c.draw.connect(func() -> void:
		var m := c.size * 0.5
		var r := minf(m.x, m.y) - 1.0
		var hue: Color = RelicsData.RARITY_COLOR.legendary if id != "" else Color(0.36, 0.29, 0.2)
		var round_ := func(k: float) -> PackedVector2Array: return PackedVector2Array(range(40).map(func(i: int) -> Vector2: return m + Vector2.from_angle(TAU * i / 40.0) * r * k))
		if id != "": c.draw_texture_rect(WeaponArt.glow(), Rect2(m - Vector2.ONE * r * 1.45, Vector2.ONE * r * 2.9), false, Color(1.0, 0.55, 0.15, 0.4))
		c.draw_colored_polygon(round_.call(1.0), Color(0.02, 0.015, 0.015))
		c.draw_colored_polygon(round_.call(0.95), hue.darkened(0.25))
		c.draw_colored_polygon(round_.call(0.86), Color(0.03, 0.022, 0.022))
		var at: PackedVector2Array = round_.call(0.82)
		c.draw_polygon(at, PackedColorArray([Color.WHITE if id != "" else Color(0.42, 0.38, 0.36, 0.6)]), PackedVector2Array(Array(at).map(func(p: Vector2) -> Vector2: return (p - m) / (r * 0.82) * 0.5 + Vector2(0.5, 0.5))), tex))
	if id != "":
		c.focus_mode = Control.FOCUS_ALL
		_card_on(c, func() -> void:
			_his = cls
			_card.add_child(_power_card(id, 3))
			_his = "")
	return c

## The five, small: a press and it is that one's turn. then: what is shown anew. wide: how much room they have together.
func _faces(save: Dictionary, then: Callable, wide: float = 272.0) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for c in ClassData.ORDER:
		var b := Button.new()
		b.set_meta("class", c)
		b.custom_minimum_size = Vector2((wide - 24.0) / 5.0, 46)
		b.clip_contents = true
		_tile(b, ClassData.get_def(c).color as Color if c == save["class"] else Color(0.4, 0.33, 0.24), c == save["class"])
		var pic := TextureRect.new()
		pic.texture = WeaponArt.face(c)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
		pic.modulate = Color.WHITE if c == save["class"] else Color(0.55, 0.52, 0.52)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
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
	var three := RunState.numbers(p.mods)
	for i in 3:
		g.add_child(UiTheme.fit(["Damage", "Toughness", "Healing"][i], UiTheme.GOLD, 17, Vector2(130, 24), true))
		g.add_child(UiTheme.fit([Fx.short((three[0] as float) * w.second() / (1.0 + p.mods.total("damage")) / (1.0 + p.mods.total("might")) / (1.0 + p.mods.total("attack_speed") * 0.5)), Fx.short((three[1] as float) * p.health.max_health / (1.0 + p.mods.total("max_health"))),
			"%.0f%%" % ((three[2] as float) * 100.0)][i], Color(1.0, 0.95, 0.85), 19, Vector2(90, 24), true))
	for pair in ([["Damage a second", "%.0f" % (hit * avg * rate * (1.0 + crit))], ["Life", "%.0f" % p.health.max_health], ["Damage taken", "-%.0f%%" % ((1.0 - p.mods.through()) * 100.0)],
			["Critical chance", "%.0f%%" % (crit * 100.0)], ["Spell damage", "+%.0f%%" % (p.mods.total("skill_dmg") * 100.0)], ["Attacks a second", "%.2f" % rate], ["Damage a hit", "%.0f" % hit], ["%s gained" % ClassData.fuel.name, "+%.0f%%" % (p.mods.total("power_gain") * 100.0)],
			["Life stolen", "%.1f%%" % (p.mods.total("lifesteal") * 100.0)], ["Move speed", "%.0f" % (p.stats.move_speed * (1.0 + p.mods.total("move_speed")))]] as Array).slice(0, most):
		var a := _line(pair[0] as String, MUTED, 15)
		a.custom_minimum_size = Vector2(130, 0)
		g.add_child(a)
		var b := _line(pair[1] as String, UiTheme.INK, 16)
		b.custom_minimum_size = Vector2(90, 0)
		g.add_child(b)
	return g
