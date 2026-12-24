extends SceneTree
## Writes docs/LEGENDARIES.md and docs/SETS.md from the game's own data. Run: godot --headless --path . -s tools/list_items.gd

func cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)

func _init() -> void:
	var all := RelicsData.all()
	var roll := "Every copy also rolls **3 random stats** from its slot's list at the bottom. All numbers are for item level 0. An item's stats grow by 1% for each level of the rift it dropped in (at level 100 they are doubled); counts like +1 projectile, special weapon effects and the powers do not grow. \"Damage\" in a power is a share of what one second of your plain attacks deals. \"Deal 50% more damage\" and \"take 50% less damage\" multiply on top of everything else.\n\nThe Reliquary (the altar) gives legendaries only, three a run; sets are won in the rift.\n"
	var pools := "\n## The 3 random stats, by slot\n\n| Slot | Can roll (lowest to highest at level 0) |\n|---|---|\n"
	for sl in ItemData.POOL:
		pools += "| %s | %s |\n" % [RelicsData.KIND_NAME[sl], ", ".join((ItemData.POOL[sl] as Array).map(func(st: String) -> String:
			var k := 1.0 if st in GemData.COUNTS or st == "nova" else 100.0
			return "%s (%s to %s%s)" % [GemData.STAT_TEXT.get(st, {"thunder": "chain lightning chance", "echo": "double hit chance", "nova": "damage of a burst when a foe dies"}.get(st, st)).replace("%s%% of damage dealt", "back a share of damage dealt").replace("%s%%", "").replace("%s", "").replace("%%", "").replace("-", "").strip_edges().replace("damage taken", "less damage taken").replace("ability cost", "lower ability cost").replace("cooldowns", "cooldowns shorter by").replace("potion cooldown", "potion cooldown shorter by").replace("dash cooldown", "dash cooldown shorter by"), GemData.num((ItemData.RANGE[st][0] as float) * k), GemData.num((ItemData.RANGE[st][1] as float) * k), "%" if k > 1.0 else ""]))]
	var out := "# All legendaries\n\n" + roll
	var n := 0
	var groups: Array = [["ring", "", "Rings"], ["amulet", "", "Amulets"], ["head", "", "Helms"], ["shoulders", "", "Shoulders"], ["torso", "", "Chest armour"], ["arm", "", "Arms (Witching Hour: left arm only)"], ["pants", "", "Belts"], ["legs", "", "Boots"]]
	for w in WeaponsData.ORDER:
		groups.append(["weapon", w, "%s (weapon)" % WeaponsData.get_def(w).family])
	for g in groups:
		out += "\n## %s\n\n| # | Name | Stats | Power |\n|---|---|---|---|\n" % g[2]
		for id in all:
			var d: Dictionary = all[id]
			if d.set == "" and (d.kind as String).trim_suffix("_l").trim_suffix("_r") == g[0] and d.weapon == g[1]:
				n += 1
				out += "| %d | **%s** | %s | %s |\n" % [n, d.name, cap(RelicsData.describe(d.mods)), ". ".join(LegendData.item_text(id))]
	_write("docs/LEGENDARIES.md", out + pools)
	var s := "# All sets\n\n" + roll
	var sets := 0
	var pieces := 0
	var order: Array = []
	for w in WeaponsData.ORDER + [""]:
		for sid in RelicsData.SETS:
			for id in all:
				if all[id].set == sid and all[id].weapon == w:
					order.append([w, sid])
					break
	var last := "-"
	for o in order:
		if o[0] != last:
			last = o[0]
			s += "\n# %s\n" % (WeaponsData.get_def(last).family if last != "" else "Pairs (any weapon, 2 pieces)")
		var st: Dictionary = RelicsData.SETS[o[1]]
		sets += 1
		s += "\n## %s\n\n| Piece | Slot | Stats |\n|---|---|---|\n" % st.name
		for id in all:
			if all[id].set == o[1]:
				pieces += 1
				s += "| **%s** | %s | %s |\n" % [all[id].name, RelicsData.KIND_NAME[all[id].kind], cap(RelicsData.describe(all[id].mods))]
		s += "\n"
		var i := 0
		for t in [["two", 2], ["four", 4], ["six", 6]]:
			if not (st[t[0]] as Dictionary).is_empty() or (i == 0 and LegendData.PAIRS.has(o[1])):
				var says: Array = [cap((RelicsData.TIER_TEXT[o[1]] as Array)[i] if RelicsData.TIER_TEXT.has(o[1]) else RelicsData.describe(st[t[0]]))]
				says.append(LegendData.tier_text(o[1], i))
				says = says.filter(func(t): return t != "")
				s += "- **%d pieces%s:** %s\n" % [t[1], " (%s)" % st.names[i] if st.has("names") else "", ". ".join(says)]
			i += 1
	_write("docs/SETS.md", s + pools)
	print("legendaries %d of %d, sets %d of %d, pieces %d of %d" % [n, all.values().filter(func(d): return d.set == "").size(), sets, RelicsData.SETS.size(), pieces, all.values().filter(func(d): return d.set != "").size()])
	quit()

func _write(path: String, text: String) -> void:
	var f := FileAccess.open("res://" + path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
