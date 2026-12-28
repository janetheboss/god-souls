extends SceneTree
## What a legendary says: every power a class can have, on its card in the chest and in the lower page of a run, and at the altar. All of it is read without
## scrolling, nothing is cut off, and every spell it means is there by name, with the enhancement it takes; the spells it names are explained.
## And the mouse that goes from an item to a spell on its card gets there, whatever it crosses.
## (That the lists are true is tests/test_spells.gd's business: it casts them all.)
## Run: godot --headless --path . --script res://tests/test_told.gd -- <class>        (without one: all five)

var fails := 0
var g: Game

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func frames(n: int) -> void:
	for i in n: await process_frame

func tiles(key: String) -> Array:
	return g.screens._box.find_children("*", "Control", true, false).filter(func(c: Control) -> bool: return c.has_meta(key) and c.is_visible_in_tree())

## What is wrong with the card of this one, pointed at.
func amiss(c: Control, id: String, cls: String) -> Array:
	var bad := []
	var side := g.screens._side
	c.mouse_entered.emit()
	await frames(3)
	var place := (side.get_parent() as Control).get_global_rect().grow(1.0)
	var says := side.find_children("*", "RichTextLabel", true, false)
	for r in says: if (r.has_meta("does") or r.has_meta("meant")) and not place.encloses(r.get_global_rect()): bad.append("%s: %s is %d px too low" % [id, r.get_parsed_text().left(24), r.get_global_rect().end.y - place.end.y])
	var labels := side.find_children("*", "Label", true, false)
	for l in labels: if not l.get_meta("fits", true): bad.append("%s: cut off: %s" % [id, l.text.left(30)])
	if says.filter(func(r: RichTextLabel) -> bool: return r.get_meta("does", "") == id).size() != LegendData.of_item(id).size(): bad.append("%s: not every power" % id)
	var words := " ".join(says.map(func(r: RichTextLabel) -> String: return r.get_parsed_text())).replace("\u00a0", " ").replace("  ", " ").replace("  ", " ")      # a picture leaves a space of its own
	var told := " ".join(labels.map(func(l: Label) -> String: return l.text))
	for p in LegendData.of_item(id):
		if not words.contains(LegendData.describe(p)): bad.append("%s: not what it does: %s" % [id, LegendData.describe(p).left(40)])
		for q in LegendData.parts(LegendData.marked(p)):
			for s in LegendData.stands_for(q[0], cls):
				for name in [s.name] + s.get("by", []): if not words.contains(name): bad.append("%s: %s is not named" % [id, name])
			if not SkillsData.find(q[0]).is_empty() and not told.contains(SpellWords.text(SkillsData.find(q[0]))): bad.append("%s: %s is not explained" % [id, q[1]])
	return bad

func _init() -> void:
	var one := OS.get_cmdline_user_args()
	var all: Array = [one[0]] if not one.is_empty() else ClassData.ORDER
	FoeTricks.still = true
	SaveService.path = "user://test_told_%s_save.json" % ("all" if one.is_empty() else one[0])
	SaveService.reset()
	await process_frame
	g = Game.new()
	root.add_child(g)
	await frames(2)
	g.go_hub()
	await frames(2)
	for cls in all: await _class(cls)
	if one.is_empty() or one[0] == ClassData.ORDER[0]:
		await _way()
		await _another()
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

func _class(cls: String) -> void:
	var s := g.screens
	var mine := Cube.all_for(cls)
	g.save["class"] = cls
	g.save.items.clear()
	g.save.worn[cls] = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for id in mine: Chest.put(g.save, ItemData.roll(rng, id, 150, 1, 2))
	var bad := []
	s.cube(g.save, s.close)
	await frames(2)
	check(s._box.find_children("*", "ScrollContainer", true, false).all(func(c: ScrollContainer) -> bool: return not c.get_v_scroll_bar().visible), "%s: all %d powers lie on the altar's page without scrolling" % [cls, mine.size()])
	for b in tiles("power"): bad.append_array(await amiss(b, b.get_meta("power"), cls))
	check(tiles("power").size() == mine.size() and bad.is_empty(), "%s: at the altar each says all it does and for which spells %s" % [cls, bad.slice(0, 5)])
	for down in [false, true]:
		bad = []
		var seen := 0
		s.sheet(g.save, g.hub.player, s.close, null, [["Resume", s.close]] if down else [])
		await frames(2)
		for page in s.chest_ui._pages:
			for b in tiles("item"):
				bad.append_array(await amiss(b, g.save.items[b.get_meta("item")].id, cls))
				seen += 1
			s.chest_ui.turn(1)
			await frames(2)
		check(seen == mine.size() and bad.is_empty(), "%s: and so does the thing itself, in the %s (%d) %s" % [cls, "bag of a run" if down else "chest", seen, bad.slice(0, 5)])
	s.close()

## Another one's build in the wardrobe: what is for everyone speaks of his spells there and of what feeds them, not of those of who stands before it.
func _another() -> void:
	var s := g.screens
	g.save["class"] = "hunter"
	g.save.items.clear()
	g.save.worn["hunter"] = {}
	for id in ["h_ariadne", "t_fleece"]: Chest.wear(g.save, "hunter", Chest.put(g.save, ItemData.of(3, id)), Chest.free_slot(g.save, "hunter", (g.save.items as Dictionary).keys()[-1]))
	g.save.cube.own["s_talos"] = 1
	g.save.cube.on["hunter"] = {"armor": "s_talos"}
	Chest.save_build(g.save, "His")
	g.save["class"] = "druid"
	s.sheet(g.save, g.hub.player, s.close)
	s.chest_ui.tab = "builds"
	s.chest_ui.show()
	await frames(2)
	for q in [["h_ariadne", "Multishot", "Cutting Gale"], ["t_fleece", "60 Fury", "60 Spirit"], ["s_talos", "Fan of Knives", "Storm Call"]]:
		var at: Array = tiles("hover").filter(func(c: Control) -> bool: return c.get_meta("hover") == q[0]) + tiles("altar").filter(func(c: Control) -> bool: return c.get_meta("altar")[1] == q[0])
		at[0].mouse_entered.emit()
		await frames(2)
		var says := " ".join(s._card.find_children("*", "RichTextLabel", true, false).map(func(r: RichTextLabel) -> String: return r.get_parsed_text())).replace("\u00a0", " ")
		check(says.contains(q[1]) and not says.contains(q[2]) and s._his == "", "a hunter's build, looked at by the druid: %s speaks of %s (%s)" % [RelicsData.get_def(q[0]).name, q[1], says.left(120)])
		at[0].mouse_exited.emit()
	s.chest_ui.tab = "chest"
	s.close()

## The mouse, from here to there, so many pixels a second, in a curve as a hand draws it.
func go(from: Vector2, to: Vector2, speed: float) -> void:
	OS.delay_msec(90)      # it has rested where it was
	var n := maxi(int(from.distance_to(to) / (speed / 60.0)), 1)
	for i in n + 1:
		var ev := InputEventMouseMotion.new()
		ev.position = from.lerp(to, float(i) / n) + (to - from).orthogonal() * sin(PI * i / n) * 0.08
		ev.global_position = ev.position
		root.push_input(ev, true)
		await process_frame

func _way() -> void:
	var s := g.screens
	g.save["class"] = "hunter"
	g.save.items.clear()
	g.save.worn["hunter"] = {}
	for id in Cube.all_for("hunter"): Chest.put(g.save, ItemData.of(3, id))      # the set after them, or it lies on the next page
	for id in RelicsData.pieces("knives"):
		var u := Chest.put(g.save, ItemData.of(20, id))
		if Chest.worn(g.save, "hunter").size() < 4 and Chest.free_slot(g.save, "hunter", u) != "": Chest.wear(g.save, "hunter", u, Chest.free_slot(g.save, "hunter", u))
	var lost := []
	for speed in [300.0, 900.0, 2500.0]:
		for what in ["item", "of_set", "power"]:
			if what == "power": s.cube(g.save, s.close)
			else: s.sheet(g.save, g.hub.player, s.close)
			await frames(3)
			var from: Control = tiles(what).filter(func(c: Control) -> bool: return what != "item" or RelicsData.get_def(g.save.items[c.get_meta("item")].id).set == "knives")[0] if what != "power" else tiles(what).filter(func(c: Control) -> bool: return c.get_meta("power") == "s_garuda")[0]
			var at := from.get_global_rect().get_center()
			await go(at + Vector2(0, 3), at, 60.0)
			await frames(12)
			var spots := s._side.find_children("*", "Control", true, false).filter(func(c: Control) -> bool: return c.has_meta("tells"))
			if spots.is_empty():
				lost.append("%s at %d: no spell on its card" % [what, speed])
				continue
			var goal: Vector2 = spots[0].get_global_rect().get_center()
			await go(at, goal, speed)
			await frames(12)
			if not is_instance_valid(spots[0]) or s._card == null: lost.append("%s at %d" % [what, speed])
			elif s._card.get_global_rect().intersects((s._side.get_parent() as Control).get_global_rect()): lost.append("%s: the spell's card lies over the text" % what)
			await go(goal, Vector2(2, 2), 3000.0)
	check(lost.is_empty(), "the mouse goes from a thing to a spell on its card, across all that lies between, and reads there what it does %s" % [lost])
	# but where it stops, that one's card comes
	s.sheet(g.save, g.hub.player, s.close)
	await frames(3)
	var row := tiles("item").slice(0, 4)
	await go(row[0].get_global_rect().get_center() + Vector2(0, 3), row[0].get_global_rect().get_center(), 60.0)
	await frames(12)
	await go(row[0].get_global_rect().get_center(), row[3].get_global_rect().get_center(), 700.0)
	OS.delay_msec(90)
	await frames(12)
	var name: String = RelicsData.get_def(g.save.items[row[3].get_meta("item")].id).name
	check(" ".join(s._side.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)).contains(name), "and where it stops, the card is that one's (%s)" % name)
	s.close()
