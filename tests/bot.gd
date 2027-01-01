extends RefCounted
## How the balance tests' bot plays a class: which four spells he lays on his bar for a set, and which he casts next.

## The spells a set speaks of come first, then the class's own four.
static func bar(cls: String, sid: String = "") -> Array:
	var out: Array = []
	var add := func(who: String) -> void:
		for s in SkillsData.of(cls):
			if SkillsData.meant(who, s) and who != "*":
				if not out.has(s.id) and s.id != SkillsData.DASH[cls]: out.append(s.id)
				if who.begins_with("tag:"): return
	if sid != "" and LegendData.SETS[sid][0].any(func(q): return q.has("close")): out = ["fireball", "thunder_strike", "falling_sun", "ring_of_frost"]
	if sid != "":
		for tier in LegendData.SETS[sid]:
			for p in tier:
				if p.has("tune"): add.call(p.tune.spell)
				for id in p.get("lift", []): add.call(id)
				for k in ["of", "play"]: if p.has(k): add.call(p[k])
				if p.get("by", "plain") != "plain": add.call(p.by)
				for k in ["while", "need"]:
					for s in SkillsData.of(cls): if s.has("turns") and s.turns == p.get(k, "") and s.tag == "strike": add.call(s.id)
					if p.get(k, "") == "great": add.call("tag:great")
				if p.get("per", "") == "ally" or p.get("mimic", "") == "ally": add.call("tag:summon")
				if p.get("per", "") == "sentry": add.call("watcher")
	if sid != "" and LegendData.SETS[sid][0].any(func(q): return q.get("stack", "") == "element"): out = ["fireball", "ice_teeth", "leaping_light", "unmaking_ray"]
	# what stands by him first, then the great spell; last what he throws all the time
	out = out.slice(0, 4)
	if out.size() < 4:
		for s in SkillsData.of(cls): if s.has("gain") and s.tag == "strike" and not out.has(s.id): out.append(s.id)
	for id in ClassData.get_def(cls).bar + SkillsData.of(cls).map(func(s): return s.id):
		if out.size() < 4 and not out.has(id) and id != SkillsData.DASH[cls]: out.append(id)
	return out

## His dash: as often as it is ready if what he wears speaks of it, else only to come nearer.
static func dash(p: Player, to: Vector2) -> void:
	var s := p.skills.def(SkillsData.BAR)
	if p.skills.riding() or p.flying() or OS.has_environment("NODASH"): return
	if p.legend.powers.values().any(func(q): return q.get("while", "") == "ground" and not p.legend.holds("ground")) and range(p.skills.bar.size()).any(func(i): return p.skills.def(i).get("id", "") == "hallowed_ground" and p.skills.missing(i) == ""): return      # first the ground his set lives on
	var lives := p.legend.powers.values().any(func(q): return q.get("on", "") == "dash" or [q.get("of", ""), q.get("by", ""), (q.get("tune", {}) as Dictionary).get("spell", "")].any(func(who): return who in [s.id, "tag:move"]))
	if lives or to.length() > 300.0: p.try_dash(to)

## Casts the best that can be cast now. to: where the foe stands from him.
static func cast(p: Player, to: Vector2) -> bool:
	var sk := p.skills
	var order := range(sk.bar.size())
	var rank := func(i: int) -> int:
		var s := sk.def(i)
		return 6 if s.has("gain") and s.tag == "strike" else 1 if s.shape in ["hunt", "sentry"] else 2 if s.tag == "great" else 3 if s.shape in ["cry", "smoke", "vow"] else 4 if s.tag == "power" else 5
	order.sort_custom(func(a: int, b: int) -> bool: return rank.call(a) < rank.call(b))
	var turns := p.legend.powers.values().any(func(q): return q.get("on", "") == "change")      # his set lives on changing shape: first what he is not now
	if turns: order.sort_custom(func(a: int, b: int) -> bool: return int(sk.def(a).get("turns", "") == sk.form) * 10 + rank.call(a) < int(sk.def(b).get("turns", "") == sk.form) * 10 + rank.call(b))
	if p.legend.powers.values().any(func(q): return q.get("stack", "") == "element"):      # each element once, before one of them again
		var had: Dictionary = p.legend._stacks.get("element", [0, 0, {}])[2]
		order.sort_custom(func(a: int, b: int) -> bool: return had.get(sk.def(a).el, 0.0) < had.get(sk.def(b).el, 0.0))
	var saves := p.legend.powers.values().filter(func(q): return q.has("spend"))      # what is spent waits until there is enough of it
	for i in order:
		var s := sk.def(i)
		if s.is_empty() or sk.missing(i) != "": continue
		if saves.any(func(q): return SkillsData.meant(q.of, s) and p.legend.stack(q.spend) < 9): continue
		if s.shape == "vow" and not sk._vow.is_empty(): continue
		if sk.form != "" and not s.has("turns") and s.tag in ["strike", "power"] and p.legend.powers.values().any(func(q): return q.get("while", "") == sk.form): continue      # he stays the beast his set is about
		if s.has("gain") and s.tag == "strike" and p.weapons.power > 75.0 and not p.legend.powers.values().any(func(q): return q.get("stack", "") == "note"): continue      # (every cast is a note to the set that counts them)
		if s.shape == "hunt" and sk._bands.has(s.id): continue
		if s.shape == "sentry" and sk.sentries() >= int(s.get("max", 1)): continue
		if s.shape in ["whirl", "strafe", "ray"] and sk.whirling(): continue
		if s.shape == "cry" and sk._cries.has(s.id): continue
		if s.has("shelter") and sk.player.mods.layer("shelter") == s.shelter: continue
		if rank.call(i) == 5 and p.weapons.power < minf(maxf((s.cost as float) * 1.4, 30.0), 90.0): continue
		if sk.cast(i, to): return true
	return false
