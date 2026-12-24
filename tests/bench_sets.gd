extends SceneTree
## Every set of a weapon against the same foes, worn whole: what it deals and what it withstands, so sets can be compared.
## Run: godot --headless --fixed-fps 60 --path . -s tests/bench_sets.gd -- <weapon> [level] [pieces 0-6] [seconds] [set id]
## Six pieces and plain items of the same level in the other slots (their powers left out), a web as far along as the level suggests.
## crowd: foes of that level, eight at a time, the dead replaced. boss: one that does not die. tough: the blows of one size it takes to kill him, over the whole fight.

var rng := RandomNumberGenerator.new()
var rc: RunController
var p: Player
var rm: Room
var foes: Array = []
const FILL := {"head": "h_ajax", "amulet": "a_khepri", "shoulders": "s_atlas", "torso": "t_osiris", "arm_l": "b_heracles", "arm_r": "b_hector", "ring_1": "r_tyr", "ring_2": "r_freyja", "pants": "p_gilgamesh", "legs": "l_theseus"}

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var w: String = a[0] if a.size() > 0 else "sword"
	var lvl := int(a[1]) if a.size() > 1 else 50
	var worn := int(a[2]) if a.size() > 2 else 6
	var secs := float(a[3]) if a.size() > 3 else 45.0
	if OS.get_environment("SIGN") != "": SetSigns.trial = float(OS.get_environment("SIGN"))   # the sets' own effects so much stronger
	await process_frame
	SaveService.path = "user://bench_%d.json" % OS.get_process_id()
	SaveService.reset()
	var ids: Array = LegendData.SETS.keys().filter(func(s): return RelicsData.get_def(RewardRoller.missing(s, {})[0]).weapon == w)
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
	save.gems[w] = web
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
			if f == "" : f = RelicsData.all().keys().filter(func(i): return RelicsData.all()[i].kind == "weapon" and RelicsData.all()[i].weapon == w and RelicsData.all()[i].set == "")[0]
			if RelicsData.get_def(f).is_empty(): f = RelicsData.all().keys().filter(func(i): return RelicsData.all()[i].kind == RelicsData.SLOT_KIND[sl] and RelicsData.all()[i].set == "" and not rc.rs.relics.values().has(i))[0]
			_wear(f, lvl)
	var mine := {}
	for k in p.legend.powers:
		if (k as String).contains(":"): mine[k] = p.legend.powers[k]
	p.legend.wear(mine)
	for s in [p.weapons.rng, p.skills.rng, p.legend.rng, p.set_fx.rng]: s.seed = 7
	var crowd := await _fight(lvl, secs, false)
	var boss := await _fight(lvl, secs, true)
	var bare := RiftData.hp_mult(lvl, 0)
	print("BENCH %s %s L%d x%d crowd %.0f boss %.0f both %.0f tough %.0f heal %.1f F %d C %d" % [w, sid, lvl, worn, crowd[0] / bare, boss[0] / bare, sqrt(crowd[0] * boss[0]) / bare, (crowd[1] + boss[1]) * 0.5 / RiftData.dmg_mult(lvl, 0), (crowd[2] + boss[2]) * 50.0, crowd[3] + boss[3], crowd[4] + boss[4]])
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

## [damage a second, toughness, share of life healed a second, times F, times C]
func _fight(_lvl: int, secs: float, boss: bool) -> Array:
	for n in rm.get_children():
		if n is Projectile or n is SkillField or n is Enemy or n is Remains: n.queue_free()
	rm.enemies.clear()
	foes.clear()
	await process_frame
	p.weapons._seen_at = Vector2i(-1, -1)
	p.set_fx.clear_all()
	p.legend.clear()
	p.skills.clear()
	p.skills.cd.clear()
	p.skills.cd[p.skills.def(3).id] = p.skills.cooldown(3) * 0.5   # in the middle of a fight, not at its best moment
	for k in SetMechanicsData.ULTS: p.set_fx.ult_cd[k] = (SetMechanicsData.ULTS[k].cd as float) * 0.5
	p.health.reset()
	var mid := rm.map.pos_of(rm.map.arena.get_center())
	p.global_position = mid
	if boss: _foe(mid + Vector2(70, 0), true)
	else:
		for i in 8: _foe(mid + Vector2.from_angle(i * TAU / 8.0) * (70.0 + 40.0 * (i % 2)), false)
	var dealt := 0.0
	var tough := 0.0
	var healed := 0.0
	var fs := 0
	var cs := 0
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
		if p.set_fx.press_ultimate(): fs += 1
		if i % 20 == 0 and p.set_fx.press_summon(): cs += 1
		for s in [3, 2, 1, 0]:
			if p.skills.missing(s) == "" and (s > 0 or p.weapons.power > 40.0) and p.skills.cast(s, to): break
		if p.dash_cooldown_left <= 0.0 and i % 240 == 0: p.try_dash(to)
		if p.weapons.def.has("mag") and p.weapons.ammo <= 0 and p.weapons.has_method("reload"): p.weapons.reload()
		p.weapons.press_primary(to)
	return [dealt / secs, n / tough, healed / secs, fs, cs]
