extends SceneTree
## The way a player goes, with the real key and the real buttons: E at the lobby gate, the dungeon, loot (leave it, look again,
## lying, walked over, taken along), the Burning Tree, portals, the end screen, and back in the lobby what was won. Nothing is auto-picked.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_play.gd

var fails := 0
var g: Game

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await process_frame
		await physics_frame

func press_e() -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = down
		Input.parse_input_event(ev)
		await frames(2)

func buttons() -> Array:
	return g.screens.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion() and b.is_visible_in_tree())

## Presses the button whose text begins so. False when there is none, or it cannot be pressed.
func term(what: String) -> bool:
	var b: Button = buttons().filter(func(q): return q.has_meta("term") and q.get_meta("term") == what)[0]
	if b.disabled: return false
	b.pressed.emit()
	await frames(2)
	return true

func click(starts: String, skip: int = 0) -> bool:
	for b in buttons():
		if (b.text as String).begins_with(starts):
			skip -= 1
			if skip >= 0:
				continue
			if b.disabled:
				return false
			b.pressed.emit()
			await frames(2)
			return true
	return false

func _at(id: String) -> Vector2: return g.hub.spots.filter(func(q): return q.id == id)[0].pos

func _loot(rm: Room) -> Array:
	return rm.get_children().filter(func(n): return n is Loot and not n.is_queued_for_deletion())

func _init() -> void:
	SaveService.path = "user://test_play_save.json"
	SaveService.reset()
	g = Game.new()
	root.add_child(g)
	await frames(2)
	check(await click("New Game"), "New Game from the title")
	check(g.hub != null and (g.save.items as Dictionary).is_empty(), "the lobby opens, and his chest is empty")
	(load("res://tests/first_things.gd") as GDScript).give(g.save)
	g.hub.player.global_position = _at("gate")
	await frames(3)
	await press_e()
	check(g.screens.open, "E at the gate opens it")
	check(not await click("You need a keystone"), "no keystone rift without a keystone")
	check(await click("Open the rift") and g.run != null and g.run.rs.level == 0, "a normal rift is entered")
	var run := g.run
	var p := run.player
	p.health.god = true
	var took := ""
	for f in 2:
		var rm := run.room
		rm.packs.clear()
		rm.kill_all()
		rm._strike_t = 99999.0
		await frames(2)
		for l in _loot(rm):   # what the foes at the entrance left
			l.queue_free()
		rm.things = rm.things.filter(func(t): return (t.label as String).contains("Burning Tree") or t.has("way"))
		await frames(1)
		if f == 0:   # everything loot can do
			var mine := func(id: String) -> Array: return (g.save.items as Dictionary).values().filter(func(it): return it.id == id)
			for sl in run.rs.relics.keys(): run.rs.take_off(sl, p)      # what he came down with would only stand in the way of what is found
			run.bag.clear()
			var chest0: int = g.save.items.size()
			var lay := func(id: String, at: Vector2) -> Loot:
				var it := Loot.drop(rm, id, ItemData.roll(run.rng, id), at, at)
				run._lay(it)
				return it
			var far: Loot = lay.call("l_theseus", p.global_position + Vector2(260, 0))
			lay.call("l_theseus", p.global_position)
			lay.call("r_draupnir", p.global_position + Vector2(30, 0))
			await frames(20)
			check(_loot(rm).size() == 3 and run.bag.is_empty(), "what falls lies there for a moment, to be seen")
			await frames(70)
			check(run.bag.size() == 2 and g.save.items.size() == chest0 + 2 and mine.call("l_theseus").size() >= 1 and _loot(rm) == [far], "what he stands by is his: in the inventory and in the chest")
			check(not g.screens.open and not paused and run.rs.relics.is_empty(), "no window asks, and nothing is put on")
			check(g.hud._feed.size() >= 2 and g.hud._feed[-1][0].id in ["l_theseus", "r_draupnir"], "the side of the screen says what it was")
			p.global_position = far.position
			await frames(8)
			check(run.bag.size() == 3 and not rm.things.any(func(t): return t.has("loot")), "it is his at once, while it still flies into his bag")
			await frames(30)
			check(run.bag.size() == 3 and _loot(rm).is_empty(), "walked over, the third is his too, and a second one of a kind counts as well")
			took = "r_draupnir"
			var tree: Array = rm.things.filter(func(t): return (t.label as String).contains("Burning Tree"))
			check(tree.size() == 1, "there is a Burning Tree")
			p.global_position = tree[0].pos
			await frames(3)
			await press_e()
			check(g.screens.open and buttons().size() == 3, "it offers a thing, a blessing, or to wait")
			run.dropped = 2
			check(await click("Take a thing") and run.dropped == 2 and rm.things.filter(func(t): return (t.label as String).contains("Burning Tree")).is_empty(), "it answers once, on top of what the floor has to give")
			await frames(90)
			check(_loot(rm).size() + run.bag.size() == 4 and p.boons.blessed.is_empty(), "a thing it was")
			# each blessing is worth what it says, whatever he wears
			var was := [p.boons.times(), p.move_speed(), p.health.max_health, p.skills.cooldown(0), p.weapons._basic_cd()]
			p.health.current = 1.0
			for k in Boons.BLESSINGS: for _i in 2: p.boons.bless(k)
			var now := [p.boons.times(), p.move_speed(), p.health.max_health, p.skills.cooldown(0), p.weapons._basic_cd()]
			check(range(5).all(func(i: int) -> bool: return is_equal_approx(now[i], was[i] * [1.4, 1.3, 1.5, 0.7225, 1.0 / 1.3][i])), "the blessings, twice each %s %s" % [was, now])
			check(p.health.current == p.health.max_health and p.legend.clocks().filter(func(c): return c.size() > 4 and (c[4] as String).begins_with("stat_")).size() == 4, "life comes back with it, and all four are on the screen")
			p.boons.blessed.clear()
			run.event_choice("blessing")
			check(p.boons.blessed.size() == 1, "chance picks one")
			for l in _loot(rm):
				rm.things = rm.things.filter(func(t): return (t.pos as Vector2) != l.position)
				l.queue_free()
			await frames(2)
			check(run.room.way.size() > 0, "the way down stands there from the start")
			p.global_position = rm.portal
			await frames(3)
			await press_e()
			await frames(3)
			check(run.rs.floor_i == 1 and run.room != rm and p.get_parent() == run.room and p.boons.blessed.size() == 1, "it leads to the second floor, and the blessing comes along")
			continue
		rm.fill_bar()
		for i in 60:
			if rm.state != "rising": break
			await frames(5)
		check(rm.boss != null, "the bar is full on the second floor, and the guardian comes up there")
		rm.boss.health.take_damage(1e12)
		await frames(4)
		check(_loot(rm).size() == RiftData.guardian_items(0, run.rs.tier) and rm.exit_open and not run.over and g.save.stats.wins == 1 and g.save.shards > 0, "he leaves things and a way out; what he pays is paid, and there is time to pick them up")
		for l in _loot(rm):   # out of the way of the portal
			rm.things = rm.things.filter(func(t): return (t.pos as Vector2) != l.position)
			l.queue_free()
		p.global_position = rm.portal
		await frames(3)
		await press_e()
		await frames(3)
	check(run.over and g.screens.open, "his portal ends the rift")
	check(await click("To the town") and g.hub != null and not paused, "back in the lobby")
	check(g.save.keystones == TierData.keys(g.save.tier.knight) and (g.save.stats as Dictionary).wins == 1, "with its keystones")
	var s0_shards := 0
	g.hub.player.global_position = _at("cube")
	await frames(3)
	await press_e()
	g.save.shards = maxi(g.save.shards as int, Cube.COST)
	var fee: int = g.save.shards
	var locked: Button = buttons().filter(func(b): return b.has_meta("power") and not Cube.has(g.save, b.get_meta("power")))[0]
	locked.pressed.emit()
	await frames(2)
	check(g.save.shards == fee - Cube.COST and Cube.on(g.save, "knight").size() == 1 and await click("Back"), "the left altar: a power unlocked with shards and chosen")
	g.hub.player.global_position = _at("chest")
	await frames(3)
	await press_e()
	g.screens.chest_ui.want.sort = 1
	g.screens.chest_ui.show()
	await frames(1)
	var icons := buttons().filter(func(b): return b.has_meta("item"))
	var fit: Array = Chest.find(g.save, {"cls": "knight"})
	check(icons.size() == mini(fit.size(), ChestUi.COLS * ChestUi.ROWS) and fit.size() > 5, "the chest holds what he found, a page at a time (%d of %d items fit a knight)" % [fit.size(), (g.save.items as Dictionary).size()])
	var on: Dictionary = (g.save.worn.knight as Dictionary).duplicate()
	check(on.size() >= 1, "he still wears what he won in (%d places)" % on.size())
	var b0: Button = icons.filter(func(b): return b.get_meta("item") in on.values())[0]
	var pick: String = b0.get_meta("item")
	var where: String = on.find_key(pick)
	b0.pressed.emit()
	await frames(2)
	check(not (g.save.worn.knight as Dictionary).has(where), "a press takes it off")
	buttons().filter(func(b): return b.has_meta("item") and b.get_meta("item") == pick)[0].pressed.emit()
	await frames(2)
	check((g.save.worn.knight as Dictionary).values().has(pick), "and another puts it on again (%s)" % ItemData.title(g.save.items[pick]))
	var wears: Dictionary = (g.save.worn.knight as Dictionary).duplicate()
	check(await click("Back"), "and closed")
	var tab := InputEventAction.new()
	tab.action = "inventory"
	tab.pressed = true
	Input.parse_input_event(tab)
	await frames(3)
	check(g.screens.is_sheet and g.screens.find_children("*", "PanelContainer", true, false).filter(func(b): return b.has_meta("slot")).size() >= 11, "I opens the chest from anywhere in the lobby")
	Input.parse_input_event(tab.duplicate())
	await frames(3)
	check(not g.screens.open and not paused, "and I closes it")
	var s_key := InputEventKey.new()
	s_key.physical_keycode = KEY_S
	s_key.keycode = KEY_S
	s_key.pressed = true
	Input.parse_input_event(s_key)
	await frames(3)
	check(g.screens._title == "The Altar of Paths", "S opens the spells")
	g.screens._back.call()
	await frames(2)
	g.hub.player.global_position = _at("altar")
	await frames(3)
	await press_e()
	var of_spell := func(id: String) -> Button: return buttons().filter(func(b): return b.has_meta("spell") and b.get_meta("spell") == id)[-1]
	of_spell.call("falling_star").pressed.emit()
	await frames(2)
	g.save.shards = maxi(g.save.shards as int, 500)
	of_spell.call("falling_star").pressed.emit()
	await frames(2)
	s0_shards = g.save.shards
	check(await click("Unlock: 150") and GemData.owned(g.save.gems.knight, "falling_star") == 1 and g.save.shards == s0_shards - 150, "an enhancement is unlocked with shards at the altar")
	var free: String = SkillsData.of("knight").filter(func(s): return not s.id in g.save.gems.knight.bar)[0].id
	buttons().filter(func(b): return b.has_meta("place_on") and b.get_meta("place_on") == 1)[0].pressed.emit()
	await frames(2)
	of_spell.call(free).pressed.emit()
	await frames(2)
	check(await click("Put it on W") and g.save.gems.knight.bar[1] == free, "a place chosen, then a spell for it: it lies on W")
	var there: String = g.save.gems.knight.bar[0]
	of_spell.call(there).pressed.emit()
	await frames(2)
	check(await click("Move it from Q to W") and g.save.gems.knight.bar[0] == free and g.save.gems.knight.bar[1] == there, "one that lies elsewhere changes places")
	check(await click("Put it on W") == false and buttons().filter(func(b): return b.has_meta("lay")).all(func(b): return b.disabled and b.text == "It lies on W"), "and what lies there already need not be put there")
	of_spell.call(free).pressed.emit()
	await frames(2)
	await click("Move it from Q to W")
	buttons().filter(func(b): return b.has_meta("class") and b.get_meta("class") == "mage")[0].pressed.emit()
	await frames(2)
	check(g.save["class"] == "mage" and buttons().filter(func(b): return b.has_meta("spell")).size() == 17, "the mage steps forward with his twelve, his four and his dash")
	buttons().filter(func(b): return b.has_meta("class") and b.get_meta("class") == "knight")[0].pressed.emit()
	await frames(2)
	check(await click("Back") and g.hub.player.weapons.cls == "knight" and g.hub.player.skills.bar[1] == free, "and it is a knight who stands in the lobby, with that spell in hand")
	g.hub.player.global_position = _at("table")
	await frames(3)
	await press_e()
	g.save.shards = 5000
	var on_table := buttons().filter(func(b): return b.has_meta("item") and not (g.save.items[b.get_meta("item")].lines as Array).is_empty())
	var staked: String = on_table[0].get_meta("item")
	on_table[0].pressed.emit()
	await frames(2)
	var all := func(it: Dictionary) -> String: return str([it.lines, it.get("made", {})])
	var line0: String = all.call(g.save.items[staked])
	var count: int = g.save.items[staked].lines.size()
	buttons().filter(func(b): return b.has_meta("stat") and not b.disabled)[0].pressed.emit()
	await frames(2)
	check(await click("Replace it") and g.save.shards < 5000 and g.save.items[staked].has("offer") and SaveService.load_data().items[staked].offer == g.save.items[staked].offer and all.call(g.save.items[staked]) == line0, "a throw is paid and on disk at once, and nothing is changed yet")
	buttons().filter(func(b): return b.has_meta("take"))[1].pressed.emit()
	await frames(2)
	check(all.call(g.save.items[staked]) != line0 and all.call(SaveService.load_data().items[staked]) == all.call(g.save.items[staked]), "one of the new ones taken: the item is another, on disk too")
	check(await click("The Last Bet") and g.save.items[staked].sealed and absi(g.save.items[staked].lines.size() - count) == 1 and not await click("Replace it") and not await click("The Last Bet"), "the Last Bet seals it for good")
	check(await click("Back") and not g.screens.open, "and he walks away")
	g.hub.player.global_position = _at("gate")
	await frames(3)
	await press_e()
	for t in ["restless", "glass", "dry"]:
		await term(t)
	check(not await term("crowned"), "three terms at most")
	check(await term("dry") and await term("mortal"), "a term can be put back and another taken")
	check(await click("Open the keystone rift") and g.run != null and g.run.rs.level == Game.opened(g.save) and g.save.keystones == TierData.keys(g.save.tier.knight) - 1, "a keystone opens the deepest level that stands open to him (%d)" % g.run.rs.level)
	check(g.run.rs.terms == ["restless", "glass", "mortal"] and g.run.room.terms == g.run.rs.terms, "on the terms he accepted")
	check(g.run.rs.relics.size() == wears.size() and g.run.rs.items.values().any(func(it): return it.uid == pick), "he goes down in all he wears")
	var disk := SaveService.load_data()
	check(disk.keystones == g.save.keystones and JSON.stringify(disk.items) == JSON.stringify(g.save.items) and (disk.gems as Dictionary) == (g.save.gems as Dictionary), "all of it is on disk")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
