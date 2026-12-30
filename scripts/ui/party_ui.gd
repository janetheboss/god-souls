class_name PartyUi
extends RefCounted
## Playing together, in pages: who is in the party and whom he can invite; what another wears and can do; the table for a trade. Screens (s) lends it its page,
## tiles and cards. (Esc, then Party.)

var s: Screens
var g: Game
var _of: int = 0                 ## whose row is open: look at him, trade
var _at: String = ""             ## which page is on the screen
var _page_no: int = 0
var _find: String = ""
var said: String = ""

func _init(game: Game) -> void:
	g = game
	s = game.screens
	g.party.changed.connect(_again)
	g.party.told.connect(func(words: String) -> void:
		said = words
		_again())
	g.trade.changed.connect(_again)
	g.trade.over.connect(func(done: bool) -> void:
		said = "The trade is done." if done else "The trade is off."
		g.tell(said)
		if _at == "trade" and s.open: party())

## Something has changed while the page is open.
func _again() -> void:
	if not s.open or s._title != TITLE.get(_at, "-"): return
	match _at:
		"party": party()
		"trade": trade()
const TITLE: Dictionary = {"party": "Party", "trade": "Trade", "look": "Hero"}

func _close() -> void:
	_at = ""
	s.close()

func party() -> void:
	_at = "party"
	var why := g.party.steam() if g.party.link == null or g.party.link is SteamLink else ""
	var row := s._page(TITLE.party, _close, [], [], true)
	var tall := Screens.PAGE.y - Screens.FOOT
	var left := s._pane(row, Vector2(586, tall))
	left.add_child(UiTheme.head("Together", 19))
	var ids: Array = [g.party.me()] + g.party.ids()
	for id in ids: _row(left, id)
	if ids.size() == 1: left.add_child(UiTheme.fit("Nobody plays with you yet. Invite a friend on the right: up to four can go into one rift, each with his own hero, his own drops, his own chest.", UiTheme.INK, 16, Vector2(558, 66)))
	s._down(left)
	for id in g.trade.asked:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		left.add_child(h)
		h.add_child(UiTheme.fit("%s wants to trade" % g.party.name_of(id), UiTheme.GOLD, 17, Vector2(330, 34), true))
		var yes := s._small("Trade", true, g.trade.answer.bind(id, true))
		yes.custom_minimum_size = Vector2(110, 34)
		h.add_child(yes)
		var no := s._small("Not now", true, g.trade.answer.bind(id, false))
		no.custom_minimum_size = Vector2(110, 34)
		h.add_child(no)
	left.add_child(UiTheme.fit(said, Color(1.0, 0.86, 0.6), 16, Vector2(558, 44)))
	var right := s._pane(row, Vector2(600, tall))
	if not g.party.invites.is_empty(): right.add_child(UiTheme.head("You are invited", 19))
	for i in g.party.invites.slice(0, 3):
		var h := HBoxContainer.new()
		right.add_child(h)
		h.add_child(UiTheme.fit(i.name as String, UiTheme.INK, 18, Vector2(430, 36), true))
		var b := s._small("Join", g.hub != null, func() -> void: g.party.join(i.lobby as int))
		b.custom_minimum_size = Vector2(130, 36)
		b.set_meta("first", true)
		h.add_child(b)
	right.add_child(UiTheme.head("Friends on Steam", 19))
	if why != "":
		right.add_child(UiTheme.fit(why, Color(1.0, 0.7, 0.5), 18, Vector2(572, 60)))
		var b := s._small("Try again", true, party)
		b.custom_minimum_size = Vector2(160, 38)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		right.add_child(b)
	elif g.hub == null: right.add_child(UiTheme.fit("Friends can be invited in the town only.", Screens.MUTED, 17, Vector2(572, 40)))
	else:
		var full := ids.size() >= Party.MOST or g.shared.open()
		right.add_child(UiTheme.fit("Both of you need the same version of the game: yours is %s." % Party.version(), Screens.MUTED, 14, Vector2(572, 20)))
		var them := SteamLink.friends()
		if them.is_empty(): right.add_child(UiTheme.fit("None of your friends is online now.", UiTheme.INK, 17, Vector2(572, 40)))
		var roll := ScrollContainer.new()
		roll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		right.add_child(roll)
		s._reads = roll
		var list := VBoxContainer.new()
		roll.add_child(list)
		for f in them:
			var h := HBoxContainer.new()
			list.add_child(h)
			h.add_child(UiTheme.fit(f.name as String, UiTheme.INK, 17, Vector2(280, 34), true))
			h.add_child(UiTheme.fit("plays this game" if f.here else "online", Color(0.6, 1.0, 0.6) if f.here else Screens.MUTED, 14, Vector2(140, 34), true))
			var in_it := g.party.them.has(f.id)
			var b := s._small("Here" if in_it else "Invite", not in_it and not full, g.party.invite.bind(f.id))
			b.custom_minimum_size = Vector2(120, 34)
			b.set_meta("point", "friend %d" % f.id)
			h.add_child(b)
	if g.party.link != null: s._button("Leave the party", func() -> void:
		g.party.leave()
		party(), s._foot).custom_minimum_size = Vector2(260, 46)
	s._button("Back to the game", _close, s._foot).custom_minimum_size = Vector2(260, 46)

## One of the party: his picture, his name, who he plays. Right click (or a press): what one can do with him.
func _row(v: VBoxContainer, id: int) -> void:
	var self_ := id == g.party.me()
	var cls: String = g.save["class"] if self_ else g.party.them[id].card["class"]
	var b := Button.new()
	b.theme_type_variation = "PlateButton"
	b.custom_minimum_size = Vector2(558, 72)
	b.set_meta("point", "player %d" % id)
	b.set_meta("also", "Look, trade")
	var pic := TextureRect.new()
	pic.texture = WeaponArt.face(cls)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.position = Vector2(5, 5)
	pic.size = Vector2(62, 62)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var where := "you" if self_ else ("in the rift" if g.party.them[id]["in"] else "in the town")
	for q in [[g.party.name_of(id), UiTheme.INK, 20, Vector2(82, 10), Vector2(300, 28)], ["%s, %s" % [ClassData.get_def(cls).name, where], ClassData.get_def(cls).color, 15, Vector2(82, 40), Vector2(300, 22)], ["owns the party" if g.party.together() and id == g.party.owner_id() else "", UiTheme.GOLD, 14, Vector2(400, 14), Vector2(146, 20)]]:
		var l := UiTheme.fit(q[0], q[1], q[2], q[4])
		l.position = q[3]
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
	v.add_child(b)
	var turn := func() -> void:
		_of = id if _of != id else 0
		party()
	b.pressed.connect(turn)
	b.gui_input.connect(func(e: InputEvent) -> void: if e.is_action_pressed("ui_other"): turn.call())
	if _of != id or self_ and not g.party.together(): return
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	for q in [["Armour and spells", true, look.bind(id)], ["Trade", not self_ and g.hub != null and not g.trade.on, func() -> void: g.trade.ask(id)]]:
		var c := s._small(q[0], q[1], q[2])
		c.custom_minimum_size = Vector2(200, 36)
		h.add_child(c)

## What another wears, what he can do, what the altar gives him.
func look(id: int) -> void:
	_at = "look"
	var card: Dictionary = g.save if id == g.party.me() else g.party.them.get(id, {}).get("card", {})
	if card.is_empty(): return party()
	var cls: String = card["class"]
	var rs := Chest.state(card, cls)
	var fuel := ClassData.fuel
	ClassData.fuel = ClassData.fuel_of(cls)
	var row := s._page(TITLE.look, party)
	var tall := Screens.PAGE.y
	var a := s._pane(row, Vector2(330, tall), "doll")
	a.add_child(UiTheme.fit("%s, %s" % [g.party.name_of(id), ClassData.get_def(cls).name], (ClassData.get_def(cls).color as Color).lerp(Color.WHITE, 0.2), 20, Vector2(302, 28)))
	var grid := GridContainer.new()
	grid.columns = 3
	for k in ["h_separation", "v_separation"]: grid.add_theme_constant_override(k, 8)
	a.add_child(grid)
	for sl in Screens.DOLL:
		var box := s._slot_box(rs, sl)
		box.custom_minimum_size = Vector2(94, 88)
		grid.add_child(box)
	var sets := RelicsData.counts(rs.seen())
	for sid in sets: if sets[sid] > 1: a.add_child(UiTheme.fit("%s  %d/%d" % [RelicsData.SETS[sid].name, sets[sid], RelicsData.set_size(sid)], RelicsData.RARITY_COLOR.set, 15, Vector2(302, 21)))
	var b := s._pane(row, Vector2(500, tall))
	b.add_child(UiTheme.head("Spells", 18))
	var tree := GemData.of(card, cls)
	for q in (tree.bar as Array) + [SkillsData.DASH[cls]]:
		var sp := SkillsData.spell(cls, q as String)
		if not sp.is_empty():
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 12)
			b.add_child(h)
			var ic := TextureRect.new()
			ic.texture = WeaponArt.skill_icon(q as String)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			h.add_child(Screens.socket(ic, 74.0, sp.col as Color))
			var words := VBoxContainer.new()
			h.add_child(words)
			words.add_child(UiTheme.fit(sp.name as String, UiTheme.GOLD, 19, Vector2(372, 26)))
			var k := SkillsData.rune_of(q as String, tree)
			words.add_child(UiTheme.fit("Enhancement: %s" % sp.runes[k].name if k >= 0 else "No enhancement", UiTheme.INK, 16, Vector2(372, 24)))
			h.mouse_filter = Control.MOUSE_FILTER_STOP
			s._card_on(h, func() -> void: s._card.add_child(s._spell_card(q as String)))
	b.add_child(UiTheme.head("From the altar", 18))
	var powers := HBoxContainer.new()
	powers.add_theme_constant_override("separation", 10)
	b.add_child(powers)
	for p in rs.cube:
		var t := s._item_tile(ItemData.of(0, p as String), "", false, 70.0)
		s._hover(t, ItemData.of(0, p as String))
		powers.add_child(t)
	if rs.cube.is_empty(): b.add_child(UiTheme.fit("Nothing.", Screens.MUTED, 16, Vector2(472, 24)))
	b.add_child(UiTheme.fit("Paragon %d. Highest keystone rift closed: %d." % [ParagonData.level(card), int(card.get("rift_best", 0))], Screens.MUTED, 16, Vector2(472, 24)))
	s._reading(row, Vector2(342, tall))
	ClassData.fuel = fuel

## The table: what he gives, what he gets, and his chest.
func trade() -> void:
	_at = "trade"
	var t := g.trade
	var row := s._page(TITLE.trade, t.leave, [], [], true)
	var tall := Screens.PAGE.y - Screens.FOOT
	for side in 2:
		var v := s._pane(row, Vector2(290, tall), "", Color(0.45, 0.85, 0.5) if (t.agreed if side == 0 else t.they_agree) else Color(0.34, 0.26, 0.16))
		v.add_child(UiTheme.head("You give" if side == 0 else "%s gives" % g.party.name_of(t.with), 18))
		var grid := GridContainer.new()
		grid.columns = 4
		for k in ["h_separation", "v_separation"]: grid.add_theme_constant_override(k, 5)
		v.add_child(grid)
		for q in (t.mine if side == 0 else t.theirs):
			var it: Dictionary = g.save.items[q] if side == 0 else q
			var b := s._item_tile(it, "", false, 60.0)
			s._hover(b, it)
			if side == 0:
				b.set_meta("does", "Take it back")
				b.pressed.connect(t.lay.bind(q))
			grid.add_child(b)
		s._down(v)
		v.add_child(UiTheme.fit("Agreed" if (t.agreed if side == 0 else t.they_agree) else "Not agreed yet", Color(0.55, 1.0, 0.6) if (t.agreed if side == 0 else t.they_agree) else Screens.MUTED, 18, Vector2(262, 30)))
	var v := s._pane(row, Vector2(592, tall))
	v.add_child(UiTheme.head("Your chest: press what you offer", 18))
	var held := Chest.kept(g.save)
	var find := LineEdit.new()
	find.placeholder_text = "A name, a stat, a set"
	find.text = _find
	find.focus_mode = Control.FOCUS_ALL if not InputSetup.pad else Control.FOCUS_NONE
	find.custom_minimum_size = Vector2(560, 0)
	find.text_submitted.connect(func(words: String) -> void:
		_find = words
		_page_no = 0
		trade())
	v.add_child(find)
	var all := Chest.find(g.save, {"text": _find, "sort": 1}).filter(func(u: String) -> bool: return not held.has(u) and not t.mine.has(u))
	const LOT := 45
	var pages := maxi(ceili(all.size() / float(LOT)), 1)
	_page_no = clampi(_page_no, 0, pages - 1)
	var shelf := GridContainer.new()
	shelf.columns = 9
	shelf.custom_minimum_size = Vector2(560, 320)
	for k in ["h_separation", "v_separation"]: shelf.add_theme_constant_override(k, 5)
	v.add_child(shelf)
	for u in all.slice(_page_no * LOT, (_page_no + 1) * LOT):
		var b := s._item_tile(g.save.items[u], "", false, 57.0)
		s._hover(b, g.save.items[u])
		b.set_meta("does", "Offer it")
		b.pressed.connect(t.lay.bind(u))
		shelf.add_child(b)
	var turn := func(by: int) -> void:
		if _page_no + by < 0 or _page_no + by >= pages: return
		_page_no += by
		trade()
	s._turn = turn
	v.add_child(s._leaves(_page_no, pages, all.size(), turn))
	v.add_child(UiTheme.fit("What you wear, and what belongs to a build, stays with you.", Screens.MUTED, 14, Vector2(560, 20)))
	var ok := s._button("Agree" if not t.agreed else "Not yet after all", func() -> void: t.agree(not t.agreed), s._foot)
	ok.custom_minimum_size = Vector2(260, 46)
	ok.disabled = t.mine.is_empty() and t.theirs.is_empty()
	s._button("Leave the trade", t.leave, s._foot).custom_minimum_size = Vector2(260, 46)
