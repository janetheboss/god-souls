extends SceneTree
## Writes docs/SPELLS.md, docs/SETS.md and docs/LEGENDARIES.md out of the game's own data. Run: godot --headless --path . -s tools/item_lists.gd
const HEAD := "Written by tools/item_lists.gd from the game's data. An item has no level: it is as strong from the first rift as from the last. Every copy also rolls **3 random stats** of its kind.\n\nSix in a hundred that fall in the first keystone rift are **ancient**: every stat half again as strong, and a fourth rolled one. Four in a thousand are **primal**: every stat 2.2 times as strong, five rolled ones, all perfect. Both fall more often with every level (about 45 and 8 in a hundred at level 150) and on the demon's terms, and hardly ever in the dungeon.\n\nNothing else falls: only legendaries and pieces of sets. Everything found lies in the chest in the lobby.\n"
func _init() -> void:
	var all := RelicsData.all()
	# --- spells
	var t := "# All spells\n\nWritten by tools/item_lists.gd from the game's data. Five classes, twelve or thirteen spells each, four of them on the bar and the class's dash always on Space; each spell has four enhancements, one in use at a time. The first of a spell costs %d shards, then %d, %d and %d. Damage is in seconds of plain blows: 100%% is what a second of striking deals.\n" % GemData.COST
	for c in ClassData.ORDER:
		var d := ClassData.get_def(c)
		t += "\n# %s, %s\n\n%s\n\nWeapons: %s.\n" % [d.name, d.title, d.blurb, ", ".join(WeaponsData.ORDER.filter(func(a): return all.keys().any(func(id): return all[id].weapon == a and RelicsData.class_of(id) == c)).map(func(a): return WeaponsData.get_def(a).family))]
		for s in SkillsData.of(c):
			t += "\n## %s\n\n%s, %s. %s, %s s cooldown%s. %s\n\n| Enhancement | What it changes |\n|---|---|\n" % [s.name, SkillsData.TAG_SAY[s.tag], s.get("el", "no element"), ("brings %d %s" if s.has("gain") else "%d %s") % [s.get("gain", s.cost), ClassData.fuel_of(c).name], GemData.num(s.cd), ", %d%% damage" % roundi(s.mult * 100.0) if s.get("mult", 0.0) > 0.0 else "", SpellWords.text(s)]
			for k in SkillsData.RUNES: t += "| **%s** | %s |\n" % [s.runes[k].name, SpellWords.says(s, k)]
	_write("SPELLS", t)
	# --- sets
	t = "# All sets\n\n" + HEAD + "\nA great set has eight pieces, each for another place, and **any six make it whole**. So a small set of two always fits beside it: leave out the two pieces that would sit in its places.\n"
	var kinds := ClassData.ORDER + [""]
	for c in kinds:
		ClassData.fuel = ClassData.fuel_of(c)
		t += "\n# %s\n" % (ClassData.get_def(c).name if c != "" else "Pairs for every class")
		for sid in RelicsData.SETS:
			var st: Dictionary = RelicsData.SETS[sid]
			if st.cls != c: continue
			t += "\n## %s\n\n| Piece | Slot | Stats |\n|---|---|---|\n" % st.name
			for id in all: if all[id].set == sid: t += "| **%s** | %s | %s |\n" % [all[id].name, WeaponsData.get_def(all[id].weapon).family if all[id].weapon != "" else RelicsData.KIND_NAME[all[id].kind], RelicsData.describe(RiftData.item_mods(id))]
			t += "\n"
			for i in (3 if LegendData.SETS.has(sid) else 1): t += "- **%d pieces:** %s\n" % [i * 2 + 2, Screens._tier_says(sid, i)]
	_write("SETS", t)
	# --- legendaries
	t = "# All legendaries\n\n" + HEAD
	for c in [""] + ClassData.ORDER:
		ClassData.fuel = ClassData.fuel_of(c)
		t += "\n# %s\n\n| Name | Slot | Stats | Power |\n|---|---|---|---|\n" % ("For every class" if c == "" else ClassData.get_def(c).name)
		for id in all:
			if all[id].set != "" or RelicsData.class_of(id) != c: continue
			t += "| **%s** | %s | %s | %s |\n" % [all[id].name, WeaponsData.get_def(all[id].weapon).family if all[id].weapon != "" else RelicsData.KIND_NAME[all[id].kind], RelicsData.describe(RiftData.item_mods(id)), ". ".join(LegendData.item_text(id))]
	t += "\n# The 3 random stats, by slot\n\n| Slot | Can roll (lowest to highest, before its rank) |\n|---|---|\n"
	for k in ItemData.POOL: t += "| %s | %s |\n" % [RelicsData.KIND_NAME[k], "; ".join((ItemData.POOL[k] as Array).map(func(s): return "%s to %s" % [RelicsData.describe({s: ItemData.RANGE[s][0] * RiftData.ITEM}), RelicsData.describe({s: ItemData.RANGE[s][1] * RiftData.ITEM})]))]
	_write("LEGENDARIES", t)
	quit()

func _write(n: String, t: String) -> void:
	var f := FileAccess.open("res://docs/%s.md" % n, FileAccess.WRITE)
	f.store_string(t)
	print(n, " ", t.count("\n"))
