extends SceneTree
## docs/ENEMIES.md, docs/MAPS.md, docs/BOSSES.md: everyone and every place there is, read from the game's own data. godot --headless --path . -s tools/world_lists.gd
const FIGHTS := {"melee": "fights hand to hand", "ranged": "shoots from afar", "charger": "charges at you in a straight line", "lobber": "throws things that burst where you stand", "burst": "runs at you and blows itself up",
	"leap": "jumps onto the spot where you stood", "beam": "aims a burning beam at you", "quake": "strikes the ground all around itself", "blink": "vanishes and appears behind you", "call": "breeds small ones and spits", "mend": "heals the others and throws fire"}
const TRICKS := {"wall": "raises its guard, comes on and rams you", "roll": "rolls away and shoots at once", "howl": "howls, and its pack gets faster", "rock": "tears a boulder out of the ground and throws it", "frenzy": "goes into a frenzy when nearly dead",
	"dig": "digs itself in and comes up under you", "shade": "fades, runs round you and strikes from the side", "part": "vanishes and leaves a blast behind", "volley": "fires a ring of shots all round", "split": "splits into two smaller ones when slain"}
const KIND := {"cave": "caves", "dungeon": "halls and corridors", "open": "open country", "court": "courtyards", "plain": "open country", "isles": "islands over an abyss", "stacks": "rows of shelves", "city": "streets and yards", "warren": "winding tunnels", "strand": "beaches between cliffs and sea, or one wide bay", "mire": "islets joined by plank walks, or a fen full of ponds", "caldera": "arcs of lava with a rock bridge each, or the crater itself",
	"trench": "trenches between shell holes, or the open battlefield", "steps": "terraces and stairs, narrow or broad", "wheel": "rings and spokes of a machine, or its great dial"}
func _out(file: String, t: String) -> void: FileAccess.open("res://docs/" + file, FileAccess.WRITE).store_string(t)
func _init() -> void:
	var home := {}; var guest := {}; var elite := {}
	for f: Dictionary in FloorsData.FLOORS:
		for id in f.get("enemies", []): if not home.get(id, []).has(f.name): home[id] = home.get(id, []) + [f.name]
		for id in f.get("guests", []): guest[id] = guest.get(id, []) + [f.name]
		if f.has("elite"): elite[f.elite] = elite.get(f.elite, []) + [f.name]
	var t := "# All enemies\n\nMade by tools/world_lists.gd from the game's data: %d creatures, %d powers an elite can have.\n\n| | Enemy | How it fights | Its trick | Where it lives |\n|---|---|---|---|---|\n" % [EnemiesData.ENEMIES.size(), AffixData.POWERS.size()]
	var i := 0
	for id: String in EnemiesData.ENEMIES:
		i += 1
		var d: Dictionary = EnemiesData.ENEMIES[id]
		var at: Array = home.get(id, []) + guest.get(id, []).map(func(q): return q + " (guest)") + elite.get(id, []).filter(func(q): return not home.get(id, []).has(q)).map(func(q): return q + " (heavy)")
		t += "| %d | **%s** | %s | %s | %s |\n" % [i, d.name, FIGHTS[d.behavior], TRICKS.get(FoeTricks.OF.get(id, ""), "-"), ", ".join(at)]
		print("E %d|%s|%s|%s" % [i, d.name, FIGHTS[d.behavior], ", ".join(at)])
	t += "\n## Thieves\n\nThey never fight. They run with a sack of loot and vanish after a while.\n\n"
	for k in Debtor.KINDS: t += "- **%s**\n" % Debtor.KINDS[k].name
	t += "\n## What elites can do\n\nA leader has several of these powers and a guard of its own kind; champions come in threes.\n\n| Power | What it does |\n|---|---|\n"
	for k in AffixData.POWERS: t += "| **%s** | %s |\n" % [AffixData.POWERS[k].name, AffixData.POWERS[k].text]
	_out("ENEMIES.md", t)
	t = "# All maps\n\nMade by tools/world_lists.gd from the game's data: %d places. A rift has up to five of them, two or three open, the rest mazes.\n\n| | Map | What it is | Shape | Danger on the floor | What strikes from above or below | Enemies | Guardians |\n|---|---|---|---|---|---|---|---|\n" % FloorsData.FLOORS.size()
	for n in FloorsData.FLOORS.size():
		var f: Dictionary = FloorsData.FLOORS[n]
		var who := func(l: Array) -> String: 
			var names := []
			for q in l: if not EnemiesData.ENEMIES[q].name in names: names.append(EnemiesData.ENEMIES[q].name)
			return ", ".join(names)
		var boss := ", ".join((BossesData.HOME[n] as Array).map(func(b): return BossesData.BOSSES[b].name))
		t += "| %d | **%s** | %s | %s | %s | %s | %s. Guests: %s | %s |\n" % [n + 1, f.name, f.tag, KIND.get(f.layout, f.layout), f.get("hazard", {}).get("name", "-"), f.get("strike", {}).get("name", "-"), who.call(f.enemies), who.call(f.get("guests", [])), boss]
		print("F %d|%s|%s|%s|%s|%s" % [n + 1, f.name, f.tag, KIND.get(f.layout, f.layout), f.get("hazard", {}).get("name", "-"), boss])
	_out("MAPS.md", t)
	t = "# All bosses\n\nMade by tools/world_lists.gd from the game's data: %d guardians, each with three moves nobody else has.\n\n| | Boss | Where it waits | Its own moves |\n|---|---|---|---|\n" % BossesData.BOSSES.size()
	i = 0
	for id: String in BossesData.BOSSES:
		i += 1
		var at := range(FloorsData.FLOORS.size()).filter(func(n): return BossesData.HOME[n].has(id)).map(func(n): return FloorsData.FLOORS[n].name)
		var own := BossMoves.MOVES.values().filter(func(m): return m[0] == id).map(func(m): return (m[1] as String).capitalize() if false else (m[1] as String).substr(0, 1) + (m[1] as String).substr(1).to_lower())
		t += "| %d | **%s** | %s | %s |\n" % [i, BossesData.BOSSES[id].name, ", ".join(at), "; ".join(own)]
		print("B %d|%s|%s|%s" % [i, BossesData.BOSSES[id].name, ", ".join(at), "; ".join(own)])
	_out("BOSSES.md", t)
	quit()
