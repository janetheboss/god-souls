extends SceneTree
## What each six-piece set gathers and lets go (SetSigns): every one of them fills, is let go, hurts, and says so on its card.
## Run: godot --headless --fixed-fps 60 --path . -s tests/test_signs.gd [-- set ...]

var fails := 0
var rc: RunController
var p: Player
var rm: Room
var foes: Array = []
var _base := 0.0
## What the foes have lost since it was last set to nought, in seconds of plain blows. The sets' own effects are made a thousand times
## stronger here, so nothing else comes near.
var dealt: float:
	get: return (_lost() - _base) / p.weapons.second()
	set(_v): _base = _lost()

func _lost() -> float:
	return foes.filter(func(e) -> bool: return is_instance_valid(e)).reduce(func(a: float, e: Enemy) -> float: return a + 1e12 - e.health.current, 0.0)

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

## How much of a solid letter faces us.
func front(m: Mesh) -> float:
	var a := m.surface_get_arrays(0) if m.get_surface_count() > 0 else []
	if a.is_empty(): return 0.0
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var sum := 0.0
	for i in range(0, ix.size(), 3):
		if n[ix[i]].z > 0.9: sum += (v[ix[i + 1]] - v[ix[i]]).cross(v[ix[i + 2]] - v[ix[i]]).length() * 0.5
	return sum

## The figure that was hollow: the check must see it.
func broken_eight() -> Mesh:
	var m := TextMesh.new()
	m.text = "8"
	m.font = UiTheme.display()
	m.font_size = 48
	m.pixel_size = 1.0 / 48.0
	return m

func ticks(n: int) -> void:
	for i in n: await physics_frame

## The set worn to `n` pieces, nothing else, and six foes standing round him who neither move nor strike.
func scene(sid: String, n: int = 6) -> void:
	if rc != null: rc.queue_free(); await ticks(2)
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	var six := RewardRoller.missing(sid, {})
	rc.start(SaveService.defaults(), RelicsData.get_def(six[0]).weapon, 5)
	p = rc.player; rm = rc.room
	p.controls_enabled = false; p.health.god = true
	rm.packs.clear(); rm.kill_all(); rm._strike_t = 99999.0; rc.set_process(false)
	await ticks(2)
	for id in six.slice(0, n): rc.rs.equip(id, p)
	p.global_position = rm.arena_rect().get_center()
	foes.clear()
	for i in 6: foes.append(foe(p.global_position + Vector2.from_angle(TAU * i / 6.0) * 78.0))
	p.facing = Vector2.RIGHT
	dealt = 0.0
	await ticks(3)

func foe(at: Vector2) -> Enemy:
	var e := rm.add_enemy("cursed_sentinel", at)
	e.health.max_health = 1e12; e.health.current = 1e12
	e.def = e.def.duplicate(); e.def["speed"] = 0.0; e.cd = 9999.0
	return e

func plain(t: Enemy, n: int = 1) -> void:
	for i in n:
		p.weapons.hit_with(t, 10.0, p.global_position, "")
		await physics_frame

func use(slot: int, aim: Vector2 = Vector2(80, 0)) -> void:
	p.weapons.power = 100.0
	p.skills.cd.clear()
	for i in 60:
		if not p.flying() and not p.is_dashing(): break
		await physics_frame
	var ok := p.skills.cast(slot, aim)
	if not ok: check(false, "ability %d could be used (%s)" % [slot, p.skills.missing(slot)])
	await ticks(2)

func most() -> int:
	return foes.filter(func(e) -> bool: return is_instance_valid(e)).map(func(e: Enemy) -> int: return p.signs.count(e)).max()

## [what filled, what it dealt when let go]
func play(sid: String) -> Array:
	var s := p.signs
	var full := 0.0
	match sid:
		"berserker":
			await plain(foes[0], 20); full = s.have
			await use(3); await ticks(30)
			check(s.have < full, "the debt is paid")
		"cyber":
			await use(1); await ticks(20); full = most()
			dealt = 0.0
			await ticks(70)
			check(most() == 0 and p.skills.missing(1) == "", "the blade is sheathed and the rush is ready")
		"waste":
			for i in 8:
				await use(0); await ticks(40)
				full = maxf(full, s.have)
				if not s.things("waste").is_empty(): break
			check(s.things("waste").size() >= 1, "the red storm breaks loose")
			await ticks(120)
		"holy":
			for i in 4: foe(p.global_position + Vector2(60, 60)).health.take_damage(1e12)
			await use(2); full = s.have
			dealt = 0.0
			await use(0); await ticks(20)
			check(s.have < full, "bones went with the thrust")
		"dragon":
			await plain(foes[0], 4); full = most()
			await plain(foes[0], 1); await ticks(60)
			check(foes.slice(1).any(func(e: Enemy) -> bool: return s.count(e) > 0) , "embers pass to those beside it")
		"demon":
			for i in 3: p.set_fx.call_ally("skill", "imp", 2.0)
			full = s.helpers().size()
			await use(1); await ticks(160)
		"metal":
			await use(2); full = s.things("metal").size()
			await ticks(100); var before := dealt
			await ticks(170)
			check(dealt > before * 1.5 and s.things("metal").is_empty(), "each beat is louder than the last, and then it is over")
		"revenant":
			for i in 3: p.set_fx.call_ally("skill", "soldier", 15.0)
			full = s.helpers().size()
			await use(0); await ticks(100)
		"bell":
			await use(1); await ticks(30); full = s.things("bell").size()
			for i in 5: await use(0); await ticks(20)
			check(s.things("bell").is_empty(), "the fifth toll brings it down")
		"wildhunt":
			await ticks(60)
			await use(2); full = 1.0 if s._prey != null else 0.0
			p.global_position = s._prey.global_position + Vector2(-120, 0)
			await use(0); await ticks(40)
			s._prey.health.take_damage(1e12); await ticks(2)
			check(s.have == 1.0, "a prey brought down feeds the pack")
		"tempest":
			for i in 4: await use(0); await ticks(15)
			full = most(); dealt = 0.0
			await use(1, Vector2(-200, 0)); await ticks(10)
			check(most() == 0, "the arrows are home")
		"eye":
			await use(2, Vector2(200, 0)); await use(2, Vector2(0, 200)); full = p.skills.sentries(); dealt = 0.0
			foe(p.global_position + Vector2(70, 70)); await ticks(90)
		"phoenix":
			await plain(foes[0], 12); full = most()
			await use(1, Vector2(-60, 0)); await ticks(40)
			check(s.count(foes[0]) == 0, "the account is settled")
		"verdict":
			await plain(foes[0], 1); await use(0); await ticks(10)
			for el in ["frost", "storm"]: p.weapons.hit_with(foes[0], 1.0, p.global_position, "x", 1.0, false, el)
			full = s.count(foes[0]); dealt = 0.0
			p.weapons.hit_with(foes[0], 1.0, p.global_position, "x", 1.0, false, "shadow"); await ticks(20)
			check(s.count(foes[0]) == 0, "sentence is passed, and it starts again")
		"star":
			for i in 6: await use(0); await ticks(5)
			full = s.have; dealt = 0.0
			await use(0); await ticks(60)
			check(s.have == 0.0, "the stars are thrown")
		"storms":
			for i in 5:
				p.dash_cooldown_left = 0.0
				full = maxf(full, s.things("storms").size())
				p.dashed.emit(); await ticks(12)
			await ticks(60)
			check(s.things("storms").is_empty(), "the ring closes")
		"faces":
			for i in 180: await physics_frame
			full = s.helpers("double").size()
			dealt = 0.0
			await use(2); await ticks(30); await plain(foes[0], 5)
		"names":
			await plain(foes[0], 9)
			check(s.count(foes[0]) == 7, "seven names and no more")
			await use(2); await ticks(40)
			full = foes.filter(func(e: Enemy) -> bool: return s.count(e) >= 3).size()
			dealt = 0.0
			await use(3, Vector2(60, 0)); await ticks(150)
			check(most() == 0, "all of them are read")
			await plain(foes[0], 8); dealt = 0.0
			p.global_position = foes[0].global_position + Vector2(-50, 0); await use(0); await ticks(60)
		"jade":
			await plain(foes[0], 12); full = most(); dealt = 0.0
			await use(1, Vector2(20, 0)); await ticks(40)
			check(most() == 0, "it is reaped")
		"brood":
			for i in 6: p.set_fx.call_ally("skill", "spider", 12.0)
			full = s.helpers("spider").size()
			await ticks(40)
			check(s.helpers("loom_mother").size() == 1, "they weave themselves into her")
			await ticks(150)
			return [full, 1000.0]
		"moon":
			await plain(foes[0], 8); full = s.have; dealt = 0.0
			await use(1, Vector2(30, 0)); await ticks(90)
			check(s.have == 0.0, "the moon wanes")
	return [full, dealt]

func _initialize() -> void:
	SaveService.path = "user://test_signs_save.json"
	SaveService.reset()
	_go()

func _go() -> void:
	await ticks(2)
	SetSigns.trial = 1000.0
	var ask := OS.get_cmdline_user_args()
	for sid in LegendData.SETS:
		if not ask.is_empty() and not ask.has(sid): continue
		await scene(sid)
		check(p.signs.tiers == {sid: 3}, "%s: worn whole" % sid)
		var says := range(3).map(func(t: int) -> String: return SetSigns.text(sid, t + 1))
		check((says[2] as String).length() > 40 and range(3).all(func(t: int) -> bool: return LegendData.tier_text(sid, t).length() > 5 and not LegendData.tier_text(sid, t).contains("%s")), "%s: its card says what it does" % sid)
		var got := await play(sid)
		if ask.has("why"): print("  foes ", foes.map(func(e) -> Variant: return snappedf(1e12 - e.health.current, 1.0) if is_instance_valid(e) else "gone"), " second ", p.weapons.second(), " boss ", rm.boss, " made ", p.signs.made.size(), " base ", _base)
		check(got[0] > 0.0 and got[1] > 100.0, "%s: it gathers (%.1f) and lets go (%.0f)" % [sid, got[0], got[1]])
		await scene(sid, 1)
		check(p.signs.tiers.is_empty() and p.signs.clocks().is_empty(), "%s: one piece does nothing" % sid)
	rc.queue_free()
	SaveService.reset()
	var hollow := ""        # every letter and figure thrown out of a blow has a face (a font whose lines cross leaves a hole)
	for ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!+%":
		if front(Spells._letter(ch)[0] as Mesh) < 0.01: hollow += ch
	check(hollow == "" and front(broken_eight()) < 0.01, "every letter and figure is solid (hollow: '%s')" % hollow)
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
