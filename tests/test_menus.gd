extends SceneTree
## Esc leaves every menu, the way its own button would, and nothing is lost by it. Time never runs slow.
## Run: godot --headless --path . --script res://tests/test_menus.gd

var fails := 0
var g: Game

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func frames(n: int) -> void:
	for i in n: await process_frame

## The real mouse onto c: is its card up, does it name the item, is it on the screen? Then off it again.
func point(c: Control, where: String) -> void:
	for at in [c.get_global_rect().get_center(), Vector2(2, 2)]:
		var ev := InputEventMouseMotion.new()
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)
		await frames(3)
		var fixed := is_instance_valid(g.screens._side)      # the inventory keeps a place for it
		var card: Control = g.screens._side if fixed else g.screens._card
		if at.x > 2.0:
			var says := "" if card == null else " ".join(card.find_children("*", "Label", true, false).map(func(l): return l.text))
			var id: String = c.get_meta("hover")
			var in_view := card != null and root.get_visible_rect().grow(1.0).encloses(Rect2(card.position, card.size * card.scale) if not fixed else (card.get_parent() as Control).get_global_rect())
			check(says.contains(RelicsData.get_def(id).name) and says.length() > 60 and in_view, "%s: the mouse on %s shows its card%s" % [where, RelicsData.get_def(id).name, "" if in_view else " (off the screen)"])
		else:
			check(card == null or fixed, "%s: and off it again it goes" % where if not fixed else "%s: there it stays till he points at another" % where)

## What is wrong with the open menu (and the card over it): off the screen, a text that is not whole or not inside its own field, a button over a text.
func wrong() -> Array:
	var bad := []
	var page: Control = g.screens._box
	while page.get_parent() is Control: page = page.get_parent()
	for f in [page, g.screens._card]:
		if f == null: continue
		var fr: Rect2 = (f as Control).get_global_rect().grow(1.0)
		if not root.get_visible_rect().grow(1.0).encloses(fr.grow(-1.0)): bad.append("off the screen: %s" % fr)
		for l in (f as Control).find_children("*", "Label", true, false) + (f as Control).find_children("*", "Button", true, false) + (f as Control).find_children("*", "RichTextLabel", true, false):
			if not l.is_visible_in_tree() or (l is RichTextLabel and l.get_parsed_text() == "") or (not l is RichTextLabel and l.text == ""): continue
			var p: Node = l.get_parent()
			while p != f and not p is ScrollContainer and not p.has_meta("pane"): p = p.get_parent()
			if p is ScrollContainer: continue
			var mine: Rect2 = l.get_global_rect()
			if not (p as Control).get_global_rect().grow(1.0).encloses(mine): bad.append("outside: " + (l.text if not l is RichTextLabel else l.get_parsed_text()).left(30))
			if l is RichTextLabel and l.get_content_height() > l.size.y + 1.0: bad.append("cut: " + l.get_parsed_text().left(30))
			if l is Label and (not l.get_meta("fits", true) or l.get_line_count() > l.get_visible_line_count()): bad.append("cut: " + l.text.left(30))
			if l.get_parent() is Panel:
				if not (l.get_parent() as Control).get_global_rect().grow(1.0).encloses(mine): bad.append("over its field's edge: " + l.text.left(30))
				for o in l.get_parent().get_children(): if l is Label and o is Button and (o as Button).get_global_rect().intersects(mine.grow(-0.5)): bad.append("%s over %s" % [o.text, l.text.left(20)])
	return bad

func whole(where: String) -> void:
	await frames(4)
	var bad := wrong()
	check(bad.is_empty(), "%s: all its text is there, inside its own field %s" % [where, bad.slice(0, 3)])

## Every field of the open page, where it lies and how large it is.
func fields() -> Array:
	return g.screens._box.find_children("*", "Panel", true, false).filter(func(c: Control) -> bool: return c.has_meta("pane") or c.has_meta("rune") or c.has_meta("place")).map(func(c: Control) -> Rect2: return c.get_global_rect())

## However long a text is, no page and no field on it moves or changes its size: every spell of every class, every power of the altar, every item as a find.
func steady() -> void:
	var s := g.screens
	var first := {}
	var moved := []
	var bad := []
	var look := func(kind: String, what: String) -> void:
		await frames(2)
		if not first.has(kind): first[kind] = [s._main.get_global_rect(), fields()]
		if s._main.get_global_rect() != first[kind][0] or fields() != first[kind][1]: moved.append("%s: %s" % [kind, what])
		for w in wrong(): bad.append("%s: %s" % [what, w])
	g.save.shards = 99999
	for cls in ClassData.ORDER:
		g.save["class"] = cls
		for q in SkillsData.of(cls):
			s.altar(g.save, s.close, q.id)
			await look.call("spells", q.id)
		s.altar(g.save, s.close, "", "armor")
		await look.call("armour", cls)
		for id in Cube.all_for(cls):
			g.save.cube.own[id] = 1
			g.save.cube.on[cls] = {Cube.place_of(id): id}
			s.cube(g.save, s.close, "%s is unlocked for good." % RelicsData.get_def(id).name)
			await look.call("powers", id)
			s.power_box(Cube.place_of(id), id, 50.0).free()
	check(moved.is_empty(), "no field moves or changes its size, whatever is chosen %s" % [moved.slice(0, 4)])
	check(bad.is_empty(), "and every text fits into its field (%d do not) %s" % [bad.size(), bad.slice(0, 6)])
	var cut := []
	for id in RelicsData.all():
		var it := ItemData.roll(RandomNumberGenerator.new(), id, 150, 1, 2)
		var rs := RunState.new()
		rs.cube = [RelicsData.JOKER]
		for other in RelicsData.all(): if RelicsData.get_def(other).kind == RelicsData.get_def(id).kind and other != id:
			for sl in RelicsData.slots_for(RelicsData.get_def(id).kind):
				rs.relics[sl] = other
				rs.items[sl] = ItemData.roll(RandomNumberGenerator.new(), other, 150, 1, 2)
			break
		s.loot(it, rs, s.close, s.close, s.close, s.close)
		await frames(1)
		for w in wrong(): cut.append("%s: %s" % [id, w])
	check(cut.is_empty(), "every item there is, primal and of the deepest rift, stands on the page of a find in full (%d do not) %s" % [cut.size(), cut.slice(0, 6)])
	# the wager table with all an item can have: every fixed stat there is, a primal's five rolled ones and one of the demon's; and each of the stats it can become
	var full := []
	var on_table: Array = RelicsData.all().keys().filter(func(q: String) -> bool: return q == "a_morpheus" or (RelicsData.get_def(q).mods as Dictionary).keys().any(func(st: String) -> bool: return not ItemData.RANGE.has(st)))
	for k in on_table.size() + 4:
		var id: String = on_table[k] if k < on_table.size() else "a_morpheus"
		var it := ItemData.roll(RandomNumberGenerator.new(), id, 150, 1, 2)
		var fresh: Array = ItemData.RANGE.keys().filter(func(st: String) -> bool: return not WagerData.places(id, it).any(func(p: Variant) -> bool: return WagerData.stat_at(it, p) == st))
		(it.lines as Array).append([fresh[0], 100, 1])
		if k >= on_table.size():
			it["made"] = {}
			for st in RelicsData.get_def(id).mods: it.made[st] = [ItemData.RANGE.keys()[(k * 6 + it.made.size()) % ItemData.RANGE.size()], 100]
		var uid := Chest.put(g.save, it)
		s.wager_table(g.save, s.close, uid, [["%s  became  %s" % [ItemData.describe(it)[0][0], ItemData.describe(it)[1][0]], 1]])
		await frames(2)
		for w in wrong(): full.append("%s: %s" % [id, w])
		for p in WagerData.places(id, it).slice(0, 7):      # each of them chosen; and the three to choose from
			if not WagerData.can_stake(it, p): continue
			s._staked = p
			s.wager_table(g.save, s.close, uid)
			await frames(1)
			for w in wrong(): full.append("%s, %s chosen: %s" % [id, p, w])
			var rng := RandomNumberGenerator.new()
			WagerData.offer(rng, id, it, p)
			s.wager_table(g.save, s.close, uid)
			await frames(1)
			for w in wrong(): full.append("%s, for %s: %s" % [id, p, w])
			WagerData.take(it, -1)
		g.save.items.erase(uid)
	check(full.is_empty(), "the wager table holds every stat there is, up to twelve at once (%d do not) %s" % [full.size(), full.slice(0, 6)])
	# the altar's second page with whatever lies on it, and what came out
	var odd := []
	for id in ["a_morpheus", "g_moon_torso", "n_epic_torso", "w_hammer_sharur"]:
		var uid := Chest.put(g.save, ItemData.roll(RandomNumberGenerator.new(), id, 150, 1, 2 if RelicsData.great(id) else 0))
		for r in Cube.RECIPES:
			s._recipe = r
			for out in [false, true]:
				s.transmute(g.save, s.close, uid if Cube.takes(r, g.save.items[uid], {}) else "", out)
				await frames(1)
				for w in wrong(): odd.append("%s, %s: %s" % [id, r, w])
		g.save.items.erase(uid)
	check(odd.is_empty(), "the altar's recipes stand in their fields, whatever lies there %s" % [odd.slice(0, 6)])
	# the narrowest place there is: two legendary rings (or arms) worn, each with its button, beside a find that has a whole set to tell
	var tight := []
	for kind in ["ring", "arm"]:
		var great: Array = RelicsData.all().keys().filter(func(q: String) -> bool: return (RelicsData.get_def(q).kind as String).begins_with(kind) and Cube.may(q))
		for i in great.size():
			var cls: String = RelicsData.class_of(great[i]) if RelicsData.class_of(great[i]) != "" else "druid"
			g.save["class"] = cls
			var find: String = RelicsData.all().keys().filter(func(q: String) -> bool: return (RelicsData.get_def(q).kind as String).begins_with(kind) and RelicsData.get_def(q).set != "" and RelicsData.class_of(q) == cls)[0]
			var rs := RunState.new()
			rs.cls = cls
			var on: Array = rs.slots_for(find)
			for k in on.size():
				rs.relics[on[k]] = great[(i + k) % great.size()]
				rs.items[on[k]] = ItemData.roll(RandomNumberGenerator.new(), rs.relics[on[k]], 150, 1, 2)
			s.loot(ItemData.roll(RandomNumberGenerator.new(), find, 150, 1, 2), rs, s.close, s.close, s.close, s.close)
			await frames(1)
			for w in wrong(): tight.append("%s beside %s: %s" % [great[i], find, w])
			if s._box.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.has_meta("slot")).size() != (on.size() if on.size() > 1 else 0) and on.size() > 1: tight.append("%s: a button is missing" % great[i])
	check(tight.is_empty(), "and what is worn beside it, in the narrowest field, in full with its button (%d do not) %s" % [tight.size(), tight.slice(0, 6)])
	s.close()

## Every set, on the card of a primal piece of it in the chest and in the bag of a run: what each step does and which of his spells it means are read without
## scrolling, all of the spells it speaks of are named, and one that is pointed at says what it does.
func sets_in_full() -> void:
	var s := g.screens
	var hidden := []
	var unnamed := []
	var all := 0
	for sid in RelicsData.SETS:
		var cls: String = RelicsData.SETS[sid].cls if RelicsData.SETS[sid].cls != "" else "druid"
		g.save["class"] = cls
		g.save.items.clear()
		g.save.worn[cls] = {}
		var last := ""
		var rng := RandomNumberGenerator.new()
		rng.seed = int(OS.get_environment("SEED"))
		for id in RelicsData.pieces(sid):
			last = Chest.put(g.save, ItemData.roll(rng, id, 150, 1, 2))
			var sl := Chest.free_slot(g.save, cls, last)
			if sl != "" and Chest.worn(g.save, cls).size() < 5: Chest.wear(g.save, cls, last, sl)
		for down in [false, true]:      # in a run the page is lower
			s.sheet(g.save, g.hub.player, s.close, null, [["Resume", s.close]] if down else [])
			await frames(1)
			for what in ["item", "set"]:
				var on: Array = s._box.find_children("*", "Control", true, false).filter(func(c: Control) -> bool: return c.get_meta("item", "") == last if what == "item" else c.get_meta("of_set", ["", 0, 0])[0] == sid)
				on[0].mouse_entered.emit()
				await frames(3)
				var place := (s._side.get_parent() as Control).get_global_rect().grow(1.0)
				var says := s._side.find_children("*", "RichTextLabel", true, false)
				all += says.size()
				for r in says:
					if (r.has_meta("step") or r.has_meta("meant")) and not place.encloses(r.get_global_rect()): hidden.append("%s, %s%s: %s, by %d px" % [sid, what, ", run" if down else "", r.get_parsed_text().left(24), r.get_global_rect().end.y - place.end.y])
				if says.filter(func(r): return r.has_meta("step")).size() != RelicsData.set_size(sid) / 2: hidden.append("%s: not every step" % sid)
				var words := " ".join(says.map(func(r): return r.get_parsed_text()))
				for i in RelicsData.set_size(sid) / 2:
					for t in LegendData.tier_marked(sid, i):
						for q in LegendData.parts(t):
							for spell in LegendData.stands_for(q[0], cls): if not words.replace("\u00a0", " ").contains(spell.name): unnamed.append("%s: %s" % [sid, spell.name])
	check(hidden.is_empty(), "every set says in full what it does, in its place (%d texts) %s" % [all, hidden.slice(0, 6)])
	check(unnamed.is_empty(), "and names every spell it means %s" % [unnamed.slice(0, 6)])
	# the mouse on a spell within the words
	g.save["class"] = "hunter"
	g.save.items.clear()
	g.save.worn["hunter"] = {}
	var hood := Chest.put(g.save, ItemData.of(20, "g_knives_head"))
	s.sheet(g.save, g.hub.player, s.close)
	await frames(2)
	s._box.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.get_meta("item", "") == hood)[0].mouse_entered.emit()
	await frames(3)
	var off := []      # each field lies on its line, and they are all there
	for r in s._side.find_children("*", "RichTextLabel", true, false):
		if absf(Screens._words_tall(r.get_meta("marked"), r.get_theme_font_size("normal_font_size"), r.size.x) - r.get_content_height()) > 1.5: off.append(r.get_parsed_text().left(20))
	check(off.is_empty(), "the words lie where the engine lays them %s" % [off])
	var spots: Array = s._side.find_children("*", "Control", true, false).filter(func(c: Control) -> bool: return c.has_meta("tells"))
	check(spots.map(func(c: Control) -> String: return c.get_meta("tells")) == ["cover_of_night", "cover_of_night", "thrown_knife", "knife_fan", "thrown_knife", "knife_fan"], "a field over every spell named in it %s" % [spots.map(func(c: Control) -> String: return c.get_meta("tells"))])
	var told := ""
	for at in [spots[2].get_global_rect().get_center(), Vector2(2, 2)]:
		var ev := InputEventMouseMotion.new()
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)
		await frames(3)
		if at.x > 2.0: told = " ".join(s._card.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)) if s._card != null else ""
	check(told.contains("Knife Throw") and told.contains("Fury 14") and told.contains(SkillsData.find("thrown_knife").text as String) and s._card == null, "the mouse on a spell in it tells what that spell does, and off it again it goes (%s)" % told.left(60))
	g.save["class"] = "druid"
	s.close()

func esc() -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.physical_keycode = KEY_ESCAPE
		ev.pressed = down
		Input.parse_input_event(ev)
		await frames(2)

func _init() -> void:
	SaveService.path = "user://test_menus_save.json"
	SaveService.reset()
	await process_frame
	g = Game.new()
	root.add_child(g)
	await frames(2)
	await esc()
	check(g.screens.open, "the title has nowhere to go back to")
	g._settings_from_menu()
	await esc()
	check(g.screens.open and g.screens.find_children("*", "TitleScreen", true, false).any(func(t): return not t.is_queued_for_deletion()), "settings from the title: back to the title")
	# how many pictures a second: a whole part of the screen's rate and never above 100, unless the player wants them all
	for r in [[-1.0, 60], [59.94, 60], [60.0, 60], [75.0, 75], [100.0, 100], [120.0, 60], [143.9, 72], [144.0, 72], [165.0, 83], [240.0, 80], [360.0, 90]]:
		check(Game.calm(r[0]) == r[1], "a screen of %s Hz is given %d pictures (%d)" % [r[0], r[1], Game.calm(r[0])])
	var capped := Engine.max_fps
	# and where the computer cannot make so many evenly, the next whole part of it, until there has been time to spare for a while
	var gov := Pace.new()
	gov.want(144.0, true)
	var took := [gov.part]
	for q in [[0.3, 7.5, 1], [0.02, 6.0, 3], [0.3, 7.5, 2]]: for i in q[2]: gov.judge(q[0], q[1], 1.0)
	took.append(gov.part)      # one bad second is none; two in a row are
	for i in 40: gov.judge(0.0, 6.0, 1.0)
	took.append(gov.part)      # 6 ms of work do not fit evenly into the 7 there would be
	for i in 5: gov.judge(0.0, 3.5, 1.0)
	took.append(gov.part)
	for i in 2: gov.judge(0.4, 8.0, 1.0)
	for i in 20: gov.judge(0.0, 3.5, 1.0)
	took.append(gov.part)      # it did not hold: not tried again so soon
	for i in 12: gov.judge(0.0, 3.5, 1.0)
	took.append(gov.part)
	check(took == [1, 2, 2, 1, 2, 1] and Engine.max_fps == 0, "144 pictures when they run evenly, 72 when they do not, and no wavering between the two %s" % [took])
	for q in [[144.0, false, 2, 72], [60.0, false, 1, 0], [60.0, true, 1, 0], [120.0, true, 2, 60], [165.0, true, 2, 83]]:
		gov.want(q[0], q[1])
		for i in 60: gov.judge(0.5, 30.0, 1.0)
		check(gov.part == q[2] and Engine.max_fps == q[3], "a screen of %d that is far too much: every %d. picture, %d a second" % [q[0], gov.part, Engine.max_fps if Engine.max_fps > 0 else roundi(q[0])])
	gov.free()
	Game.pace(g.save.settings)
	check(Engine.max_fps == Game.calm(DisplayServer.screen_get_refresh_rate()), "calm unless told otherwise (%d)" % Engine.max_fps)
	for want in [1, 0]:
		g._settings_from_menu()
		await frames(2)
		(g.screens.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.begins_with("Pictures") and not b.is_queued_for_deletion())[0] as Button).pressed.emit()
		await frames(2)
		check(g.save.settings.fps == want and (Engine.max_fps == 0) == (want == 1), "the button in the settings turns it (%s, %d)" % [g.save.settings.fps, Engine.max_fps])
		await esc()
		check(SaveService.load_data().settings.fps == want, "and it is kept")
	Engine.max_fps = capped
	g.go_hub()
	await frames(2)
	await steady()
	await sets_in_full()
	for id in RelicsData.all(): Chest.put(g.save, ItemData.of(3, id))
	for id in ["gate", "altar", "table", "chest", "cube", "ferryman", "keeper"]:
		g._on_interact(id)
		await frames(1)
		var was := g.screens.open
		await esc()
		check(was and not g.screens.open and not paused and g.hub != null, "Esc closes: %s (%s %s %s %s)" % [id, was, g.screens.open, paused, g.screens._back.is_valid()])
	await esc()
	check(g.screens.open, "with nothing open it opens the pause menu")
	await esc()
	check(not g.screens.open and not paused, "and closes it")
	# the mouse on an item shows its card at once, in the lobby's altar and on the wager table
	for where in ["chest", "table"]:
		g._on_interact(where)
		await frames(3)
		var tiles := g.screens.find_children("*", "Control", true, false).filter(func(c): return c.has_meta("hover") and not c.is_queued_for_deletion() and c.is_visible_in_tree())
		check(tiles.size() > 20, "%s: %d items to point at" % [where, tiles.size()])
		await point(tiles[3], where)
		await esc()
	# what lies on the ground stays there
	g.start_run()
	await frames(3)
	var rm := g.run.room
	rm.packs.clear()
	g.run.player.health.god = true
	g.run._lay(Loot.drop(rm, "r_tyr", ItemData.of(5), rm.entry, rm.entry))
	for id in ["c_feast", "g_waste_head", "g_waste_torso"]: g.run.rs.equip(id, g.run.player)
	await esc()   # the pause menu, in a rift
	await frames(3)
	for t in g.screens.find_children("*", "Control", true, false).filter(func(c): return c.has_meta("hover") and not c.is_queued_for_deletion()): await point(t, "pause menu")
	await esc()
	# the longest texts there are: whole sets worn, in the pause menu and on a find
	var real := g.run.rs.relics
	for sid in ["berserker", "waste", "storms"]:
		var dressed := {}
		for id in RelicsData.all().keys().filter(func(q): return RelicsData.get_def(q).set == sid) + ["c_pilgrim", "c_needle", "c_feast"]:
			for sl in RelicsData.slots_for(RelicsData.get_def(id).kind):
				if not dressed.has(sl):
					dressed[sl] = id
					break
		g.run.rs.relics = dressed
		g.screens.pause(g.screens.close, g.screens.close, g.screens.close, g.run, g.save)
		await whole("pause menu in the %s set" % sid)
		var last: Control = g.screens.find_children("*", "Control", true, false).filter(func(c): return c.has_meta("hover") and not c.is_queued_for_deletion())[-1]
		last.mouse_entered.emit()
		await whole("and with a card open")
		var find: String = dressed.values()[0]
		g.screens.loot(ItemData.of(40, find), g.run.rs, func(_a): pass, g.screens.close, g.screens.close, g.screens.close)
		await whole("a find of that set")
		g.screens.close()
		await frames(2)
	g.run.rs.relics = real
	var n := rm.things.size()
	rm.use(rm.things[-1])
	await frames(1)
	check(g.screens.open and rm.things.size() == n - 1, "a find opens")
	await esc()
	check(not g.screens.open and rm.things.size() == n and rm.things[-1].label.begins_with("Band of Tyr"), "Esc leaves it lying there")
	g.run.rs.equip("r_draupnir", g.run.player)
	g.run.rs.equip("r_solomon", g.run.player)
	rm.use(rm.things[-1])
	await frames(1)
	await esc()
	check(not g.screens.open and rm.things.size() == n and not g.run.rs.relics.values().has("r_tyr"), "and Esc again leaves everything as it was")
	var shrine: Array = rm.things.filter(func(t): return t.label.contains("shrine"))
	if shrine.is_empty(): check(false, "a shrine on this floor")
	else:
		rm.use(shrine[0])
		await frames(1)
		await esc()
		check(not g.screens.open and rm.things.has(shrine[0]), "the shrine waits")
	g.run.finish(false)
	await frames(2)
	await esc()
	check(g.hub != null and not g.screens.open, "Esc on the end screen returns to the lobby")
	# orbs are rare
	var many := 0
	for i in 1000: many += int(g.run == null and randf() < RiftData.ORB_CHANCE)
	check(many < 60, "a healing orb from about one common foe in thirty (%d in 1000)" % many)
	check(Engine.time_scale == 1.0, "time runs at its own pace")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
