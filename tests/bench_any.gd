extends SceneTree
## What a thing is worth in a fight, measured the same way for a spell, an enhancement, an item or a set: the bot fights a crowd and then one great
## foe with it. Jobs are lines of a file, each a Dictionary: {"n": name, "c": class, "bar": [spells], "runes": {spell: k}, "filled": share of all enhancements he has, "items": [ids], "sets": {set: pieces},
## "copies": {slot: a copy as in the save}, "rank": 0-2, "s": seconds of each fight, "hp": seconds of plain blows one of the crowd lives (14: bare hands; 150: a set), "boss_only": true for the great foe alone}. Prints  R name | crowd | boss | tough | heal   (damage in seconds of his own plain blows)
## and  C name | {spell: how often he cast it, crowd and boss together}.
## Run: godot --headless --fixed-fps 60 --path . -s tests/bench_any.gd -- <file> <part> <of parts>

const BOT := preload("res://tests/bot.gd")
var rc: RunController
var p: Player
var rm: Room
var foes: Array = []
var casts: Dictionary = {}
var lives: float = 14.0
var _alone: float = 1.0

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var jobs: Array = []
	var i := 0
	for l in FileAccess.get_file_as_string(a[0]).split("\n", false):
		if i % int(a[2]) == int(a[1]): jobs.append(JSON.parse_string(l))
		i += 1
	FoeTricks.still = true
	SaveService.path = "user://bench_any_%d.json" % OS.get_process_id()
	SaveService.reset()
	await process_frame
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	var now := ""
	for j in jobs:
		if j.c != now:
			now = j.c
			rc.start(SaveService.defaults(), now, 1000)
			rm = rc.room
			p = rc.player
			p.controls_enabled = false
			p.skills.cast_done.connect(func(s: Dictionary) -> void: casts[s.id] = (casts.get(s.id, 0) as int) + 1)
			rm.packs.clear()
			rm.kill_all()
			rm._strike_t = 1e9
			rc.dropped = 99
			rc.set_process(false)
			await physics_frame
		var got := []
		casts.clear()
		for boss in [false, true]: got.append(await _fight(j, boss) if boss or not j.get("boss_only", false) else [0.0, 0.0, 0.0])
		print("R %s | %.2f | %.2f | %.2f | %.2f" % [j.n, got[0][0], got[1][0], (got[0][1] + got[1][1]) * 0.5, (got[0][2] + got[1][2]) * 50.0])
		print("C %s | %s" % [j.n, JSON.stringify(casts)])
	rc.queue_free()
	SaveService.reset()
	quit()

func _foe(at: Vector2, boss: bool) -> void:
	var e := rm.add_enemy("cursed_sentinel", at)
	e.health.max_health = 1e15 if boss else _alone * lives
	e.health.current = e.health.max_health
	e.def = e.def.duplicate()
	e.def["speed"] = 0.0
	e.cd = 9999.0
	foes.append([e, e.health.current, at])

func _fight(j: Dictionary, boss: bool) -> Array:
	for n in rm.get_children():
		if n is Projectile or n is SkillField or n is Enemy or n is Remains or n is Ally or n is Fx or n is TimeStop: n.free()
	rm.enemies.clear()
	rm.remains.clear()
	foes.clear()
	p.weapons._seen_at = Vector3i(-1, -1, 0)
	p.legend.wear({})
	p.legend.clear()
	p.helpers.clear_all()
	p.skills.clear()
	var tree := GemData.filled(j.c, j.get("filled", 0.0))
	tree.bar = BOT.bar(j.c, j.sets.keys()[0]) if j.get("bar") is String else j.get("bar", tree.bar)      # "auto": what the set speaks of
	for id in j.get("runes", {}):
		tree.own["%s:%d" % [id, j.runes[id]]] = 1
		tree.pick[id] = int(j.runes[id])
	p.equip(j.c, tree)
	rc.rs.relics.clear()
	rc.rs.items.clear()
	rc.rs.cube = j.get("cube", [])
	rc.rs.refresh(p)
	var alone := p.weapons.second()      # the measure: a second of his blows with nothing on
	_alone = alone
	lives = float(j.get("hp", 14.0))
	var places := {}      # a small set first: the great one finds six of its eight places beside it
	var sets: Array = j.get("sets", {}).keys()
	sets.sort_custom(func(a: String, b: String) -> bool: return RelicsData.set_size(a) < RelicsData.set_size(b))
	for sid in sets:
		var left := int(j.sets[sid])
		for id in RelicsData.pieces(sid):
			var free := RelicsData.slots_for(RelicsData.get_def(id).kind).filter(func(sl: String) -> bool: return not places.has(sl))
			if left <= 0 or free.is_empty(): continue
			places[free[0]] = id
			left -= 1
	for id in j.get("items", []): rc.rs.equip(id, p, "", {"id": id, "rank": int(j.get("rank", 0)), "lines": [], "sealed": false})
	for sl in j.get("copies", {}): rc.rs.equip(j.copies[sl].id, p, sl, j.copies[sl])      # real copies with their rolled stats, each in its place
	for sl in places: rc.rs.equip(places[sl], p, sl, {"id": places[sl], "rank": int(j.get("rank", 0)), "lines": [], "sealed": false})
	for s in [p.weapons.rng, p.skills.rng, p.legend.rng, p.helpers.rng]: s.seed = int(j.get("seed", 7))
	seed(int(j.get("seed", 7)))
	p.skills.cd.clear()
	for i in p.skills.bar.size(): if p.skills.def(i).tag == "great": p.skills.cd[p.skills.def(i).id] = p.skills.cooldown(i) * 0.35
	p.weapons.power = 60.0
	p.health.reset()
	p.collision_mask = 1
	var mid := rm.map.pos_of(rm.map.arena.get_center())
	p.global_position = mid
	if not boss: print("D %s | %d worn | dream %.2f | bare %.2f" % [j.n, rc.rs.relics.size(), rc.rs.dream(), alone])
	if boss: _foe(mid + Vector2(70, 0), true)
	else:      # they stand round one who fights hand to hand; one who shoots has them before him
		var far := Vector2(235, 0) if p.weapons.def.kind == "projectile" else Vector2.ZERO
		for i in 8: _foe(mid + far + Vector2.from_angle(i * TAU / 8.0) * (70.0 + 40.0 * (i % 2)), false)
	var dealt := 0.0
	var most := 0.0      # the greatest that one foe lost in one step: what the numbers over it say
	var tough := 0.0
	var healed := 0.0
	var hurt_t := 1.0
	var why := [0.0, 0.0, 0.0, 0.0]      # his life, his ward, armor and guard as they would be without their caps: on the average
	var n := int(float(j.get("s", 12)) * 60.0)
	for i in n:
		p.health.current = p.health.max_health * 0.5      # so that all he is healed by counts
		var had := p.health.current
		await physics_frame
		healed += maxf(p.health.current - had, 0.0) / p.health.max_health
		for f in foes.duplicate():
			var ok: bool = is_instance_valid(f[0]) and not f[0].health.is_dead()
			var now: float = f[0].health.current if ok else 0.0
			dealt += maxf(f[1] - now, 0.0)
			most = maxf(most, f[1] - now)
			f[1] = now
			if ok: f[0].global_position = f[0].global_position.lerp(f[2], 0.02)
			elif i % 6 == 0:
				foes.erase(f)
				_foe(f[2], false)
		var raw := func(st: String) -> float: return (p.mods.values.get(st, 0.0) as float) + (p.mods._lent.get(st, 0.0) as float)
		for q in [[0, p.health.max_health], [1, p.health.ward], [2, raw.call("armor")], [3, raw.call("guard")]]: why[q[0]] += (q[1] as float) / n
		tough += p.mods.through() / (p.health.max_health + p.health.ward)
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
		BOT.dash(p, to)
		if p.weapons.def.has("mag") and p.weapons.ammo <= 0: p.weapons.start_reload()
		p.weapons.press_primary(to)
	print("M %s %s | %.0f a second | %.0f at once at most" % [j.n, "foe" if boss else "crowd", dealt / (n / 60.0), most])
	print("T %s %s | life %.0f | ward %.0f | armor %.2f | guard %.2f" % [j.n, "foe" if boss else "crowd", why[0], why[1], why[2], why[3]])
	return [dealt / (n / 60.0) / alone, n / tough, healed / (n / 60.0)]
