extends SceneTree
## What the Keeper of Wagers and the Ferryman explain: every page of theirs, every spell and every set of every class, in full and within its field; each spell
## has something that helps it; the piece the Keeper gives lies in the chest, once for each class, and is still remembered after loading.
## Run: godot --headless --path . --script res://tests/test_guides.gd

var fails := 0
var g: Game

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func frames(n: int) -> void:
	for i in n: await process_frame

## Labels that cannot hold their words, and anything that stands out of its pane (but for what scrolls).
func wrong() -> Array:
	var out := []
	for l in g.screens._box.find_children("*", "Label", true, false):
		if l.is_queued_for_deletion() or not l.is_visible_in_tree(): continue
		if l.get_line_count() > l.get_visible_line_count() or l.clip_text and l.get_minimum_size().x > l.size.x + 1.0: out.append("\"%s\"" % (l.text as String).left(50))
	for c in g.screens._box.find_children("*", "Control", true, false):
		if c.is_queued_for_deletion() or not c.is_visible_in_tree(): continue
		var pane: Node = c.get_parent()
		while pane != null and not pane.has_meta("pane") and not pane is ScrollContainer: pane = pane.get_parent()
		if pane is Control and not pane is ScrollContainer and not (pane as Control).get_global_rect().grow(1.5).encloses(c.get_global_rect()): out.append("%s %s out of its pane" % [c.get_class(), c.get_global_rect()])
	return out

func _init() -> void:
	SaveService.path = "user://test_guides_%d.json" % OS.get_process_id()
	SaveService.reset()
	await process_frame
	g = Game.new()
	root.add_child(g)
	await frames(3)
	g.go_hub()
	await frames(3)
	var s := g.screens
	# a new story first, then the page; without news the page at once
	g._on_interact("keeper")
	await frames(2)
	check(s.open and s._box.find_children("*", "Button", true, false).any(func(b): return b.text == "Next"), "he has something new to tell: that first")
	for i in 8:
		var on: Array = s._box.find_children("*", "Button", true, false).filter(func(b): return b.text in ["Next", "Teach me"] and not b.is_queued_for_deletion())
		if on.is_empty(): break
		on[0].pressed.emit()
		await frames(2)
	check(s.open and s._title == "Keeper of Wagers" and s._tabs.size() == 3, "then he explains")
	s._back.call()
	await frames(2)
	check(not s.open, "and one leaves him")
	g._on_interact("keeper")
	await frames(2)
	check(s._title == "Keeper of Wagers" and s._tabs.size() == 3, "nothing new: he explains at once")
	var ui: GuideUi = s.guide_ui
	var bad := []
	var alone := []
	var n := 0
	for who in ["keeper", "ferryman", "veteran"]:
		for cls in ClassData.ORDER:
			g.save["class"] = cls
			ui.open(g.save, who, "Odds are odds. Lose slower.", s.close)
			for t in GuideUi.TABS[who]:
				ui.tab = t[0]
				ui.show()
				await frames(2)
				n += 1
				for w in wrong(): bad.append("%s %s %s: %s" % [who, t[0], cls, w])
				if t[0] == "spells":
					for q in SkillsData.of(cls):
						ui.spell = q.id
						ui.show()
						await frames(2)
						n += 1
						for w in wrong(): bad.append("%s: %s" % [q.name, w])
						if GuideUi.helps(cls, q.id).filter(func(h): return h.named).is_empty(): alone.append(q.id)
						if s._box.find_children("*", "HBoxContainer", true, false).filter(func(c): return c.has_meta("helps") and not c.is_queued_for_deletion()).size() != GuideUi.helps(cls, q.id).size(): bad.append("%s: not all that helps it is shown" % q.id)
				elif t[0] == "outfits":
					for id in OutfitsData.ALL[cls]:
						ui.outfit = id
						ui.show()
						await frames(2)
						n += 1
						for w in wrong(): bad.append("%s %s: %s" % [cls, id, w])
						var o: Dictionary = OutfitsData.ALL[cls][id]
						var told: Array = s._box.find_children("*", "Label", true, false).filter(func(l): return not l.is_queued_for_deletion()).map(func(l): return l.text)
						for it in o.items + o.cube: if not told.has(RelicsData.get_def(it).name): bad.append("%s %s: %s is not named" % [cls, id, it])
						for sp in o.bar + [SkillsData.DASH[cls]]: if not told.has(SkillsData.spell(cls, sp).name): bad.append("%s %s: %s is not named" % [cls, id, sp])
						var q := OutfitsData.build(cls, id)
						if q[1].worn.size() != 12 or q[1].cube.size() != 3 or Chest.called(q[0], q[1]) == "": bad.append("%s %s: not whole" % [cls, id])
				elif t[0] == "sets":
					for sid in RelicsData.SETS.keys().filter(func(q): return RelicsData.SETS[q].cls == cls and RelicsData.set_size(q) > 2):
						ui.sid = sid
						ui.show()
						await frames(2)
						n += 1
						for w in wrong(): bad.append("%s: %s" % [sid, w])
	check(bad.is_empty(), "%d pages, every word within its field (%d are not) %s" % [n, bad.size(), bad.slice(0, 8)])
	check(alone.is_empty(), "every spell has a set or a legendary that names it %s" % [alone])
	# what helps a spell is what the game says helps it
	var lies := []
	for cls in ClassData.ORDER:
		for q in SkillsData.of(cls):
			for h in GuideUi.helps(cls, q.id):
				if h.named and not " ".join(h.says).contains(q.name): lies.append([q.id, h])
	check(lies.is_empty(), "whatever stands beside a spell names it %s" % [lies.slice(0, 3)])
	# the piece he gives
	for cls in ["knight", "monk"]:
		g.save["class"] = cls
		ui.open(g.save, "keeper", "", s.close)
		ui.tab = "sets"
		ui.sid = RelicsData.SETS.keys().filter(func(q): return RelicsData.SETS[q].cls == cls and RelicsData.set_size(q) > 2)[-1]
		ui.show()
		await frames(2)
		var had: int = g.save.items.size()
		var give: Button = s._box.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("give") and not b.is_queued_for_deletion())[0]
		give.pressed.emit()
		await frames(2)
		var last: Dictionary = g.save.items.values()[-1]
		check(g.save.items.size() == had + 1 and RelicsData.get_def(last.id).set == ui.sid, "%s: a piece of the set he chose lies in the chest" % cls)
		give = s._box.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("give") and not b.is_queued_for_deletion())[0]
		ui._give()
		check(give.disabled and g.save.items.size() == had + 1, "%s: once" % cls)
	var again := SaveService.load_data()
	check(again.taught == ["knight", "monk"], "and he remembers whom he gave one (%s)" % [again.taught])
	check(SaveService.validate({"version": ProgressionData.SAVE_VERSION, "taught": ["knight", 5, "nobody", "knight"]}).taught == ["knight"], "nonsense in a save does no harm")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
