extends SceneTree
## Every enhancement of every spell can be seen: it has a sign of its own (RuneFx), or makes another shape, more or something left behind of its spell.
## Run: godot --headless --path . --script res://tests/test_runes.gd

var fails := 0
func check(ok: bool, what: String) -> void:
	if not ok: fails += 1
	print(("PASS  " if ok else "FAIL  ") + what)

func raw_col(id: String, k: int) -> Color:
	for s in SkillsData.of("druid"): if s.id == id: return s.runes[k].get("col", RuneFx.hue(s, RuneFx.signs(s, s.runes[k])))
	return Color.BLACK

func _init() -> void:
	var n := 0
	var blind := []
	var alike := []
	for cls in ClassData.ORDER:
		for s in SkillsData.of(cls):
			var seen := {}
			for r in s.runes:
				n += 1
				var signs := RuneFx.signs(s, r)
				var shown := RuneFx.SHOWN.filter(func(k: String) -> bool: return r.has(k))
				if signs.is_empty() and shown.is_empty(): blind.append("%s: %s" % [s.name, r.name])
				var key := str(signs, shown.map(func(k: String) -> String: return str(k, r[k].get("shape", "") if r[k] is Dictionary else r[k])), r.get("col", ""))
				if seen.has(key): alike.append("%s: %s = %s" % [s.name, seen[key], r.name])
				seen[key] = r.name
	check(n == 268, "all enhancements read (%d)" % n)
	check(blind.is_empty(), "each of them can be seen %s" % [blind])
	check(alike.is_empty(), "no two of one spell look alike %s" % [alike])
	var find := func(id: String, name: String) -> Array:
		for cls in ClassData.ORDER: for s in SkillsData.of(cls): if s.id == id: for r in s.runes: if r.name == name: return RuneFx.signs(s, r)
		return []
	check(find.call("thrown_knife", "Always Moving") == ["wind"], "speed is wind at his feet")
	check(find.call("rending_claws", "They Feed You").has("blood") and find.call("rending_claws", "They Feed You").has("on_feed"), "what drinks life shows blood that comes back")
	check(find.call("ice_teeth", "Black Ice").has("on_force"), "a much harder blow lands harder")
	# and the spell in his hand knows its signs, as long as the enhancement is worn
	SaveService.path = "user://test_runes_save.json"
	SaveService.reset()
	await process_frame
	var g := Game.new()
	root.add_child(g)
	await process_frame
	g.save["class"] = "druid"
	g.start_run()
	for i in 4: await process_frame
	var p := g.run.player
	var tree := GemData.fresh("druid")
	p.skills.setup("druid", tree)
	check(not p.skills.made("rending_claws").has("signs"), "a plain spell has none")
	tree.own["rending_claws:0"] = true
	tree.pick["rending_claws"] = 0
	p.skills.setup("druid", tree)
	check(p.skills.made("rending_claws").get("signs", []).has("blood"), "an enhanced one carries them")
	# its colour: the enhancement's own, else that of what it does; and an item that gives all four leaves the picked one its colour
	var raw: Dictionary = SkillsData.of("druid").filter(func(s: Dictionary) -> bool: return s.id == "crushing_paws")[0]
	var plain: Color = raw.col
	tree.own["crushing_paws:1"] = true
	tree.pick["crushing_paws"] = 1
	p.skills.setup("druid", tree)
	check(p.skills.made("crushing_paws").col != plain and raw.col == plain, "one without a colour of its own takes that of what it does")
	for c in ["mage", "knight"]: for s in SkillsData.of(c): for r in s.runes:
		if s.col == SkillsData.FIRE and RuneFx.hue(s, RuneFx.signs(s, r)) != s.col: check(false, "fire stays fire: %s" % r.name)
	p.skills.tunes = [{"spell": "rending_claws", "all": true}]
	p.skills.setup("druid", tree)
	check(p.skills.made("rending_claws").col == raw_col("rending_claws", 0), "with all four at once the picked one gives the colour")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails else 0)
