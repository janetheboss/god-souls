extends SceneTree
## The little pictures over the bar: how many turrets and companions of how many, and every spell that lends him strength, as long as it does.
var fails := 0
var rc: RunController
var p: Player
func check(ok: bool, what: String) -> void:
	if not ok: fails += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])

func _init() -> void: _run.call_deferred()
func _run() -> void:
	SaveService.path = "user://test_standing_%d.json" % OS.get_process_id()
	SaveService.reset()
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	for cls in ClassData.ORDER: await _class(cls)
	await _turrets()
	rc.queue_free()
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails else 0)

func frames(n: int) -> void: for i in n: await physics_frame
func start(cls: String, bar: Array) -> void:
	rc.start(SaveService.defaults(), cls, 1000)
	p = rc.player
	p.controls_enabled = false
	p.health.god = true
	rc.room.packs.clear()
	rc.room.kill_all()
	rc.room._strike_t = 1e9
	p.skills.bar.assign(bar)
	p.skills.refresh()
	await frames(3)

func row(id: String) -> Array:
	var got := p.legend.clocks().filter(func(c): return c.size() > 4 and c[4] == "skill:" + id)
	return got[0] if got.size() == 1 else ["%d of them" % got.size(), Color.BLACK, -1.0, false, "", ""]

func cast(id: String) -> void:
	p.skills.cd.clear()
	p.skills._gratis.clear()
	p.weapons.power = 100.0
	p.skills.cast(p.skills.bar.find(id), Vector2(120, 0))

## Each spell of the class that lasts: not there before, there while it lasts, gone after.
func _class(cls: String) -> void:
	for s in SkillsData.of(cls):
		if s.id == SkillsData.DASH[cls] or not (s.shape in ["cry", "vow", "hunt", "sentry"] or s.has("shelter")): continue
		await start(cls, [s.id])
		var calls: bool = s.shape in ["hunt", "sentry"]
		var most: int = p.skills.made(s.id).get("max" if s.shape == "sentry" else "n", 1)
		var none := row(s.id)
		check(WeaponArt.skill_icon(s.id) != null and (none[5] == "0/%d" % most and not none[3] if calls else none[0] == "0 of them"), "%s, %s: before it is cast %s" % [cls, s.name, none[5] if calls else "nothing"])
		cast(s.id)
		if s.has("shelter"):
			for n in p.get_parent().get_children(): if n is SkillField: p.global_position = n.global_position
		await frames(12)
		var on := row(s.id)
		check(on[3] and on[2] > 0.5 and on[5] == ("%d/%d" % [most, most] if calls else "ON" if s.shape == "vow" else str(ceili(s.dur - 0.2))), "%s, %s: then %s" % [cls, s.name, on[5]])
		if s.shape == "vow": continue
		if s.shape == "hunt": for a in p.helpers.allies: a.life = minf(a.life, 0.1)
		elif s.shape == "cry": p.skills._cries[s.id][1] = 0.1
		else: for n in p.get_parent().get_children(): if n is SkillField: n._t = s.dur + 0.3
		await frames(60)
		var after := row(s.id)
		check(after[5] == "0/%d" % most if calls else after[0] == "0 of them", "%s, %s: and after it %s" % [cls, s.name, after[5] if calls else "nothing"])

## With the set and the bows he can have more of them, and it is told how many are there of how many.
func _turrets() -> void:
	await start("hunter", ["watcher", "splinter_volley", "avatar_of_vengeance", "shadow_cloak"])
	for id in ["p_orion", "w_bow_failnot"]: rc.rs.equip(id, p)
	await frames(2)
	var most: int = p.skills.made("watcher").max
	check(most == 4 and row("watcher")[5] == "0/4", "a belt and a bow: %s" % row("watcher")[5])
	var told := []
	for i in 6:
		cast("watcher")
		await frames(4)
		told.append(row("watcher")[5])
	check(told == ["1/4", "2/4", "3/4", "4/4", "4/4", "4/4"], "one after the other %s" % [told])
	check(p.skills.sentries() == 4, "what an item counts is the same number")
	cast("avatar_of_vengeance")
	cast("shadow_cloak")
	await frames(12)
	check(row("avatar_of_vengeance")[5] == "15" and row("shadow_cloak")[5] == "10" and row("watcher")[5] == "4/4", "avatar, cloak and turrets beside each other")
	rc.rs.take_off("weapon", p)
	await frames(2)
	check(row("watcher")[5] == "4/4", "the bow laid down, the four that stand are still told: %s" % row("watcher")[5])
