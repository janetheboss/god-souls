extends SceneTree
## Every spell and enhancement says what it does, with the numbers it really has, and all of it fits where it stands.
var failures := 0
func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL  ", what])
	if not ok: failures += 1

## Whoever changes one of these says so, with the number itself.
const TOLD: Array[String] = ["mult", "cost", "cd", "gain", "times", "charges", "forks", "max", "heads", "heal", "ward", "hide", "end", "shards"]
const SWAYS: Dictionary = {"burn": ["{burns}"], "poison": ["{poisons}"], "plague": ["{poisons}"], "stun": ["{stuns}", "{stun}", "{stun_}"], "chill": ["{chills}"], "weak": ["{weakens}"], "brand": ["{brand}"], "doom": ["{doom}"]}

func _initialize() -> void:
	var digits := RegEx.create_from_string("[0-9]")
	var hole := RegEx.create_from_string("\\{[^}]*\\}")
	var bad := []
	var small := []
	var n := 0
	for close in [false, true]:
		var words: Dictionary = SpellWords.CLOSE if close else SpellWords.TEXT
		var ids: Array = CloseData.SPELLS.keys() if close else ClassData.ORDER.reduce(func(a: Array, c: String) -> Array: return a + SkillsData.of(c).map(func(s: Dictionary) -> String: return s.id), [])
		if words.size() != ids.size(): bad.append("%d told, %d there are" % [words.size(), ids.size()])
		for id in ids:
			var raw: Dictionary = CloseData.SPELLS[id] if close else SkillsData.find(id)
			if not words.has(id) or (words[id] as Array).size() != 1 + SkillsData.RUNES:
				bad.append("%s: not all told" % id)
				continue
			for k in range(-1, SkillsData.RUNES):
				n += 1
				var t: String = words[id][k + 1]
				var who := "%s%s %d" % ["close " if close else "", id, k]
				var said := SpellWords.text(raw) if k < 0 else SpellWords.says(raw, k)
				if digits.search(hole.sub(t, "", true)) != null: bad.append("%s: a number of its own" % who)
				if said.contains("{") or said.contains("?") or said.contains("inf") or said.contains("nan"): bad.append("%s: %s" % [who, said])
				if k >= 0:
					for q in TOLD:
						if (raw.runes[k] as Dictionary).has(q) and raw.runes[k][q] != raw.get(q) and not t.contains("{%s}" % q) and not (q == "cd" and (raw.runes[k].cd as float) < 0.5) and (raw.runes[k][q] as float) > 0.0 and not (q == "times" and raw.runes[k][q] == 1): bad.append("%s: says nothing of %s %s" % [who, q, raw.runes[k][q]])
				# and what comes with it: the splinters, the trail, the answer
				for part in ["leaves", "also", "answer", "salvo", "trail"]:
					var d: Dictionary = (raw if k < 0 else raw.runes[k]).get(part, {})
					if k >= 0 and d == raw.get(part, {}): continue
					for how in (d.get("sway", "") as String).split(" ", false):
						if not SWAYS[how].any(func(h: String) -> bool: return t.contains(h)): bad.append("%s: says nothing of %s in %s" % [who, how, part])
				for how in ((raw if k < 0 else raw.runes[k]).get("sway", "") as String).split(" ", false):
					if not SWAYS[how].any(func(h: String) -> bool: return t.contains(h)) and not (k >= 0 and how in (raw.get("sway", "") as String).split(" ")): bad.append("%s: says nothing of %s" % [who, how])
				# the altar, the guide
				var at := [[16, Vector2(548, 72)], [15, Vector2(660, 63)]] if k < 0 else [[15, Vector2(470, 52)], [14, Vector2(312, 73)]]
				if close: at = at.slice(0, 1)
				for f in at:
					var l := UiTheme.fit(("With The Phoenix Ledger on: " if close and k < 0 else "") + said, Color.WHITE, f[0], f[1])
					if not l.get_meta("fits") or l.get_theme_font_size("font_size") < 13: small.append("%s (%d letters, %s)" % [who, said.length(), f[1]])
					l.free()
	check(bad.is_empty(), "%d texts tell what the spells do, every number from the spell itself %s" % [n, bad])
	check(small.is_empty(), "and all stand in their fields in a size one can read %s" % [small])
	# what is told is what is done
	check(SkillRunner.AMBUSH == 1.0 + SpellWords.SAME.ambush and SkillRunner.DOOM_R == SpellWords.SAME.wound, "out of hiding, and at death, as told")
	var b: Dictionary = SkillsData.find("fireball")
	check(SpellWords.text(b).contains("%d%%" % roundi(b.mult * 100.0)) and SpellWords.says(b, 1).contains(GemData.num(b.runes[1].r / 50.0) + " m"), "a share as a share, a length in metres: %s" % SpellWords.says(b, 1))
	print("FAILURES: %d" % failures)
	quit(failures)
