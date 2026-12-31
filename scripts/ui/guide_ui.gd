class_name GuideUi
extends RefCounted
## What the two in the town explain. The Keeper of Wagers: how spells work, every spell of a class with its enhancements and with the sets and legendaries that
## make it stronger, and every set with the spells it is about; of one of them he gives a piece, once for each class. The Ferryman: the chest, sets, the Altar of
## Powers, the wardrobe. The Veteran: the strongest outfits of every class, thing by thing (OutfitsData). All of it with pictures, and every number and every name from where the game itself has it: nothing here can grow old.
## Screens (s) lends it its page, tiles and cards.

const NAME: Dictionary = {"keeper": "Keeper of Wagers", "ferryman": "Ferryman", "veteran": "Veteran of the Rifts"}
const TABS: Dictionary = {"keeper": [["how", "How spells work"], ["spells", "Your spells"], ["sets", "Their sets"]],
	"ferryman": [["chest", "The Chest"], ["green", "Sets"], ["powers", "Altar of Powers"], ["wardrobe", "The Wardrobe"]],
	"veteran": [["outfits", "The best builds"]]}
const WORDS: Dictionary = {
	"how": "Everyone loses at my table. The ones who lose slowest know their own hand. So sit, and look at yours.",
	"chest": "I carry the souls. The chest carries the rest, and it has never once asked me for a coin.",
	"green": "Eight pieces, made for one body. They know when they are together again. So will you.",
	"powers": "The saint on that altar kept nothing for himself. Lay a thing before him: he keeps the thing, and you keep what it did.",
	"wardrobe": "You have five faces, as far as I can count. The wardrobe remembers what each of them wore.",
}

var s: Screens
var save: Dictionary
var done: Callable
var who: String = "keeper"
var tab: String = "how"
var greets: String = ""
var cls: String = "knight"
var spell: String = ""
var sid: String = ""
var outfit: String = ""           ## which of the Veteran's (OutfitsData)
var said: String = ""

func open(to_save: Dictionary, npc: String, words: String, on_done: Callable) -> void:
	save = to_save
	who = npc
	greets = words
	done = on_done
	tab = TABS[who][0][0]
	_of(save["class"] as String)
	show()

func _of(c: String) -> void:
	cls = c
	spell = (GemData.of(save, cls).bar as Array)[0]
	sid = RelicsData.SETS.keys().filter(func(q: String) -> bool: return RelicsData.SETS[q].cls == cls and RelicsData.set_size(q) > 2)[0]
	outfit = OutfitsData.ALL[cls].keys()[0]
	said = ""

func show() -> void:
	ClassData.fuel = ClassData.fuel_of(cls)
	var tabs: Array = (TABS[who] as Array).map(func(t: Array) -> Array: return [t[0], t[1], tab == t[0], func() -> void:
		tab = t[0]
		said = ""
		show()])
	var row := s._page(NAME[who] as String, done, tabs)
	match tab:
		"spells": _spells(row)
		"sets": _sets(row)
		"outfits": _outfits(row)
		_: _blocks(row, call("_" + tab) as Array)

# --- pages of fields -----------------------------------------------------------------------------------------------
## To the left who speaks, to the right six fields: a picture, what it is called, what there is to know.
func _blocks(row: HBoxContainer, all: Array) -> void:
	var v := s._pane(row, Vector2(300, Screens.PAGE.y))
	var face := TextureRect.new()
	face.texture = WeaponArt._load("res://art/ui/face_%s.jpg" % who)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.custom_minimum_size = Vector2(272, 272)
	v.add_child(face)
	v.add_child(UiTheme.fit("“%s”" % WORDS[tab], Color(0.93, 0.86, 0.74), 18, Vector2(272, 190)))
	s._down(v)
	if greets != "": v.add_child(UiTheme.fit("“%s”" % greets, Screens.MUTED, 15, Vector2(272, 80)))
	var g := GridContainer.new()
	g.columns = 2
	for q in ["h_separation", "v_separation"]: g.add_theme_constant_override(q, 14)
	row.add_child(g)
	for b in all:
		var field := Vector2(436, 188)
		var p := Panel.new()
		p.custom_minimum_size = field
		var box := UiTheme.pane_box(0.0, Color(0.34, 0.26, 0.16))
		p.add_theme_stylebox_override("panel", box)
		g.add_child(p)
		var pic: Control = b[0]
		pic.position = Vector2(14, 16)
		pic.set_deferred("size", Vector2(64, 64))
		p.add_child(pic)
		for q in [[b[1], UiTheme.GOLD, 18, Rect2(92, 10, 332, 26)], [b[2], Color(0.89, 0.84, 0.76), 16, Rect2(92, 40, 332, 138)]]:
			var l := UiTheme.fit(q[0], q[1], q[2], (q[3] as Rect2).size)
			l.position = (q[3] as Rect2).position
			p.add_child(l)

## The picture of a field: a thing with its card (rank, what stands on it, a green arrow), or a painting in a socket.
func _thing(id: String, rank: int = 0, says: String = "", better: bool = false) -> Control:
	var it := ItemData.of(0, id)
	it["rank"] = rank
	var b := s._item_tile(it, says, false, 64.0)
	if better: ChestUi._better(b)
	s._hover(b, it, null, {})
	if InputSetup.pad: b.focus_mode = Control.FOCUS_NONE      # it is only shown here, and its card would lie over what is told
	return b

func _pic(tex: Texture2D, hue: Color) -> Control:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return Screens.socket(t, 64.0, hue)

func _spell_pic(id: String) -> Control:
	var b := s._spell_tile(SkillsData.find(id), GemData.of(save, cls), 64.0, -1, false, func() -> void:
		spell = id
		tab = "spells"
		show())
	b.set_meta("does", "Explain it")
	return b

static func _names(all: Array, most: int = 3) -> String:
	var n := all.slice(0, most).map(func(q: Dictionary) -> String: return q.name)
	return n[0] if n.size() == 1 else "%s and %s" % [", ".join(n.slice(0, -1)), n[-1]]

func _how() -> Array:
	var fuel: String = ClassData.fuel_of(cls).name
	var of := func(tags: Array) -> Array: return SkillsData.of(cls).filter(func(q: Dictionary) -> bool: return q.tag in tags)
	var brings: Array = of.call(["strike"]).filter(func(q: Dictionary) -> bool: return q.has("gain"))
	var strikes: Array = brings if not brings.is_empty() else of.call(["strike"])
	var paid: Array = of.call(["strike"]).filter(func(q: Dictionary) -> bool: return not q.has("gain"))
	var great: Array = of.call(["summon", "great"])
	var stone := s._stone(0, (SkillsData.find(spell).col as Color), true)
	var cost := GemData.COST
	return [[_spell_pic(strikes[0].id), "Where %s comes from" % fuel, "Your plain attacks bring %s and fill the orb on your right; a little also comes back by itself. %s100%% damage is what your plain attacks deal in one second." % [fuel, "" if brings.is_empty() else "%s cost%s nothing and bring%s some too. " % ([_names(brings)] + (["s", "s"] if brings.size() == 1 else ["", ""]))]],
		[_spell_pic(of.call(["power"])[0].id), "What %s is for" % fuel, "Strikes like %s cost %s but need almost no rest: hold the button, and they go on by themselves. Powers like %s hit far harder and then must rest." % [_names(paid), fuel, _names(of.call(["power"]))]],
		[_spell_pic(of.call(["guard", "move"])[0].id), "Guard, movement and stuns", "%s keep you alive. In a fight you need one of them on your bar. A guardian is only slowed, by a quarter, but stuns add up on him: when the gold line under his life is full he staggers; elites are stunned for %s of the time told. Whoever was stunned cannot be again for %s s." % [_names(of.call(["guard", "move"])), SpellWords.pc(Enemy.ELITE_STUN), GemData.num(Enemy.STUN_REST)]],
		[_spell_pic(great[-1].id), "Summons and great spells", "Whoever you call comes along to the next floor. Great spells rest longest and turn a whole fight: %s." % _names(great)],
		[stone, "Enhancements", "Each spell has four, one in use at a time, and each makes something else of the spell. Learn them at the Altar of Paths: %d shards for a spell's first, then %d, %d and %d. The Paragon Stone beside it turns shards into raw strength without an end." % [cost[0], cost[1], cost[2], cost[3]]],
		[_thing(RelicsData.pieces(sid)[0]), "Sets multiply them", "A set names two or three spells. With six of its pieces on, those strike many times harder. So choose the set first, then the spells it names: the next two pages show which belong together."]]

func _chest() -> Array:
	var a := ItemData.RANKS[1]
	var p := ItemData.RANKS[2]
	return [[_thing("r_draupnir", 0, "New"), "What you find", "Walk past it and it is yours: in your bag for the run, and in this chest for good, even if you fall. You put it on in your inventory, never by accident."],
		[_thing("h_ajax", 0, "", true), "The green arrow", "With this on you would be better off than with what you wear in its place. Point at it: over its stats stands how much damage, toughness and healing you would win or lose. At least %d%% of every blow reaches you, and hits and kills heal you by %s%% of your life a second at most." % [roundi(Modifiers.LEAST * 100.0), GemData.num(Health.WON * 100.0)]],
		[_thing("t_achilles", 1), "Ancient, and primal", "An ancient thing has one stat more, and all of them %s times as strong. A primal one has two more, %s times as strong and every one perfect. In the first keystone rift one thing in %d is ancient and one in %d primal, at level 100 one in %d and one in %d: the higher the rift, the more often." % [GemData.num(a.mult as float), GemData.num(p.mult as float),
			roundi(1.0 / ItemData.ancient_odds(1)), roundi(1.0 / ItemData.primal_odds(1)), roundi(1.0 / ItemData.ancient_odds(100)), roundi(1.0 / ItemData.primal_odds(100))]],
		[_thing("l_theseus", 0, "Worn"), "Finding something", "Choose a place on the body, a worth, an order. Or type: a name, a stat, a set. “Only mine” hides what your class cannot wear."],
		[_thing("r_andvari", 0, "Twice"), "Taking apart", "On the page Dismantle things become shards: %d for each, %d times as many for an ancient one, %d times for a primal one. What you wear, and what belongs to a build, is safe." % [RelicsData.SALVAGE, int(a.shards), int(p.shards)]],
		[_pic(WeaponArt.tree_icon("stat_crit"), Color(0.95, 0.4, 0.3)), "A stat you do not like", "Take the thing to the Wager Table. Any stat can become any other the thing does not have yet: you pay in shards, the demon throws two, and you take one of them or keep the old one."]]

func _green() -> Array:
	var small := RelicsData.SETS.keys().filter(func(q: String) -> bool: return RelicsData.set_size(q) == 2 and RelicsData.SETS[q].cls == cls)
	var shared := RelicsData.SETS.values().filter(func(q: Dictionary) -> bool: return q.cls == "").size()
	var on := Chest.ids(save)
	var mine := RelicsData.SETS.keys().filter(func(q: String) -> bool: return RelicsData.SETS[q].cls == cls and RelicsData.set_size(q) > 2)
	var far := mine.map(func(q: String) -> String: return "%s: %d of %d" % [RelicsData.SETS[q].name, RelicsData.pieces(q).filter(func(id: String) -> bool: return on.has(id)).size(), RelicsData.pieces(q).size()])
	return [[_thing(RelicsData.pieces(mine[0])[0]), "Green belongs to a set", "A great set is made for one class and has %d pieces. Any six of them are the whole of it: two give you something, four more, and with six its spells break whatever stands before you." % RelicsData.pieces(mine[0]).size()],
		[_thing(RelicsData.pieces(small[0])[0]), "Small sets", "Two pieces. The %s's own: %s. %d more fit every class. A great set always leaves room for a small one: wear both." % [ClassData.get_def(cls).name, " and ".join(small.map(func(q: String) -> String: return RelicsData.SETS[q].name)), shared]],
		[_thing(RelicsData.JOKER), RelicsData.get_def(RelicsData.JOKER).name as String, "It counts as one more piece of every set you have begun, so five are six; but only one great set can be whole. Lay its power on the Altar of Powers and both your ring fingers stay free."],
		[_thing(RelicsData.pieces(mine[-1])[0], 0, "New"), "A set calls its own", "Wear one piece of a set, and when a piece of a set falls it is one you still lack. So put on the first piece of the set you want."],
		[_pic(WeaponArt.tree_icon("stat_power_gain"), RelicsData.RARITY_COLOR.set), "What the %s has" % ClassData.get_def(cls).name, "\n".join(far)],
		[_thing(RelicsData.pieces(mine[1 % mine.size()])[1], 0, "Twice"), "The piece that will not come", "The Altar of Powers turns a piece into another piece of the same set, one you do not have. And the Keeper of Wagers gives each class one piece to begin with."]]

func _powers() -> Array:
	var all := Cube.all_for(cls)
	var one := func(place: String) -> String: return all.filter(func(id: String) -> bool: return Cube.sort_of(id) == place)[0]
	var out := [[_thing(one.call("weapon")), "Three powers go with you", "Any three legendary powers: three weapons, three jewels, one of each, as you like. They come on top of everything you wear."],
		[_thing(one.call("armor"), 0, "%d" % Cube.COST), "Unlocked once, for good", "%d shards unlock what a legendary does, whether you own it or not. After that you choose it and put it back as often as you like." % Cube.COST],
		[_thing(one.call("jewel"), 0, "Chosen"), "Only what it does", "You do not wear the thing itself: no stats, no place on your body, nothing in your bag. What you wear in that place still counts."]]
	for k in Cube.RECIPES: out.append([_thing({"reforge": "r_draupnir", "other": "h_ajax", "another": RelicsData.pieces(sid)[2]}[k] as String), Cube.RECIPES[k].name, "%s From %d shards, more the deeper the rifts you have closed." % [Cube.RECIPES[k].say, Cube.price(k, 0)]])
	return out

func _wardrobe() -> Array:
	return [[_thing("t_beowulf", 0, "Worn"), "A build is everything at once", "What you wear, the three powers of the altar, your four spells, your dash, and the enhancement each of them has in use."],
		[_pic(WeaponArt.face(cls), ClassData.get_def(cls).color as Color), "Saving one", "Dress in the chest, choose your spells at the Altar of Paths, then save what you have on under a name. There is room for %d." % Chest.BUILDS],
		[_pic(WeaponArt.face(ClassData.ORDER[(ClassData.ORDER.find(cls) + 1) % ClassData.ORDER.size()] as String), Color(0.6, 0.47, 0.27)), "Wearing one", "One press on “Wear it” and you are that hero, down to the last ring, even if it is another class."],
		[_thing("w_sword_gram", 0, "Kept"), "What is in it is safe", "A thing that belongs to a build can be neither taken apart nor lost at the altar. It says “Kept” in the chest."],
		[_spell_pic(spell), "Changing one", "Wear it, change what you like, and press “Save over it”. Or save it anew beside the old one and try both."],
		[_pic(WeaponArt.tree_icon("stat_range"), Color(0.6, 0.47, 0.27)), "Finding one", "Type a name, a class, a thing or a spell: only the builds that have it stay in the list."]]

# --- the Veteran ---------------------------------------------------------------------------------------------------
## To the left the outfits of a class, by the set and the spells they strike with; to the right all that belongs to the one chosen, by name, and what of it he has.
func _outfits(row: HBoxContainer) -> void:
	var v := s._pane(row, Vector2(396, Screens.PAGE.y))
	_classes(v, 368.0)
	v.add_child(UiTheme.head("The best builds of the %s" % ClassData.get_def(cls).name))
	for id: String in OutfitsData.ALL[cls]:
		var q := OutfitsData.build(cls, id)
		var words := Chest.called(q[0], q[1]).split(": ")
		var b := Button.new()
		b.set_meta("outfit", id)
		b.set_meta("does", "Show it")
		if id == outfit: b.set_meta("first", true)
		b.custom_minimum_size = Vector2(368, 60)
		Screens._tile(b, RelicsData.RARITY_COLOR.set if OutfitsData.ALL[cls][id].has("set") else RelicsData.RARITY_COLOR.legendary, id == outfit)
		for w in [[words[0], UiTheme.GOLD if id == outfit else UiTheme.INK, 17, Rect2(14, 7, 340, 24)], [words[1], Color(0.83, 0.78, 0.71), 14, Rect2(14, 32, 340, 20)]]:
			var l := UiTheme.fit(w[0], w[1], w[2], (w[3] as Rect2).size)
			l.position = (w[3] as Rect2).position
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(l)
		b.pressed.connect(func() -> void:
			outfit = id
			show())
		v.add_child(b)
	s._down(v)
	v.add_child(UiTheme.fit("“%s”" % greets if greets != "" else "", Screens.MUTED, 15, Vector2(368, 44)))
	var o: Dictionary = OutfitsData.ALL[cls][outfit]
	var got := OutfitsData.build(cls, outfit)
	var has := {}      # what he owns: id -> the best rank of it
	for it in (save.items as Dictionary).values(): has[it.id] = maxi(has.get(it.id, 0), ItemData.rank_of(it))
	var r := s._pane(row, Vector2(790, Screens.PAGE.y))
	var mine: int = (o.items as Array).filter(func(id: String) -> bool: return has.has(id)).size()
	r.add_child(UiTheme.fit(Chest.called(got[0], got[1]), UiTheme.GOLD, 20, Vector2(762, 27)))
	r.add_child(UiTheme.fit(("Five pieces of the set: the Ring of Proteus on the altar makes them six. " if o.has("set") else "No set bonus is active, so the Dream of Morpheus on the altar strengthens every one of these. ") + "You have %d of the %d things." % [mine, o.items.size()], Screens.MUTED, 15, Vector2(762, 20)))
	r.add_child(UiTheme.head("What to wear", 15))
	var worn: Dictionary = got[1].worn
	r.add_child(_named(RelicsData.SLOTS.filter(func(sl: String) -> bool: return worn.has(sl)).map(func(sl: String) -> Array:
		var id: String = worn[sl]
		var d := RelicsData.get_def(id)
		var say := "%s, not found yet" % RelicsData.SLOT_NAME[sl]
		if has.has(id): say = "%s, you have it%s" % [RelicsData.SLOT_NAME[sl], ["", ": ancient", ": primal"][has[id]]]
		return [_thing(id, 2), d.name, RelicsData.RARITY_COLOR[d.rarity], say, has.has(id)]), 3))
	r.add_child(UiTheme.head("On the Altar of Powers", 15))
	r.add_child(_named((o.cube as Array).map(func(id: String) -> Array:
		var own := Cube.has(save, id)
		return [_thing(id), RelicsData.get_def(id).name, RelicsData.RARITY_COLOR.legendary, "%s, %s" % [Cube.SORTS[Cube.sort_of(id)][0], "unlocked" if own else "not unlocked yet"], own]), 3))
	r.add_child(UiTheme.head("Spells, and the enhancement of each (green: learned)", 15))
	r.add_child(_named(((o.bar as Array) + [SkillsData.DASH[cls]]).map(func(id: String) -> Array:
		var q := SkillsData.spell(cls, id)
		var k := int(o.runes[id])
		var own := GemData.has(GemData.of(save, cls), id, k)
		return [s._spell_tile(q, GemData.of(save, cls), 40.0, -1, false, func() -> void: pass), q.name, UiTheme.INK, q.runes[k].name, own]), 5))

## Things side by side, each a picture, its name, and a word on whether he has it. all: [the picture, name, its colour, the word, has he].
func _named(all: Array, across: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = across
	for k in ["h_separation", "v_separation"]: g.add_theme_constant_override(k, 6)
	var wide := (762.0 - 6.0 * (across - 1)) / across
	var high := 62.0 if across < 4 else 76.0      # (five side by side: their names take two lines)
	var side := 50.0 if across < 4 else 40.0
	for q in all:
		var p := Panel.new()
		p.custom_minimum_size = Vector2(wide, high)
		var face := UiTheme.pane_box(0.0, Color(0.5, 0.42, 0.24) if q[4] else Color(0.25, 0.2, 0.15))
		face.corner = 0.0
		p.add_theme_stylebox_override("panel", face)
		g.add_child(p)
		var pic: Control = q[0]
		pic.custom_minimum_size = Vector2(side, side)
		pic.position = Vector2(6, (high - side) * 0.5)
		pic.set_deferred("size", Vector2(side, side))
		pic.focus_mode = Control.FOCUS_NONE
		p.add_child(pic)
		for w in [[q[1], q[2], 15 if across < 4 else 13, Rect2(side + 11, 3, wide - side - 13, 36)], [q[3], Color(0.55, 0.95, 0.6) if q[4] else Screens.MUTED, 13 if across < 4 else 12, Rect2(side + 11, 39, wide - side - 13, high - 41)]]:
			var l := UiTheme.fit(w[0], w[1], w[2], (w[3] as Rect2).size, true)
			l.position = (w[3] as Rect2).position
			p.add_child(l)
	return g

# --- the Keeper's two books ----------------------------------------------------------------------------------------
## The five faces: whose spells and sets are shown. It changes nothing about who he is.
func _classes(v: Node, wide: float) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	for c in ClassData.ORDER:
		var b := Button.new()
		b.set_meta("class", c)
		b.set_meta("does", "The %s" % ClassData.get_def(c).name)
		b.custom_minimum_size = Vector2((wide - 24.0) / 5.0, 46)
		b.clip_contents = true
		Screens._tile(b, ClassData.get_def(c).color as Color if c == cls else Color(0.4, 0.33, 0.24), c == cls)
		var pic := TextureRect.new()
		pic.texture = WeaponArt.face(c)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
		pic.modulate = Color.WHITE if c == cls else Color(0.55, 0.52, 0.52)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
		s._tip(b, ClassData.get_def(c).name)
		b.pressed.connect(func() -> void:
			_of(c)
			show())
		h.add_child(b)

## Which sets and legendaries speak of this spell: {"set" or "item", "says": the lines that do, marked, "steps": how many pieces each needs, "named": by name}.
## Those that name it come first, then those that mean its whole kind.
static func helps(whose: String, id: String) -> Array:
	var hits := func(t: String, by_name: bool) -> bool:
		return LegendData.parts(t).any(func(q: Array) -> bool: return q[0] == id if by_name else LegendData.KINDS_OF.has(q[0]) and LegendData.stands_for(q[0] as String, whose).any(func(x: Dictionary) -> bool: return x.id == id and not x.has("by")))
	var out: Array = []
	for by_name in [true, false]:
		for q in RelicsData.SETS:
			if not RelicsData.SETS[q].cls in ["", whose]: continue
			var says: Array = []
			var steps: Array = []
			for i in RelicsData.set_size(q) / 2:
				for t in LegendData.tier_marked(q, i):
					if not hits.call(t, by_name) or not by_name and hits.call(t, true): continue
					says.append(t)
					steps.append((i + 1) * 2)
			if not says.is_empty(): out.append({"set": q, "says": says, "steps": steps, "named": by_name})
		for it in RelicsData.pool(whose):
			if RelicsData.get_def(it).set != "": continue
			var says: Array = LegendData.of_item(it).map(func(p: Dictionary) -> String: return LegendData.marked(p)).filter(func(t: String) -> bool: return hits.call(t, by_name) and (by_name or not hits.call(t, true)))
			if not says.is_empty(): out.append({"item": it, "says": says, "steps": [], "named": by_name})
	return out

func _spells(row: HBoxContainer) -> void:
	var v := s._pane(row, Vector2(396, Screens.PAGE.y))
	_classes(v, 368.0)
	v.add_child(UiTheme.head("The spells of the %s" % ClassData.get_def(cls).name))
	var tree := GemData.of(save, cls)
	for kind in Screens.SPELL_KINDS:
		var line := HBoxContainer.new()
		line.custom_minimum_size = Vector2(368, 62)
		line.add_theme_constant_override("separation", 5)
		v.add_child(line)
		line.add_child(UiTheme.fit(kind[0], UiTheme.GOLD, 14, Vector2(74, 56), true))
		for q: Dictionary in SkillsData.of(cls).filter(func(x: Dictionary) -> bool: return x.tag in kind[1]):
			var b := s._spell_tile(q, tree, 53.0, -1, q.id == spell, func() -> void:
				spell = q.id
				show())
			b.set_meta("does", "Explain it")
			if q.id == spell: b.set_meta("first", true)
			line.add_child(b)
	v.add_child(UiTheme.fit("Press a spell: to the right stands what it does, what each enhancement makes of it, and what makes it stronger. 100% damage is what your plain attacks deal in one second.", Screens.MUTED, 15, Vector2(368, 64)))
	var q := SkillsData.spell(cls, spell)
	var r := s._pane(row, Vector2(790, Screens.PAGE.y), "", (q.col as Color).lerp(Color(0.34, 0.26, 0.16), 0.6))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	r.add_child(top)
	var ic := TextureRect.new()
	ic.texture = WeaponArt.skill_icon(spell)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top.add_child(Screens.socket(ic, 84.0, q.col as Color))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	top.add_child(words)
	words.add_child(UiTheme.fit(q.name as String, UiTheme.GOLD, 21, Vector2(660, 27)))
	words.add_child(UiTheme.fit(Screens._spell_facts(q), Screens.STAT_BLUE, 15, Vector2(660, 19)))
	words.add_child(UiTheme.fit(SpellWords.text(q), Color(0.9, 0.85, 0.77), 15, Vector2(660, 63)))
	r.add_child(UiTheme.head("What each enhancement makes of it", 15))
	var four := GridContainer.new()
	four.columns = 2
	for g in ["h_separation", "v_separation"]: four.add_theme_constant_override(g, 6)
	r.add_child(four)
	for k in SkillsData.RUNES:
		var e: Dictionary = q.runes[k]
		var has := GemData.has(tree, spell, k)
		var p := Panel.new()
		p.set_meta("rune", k)
		p.custom_minimum_size = Vector2(378, 100)
		var face := UiTheme.pane_box(0.0, Color(0.6, 0.47, 0.27) if has else Color(0.27, 0.21, 0.15))
		face.corner = 0.0
		p.add_theme_stylebox_override("panel", face)
		four.add_child(p)
		var stone := s._stone(k, e.get("col", q.col) as Color, has)
		stone.position = Vector2(6, 26)
		stone.size = Vector2(48, 48)
		p.add_child(stone)
		for w in [[e.name, UiTheme.GOLD if has else UiTheme.INK, 16, Rect2(60, 3, 312, 21)], [SpellWords.says(q, k), Color(0.83, 0.78, 0.71), 14, Rect2(60, 24, 312, 73)]]:
			var l := UiTheme.fit(w[0], w[1], w[2], (w[3] as Rect2).size)
			l.position = (w[3] as Rect2).position
			p.add_child(l)
	r.add_child(UiTheme.head("What makes it stronger", 15))
	var list := _book(r, Vector2(762, 161))
	var kinds := false
	for h in helps(cls, spell):
		if not h.named and not kinds:
			kinds = true
			list.add_child(s._line("And because of its kind:", Screens.MUTED, 14))
		_help(list, h, 740.0)
	if list.get_child_count() == 0: list.add_child(s._line("Nothing speaks of it by name.", Screens.MUTED, 15))

## A long text in its field; the wheel, or the right stick, moves it.
func _book(v: Node, field: Vector2) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = field
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)
	s._reads = scroll
	return list

func _help(list: Node, h: Dictionary, wide: float) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	line.set_meta("helps", h.get("set", h.get("item")))
	list.add_child(line)
	var id: String = h.item if h.has("item") else RelicsData.pieces(h["set"] as String)[0]
	var it := ItemData.of(0, id)
	var t := s._item_tile(it, "", false, 44.0)
	t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(t)
	if h.has("set") and RelicsData.SETS[h["set"]].cls != "":
		t.set_meta("does", "To this set")
		s._tip(t, RelicsData.SETS[h["set"]].name as String)
		t.pressed.connect(func() -> void:
			sid = h["set"]
			tab = "sets"
			show())
	else:
		t.set_meta("does", "Its card")
		t.set_meta("slow", true)
		s._hover(t, it, null, {})
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	line.add_child(v)
	v.add_child(s._line(RelicsData.SETS[h["set"]].name if h.has("set") else RelicsData.get_def(id).name, RelicsData.RARITY_COLOR["set" if h.has("set") else "legendary"], 16))
	for i in (h.says as Array).size(): v.add_child(s._words(("%d pieces: " % h.steps[i] if h.has("set") else "") + (h.says[i] as String), Color(0.86, 0.81, 0.73), 14, wide - 56.0))

func _sets(row: HBoxContainer) -> void:
	var v := s._pane(row, Vector2(396, Screens.PAGE.y))
	v.add_theme_constant_override("separation", 5)
	_classes(v, 368.0)
	v.add_child(UiTheme.head("The sets of the %s" % ClassData.get_def(cls).name))
	var own := Chest.ids(save)
	var great := RelicsData.SETS.keys().filter(func(q: String) -> bool: return RelicsData.SETS[q].cls == cls and RelicsData.set_size(q) > 2)
	for q: String in great:
		var b := Button.new()
		b.set_meta("sid", q)
		b.set_meta("does", "Show it")
		if q == sid: b.set_meta("first", true)
		b.custom_minimum_size = Vector2(368, 60)
		Screens._tile(b, RelicsData.RARITY_COLOR.set if q == sid else Color(0.3, 0.36, 0.22), q == sid)
		v.add_child(b)
		var ic := TextureRect.new()
		ic.texture = WeaponArt.relic_icon(RelicsData.pieces(q)[0])
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.position = Vector2(8, 7)
		ic.size = Vector2(46, 46)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
		var has := RelicsData.pieces(q).filter(func(id: String) -> bool: return own.has(id)).size()
		for w in [[RelicsData.SETS[q].name, RelicsData.RARITY_COLOR.set, 16, Rect2(62, 4, 258, 24)], ["%d/%d" % [has, RelicsData.pieces(q).size()], Screens.MUTED, 15, Rect2(326, 6, 36, 20)]]:
			var l := UiTheme.fit(w[0], w[1], w[2], (w[3] as Rect2).size)
			l.position = (w[3] as Rect2).position
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(l)
		var x := 62.0
		for id in _spells_of(q).slice(0, 9):
			var m := TextureRect.new()
			m.texture = WeaponArt.skill_icon(id)
			m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			m.position = Vector2(x, 30)
			m.size = Vector2(25, 25)
			m.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(m)
			x += 29.0
		b.pressed.connect(func() -> void:
			sid = q
			said = ""
			show())
	s._down(v)
	var had: bool = cls in (save.get("taught", []) as Array)
	v.add_child(UiTheme.fit(said if said != "" else ("The %s has had a piece from me. The rest you win." % ClassData.get_def(cls).name if had else "Choose a set, and a piece of it is yours: one for each class, once."), Color(1.0, 0.86, 0.55) if said != "" else Screens.MUTED, 15, Vector2(368, 42)))
	var give := s._take(v, "Given" if had else "Give me a piece of it", _give)
	give.set_meta("give", true)
	give.disabled = had
	give.custom_minimum_size = Vector2(368, 44)
	var r := s._pane(row, Vector2(790, Screens.PAGE.y), "", Color(0.25, 0.4, 0.2))
	_book(r, Vector2(762, 568)).add_child(s._set_sheet(sid, Chest.state(save, cls), Vector2(744, 568)))

## The spells a set speaks of by name.
static func _spells_of(q: String) -> Array:
	return Screens._named(range(RelicsData.set_size(q) / 2).reduce(func(a: Array, i: int) -> Array: return a + LegendData.tier_marked(q, i), []))

## A first piece of the set he chose, once for each class: one he does not have, plain, into the chest and onto the disk.
func _give() -> void:
	if cls in (save.get("taught", []) as Array): return
	var own := Chest.ids(save)
	var all: Array = RelicsData.pieces(sid)
	var lacks := all.filter(func(id: String) -> bool: return not own.has(id))
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var from: Array = lacks if not lacks.is_empty() else all
	var it := ItemData.roll(rng, from[rng.randi() % from.size()] as String, 1)
	it["new"] = true
	Chest.put(save, it)
	save["taught"] = (save.get("taught", []) as Array) + [cls]
	SaveService.save_data(save)
	Sfx.play("loot")
	said = "%s lies in your chest." % ItemData.title(it)
	show()
