extends RefCounted
## How the balance tests' bot plays a class: which four spells he lays on his bar for a set, and which he casts next.

## The spells a set speaks of come first, then the class's own four.
static func bar(cls: String, sid: String = "") -> Array:
	var out: Array = []
	var add := func(who: String) -> void:
		for s in SkillsData.of(cls):
			if SkillsData.meant(who, s) and who != "*":
				if not out.has(s.id): out.append(s.id)
				if who.begins_with("tag:"): return
	if sid != "":
		for tier in LegendData.SETS[sid]:
			for p in tier:
				if p.has("tune"): add.call(p.tune.spell)
				for k in ["of", "play"]: if p.has(k): add.call(p[k])
				if p.get("by", "plain") != "plain": add.call(p.by)
				for k in ["while", "need"]:
					if p.get(k, "") in ["bear", "wolf", "stag"]: add.call(p[k] + "_shape")
					if p.get(k, "") == "great": add.call("tag:great")
				if p.get("per", "") == "ally" or p.get("mimic", "") == "ally": add.call("tag:summon")
				if p.get("per", "") == "sentry": add.call("watcher")
	# a shape first, then what stands by him, the great spell; last what he throws all the time
	out = out.slice(0, 4)
	for id in ClassData.get_def(cls).bar + SkillsData.of(cls).map(func(s): return s.id):
		if out.size() < 4 and not out.has(id) and not (SkillsData.find(id).shape == "form" and out.any(func(o): return SkillsData.find(o).shape == "form")): out.append(id)
	return out

## Casts the best that can be cast now. to: where the foe stands from him.
static func cast(p: Player, to: Vector2) -> bool:
	var sk := p.skills
	var order := range(sk.bar.size())
	var rank := func(i: int) -> int:
		var s := sk.def(i)
		return 0 if s.shape == "form" else 1 if s.shape in ["hunt", "sentry"] else 2 if s.tag == "great" else 3 if s.shape in ["cry", "smoke"] else 4 if s.tag == "power" else 5
	order.sort_custom(func(a: int, b: int) -> bool: return rank.call(a) < rank.call(b))
	for i in order:
		var s := sk.def(i)
		if s.is_empty() or sk.missing(i) != "": continue
		if s.shape == "form" and sk.form == s.form: continue
		if s.shape == "hunt" and sk._bands.has(s.id): continue
		if s.shape == "sentry" and sk.sentries() >= int(s.get("max", 1)): continue
		if s.shape in ["whirl", "strafe", "ray"] and sk.whirling(): continue
		if s.shape == "cry" and sk._cries.has(s.id): continue
		if s.has("shelter") and sk.player.mods.layer("shelter") == s.shelter: continue
		if rank.call(i) == 5 and p.weapons.power < minf(maxf((s.cost as float) * 1.4, 30.0), 90.0): continue
		if sk.cast(i, to): return true
	return false
