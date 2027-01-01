class_name FoeTricks
extends RefCounted
## What a creature can do besides its one attack: one trick each (OF), every few seconds, when it makes sense. A trick is a state of its own ("t_...", Enemy.state)
## and warns like every attack; a stun breaks it (FoeMoves.broken). Here too: the pack that lies in wait under the ground (hide, emerge).
##   wall    lifts its guard and comes on: from the front little gets through; then it rams
##   roll    he came too near: it throws itself back, and shoots at once
##   howl    the pack hears it, and is quicker for a while
##   rock    tears a boulder out of the ground and throws it where he stands
##   frenzy  once, when it is nearly dead: faster in everything
##   dig     goes under, and comes up beneath him
##   shade   fades, runs round him, strikes from the side
##   part    he came too near: it is gone, and leaves a blast where it stood
##   volley  a ring of shots, all round
##   split   slain, it falls into two smaller ones

const OF: Dictionary = {
	"drowned_mate": "dig", "reef_crab": "wall", "net_hag": "part", "bog_toad": "dig", "reed_wicker": "part", "peat_hulk": "rock", "ash_drake": "howl", "cinder_shaman": "shade", "obsidian_guard": "wall", "trench_dead": "dig", "dead_bowman": "volley",
	"war_boar": "frenzy", "stone_lion": "howl", "step_pilgrim": "wall", "sky_monk": "shade", "brass_soldier": "wall", "spring_spider": "roll", "boiler_brute": "rock",
	"ash_thrall": "frenzy", "cinder_archer": "roll", "gate_hound": "howl", "chain_warden": "rock", "soul_wraith": "part", "cursed_sentinel": "wall", "spawnling": "frenzy", "soul_leaper": "shade",
	"infernal_slime": "split", "voidbeast": "howl", "forge_cultist": "frenzy", "soulforge_mage": "part", "lava_hound": "howl", "ash_archer": "roll", "forge_sentinel": "volley", "thorn_crawler": "dig",
	"spore_shaman": "part", "root_stalker": "dig", "bramble_brute": "rock", "astral_sentinel": "roll", "storm_wisp": "part", "gilded_lancer": "wall", "seraph_knight": "wall", "void_acolyte": "part",
	"throne_guard": "wall", "shade_stalker": "shade", "plague_doctor": "roll", "carrion_rat": "howl", "toll_warden": "howl", "prism_watcher": "part", "rift_walker": "volley", "gale_gargoyle": "rock",
	"geode_golem": "wall", "spine_spitter": "roll", "brood_bearer": "part", "blood_leech": "dig", "stitched_ogre": "rock", "candle_monk": "part", "ink_wraith": "shade", "tome_mimic": "frenzy",
	"cinder_hulk": "rock", "iron_scribe": "volley", "fallen_champion": "frenzy"}
const REST: Dictionary = {"wall": 8.0, "roll": 5.0, "howl": 11.0, "rock": 7.0, "frenzy": 1.0, "dig": 8.0, "shade": 8.0, "part": 7.0, "volley": 8.0}
static var still: bool = false       ## nobody plays any (where blows are measured)
const SLY: Array[String] = ["roll", "part", "shade"]      ## ways to slip from him: one of all of them at a time, or he only runs after them
const SLY_REST := 150                ## ticks till the next may
static var _sly_at: int = 0
const SOON := Vector2(1.2, 4.5)      ## its first one, seconds after it has woken
const GUARD := 0.45                  ## what gets through a guard from the front
const HASTE := 1.35
const RISE := 0.6                    ## seconds it takes to climb out of the ground
const LIE := 5                       ## cells: so near he may come to a pack that lies in wait
## what its body does meanwhile: [clip, from, to]; one that is not shaped like a man calls, or stands
const CLIP: Dictionary = {"t_wall": ["Sword_Block", 0.45, 0.6], "t_ram": ["Shield_OneShot", 0.1, 0.6], "t_roll": ["Roll", 0.2, 1.1], "t_howl": ["Call", 0.0, 1.1], "t_roar": ["Call", 0.0, 1.1], "t_rock": ["OverhandThrow", 0.0, 0.5],
	"t_volley": ["Call", 0.0, 0.9], "t_down": ["Jump_Land", 0.0, 0.3], "t_up": ["Jump_Start", 0.2, 0.7], "t_rise": ["Jump_Start", 0.0, 0.7]}

static func clip(e: Enemy, man: bool) -> Array:
	if not CLIP.has(e.state): return []
	var c: Array = CLIP[e.state]
	var k := 1.0 - clampf((e.state_t - Stage.late()) / maxf(e.trick_len, 0.01), 0.0, 1.0)
	if not man: return ["Call", lerpf(0.0, 0.9, k)] if c[0] == "Call" or e.state == "t_rock" else []
	return [c[0], lerpf(c[1], c[2], k)]

static func _enter(e: Enemy, state: String, sec: float) -> bool:
	e.state = state
	e.state_t = sec
	e.trick_len = sec
	return true

## Out of its usual thinking: true when it has begun something.
static func begin(e: Enemy, p: Node2D, dir: Vector2, dist: float, clear: bool) -> bool:
	var what: String = OF.get(e.def_id, "")
	if what == "" or what == "split" or not clear or still: return false
	if what in SLY and _sly_at > Engine.get_physics_frames(): return false
	var rm := e.get_parent() as Room
	var did := false
	match what:
		"wall": did = dist > 90.0 and dist < 330.0 and _enter(e, "t_wall", 1.8)
		"roll":
			if dist < 150.0:
				for a in [0.0, 0.7, -0.7, 1.3, -1.3]:
					var d := (-dir).rotated(a)
					if rm == null or not rm.solid_at(e.global_position + d * 180.0) and rm.map.clear_line(e.global_position, e.global_position + d * 180.0):
						e.leap_v = d * 540.0
						did = _enter(e, "t_roll", 0.34)
						break
		"howl": did = dist < 420.0 and _pack(e).size() >= 2 and _enter(e, "t_howl", 0.75)
		"rock":
			if dist > 170.0 and dist < 520.0:
				e.aim = p.global_position
				AoeZone.spawn(e.get_parent(), e.aim, 74.0, 1.25, e._dmg() * 1.1, e.def.color as Color)
				did = _enter(e, "t_rock", 0.8)
		"frenzy": did = not e.mad and e.health.current < e.health.max_health * 0.45 and _enter(e, "t_roar", 0.55)
		"dig":
			if dist > 130.0 and dist < 460.0:
				_dirt(e)
				did = _enter(e, "t_down", 0.3)
		"shade":
			if dist > 90.0 and dist < 420.0:
				e.side = 1.0 if randf() < 0.5 else -1.0
				Fx.burst(e.get_parent(), e.global_position, e.def.color as Color, 10, 50.0)
				did = _enter(e, "t_shade", 1.3)
		"part":
			if dist < 135.0 and rm != null:
				var to := rm._free(e.global_position - dir.rotated(randf_range(-0.8, 0.8)) * 250.0)
				if to.distance_to(p.global_position) > 150.0 and rm.map.clear_line(e.global_position, to):
					FoeMoves._mark(e, e.global_position, "circle", {"warn": 0.6, "dur": 0.3, "r": 80.0, "dmg": 0.9})
					e.marks.clear()      # what it leaves behind goes off, whatever becomes of it
					for at: Vector2 in [e.global_position, to]: Fx.burst(e.get_parent(), at, e.def.color as Color, 14, 60.0)
					e.global_position = to
					Stage.jumped(e)
					e.cd = maxf(e.cd, 0.7)
					did = true
		"volley": did = dist < 420.0 and _enter(e, "t_volley", 0.95)
	if did:
		e.trick_cd = REST[what]
		if what in SLY: _sly_at = Engine.get_physics_frames() + SLY_REST
		if e.state in ["t_howl", "t_roar", "t_volley", "t_rock"]: Sfx.play("enemy_telegraph")
	return did

static func go(e: Enemy, p: Node2D, dir: Vector2, dist: float, delta: float) -> void:
	var spd := e.def.speed as float
	var over := e.state_t <= 0.0
	e.velocity = Vector2.ZERO
	match e.state:
		"t_wall":
			e.tele_dir = e.tele_dir.lerp(dir, minf(delta * 3.0, 1.0)).normalized() if e.state_t < e.trick_len - 0.1 else dir
			e.velocity = e.tele_dir * spd * 0.55
			if over or dist < 74.0: _enter(e, "t_ram", 0.3)
		"t_ram":
			e.velocity = e.tele_dir * 430.0
			if dist < e.hit_radius + 24.0 and absf(e.tele_dir.angle_to(dir)) < 1.0:
				e._strike(p, e._dmg() * 0.8, e.global_position)
				e._end_attack()
			elif over: e._end_attack()
		"t_roll":
			e.velocity = e.leap_v
			if over:
				e.state = "move"
				e.cd = minf(e.cd, 0.2)
		"t_howl":
			if over:
				for x in _pack(e) + [e]: (x as Enemy).haste_t = 4.0
				Fx.ring(e.get_parent(), e.global_position, 320.0, e.def.color as Color, 0.5)
				e.state = "move"
		"t_roar":
			if over:
				e.mad = true
				e.def = e.def.duplicate()
				for k: Array in [["speed", 1.4], ["tele", 0.78], ["cd", 0.7]]: e.def[k[0]] = (e.def[k[0]] as float) * (k[1] as float)
				Fx.ring(e.get_parent(), e.global_position, 90.0, Color(1.0, 0.25, 0.12), 0.4)
				e.state = "move"
		"t_rock":
			if over:
				var sp := Fx.solid(e.get_parent())
				if sp != null: sp.boulder(e.global_position, e.aim, 0.45)
				Fx.shake(e, 2.0, 0.12)
				e._end_attack()
		"t_volley":
			if over:
				var off := randf() * TAU
				for i in 12:
					var shot := Projectile.spawn(e.get_parent(), e.global_position + Vector2.from_angle(off + TAU * i / 12.0) * e.hit_radius, Vector2.from_angle(off + TAU * i / 12.0) * 220.0, e._dmg() * 0.7, e.def.color as Color, true)
					shot.art = e.def.get("spell", "")
					shot.maker = e
				Sfx.play("enemy_shoot")
				e._end_attack()
		"t_down":
			e.grown = clampf(e.state_t / e.trick_len, 0.0, 1.0)
			if over:
				_away(e, true)
				_enter(e, "t_dig", minf(dist / (spd * 2.6), 1.2))
		"t_dig":
			e.velocity = dir * spd * 2.6
			if fmod(e.state_t, 0.12) < delta: _dirt(e, 3)
			if over:
				var rm := e.get_parent() as Room
				if rm != null: e.global_position = rm._free(p.global_position)
				Stage.jumped(e)
				FoeMoves._mark(e, e.global_position, "circle", {"warn": 0.55, "dur": 0.3, "r": 64.0})
				_enter(e, "t_under", 0.55)
		"t_under":
			if over:
				_away(e, false)
				_dirt(e)
				e.marks.clear()
				_enter(e, "t_up", 0.3)
		"t_up", "t_rise":
			if e.state == "t_rise" and not e.visible:
				if e.state_t > RISE: return      # each in its turn
				e.trick_len = RISE
				_away(e, false)
				_dirt(e)
			var k := 1.0 - clampf(e.state_t / e.trick_len, 0.0, 1.0)
			e.grown = minf(1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0), 1.1)
			if over:
				e.grown = 1.0
				e.health.invulnerable = false
				if e.state == "t_up": e._end_attack()
				else: e.state = "move"
		"t_shade":
			e.modulate.a = move_toward(e.modulate.a, 0.16, delta * 4.0)
			e.velocity = (dir.orthogonal() * e.side * 0.85 + dir * (0.4 if dist > 120.0 else -0.2)) * spd * 1.75
			if over:
				e.modulate.a = 1.0
				e.state = "move"
				e.cd = minf(e.cd, 0.05)

## Whatever it was in the middle of, it is there again, whole.
static func broken(e: Enemy) -> void:
	e.grown = 1.0
	e.modulate.a = 1.0
	if not e.visible or e.state in ["t_up", "t_rise", "t_down"]: _away(e, false)
	e.health.invulnerable = false

## The share of a blow that gets through to it.
static func share(e: Enemy, from: Vector2) -> float:
	if e.state != "t_wall" or e.tele_dir.dot((from - e.global_position).normalized()) < 0.35: return 1.0
	if e._age - e.said > 0.7:
		e.said = e._age
		Fx.popup(e.get_parent(), e.global_position + Vector2(0, -70), "Blocked", Color(0.75, 0.8, 0.9))
	return GUARD

static func _pack(e: Enemy) -> Array:
	return e.get_tree().get_nodes_in_group("enemy").filter(func(o: Node) -> bool: return o != e and not o is Boss and not (o as Enemy).asleep and (o as Enemy).global_position.distance_to(e.global_position) < 320.0)

static func _away(e: Enemy, gone: bool) -> void:
	e.visible = not gone
	e.health.invulnerable = gone
	if gone: e.remove_from_group("damageable")
	elif not e.is_in_group("damageable"): e.add_to_group("damageable")

static func _dirt(e: Enemy, n: int = 10) -> void:
	var sp := Fx.solid(e.get_parent())
	if sp == null: return
	sp.rubble(e.global_position, n, e.hit_radius * 2.2, 5.0 + e.hit_radius * 0.12)
	sp.smoke(e.global_position, 4.0, maxi(n / 3, 1), e.hit_radius * 1.6, Color(0.3, 0.26, 0.23, 0.5), 0.8)

# --- a pack that lies in wait ----------------------------------------------------------------------------------------
static func hide(e: Enemy) -> void:
	_away(e, true)

static func emerge(e: Enemy, wait: float) -> void:
	_enter(e, "t_rise", RISE + wait)

## Slain: some fall into two.
static func fell(e: Enemy) -> void:
	var rm := e.get_parent() as Room
	if rm == null or OF.get(e.def_id, "") != "split" or e.uncounted or e.kind != "" or e.size_k < 0.9: return
	for s: float in [-1.0, 1.0]:
		var x := rm.add_enemy(e.def_id, rm._free(e.global_position + Vector2(34.0 * s, 8.0)))
		x.uncounted = true
		x.size_k = 0.62
		x.dmg_mult = e.dmg_mult * 0.5
		x.health.max_health = e.health.max_health * 0.25
		x.health.current = x.health.max_health
