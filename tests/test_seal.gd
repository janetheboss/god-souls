extends SceneTree
## Nobody changes a save from outside: a letter turned, a part cut out, another's key, an open file: none of it is taken, and the last good one serves. And nothing another
## computer sends can do harm: what does not fit is thrown away.
var fails := 0
func check(ok: bool, what: String) -> void:
	if not ok: fails += 1
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
func put(end: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(SaveService.path + end, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()

func _init() -> void: _run.call_deferred()
func _run() -> void:
	SaveService.path = "user://test_seal_%d.sav" % OS.get_process_id()
	SaveService.reset()
	var d := SaveService.defaults()
	d.shards = 100
	SaveService.save_data(d)
	d.shards = 200
	var uid := Chest.put(d, ItemData.roll(RandomNumberGenerator.new(), "r_tyr", 0, 1))
	SaveService.save_data(d)
	var whole := FileAccess.get_file_as_bytes(SaveService.path)
	var said := whole.get_string_from_ascii() + whole.hex_encode()
	check(Seal.is_one(whole) and not said.contains("shards".to_utf8_buffer().hex_encode()) and not said.contains("r_tyr".to_utf8_buffer().hex_encode()), "on the disk nothing of it can be read")
	check(SaveService.load_data().shards == 200 and SaveService.load_data().items.has(uid), "the game reads it")
	check(Seal.shut("abc") != Seal.shut("abc") and Seal.open(Seal.shut("abc")) == "abc" and Seal.open(Seal.shut("")) == "", "the same twice is written in two ways")
	# every letter is watched over
	var dice := RandomNumberGenerator.new()
	var taken := 0
	for i in 300:
		var b := whole.duplicate()
		var at := dice.randi() % b.size()
		b[at] = b[at] ^ (1 + dice.randi() % 255)
		taken += int(Seal.open(b) != "")
	for cut in [0, 3, 40, whole.size() / 2, whole.size() - 1]: taken += int(Seal.open(whole.slice(0, cut)) != "")
	check(taken == 0, "300 letters turned, five times cut: none of it is taken (%d)" % taken)
	# changed: the one before it, and he is told
	var bad := whole.duplicate()
	bad[60] = bad[60] ^ 1
	put("", bad)
	var got := SaveService.load_data()
	check(got.shards == 100 and got.get("harmed") == true and FileAccess.file_exists(SaveService.path + ".broken"), "a changed save: the last good one is taken, the changed one lies aside")
	# both changed: the copy of the day
	SaveService.reset()
	d.shards = 300
	SaveService.save_data(d)
	SaveService.keep_day()
	check(SaveService.days().size() == 1, "once a day a copy is laid aside")
	SaveService.keep_day()
	put("", bad)
	put(".bak", bad)
	check(SaveService.load_data().shards == 300 and SaveService.days().size() == 1, "both changed: the copy of that day serves")
	# another's key
	Seal._key = "somebody else".sha256_buffer()
	check(Seal.open(whole) == "", "without the key nothing opens it")
	var forged := Seal.shut("{\"shards\": 999999}")
	Seal._key = PackedByteArray()
	check(Seal.open(forged) == "" and Seal.open(whole) != "", "and what another key has signed is not taken")
	# written beside the game: a hundred in a row, and the last one is what stands there
	SaveService.beside = true
	for i in 100:
		d.shards = 1000 + i
		SaveService.save_data(d)
	d.shards = 5      # (changed after it was handed over: that is another matter)
	check(SaveService.load_data().shards == 1099 and not FileAccess.file_exists(SaveService.path + ".new"), "written on another core, the last of a hundred stands there")
	for i in 30:
		d.shards = 2000 + i
		SaveService.save_data(d)
		OS.delay_msec(i % 7)
	check(SaveService.load_data().shards == 2029 and SaveService.read(SaveService.path + ".bak").shards >= 1099, "with pauses between them too, and the one before it is whole")
	SaveService.beside = false
	# items that cannot be
	var it := ItemData.clean("r_tyr", {"id": "r_tyr", "rank": 9, "lines": range(40).map(func(_i): return ["damage", 5000, 7]), "sealed": false}, false)
	check(it.rank == 2 and it.lines.size() <= ItemData.lines_of("r_tyr", 2) + 1 and it.lines.all(func(l): return l[1] <= 100 and l[2] <= 1), "an item that cannot be becomes one that can")
	check(SaveService.validate({"version": ProgressionData.SAVE_VERSION, "shards": 1e300, "keystones": -5}).shards <= SaveService.MUCH, "nor are there shards without end")
	# what comes over the network
	var good := {"t": "h", "n": 1, "p": Vector2.ONE, "v": Vector2.ZERO, "f": Vector2.RIGHT, "l": 1.0, "m": 100.0, "w": 5.0, "s": 0.0, "b": ""}
	check(Guard.fits(good) and Guard.fits({"t": "w", "n": 0, "k": "drop", "a": [Vector2.ONE, true]}) and Guard.fits({"t": "o", "m": "frighten", "a": [Vector2.ONE]}) and Guard.fits({"t": "b", "n": 1, "q": [[3, 20.0, Vector2.ONE]], "w": [[3, "stun", [1.0]]]}), "what fits is let in")
	var deep: Array = []
	for i in 40: deep = [deep]
	for m in [good.merged({"p": Vector2(NAN, 0)}, true), good.merged({"p": Vector2(INF, 0)}, true), good.merged({"m": "x"}, true), good.merged({"l": INF}, true), {"t": "h"}, {"t": "w", "n": 0, "k": "drop", "a": []}, {"t": "w", "n": 0, "k": "free", "a": []}, {"t": "o", "m": "queue_free", "a": []}, {"t": "o", "m": "hurt", "a": ["x", 3]},
			{"t": "b", "n": 1, "q": [["a"]], "w": []}, {"t": "vote", "id": 3, "y": "no"}, {"t": "card", "card": 7}, {"t": "zz", "x": deep}]:
		check(not Guard.fits(m), "thrown away: %s" % str(m).left(70))
	var g := Game.new()
	root.add_child(g)
	await process_frame
	check((g.debug != null) == SaveService.workshop(), "the cheat menu is there only in the workshop")
	for f in SaveService.days(): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService._day_dir()))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path + ".broken"))
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails else 0)
