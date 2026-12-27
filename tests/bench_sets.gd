extends SceneTree
## Every set of a class against the same foes, worn whole: what it deals and what it withstands, so sets can be compared.
## Run: godot --headless --fixed-fps 60 --path . -s tests/bench_sets.gd -- <class> [level] [pieces 0-6] [seconds] [set id]
## Six pieces and plain items of the same level in the other slots (their powers left out), as many enhancements as the level suggests, the set's own spells on the bar (tests/bot.gd).
## crowd: foes of that level, eight at a time, the dead replaced. boss: one that does not die. tough: the blows of one size it takes to kill him, over the whole fight.

var rng := RandomNumberGenerator.new()
var rc: RunController
var p: Player
var rm: Room
var foes: Array = []
const FILL := {"head": "h_ariadne", "amulet": "a_khepri", "shoulders": "s_talos", "torso": "t_beowulf", "arm_l": "m_witching", "arm_r": "m_pollux", "ring_1": "r_draupnir", "ring_2": "r_andvari", "pants": "p_hippolyta", "legs": "l_theseus"}
const BOT := preload("res://tests/bot.gd")

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var w: String = a[0] if a.size() > 0 else "knight"
	var lvl := int(a[1]) if a.size() > 1 else 50
	var worn := int(a[2]) if a.size() > 2 else 6
	var secs := float(a[3]) if a.size() > 3 else 45.0
	await process_frame
	FoeTricks.still = true
	SaveService.path = "user://bench_%d.json" % OS.get_process_id()
	SaveService.reset()
	var ids: Array = LegendData.SETS.keys().filter(func(s): return RelicsData.SETS[s].cls == w)
	if a.size() > 4: ids = [a[4]]
	if worn == 0: ids = [ids[0]]
	for sid in ids:
		await _bench(w, lvl, sid, worn, secs)
	SaveService.reset()
	quit()

func _bench(w: String, lvl: int, sid: String, worn: int, secs: float) -> void:
	seed(7)
	rng.seed = 7
	var save := SaveService.defaults()
	var web := GemData.filled(w, clampf(lvl / 100.0, 0.05, 1.0))
	web.bar = BOT.bar(w, sid if worn > 0 else "")
	save.gems[w] = web
	save.worn[w] = {}
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(save, w, 1000, lvl)
	p = rc.player
	rm = rc.room
	p.controls_enabled = false
	for id in RewardRoller.missing(sid, {}).slice(0, worn): _wear(id, lvl)
	for sl in RelicsData.SLOTS:
		if not rc.rs.relics.has(sl):
			var f: String = FILL.get(sl, "")
			if f == "" : f = RelicsData.all().keys().filter(func(i): return RelicsData.all()[i].weapon == ClassData.get_def(w).arm and RelicsData.all()[i].set == "")[0]
			if RelicsData.get_def(f).is_empty(): f = RelicsData.all().keys().filter(func(i): return RelicsData.all()[i].kind == RelicsData.SLOT_KIND[sl] and RelicsData.class_of(i) in ["", w] and RelicsData.all()[i].set == "" and not rc.rs.relics.values().has(i))[0]
			_wear(f, lvl)
	var mine := {}
	for k in p.legend.powers:
		if (k as String).contains(":"): mine[k] = p.legend.powers[k]
	p.legend.wear(mine)
	for s in [p.weapons.rng, p.skills.rng, p.legend.rng, p.helpers.rng]: s.seed = 7
	var casts := {}
	p.skills.cast_done.connect(func(s) -> void: casts[s.id] = casts.get(s.id, 0) + 1)
	var by := {}      # who deals it: the plain blows (""), each spell, what is set off (proc), helpers
	p.weapons.hit_landed.connect(func(_t, amount, _c) -> void: by[p.weapons.source] = by.get(p.weapons.source, 0.0) + amount)
	var crowd := await _fight(lvl, secs, false)
	var boss := await _fight(lvl, secs, true)
	var bare := RiftData.hp_mult(lvl, 0) / RiftData.RIFT_HP[0] * RiftData.DEEP_HP[0]      # in foes of the dungeon's first floor, whatever the rifts' curve
	print("BENCH %s %s L%d x%d crowd %.0f boss %.0f both %.0f tough %.0f heal %.1f"  % [w, sid, lvl, worn, crowd[0] / bare, boss[0] / bare, sqrt(crowd[0] * boss[0]) / bare, (crowd[1] + boss[1]) * 0.5 / RiftData.dmg_mult(lvl, 0), (crowd[2] + boss[2]) * 50.0])
	var all: float = (crowd[0] + boss[0]) * secs
	var names := by.keys()
	names.sort_custom(func(x, y) -> bool: return by[x] > by[y])
	print("      %s | %s | casts %s" % [", ".join(save.gems[w].bar), ", ".join(names.slice(0, 6).map(func(k) -> String: return "%s %d%%" % [k if k != "" else "blows", roundi(by[k] / all * 100.0)])), casts])
	rc.queue_free()
	await process_frame

func _wear(id: String, lvl: int) -> void:
	var it := ItemData.roll(rng, id, lvl)
	var i := 0
	it.lines = ItemData.pool(id).slice(0, 3).map(func(s): return [s, 50, 0])
	rc.rs.equip(id, p, "", it)

func _foe(at: Vector2, boss: bool) -> void:
	var e := rm.add_enemy("cursed_sentinel", at)
	e.health.max_health *= 5.0   # else the best sets only wait for the next foe
	e.health.current = e.health.max_health
	if boss:
		e.health.max_health = 1e12
		e.health.current = 1e12
	e.def = e.def.duplicate()
	e.def["speed"] = 0.0
	e.cd = 9999.0
	foes.append([e, e.health.current, at])

## [damage a second, toughness, share of life healed a second]
func _fight(_lvl: int, secs: float, boss: bool) -> Array:
	for n in rm.get_children():
		if n is Projectile or n is SkillField or n is Enemy or n is Remains: n.queue_free()
	rm.enemies.clear()
	foes.clear()
	await process_frame
	p.weapons._seen_at = Vector3i(-1, -1, 0)
	p.helpers.clear_all()
	p.legend.clear()
	p.skills.clear()
	p.skills.cd.clear()
	for i in 4: if p.skills.def(i).tag == "great": p.skills.cd[p.skills.def(i).id] = p.skills.cooldown(i) * 0.5   # in the middle of a fight, not at its best moment
	p.health.reset()
	var mid := rm.map.pos_of(rm.map.arena.get_center())
	p.global_position = mid
	if boss: _foe(mid + Vector2(70, 0), true)
	else:
		for i in 8: _foe(mid + Vector2.from_angle(i * TAU / 8.0) * (70.0 + 40.0 * (i % 2)), false)
	var dealt := 0.0
	var tough := 0.0
	var healed := 0.0
	var hurt_t := 1.0
	var n := int(secs * 60.0)
	for i in n:
		p.health.current = maxf(p.health.current, p.health.max_health * 0.3)
		var had := p.health.current
		await physics_frame
		healed += maxf(p.health.current - had, 0.0) / p.health.max_health
		for f in foes:
			var ok: bool = is_instance_valid(f[0]) and not f[0].health.is_dead()
			var now: float = f[0].health.current if ok else 0.0
			dealt += maxf(f[1] - now, 0.0)
			f[1] = now
			if ok: f[0].global_position = f[0].global_position.lerp(f[2], 0.02)   # knocked away, it walks back
		if not boss and i % 45 == 0:
			for f in foes.duplicate():
				if f[1] <= 0.0:
					foes.erase(f)
					_foe(f[2], false)
		tough += (1.0 - minf(p.mods.total("armor"), 0.6)) * (1.0 - p.mods.total("guard")) / p.health.max_health
		hurt_t -= 1.0 / 60.0
		if hurt_t <= 0.0:
			hurt_t = 1.0
			p.hurt(p.health.max_health * 0.08 / rm.threat, p.global_position + Vector2(30, 0))
		var near: Node2D = null
		for f in foes:
			if is_instance_valid(f[0]) and not f[0].health.is_dead() and (near == null or f[0].global_position.distance_to(p.global_position) < near.global_position.distance_to(p.global_position)): near = f[0]
		if near == null: continue
		var to := near.global_position - p.global_position
		p.facing = to.normalized()
		p.velocity = to.normalized() * p.move_speed() if to.length() > (240.0 if p.weapons.def.kind == "projectile" else 85.0) else Vector2.ZERO
		BOT.cast(p, to)
		if p.dash_cooldown_left <= 0.0 and i % 240 == 0: p.try_dash(to)
		if p.weapons.def.has("mag") and p.weapons.ammo <= 0 and p.weapons.has_method("reload"): p.weapons.reload()
		p.weapons.press_primary(to)
	return [dealt / secs, n / tough, healed / secs]
