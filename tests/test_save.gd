extends SceneTree
## A save outlives a crash: a file cut short is answered with the one before it, nothing is ever written straight over the only copy,
## and a new game leaves none behind. And a run he walks out of while dying ends there.
## Run: godot --headless --path . --script res://tests/test_save.gd

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func put(end: String, text: String) -> void:
	var f := FileAccess.open(SaveService.path + end, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _init() -> void:
	SaveService.path = "user://test_save_save.json"
	SaveService.reset()
	await process_frame
	check(not SaveService.exists() and SaveService.load_data().shards == 0, "nothing saved: a fresh start")
	var d := SaveService.defaults()
	d.shards = 111
	check(SaveService.save_data(d) and SaveService.load_data().shards == 111, "saved and read back")
	d.shards = 222
	SaveService.save_data(d)
	check(SaveService.load_data().shards == 222 and not FileAccess.file_exists(SaveService.path + ".new"), "saved over")
	var whole := FileAccess.get_file_as_string(SaveService.path)
	put("", whole.left(whole.length() / 2))
	check(SaveService.load_data().shards == 111, "a file cut in half: the save before it")
	put("", "")
	check(SaveService.load_data().shards == 111, "an empty one: the same")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path))
	check(SaveService.exists() and SaveService.load_data().shards == 111, "gone altogether: the same, and the title offers to continue")
	d.shards = 333
	SaveService.save_data(d)
	check(SaveService.load_data().shards == 333, "and saving goes on from there")
	put("", "[1, 2]")
	put(".bak", "nonsense")
	check(SaveService.load_data().shards == 0, "neither can be read: a fresh start, no crash")
	SaveService.save_data(d)
	SaveService.reset()
	check(not SaveService.exists(), "a new game leaves nothing of the old one")

	var g := Game.new()
	root.add_child(g)
	await process_frame
	g.go_hub()
	g.start_run()
	await process_frame
	var p := g.run.player
	p.health.take_damage(1e6)
	p.hinder("stun")
	check(p.health.is_dead() and p.stun_t <= 0.0, "nothing stuns the dead")
	g.go_hub()
	for i in 90: await process_frame
	await create_timer(1.2).timeout
	check(g.hub != null and not g.screens.open and g.save.stats.deaths == 1, "he left before the end was told: no end screen in the lobby")
	g.start_run()
	await process_frame
	g.run.player.health.take_damage(1e6)
	await create_timer(0.3).timeout
	g.run.finish(false)
	await process_frame
	check(g.screens.open and g.save.stats.deaths == 2, "and staying, he is told")
	g.show_menu()
	await process_frame
	check(g.hub == null and g.run == null, "the title screen keeps nothing of either")
	var press := func(t: String) -> bool:
		for b: Button in g.screens.find_children("*", "Button", true, false):
			if b.text == t and not b.is_queued_for_deletion():
				b.pressed.emit()
				return true
		return false
	check(press.call("New Game") and g.hub == null and SaveService.load_data().stats.deaths == 2, "New Game asks first, and nothing is lost by asking")
	check(press.call("Keep my game") and press.call("New Game") and press.call("Erase it and begin"), "he may go back, or begin")
	for i in 5: await process_frame
	check(g.save.items.is_empty() and g.save.stats.deaths == 0, "who begins anew has nothing")
	var old: Variant = JSON.parse_string(FileAccess.get_file_as_string(SaveService.path + ".erased"))
	check(old is Dictionary and str(old).contains("deaths"), "and what he had lies aside")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path + ".erased"))
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
