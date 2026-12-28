class_name RuneFx
extends RefCounted
## What an enhancement does, seen: on him (shields for armour, thorns, wind at his feet, blood that comes back to him ...) and on whom it strikes
## (frost, flame, lightning, venom, a heavier blow). Which of them, the enhancement's own numbers say (signs), so a new one needs nothing here.

const BOONS: Dictionary = {"guard": "guard", "max_health": "guard", "thorns": "thorns", "thorn_chill": "thorns", "lifesteal": "blood", "regen": "life", "move_speed": "wind", "dodge": "wind",
	"attack_speed": "haste", "special_cd": "haste", "damage": "might", "skill_dmg": "might", "crit": "might", "crit_dmg": "might", "minion_dmg": "might", "splash": "might",
	"power_regen": "well", "power_gain": "well", "cost_red": "well", "free": "wind"}
const COLS: Dictionary = {"guard": Color(1.0, 0.76, 0.36), "thorns": Color(0.72, 0.8, 0.95), "blood": Color(1.0, 0.1, 0.12), "life": Color(0.4, 1.0, 0.45), "wind": Color(0.6, 0.85, 1.0),
	"haste": Color(1.0, 0.85, 0.35), "might": Color(1.0, 0.36, 0.1), "well": Color(0.35, 0.6, 1.0), "time": Color(0.72, 0.6, 1.0), "ready": Color(1.0, 0.55, 0.2)}
## The colour it gives a spell that has none of its own for this enhancement: what it does is to be told from afar. (guard is not gold here: half the knight's spells are)
const HUES: Dictionary = {"guard": Color(0.4, 0.7, 1.0), "thorns": Color(1.0, 0.42, 0.34), "blood": SkillsData.BLOOD, "life": Color(0.35, 1.0, 0.45), "wind": Color(0.45, 1.0, 0.85), "haste": Color(0.4, 0.95, 1.0),
	"might": Color(1.0, 0.45, 0.14), "well": Color(0.35, 0.55, 1.0), "time": Color(0.74, 0.58, 1.0), "ready": Color(1.0, 0.6, 0.25), "on_stun": SkillsData.THUNDER, "on_chill": SkillsData.FROST, "on_burn": SkillsData.FIRE,
	"on_poison": SkillsData.VENOM, "on_weak": SkillsData.SHADE, "on_doom": SkillsData.BLOOD, "on_feed": SkillsData.BLOOD}
const LASTS: Array[String] = ["guard", "thorns", "blood", "wind", "haste", "might"]      ## these lie upon him as long as the gift does; the others are one moment
const BRANDS: Dictionary = {"burst": "on_burn", "spread": "on_poison", "weak": "on_weak", "feed": "on_feed"}
const SHOWN: Array[String] = ["shape", "n", "times", "forks", "kind", "leaves", "also", "trail", "look", "turns", "answer", "salvo", "aura", "arc", "heads", "max", "shards", "back", "hunts", "seek", "round", "end",
	"r", "w", "size", "hit_r", "below", "saves", "wait"]      ## what can be seen by itself: another shape, more of them, larger, something left behind

## What there is to see of enhancement `rune` of the spell `raw`: first what lies on him, then ("on_...") what befalls those it strikes.
static func signs(raw: Dictionary, rune: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var add := func(q: String) -> void: if not out.has(q): out.append(q)
	var much := {}
	for from in ["mods", "gift", "shelter"]:
		for k in rune.get(from, {}):
			var more: float = (rune[from][k] as float) - (raw.get(from, {}).get(k, 0.0) as float)
			if more > 0.001:
				var q: String = "might" if (k as String).begins_with("el_") else BOONS.get(k, "")
				if q != "": much[q] = maxf(much.get(q, 0.0) as float, more * (12.0 if k in ["lifesteal", "regen"] else 0.05 if k == "power_regen" else 1.0))
	if rune.has("ward") or rune.has("grace"): much["guard"] = 1.0
	if rune.has("heal") or rune.has("mend"): much["life"] = 1.0
	var by := much.keys()
	by.sort_custom(func(a: String, b: String) -> bool: return much[a] > much[b])      # what it gives most of comes first
	for q in by: add.call(q)
	if rune.has("grows"): add.call("might")
	if rune.has("gain") or (rune.get("cost", 999.0) as float) < (raw.get("cost", 0.0) as float): add.call("well")
	if rune.has("next"): add.call("ready")
	if rune.has("cools") or rune.has("frees") or rune.has("charges") or (rune.get("cd", 999.0) as float) < (raw.get("cd", 0.0) as float) \
			or (not rune.has("shape") and rune.has("dur") and (rune.dur as float) > (raw.get("dur", 0.0) as float)): add.call("time")
	for w in (rune.get("sway", "") as String).split(" ", false): add.call("on_" + ("poison" if w == "plague" else w))
	for w in (rune.get("brand", "") as String).split(" ", false): add.call(BRANDS.get(w, "on_burn"))
	if rune.has("venom"): add.call("on_poison")
	if rune.has("hold"): add.call("on_stun")
	if (rune.get("kb", 0.0) as float) > (raw.get("kb", 0.0) as float): add.call("on_push")
	if rune.has("pull") or (rune.get("kb", 0.0) as float) < 0.0: add.call("on_pull")
	if (rune.get("pierce", 0) as int) > (raw.get("pierce", 0) as int): add.call("on_through")
	if not rune.has("shape") and (rune.get("mult", 0.0) as float) >= (raw.get("mult", 0.0) as float) * 1.2 and rune.has("mult"): add.call("on_force")
	if much.has("blood"): add.call("on_feed")
	return out

## The spell's colour under these signs: an element it strikes with speaks louder than a gift. Fire stays fire and ice ice: only light, steel, stone and wind
## take another's colour; and that it is ready sooner or lasts longer colours only what lies upon him.
static func hue(s: Dictionary, shown: Array[String]) -> Color:
	var col: Color = s.col
	if not col in [SkillsData.HOLY, SkillsData.STEEL, SkillsData.STONE, SkillsData.AIR]: return col
	for q in ["on_burn", "on_chill", "on_poison", "on_stun"] + shown:
		if shown.has(q) and HUES.has(q) and (s.shape == "cry" or not q in ["time", "well", "ready"]): return col.lerp(HUES[q] as Color, 0.62)
	return col

static func tint(q: String, s: Dictionary) -> Color:
	return (COLS[q] as Color).lerp(s.get("col", Color.WHITE) as Color, 0.25)

## The spell is cast. on(): while what it gives him lasts (empty: a moment only). worn: what of this he has about him already.
static func cast(sp: Spells, who: Node2D, s: Dictionary, on: Callable, worn: Dictionary) -> void:
	var n := 0
	for q in s.signs as Array[String]:
		if q.begins_with("on_"): continue
		n += 1
		if n > 2: return      # more would hide him
		var c := tint(q, s)
		if q in LASTS:
			if is_instance_valid(worn.get(q)) and not (worn[q] as Node).is_queued_for_deletion(): continue
			var till := Time.get_ticks_msec() + 1400
			worn[q] = _wear(sp, who, q, c, on if on.is_valid() else func() -> bool: return Time.get_ticks_msec() < till)
		else: _moment(sp, who, q, c)

static func _moment(sp: Spells, who: Node2D, q: String, c: Color) -> void:
	var p := who.global_position
	match q:
		"life":      # it grows up round him and goes into him
			sp.column(p, 74.0, 300.0, c, 0.9)
			sp.ring(p, 74.0, c, 0.45)
			for i in 9: thread(sp, p + Vector2.from_angle(TAU * i / 9.0) * 78.0, 2.0, who, 60.0, 5.0, c, 0.5 + 0.05 * i, 40.0)
			sp.sparks(p, 20.0, 18, 70.0, c.lightened(0.3), Vector2.ZERO, 0.9)
		"well":      # power streams back to him
			for i in 10: thread(sp, p + Vector2.from_angle(TAU * i / 10.0 + randf() * 0.4) * randf_range(90.0, 140.0), randf_range(4.0, 110.0), who, 46.0, 4.5, c, randf_range(0.3, 0.55), 30.0)
			sp.star(p, 46.0, 46.0, c, 0.3)
			sp.stage.spark(p, c, 230.0, 2.0, 0.4)
		"time": _clock(sp, who, c)
		"ready":      # the next one is laid ready: it gathers in his hand
			for i in 8: thread(sp, p + Vector2.from_angle(TAU * i / 8.0) * 64.0, 90.0, who, 62.0, 5.0, c, 0.32, 26.0)
			sp.star(p, 62.0, 74.0, c, 0.42)
			sp._billow("film:flame", p, 64.0, 34.0, Color(c, 0.9), 0.5)

## A dial of light at his feet, its hours going out one after the other: he has it again sooner.
static func _clock(sp: Spells, who: Node2D, c: Color) -> void:
	var hub := Node3D.new()
	for i in 12:
		var a := TAU * i / 12.0
		hub.add_child(sp._piece(Spells.mesh("block"), Spells._stuff(c, 2.2, 0.3), Vector3(cos(a), 0.0, sin(a)) * 62.0 * Spells.U, Vector3(0.13 if i % 3 == 0 else 0.07, 0.02, 0.03), Vector3(0, -a, 0)))
	var arm := Node3D.new()
	arm.add_child(sp._piece(Spells.mesh("block"), Spells._stuff(c.lightened(0.3), 2.8, 0.3), Vector3(26.0 * Spells.U, 0, 0), Vector3(52.0 * Spells.U, 0.02, 0.035)))
	hub.add_child(arm)
	var at := [who.global_position]
	sp._show(hub, 0.75, func(n: Node3D, k: float) -> void:
		if is_instance_valid(who): at[0] = Stage.where(who)
		n.position = Stage.at(at[0], 2.0)
		n.scale = Vector3(1.0, 1.0, Auras.SQUASH) * (1.0 + 0.15 * k)
		arm.rotation.y = -TAU * k * k
		for i in 12: (n.get_child(i) as Node3D).visible = i >= int(k * 12.5))
	for m in hub.find_children("*", "GeometryInstance3D", true, false): (m as GeometryInstance3D).layers = 1
	sp.ring(who.global_position, 66.0, c, 0.4)

static func _wear(sp: Spells, who: Node2D, q: String, c: Color, on: Callable) -> Node3D:
	var hub := Node3D.new()
	var p := who.global_position
	var beat := [0.0]
	match q:
		"guard":      # three shields of light turn about him
			for i in 3:
				var a := TAU * i / 3.0
				var one := OathFx.arm(sp, "shield", 0.6, c, 1.7)
				one.position = Vector3(cos(a), 0, sin(a)) * 50.0 * Spells.U + Vector3(0, Spells.high(20.0), 0)
				one.rotation.y = -a
				hub.add_child(one)
			sp.ring(p, 84.0, c, 0.4)
			sp.star(p, 46.0, 60.0, c, 0.25)
			return sp._worn(who, hub, 0.0, on, func(w: Node2D, delta: float) -> void:
				hub.rotation.y -= delta * 1.9
				if randf() < delta * 6.0: sp.sparks(w.global_position, randf_range(20.0, 70.0), 1, 50.0, c, Vector2.ZERO, 0.5))
		"thorns":      # a girdle of points, all outward
			var steel := Spells._stuff(c.darkened(0.15), 0.5, 0.2, 0.9)
			for row in 2:
				for i in 9:
					var a := TAU * (i + 0.5 * row) / 9.0
					var one := sp._piece(Spells.mesh("spike"), steel, Vector3(cos(a), 0, sin(a)) * (52.0 - 7.0 * row) * Spells.U + Vector3(0, Spells.high([26.0, 58.0][row]), 0), Vector3.ONE)
					one.basis = Basis(Vector3(sin(a), 0, -cos(a)), 1.25) * Basis.from_scale(Vector3(0.095, 0.38 - 0.06 * row, 0.095))
					hub.add_child(one)
			sp.spikes(p, 62.0, 9, 46.0, c.darkened(0.2), 0.4, 0.5)
			return sp._worn(who, hub, 0.0, on, func(w: Node2D, delta: float) -> void:
				hub.rotation.y += delta * 2.4
				if randf() < delta * 7.0: sp.sparks(w.global_position, randf_range(20.0, 66.0), 1, 60.0, Color.WHITE, Vector2.ZERO, 0.25))
		"blood":      # it comes to him out of the floor and from everyone he strikes (struck)
			for i in 2: hub.add_child(_streak(sp, 38.0 + 10.0 * i, 3.5, c, 16.0 + 40.0 * i, 0.4 * (1 - 2 * i)))
			sp.wisp(p, 44.0, 80.0, c, 0.5)
			return sp._worn(who, hub, 0.0, on, func(w: Node2D, delta: float) -> void:
				for i in 2: (hub.get_child(i) as Node3D).rotate_object_local(Vector3.UP, delta * (3.4 - 7.2 * i))
				beat[0] -= delta
				if beat[0] > 0.0: return
				beat[0] = 0.13
				thread(sp, w.global_position + Vector2.from_angle(randf() * TAU) * 70.0, 2.0, w, 52.0, 3.5, c, 0.45, 30.0))
		"wind":      # it runs round his feet and tears behind him
			for i in 3: hub.add_child(_streak(sp, 34.0 + 11.0 * i, 3.0, c, 5.0 + 11.0 * i, 0.12 * (i - 1)))
			sp.wisp(p, 20.0, 74.0, c, 0.4)
			sp.smoke(p, 6.0, 6, 60.0, Color(0.75, 0.8, 0.85, 0.3), 0.6)
			return sp._worn(who, hub, 0.0, on, func(w: Node2D, delta: float) -> void:
				for i in 3: (hub.get_child(i) as Node3D).rotate_object_local(Vector3.UP, delta * (8.0 + 2.0 * i))
				beat[0] -= delta
				if beat[0] > 0.0: return
				beat[0] = 0.1
				sp.smoke(w.global_position + Vector2(randf_range(-16, 16), 6), 6.0, 2, 26.0, Color(0.75, 0.82, 0.9, 0.22), 0.5)
				var going: Vector2 = w.velocity if w is CharacterBody2D else Vector2.ZERO
				if going.length() > 80.0: sp.wisp(w.global_position - going.normalized() * 26.0, 30.0, 34.0, c, 0.3))
		"haste":      # bands of light that whirl about his arms, too quick for the eye
			for i in 2: hub.add_child(_streak(sp, 33.0, 2.6, c, 40.0 + 20.0 * i, 0.5 * (1 - 2 * i)))
			sp.star(p, 50.0, 56.0, c, 0.22)
			return sp._worn(who, hub, 0.0, on, func(w: Node2D, delta: float) -> void:
				for i in 2: (hub.get_child(i) as Node3D).rotate_object_local(Vector3.UP, delta * (15.0 - 30.0 * i))
				if randf() < delta * 14.0: sp.sparks(w.global_position, randf_range(34.0, 66.0), 1, 70.0, c.lightened(0.3), Vector2.ZERO, 0.22))
		_:      # might: he burns with it
			sp.cracks(p, 74.0, c, 1.6)
			sp.flash(p, 46.0, 40.0, c, 0.14)
			return sp._worn(who, hub, 0.0, on, func(w: Node2D, delta: float) -> void:
				beat[0] -= delta
				if beat[0] > 0.0: return
				beat[0] = 0.12
				sp._billow("film:flame", w.global_position + Vector2([-19.0, 19.0, 0.0][randi() % 3], -5.0), randf_range(34.0, 78.0), randf_range(16.0, 24.0), Color(c, 0.6), 0.36, 0.7)
				sp.sparks(w.global_position, randf_range(30.0, 90.0), 1, 46.0, c.lightened(0.25), Vector2.ZERO, 0.6))
	return null

## A piece of a band, up px above the floor, tipped by lean: turned quickly it is a streak.
static func _streak(sp: Spells, r: float, tall: float, c: Color, up: float, lean: float) -> Node3D:
	var n := Auras.band(sp, r, tall, c, 0.55, 0, 2.0)
	n.position.y = Spells.high(up)
	n.rotation = Vector3(lean, randf() * TAU, lean * 0.6)
	return n

## A thread of light from a place into someone, bent on its way.
static func thread(sp: Spells, a: Vector2, ha: float, who: Node2D, hb: float, w: float, c: Color, sec: float, bend: float) -> void:
	if sp._live.size() - sp._words > Spells.MOST: return
	var to := [Stage.where(who)]
	var side := bend * (1.0 if randf() < 0.5 else -1.0)
	var at := func(e: float) -> Array:
		var b: Vector2 = to[0]
		return [a.lerp(b, e) + (b - a).orthogonal().normalized() * side * sin(PI * e), lerpf(ha, hb, e) + 26.0 * sin(PI * e)]
	sp._put(Spells.mesh("tail"), Spells._mat("tail"), a, ha, sec, func(m: MeshInstance3D, k: float) -> void:
		if is_instance_valid(who): to[0] = Stage.where(who)
		var head: Array = at.call(minf(k * k * 0.6 + k * 0.4 + 0.04, 1.0))
		var tail: Array = at.call(maxf(k * k * 0.6 + k * 0.4 - 0.2, 0.0))
		Spells.span(m, tail[0], tail[1], head[0], head[1], w), c)

static var _seen: Dictionary = {}      ## foe -> when it last showed what befell it: a storm of small blows would bury it
static var _wave: Array[int] = [0, 0]      ## when the present blow began, and how many have shown it: a blow among forty shows it on ten
## It has struck t.
static func struck(sp: Spells, who: Node2D, t: Node2D, s: Dictionary) -> void:
	if sp._live.size() - sp._words > Spells.MOST: return
	var id := t.get_instance_id()
	var now := Time.get_ticks_msec()
	if now - (_seen.get(id, -9999) as int) < 380: return
	if now - _wave[0] > 120: _wave = [now, 0]
	_wave[1] += 1
	if _wave[1] > 10: return
	if _seen.size() > 300: _seen.clear()
	_seen[id] = now
	var p := t.global_position
	var d := (p - who.global_position).normalized() if p.distance_to(who.global_position) > 4.0 else Vector2.RIGHT
	var c: Color = s.get("col", Color.WHITE)
	var n := 0
	for q in s.signs as Array[String]:
		if not q.begins_with("on_"): continue
		n += 1
		if n > 2: return
		match q:
			"on_stun":
				for i in 3: sp.beam(p + Vector2(randf_range(-26, 26), 0), randf_range(50.0, 96.0), p + Vector2(randf_range(-26, 26), 4), 3.0, 3.5, SkillsData.THUNDER, 0.24, 26.0)
				sp.star(p, 66.0, 54.0, SkillsData.THUNDER, 0.26)
			"on_chill":
				sp.spikes(p, 26.0, 5, 42.0, Color(0.62, 0.85, 1.0), 0.35, 0.7)
				sp.smoke(p, 12.0, 3, 40.0, Color(0.75, 0.9, 1.0, 0.3), 0.7)
			"on_burn":
				for i in 2: sp._billow("film:flame", p + Vector2(-12 + 24 * i, 4), 30.0 + 14.0 * i, 34.0, Color(SkillsData.FIRE, 0.85), 0.5 + 0.1 * i)
				sp.sparks(p, 30.0, 7, 70.0, SkillsData.FIRE.lightened(0.2), Vector2.ZERO, 0.6)
			"on_poison":
				sp.smoke(p, 20.0, 5, 44.0, Color(0.25, 0.55, 0.12, 0.5), 0.9)
				sp.wisp(p, 40.0, 42.0, SkillsData.VENOM, 0.5)
				sp.sparks(p, 24.0, 8, 46.0, SkillsData.VENOM, Vector2.ZERO, 0.8)
			"on_weak":
				sp.smoke(p, 44.0, 4, 40.0, Color(0.1, 0.05, 0.16, 0.6), 0.8)
				sp.wisp(p, 54.0, 46.0, SkillsData.SHADE, 0.45)
			"on_doom":
				for i in 5: thread(sp, p + Vector2.from_angle(TAU * i / 5.0) * 62.0, 80.0, t, 40.0, 4.5, SkillsData.BLOOD, 0.34, 22.0)
				sp.star(p, 40.0, 50.0, SkillsData.BLOOD, 0.3)
			"on_force":      # it lands with more behind it: the floor gives
				sp.ring(p, 58.0, c, 0.3)
				sp.cracks(p, 50.0, c, 1.4)
				sp.rubble(p, 5, 54.0, 4.5)
				sp.star(p, 36.0, 72.0, c, 0.22)
			"on_push":
				sp.thrust(p, d, 96.0, 30.0, c, 0.26)
				sp.smoke(p + d * 40.0, 10.0, 4, 44.0, Color(0.6, 0.58, 0.55, 0.34), 0.6)
			"on_pull": for i in 3: thread(sp, p + Vector2(0, -10 + 10 * i), 20.0 + 20.0 * i, who, 40.0, 5.0, c, 0.3, 14.0)
			"on_feed": for i in 3: thread(sp, p, 30.0 + 14.0 * i, who, 50.0, 6.0, COLS.blood as Color, 0.36 + 0.07 * i, 44.0)
			"on_through": sp.thrust(p + d * 14.0, d, 130.0, 13.0, c, 0.2, 34.0)
