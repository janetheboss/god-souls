class_name Enemy
extends CharacterBody2D
## Data-driven enemy. Behaviors: melee, ranged (def.shots in a fan of def.spread degrees), charger, lobber (def.pool: seconds the ground
## stays bad), and those of FoeMoves. All attacks telegraph first.

signal died(e: Enemy)
const STRIKE := 0.4            ## seconds a blow takes to end after it has fallen
signal stirred                 ## a sleeping foe was struck: its pack wakes

var def_id: String = ""
var def: Dictionary = {}
var elite: bool = false
var kind: String = ""          ## "" | "champion" | "leader" | "guard": of the leader's own kind, with some of its powers, but no elite
var asleep: bool = false        ## waits with its pack until the hero comes near
var points: float = 0.0         ## what its death adds to the rift bar
var uncounted: bool = false       ## swept away with its master, not slain: sets nothing off
var banished: bool = false        ## swept out of the rift by its guardian: not even a kill
var called: bool = false          ## a boss brought it, and it goes with him
var raised: bool = false          ## it has got up from the dead already (EliteKit: Grave Call)
var _plan_t: float = 0.0
var _way: Vector2 = Vector2.ZERO
var _clear: bool = true
var chill_t: float = 0.0          ## seconds slowed by the hero's cold, or
var stun_t: float = 0.0           ## seconds it cannot act
var n: int = 0                    ## its number in a rift that is shared (RiftNet)
var mirror: bool = false          ## another machine looks after it: here it is only shown, and what strikes it is told there
var fading: bool = false          ## it falls because it has fallen there
var net_at: Vector2 = Vector2.ZERO
var net_v: Vector2 = Vector2.ZERO
var _barred: bool = false        ## Auras shows its life
var _marked: bool = false        ## Auras shows its stun, chill and fire in 3D
var _stun_rest: float = 0.0       ## then for a while it cannot be stunned again
var nudge: Vector2 = Vector2.ZERO   ## kept apart from its neighbours (Room)
var hp_mult: float = 1.0
var life: float = 0.0        ## an elite's, whatever creature it is (RiftData.life_of)
var dmg_mult: float = 1.0
var size_k: float = 1.0
var titled: bool = true         ## shows its name and powers (one of a champion pack does)
var kit: EliteKit = null        ## its elite powers
var health: Health
var hit_radius: float = 16.0
var body_c: Vector2 = Vector2.ZERO   ## whole-body hit ellipse, refreshed from the drawn sprite (see WeaponController.gap)
var body_rx: float = 16.0
var body_ry: float = 16.0
var state: String = "move"     ## move | tele | charge | recover
var state_t: float = 0.0
var cd: float = 1.0
var tele_dir: Vector2 = Vector2.RIGHT
var display_name: String = ""
var _hit_done: bool = false
var _flash: float = 0.0
var _kb: Vector2 = Vector2.ZERO
var _ignores: int = 0            ## how many heroes its body lets through
var _burn_dps: float = 0.0
var _burn_t: float = 0.0
var _player: Player
var _age: float = 0.0
var _look: float = 1.0
var face_dir: Vector2 = Vector2.RIGHT   ## where the enemy is looking; lags behind the player so dash-throughs expose its back
var _stuck_t: float = 0.0       ## time spent pushing against an obstacle without moving
var _detour_t: float = 0.0
var _detour_side: float = 1.0
var _strike_t: float = 0.0     ## >0 right after an attack fires: drives the lunge pose
var _sprite_info: Dictionary = {}   ## last drawn sprite (for the death ghost)
var status: Dictionary = {}   ## set effects on this foe: "poison" [dps, t]; damage-taken amps ("wound", "curse", "mark") [fraction, t]
var was: Vector2 = Vector2.ZERO  ## where it was a step ago (Stage.where)
var struck_by: Vector2 = Vector2.ZERO   ## which way the last blow drove it, as long as it was hard (0-1)
var _go: Vector2 = Vector2.ZERO  ## its own speed: it gathers it and loses it, never at once
var hop: float = 0.0            ## how high it is now (CreatureArt draws it)
var _flashed: float = -1.0
var marks: Array = []           ## the Hazards of the blow it is making (FoeMoves)
var aim: Vector2 = Vector2.ZERO
var leap_v: Vector2 = Vector2.ZERO
var brood: Array = []           ## who it has bred
var errand: Array = []          ## where it breeds, or whom it mends
var trick_cd: float = randf_range(FoeTricks.SOON.x, FoeTricks.SOON.y)      ## until its next trick (FoeTricks)
var trick_len: float = 1.0
var haste_t: float = 0.0        ## seconds it is driven on
var flee_t: float = 0.0         ## seconds it runs from him: the strong one of its pack has fallen
var mad: bool = false           ## it has nothing left to lose
var grown: float = 1.0          ## how much of it is out of the ground
var side: float = 1.0
var said: float = -9.0
var _flank: float = (fposmod(get_instance_id() * 0.618, 1.0) - 0.5) * 1.8       ## from which side it comes at him: a pack closes round, it does not queue
var _aggro: Node2D = null     ## an ally (summon or pet) this foe is fighting instead of the hero, for a while
var _aggro_t: float = 0.0
var _aggro_rest: float = 0.0

func _init_def() -> Dictionary:
	return EnemiesData.get_def(def_id)

## Call before add_child.
func setup(id: String, is_elite: bool = false) -> void:
	def_id = id
	elite = is_elite

func _ready() -> void:
	def = _init_def()
	display_name = def.get("name", def_id) as String
	hit_radius = def.get("radius", 16.0) as float
	body_rx = hit_radius
	body_ry = hit_radius
	material = Outline.material()
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = hit_radius
	shape.shape = c
	add_child(shape)
	health = Health.new()
	var hp := def.get("hp", 50.0) as float
	if kind != "":   # an elite can be any creature, so all start from a like body
		hp = clampf(hp, 100.0, 200.0)
		size_k = KIND_SIZE[kind]
	health.max_health = life * hp / 150.0 if life > 0.0 else hp * hp_mult
	add_child(health)
	health.died.connect(_on_died)
	add_to_group("damageable")
	add_to_group("enemy")
	cd = randf_range(0.6, 1.4)
	Stage.actor(self)

## The moment of its life that is on the screen.
func clock() -> float:
	return maxf(_age + Stage.late(), 0.0)

static var crowd: int = 0      ## how many are awake (Room)
static var busy: Array = [0, 0]      ## how many of the common ones are at it: with their hands, from afar (RiftData.AT_ONCE)
func common() -> bool: return kind == "" and not elite and not self is Boss
func throws() -> bool: return def.get("behavior", "") in ["ranged", "lobber", "beam", "call", "mend"]
func waits() -> bool: return common() and (busy[int(throws())] as int) >= (RiftData.AT_ONCE.far if throws() else RiftData.AT_ONCE.near)

var _holds: bool = false       ## this frame it is only drawn again, not posed
var _glides: bool = false      ## awake and near him: redrawn by _process, for each frame shown; all others by the game's step

func _process(_d: float) -> void:
	_glides = Stage.smooth and not asleep and player_ref() != null and _player.global_position.distance_squared_to(global_position) < 810000.0
	var turn := Engine.get_process_frames() + get_index()
	_holds = _glides and crowd > 14 and not self is Boss and turn % (2 if crowd <= 28 else 3 if crowd <= 50 else 4) != 0
	if _glides and (not _holds or state == "tele" and (crowd <= 28 or turn % 2 == 0)):
		queue_redraw()      # in a horde each is posed every second to fourth frame, the more there are the seldomer; it still glides on every one, and its warning fills

const KIND_DMG := {"champion": 1.7, "leader": 1.95, "guard": 1.15}
const KIND_SIZE := {"champion": 1.12, "leader": 1.35, "guard": 1.0}

## Gives it elite powers (AffixData ids). Call after add_child.
func empower(powers: Array) -> void:
	kit = EliteKit.new()
	kit.powers.assign(powers)
	add_child(kit)
	if powers.has("hardened"):
		health.max_health *= 1.9
		health.current = health.max_health
		size_k *= 1.1
	if powers.has("swift"):
		def = def.duplicate()
		def["speed"] = (def.get("speed", 0.0) as float) * (1.25 if self is Boss else 1.5)
		if def.has("cd"):
			def["cd"] = (def.cd as float) * 0.65

## True when `pos` is more than ~105 degrees off the direction this enemy is facing.
func is_behind(pos: Vector2) -> bool:
	var to := pos - global_position
	return to.length() > 1.0 and face_dir.dot(to.normalized()) < -0.25

func player_ref() -> Player:
	if not is_instance_valid(_player): _player = Player.near(self)
	elif Player.here.size() > 1 and Engine.get_physics_frames() >= _look_again and not state in ["tele", "charge"]:      # another is clearly nearer, or he has fallen
		_look_again = Engine.get_physics_frames() + 30 + get_index() % 7
		var other := Player.near(self)
		if other != null and (_player.health.is_dead() or _player.skills.hidden() or other.global_position.distance_to(global_position) < _player.global_position.distance_to(global_position) * 0.75): _player = other
	return _player
var _look_again: int = 0

func take_hit(amount: float, from: Vector2) -> bool:
	if health.is_dead():
		return false
	if asleep:
		stirred.emit()
	if kit != null and not kit.struck():
		Fx.popup(get_parent(), global_position + Vector2(0, -60), "Shielded", Color(0.7, 0.85, 1.0))
		return false
	if _age - _flashed > 0.24:      # four times a second at most: under a hail of blows it was white all the time, and nothing of it to be seen
		_flash = 0.07
		_flashed = _age
	if mirror and RiftNet.now != null:
		RiftNet.now.blow(self, amount, from)
		return true
	var hard := clampf(amount / maxf(health.max_health, 1.0) * 5.0, 0.35, 1.0)
	struck_by = (global_position - from).normalized() * hard
	Puppets.struck(self, struck_by, (0.5 + hard) * (0.35 if self is Boss or firm() else 1.0))
	amount *= taken_mult() * FoeTricks.share(self, from)
	return health.take_damage(amount if kit == null else kit.share(amount))

## 1 + every damage-taken amp on this foe (Sacred Wound, a Succubus' curse, a Crow's mark).
func taken_mult() -> float:
	var m := 1.0
	for k in status:
		if k != "poison" and not (k as String).begins_with("brand_"):
			m += (status[k] as Array)[0] as float
	return m

## Adds or refreshes a status: the stronger value and the longer time win (re-applying never stacks it up).
func add_status(key: String, value: float, dur: float) -> void:
	if mirror and RiftNet.now != null: RiftNet.now.deed(self, "add_status", [key, value, dur])
	var old: Array = status.get(key, [0.0, 0.0])
	status[key] = [maxf(old[0] as float, value), maxf(old[1] as float, dur)]

## Bosses only flinch; everyone else is held, then left alone for a while.
const ELITE_STUN := 0.6      ## how much of a stun an elite feels
const STUN_REST := 1.8       ## and how long nobody can be stunned again after one
func chill(sec: float) -> void:
	if not _told("chill", [sec]): chill_t = maxf(chill_t, sec)

## Its own machine does it.
func _told(what: String, with: Array) -> bool:
	if mirror and RiftNet.now != null: RiftNet.now.deed(self, what, with)
	return mirror

func stun(sec: float) -> void:
	if _told("stun", [sec]): return
	if firm() or self is Boss or _stun_rest > 0.0 or health.is_dead():
		return
	stun_t = sec * (ELITE_STUN if elite else 1.0)
	_stun_rest = stun_t + STUN_REST
	_strike_t = 0.0
	if state != "move":   # whatever it was doing is lost
		FoeMoves.broken(self)
		state = "move"
		cd = maxf(cd, 0.5)
	if kit != null: kit.broken()

## The hero has gone up in smoke: whatever it was doing is lost, and it has nobody to fight (_target).
func lose() -> void:
	if self is Boss or asleep or health.is_dead() or _told("lose", []): return
	if state != "move":
		FoeMoves.broken(self)
		state = "move"
	cd = maxf(cd, 0.6)
	Fx.popup(get_parent(), WeaponController.center_of(self) - Vector2(0, 40), "?", Color(0.8, 0.85, 1.0))

## The strong one of its pack has fallen: the small ones run, and think better of it.
const SMALL := 130.0
func scatter() -> void:
	if asleep or elite or kind != "" or mirror or (def.get("hp", 0.0) as float) > SMALL or def.get("behavior", "") == "burst" or not visible: return
	if state != "move": return      # what it has begun it ends
	flee_t = randf_range(0.8, 1.4)
	cd = maxf(cd, flee_t)

func is_burning() -> bool:
	return _burn_t > 0.0

func is_poisoned() -> bool:
	return status.has("poison")

func knockback(v: Vector2) -> void:
	if _told("knockback", [v]): return
	if not firm():
		_kb = v

## Unstoppable: nothing holds or moves it.
func firm() -> bool:
	return kit != null and kit.powers.has("unstoppable")

func pull_to(pos: Vector2) -> void:
	if _told("pull_to", [pos]): return
	global_position = pos

func ignite(dps: float, dur: float) -> void:
	if mirror and RiftNet.now != null: RiftNet.now.deed(self, "ignite", [dps, dur])
	_burn_dps = maxf(_burn_dps, dps)
	_burn_t = dur

## It is gone, whatever protects it: swept away, not slain.
func perish() -> void:
	health.invulnerable = false      # one that lies in wait, or is under the ground, cannot be hurt
	health.take_damage(health.max_health * 2.0 + 1e12)

func _on_died() -> void:
	remove_from_group("damageable")
	remove_from_group("enemy")
	Sfx.play("elite_die" if elite or self is Boss else "enemy_die")
	var solid := _sprite_info.has("body")
	Remains.leave(get_parent() as Room, global_position, {} if solid else _sprite_info, def.get("color", Color.WHITE) as Color, hit_radius)
	if solid:
		Fallen.fall(self)
	Fx.spray(get_parent(), global_position, Vector2.UP, 22 if elite or self is Boss else 10, 4.0)
	Fx.burst(get_parent(), global_position, def.get("color", Color.WHITE) as Color, 10, hit_radius * 3.0)
	Fx.ring(get_parent(), global_position, hit_radius * 2.5, def.get("color", Color.WHITE) as Color, 0.3)
	if not solid:
		Fx.ghost(get_parent(), global_position, _sprite_info, 0.9 if self is Boss else 0.45)
	if self is Boss:
		Fx.shake(self, 18.0, 1.1)
		var sp := Fx.solid(get_parent())
		if sp != null: sp.finale(global_position, def.color as Color)
	elif elite:
		Fx.ring(get_parent(), global_position, hit_radius * 6.0, Color(1.0, 0.85, 0.5), 0.5)
		if solid and Fx.solid(get_parent()) != null: EliteFx.end(self, Fx.solid(get_parent()))
		Fx.shake(self, 9.0, 0.35)
	else:
		Fx.shake(self, 1.8, 0.1)
	if RiftNet.now != null: RiftNet.now.fell(self)
	var hero := player_ref()
	for q in Player.here: if q.lead: hero = q      # whoever was in the fight has part in it, each on his own machine
	if hero != null and not uncounted and hero.global_position.distance_to(global_position) < 1200.0:
		hero.weapons.killed.emit(self, hero.weapons.source)
	if not fading: FoeMoves.fell(self)
	died.emit(self)
	queue_free()

func _physics_process(delta: float) -> void:
	was = global_position
	_aim_was = tele_dir
	if health.is_dead():
		return
	_flash = maxf(_flash - delta, 0.0)
	_strike_t = maxf(_strike_t - delta, 0.0)
	_age += delta
	if mirror: return _reflect(delta)
	if _burn_t > 0.0:
		_burn_t -= delta
		health.take_damage(_burn_dps * delta)
		if _burn_t <= 0.0:
			_burn_dps = 0.0
	for k in status.keys():
		var st: Array = status[k]
		st[1] = (st[1] as float) - delta
		if k == "poison" and not health.is_dead():
			health.take_damage((st[0] as float) * delta)
		if (st[1] as float) <= 0.0:
			status.erase(k)
	if health.is_dead():
		return
	if not _marked and (stun_t > 0.0 or chill_t > 0.0 or _burn_t > 0.0) and Fx.solid(get_parent()) != null and Stage.turn():
		_marked = true
		var top := float(_sprite_info.get("top_h", 90.0))
		Auras.marks(self, Spells.now, hit_radius, float(_sprite_info.get("feet", hit_radius)), top, func() -> Array: return [stun_t, chill_t, _burn_t, 0.0], func() -> void: _marked = false)
	if asleep:
		velocity = _kb
		_kb = _kb.move_toward(Vector2.ZERO, 1500.0 * delta)
		if velocity != Vector2.ZERO:
			move_and_slide()
		if not _glides: queue_redraw()
		return
	chill_t = maxf(chill_t - delta, 0.0) if not firm() else 0.0
	_stun_rest = maxf(_stun_rest - delta, 0.0)
	if stun_t > 0.0:
		stun_t -= delta
		_go = Vector2.ZERO
		velocity = _kb
		_kb = _kb.move_toward(Vector2.ZERO, 1500.0 * delta)
		move_and_slide()
		if not _glides: queue_redraw()
		return
	state_t -= delta
	cd -= delta * (0.6 if chill_t > 0.0 else 1.0) * (1.25 if haste_t > 0.0 else 1.0)
	trick_cd -= delta
	if state == "move" and crowd > 8 and (cd <= 0.0 or trick_cd <= 0.0) and waits():      # its turn comes: a horde closes in, and does not all strike at once
		cd = maxf(cd, randf_range(0.1, 0.4))
		trick_cd = maxf(trick_cd, randf_range(0.3, 0.9))
	haste_t = maxf(haste_t - delta, 0.0)
	var hero := player_ref()
	if _ignores != Player.here.size():   # a hero's body must never shove an enemy out of the way
		for q in Player.here: add_collision_exception_with(q)
		_ignores = Player.here.size()
	var p: Node2D = _target(hero, delta)
	if p != null and not (p.get("health") as Health).is_dead():
		if absf(p.global_position.x - global_position.x) > 6.0 and state != "charge":
			_look = signf(p.global_position.x - global_position.x)
		elif state == "charge" and absf(tele_dir.x) > 0.2:
			_look = signf(tele_dir.x)
		var to_p := (p.global_position - global_position).normalized()
		if state == "tele" or state == "charge":
			face_dir = tele_dir
		elif to_p != Vector2.ZERO:
			face_dir = face_dir.lerp(to_p, minf(delta * 4.0, 1.0)).normalized()
		_think(delta, p, p.global_position - global_position)
	else:
		velocity = Vector2.ZERO
	# obstacle detour: an enemy lined up exactly behind a column used to push into it forever
	if _detour_t > 0.0:
		_detour_t -= delta
		velocity = velocity.rotated(1.2 * _detour_side)
	elif _stuck_t > 0.3:
		_detour_t = 0.8
		_detour_side = -_detour_side if randf() < 0.5 else _detour_side
		_stuck_t = 0.0
	if state == "move":      # it gathers speed, leans into turns, and does not run while its blow is still falling
		if _strike_t > STRIKE * 0.62 and not self is Boss: velocity *= 0.25
		_go = _go.lerp(velocity, 1.0 - exp(-(7.0 if self is Boss else 10.0) * delta))
		velocity = _go
	else:
		_go = velocity.limit_length(def.speed as float)      # out of a dash or charge it carries no more than a walk, or it skids through walls
	if chill_t > 0.0:
		velocity *= 0.75 if self is Boss else 0.5
	if haste_t > 0.0 and state == "move": velocity *= FoeTricks.HASTE
	var wanted := velocity.length()
	velocity += _kb + (nudge if state != "charge" else Vector2.ZERO)
	_kb = _kb.move_toward(Vector2.ZERO, 1500.0 * delta)
	move_and_slide()
	if wanted > 10.0 and get_real_velocity().length() < wanted * 0.25:
		_stuck_t += delta
	else:
		_stuck_t = maxf(_stuck_t - delta * 2.0, 0.0)
	if not _glides: queue_redraw()

## Who this foe fights: the hero, or for a few seconds a summon or pet that came close (bosses never turn away from the hero).
## It glides to where it is there, and looks where it goes or strikes.
func _reflect(delta: float) -> void:
	_burn_t = maxf(_burn_t - delta, 0.0)
	for k in status.keys():
		status[k][1] -= delta
		if status[k][1] <= 0.0: status.erase(k)
	stun_t = maxf(stun_t - delta, 0.0)
	chill_t = maxf(chill_t - delta, 0.0)
	state_t -= delta
	if asleep: return queue_redraw()
	net_at += net_v * delta
	velocity = net_v
	global_position += net_v * delta * 0.85 + (net_at - global_position) * minf(delta * 12.0, 1.0)
	if self is Boss:
		var b := self as Boss
		b._wind -= delta
		b.gone_t = maxf(b.gone_t - delta, 0.0)
		if b._enter > 0.0: b._coming(delta)
	var p := player_ref()
	var to := tele_dir if state in ["tele", "charge"] else (p.global_position - global_position if p != null else net_v)
	if absf(to.x) > 0.2: _look = signf(to.x)
	if to != Vector2.ZERO: face_dir = face_dir.lerp(to.normalized(), minf(delta * 4.0, 1.0)).normalized()
	if not _glides: queue_redraw()

func _target(hero: Player, delta: float) -> Node2D:
	_aggro_rest = maxf(_aggro_rest - delta, 0.0)
	if _aggro != null and (not is_instance_valid(_aggro) or (_aggro.get("health") as Health).is_dead()):
		_aggro = null
	if _aggro != null:
		_aggro_t -= delta
		if _aggro_t <= 0.0:
			_aggro = null
			_aggro_rest = HelpersData.AGGRO.rest_s as float
	if _aggro == null and _aggro_rest <= 0.0 and not self is Boss and state == "move":
		var best := HelpersData.AGGRO.range as float
		for a in get_tree().get_nodes_in_group("ally"):
			var n := a as Node2D
			var dd := n.global_position.distance_to(global_position)
			if dd < best and (hero == null or dd < hero.global_position.distance_to(global_position)):
				best = dd
				_aggro = n
		if _aggro != null:
			_aggro_t = HelpersData.AGGRO.max_s as float
	if _aggro == null and not self is Boss and hero != null and hero.skills != null and hero.skills.hidden(): return null      # it has lost him
	return _aggro if _aggro != null else hero

func _strike(t: Node2D, dmg: float, from: Vector2) -> bool:
	var hit := bool(t.call("hurt", dmg, from))
	if hit and kit != null and t is Player: kit.landed(t as Player)
	return hit

func _think(_delta: float, p: Node2D, to: Vector2) -> void:
	var dist := to.length()
	var dir := to.normalized()
	var spd := def.speed as float
	var rm := get_parent() as Room
	_plan_t -= _delta
	if _plan_t <= 0.0:   # the way round corners and whether it sees him: a few times a second, not every tick
		_plan_t = randf_range(0.06, 0.1)
		_way = rm.steer(global_position, p.global_position) if rm != null else dir
		_clear = rm == null or rm.sees(global_position, p.global_position)
	var clear := _clear
	var way := dir if clear or state != "move" else _way
	if state.begins_with("t_"): return FoeTricks.go(self, p, dir, dist, _delta)
	if state == "move" and flee_t > 0.0:
		flee_t -= _delta
		var off := (-dir).rotated(_flank * 0.6)
		if rm != null and rm.solid_at(global_position + off * 60.0): off = off.orthogonal() * signf(_flank)
		velocity = off * spd * 1.3
		return
	if state == "move" and trick_cd <= 0.0 and FoeTricks.begin(self, p, dir, dist, clear): return
	if clear and state == "move" and dist < 420.0:
		var round_ := dir.rotated(_flank * smoothstep(60.0, 260.0, dist))
		if rm == null or not rm.solid_at(global_position + round_ * 46.0): way = round_
	match def.behavior as String:
		"melee":
			match state:
				"move":
					velocity = way * spd if dist > (def.range as float) * 0.8 or not clear else Vector2.ZERO
					if dist <= (def.range as float) and cd <= 0.0 and clear:
						_begin_tele(dir)
				"tele":
					velocity = Vector2.ZERO
					if state_t <= 0.0:
						if global_position.distance_to(p.global_position) <= (def.range as float) + 14.0 and absf(tele_dir.angle_to(p.global_position - global_position)) < 1.2:
							_strike(p, _dmg(), global_position)
						_end_attack()
		"ranged", "lobber":
			var pref: float = def.get("pref", 280.0) as float
			match state:
				"move":
					if dist > pref + 40.0 or not clear: velocity = way * spd
					else: velocity = Vector2.ZERO      # it stands its ground: he can get at it (its trick is what it has against that)
					if dist <= (def.range as float) and cd <= 0.0 and clear:
						_begin_tele(dir)
						if def.behavior == "lobber":  # lobbed blast is aimed now; it lands after the telegraph
							AoeZone.spawn(get_parent(), p.global_position, def.aoe as float, def.tele as float, _dmg(), def.color as Color).art = def.get("spell", "")
							if def.has("pool"):
								Hazard.cast(get_parent(), p.global_position, "circle", {"warn": (def.tele as float) + 0.35, "dur": def.pool, "r": (def.aoe as float) * 0.85, "dmg": _dmg() * 0.4, "tick": 0.7, "col": def.color}, self)
				"tele":
					velocity = Vector2.ZERO
					if state_t <= 0.0:
						if def.behavior == "ranged":
							var d := (p.global_position - global_position).normalized()
							for a in fan():
								var shot := Projectile.spawn(get_parent(), global_position + d * hit_radius, d.rotated(a) * (def.proj_speed as float), _dmg(), def.color as Color, true)
								shot.art = def.get("spell", "")
								shot.maker = self
							Sfx.play("enemy_shoot")
						_end_attack()
		"charger":
			match state:
				"move":
					velocity = way * spd * 0.6 if dist > 150.0 or not clear else Vector2.ZERO
					if dist <= (def.range as float) and cd <= 0.0 and clear:
						_begin_tele(dir)
				"tele":
					velocity = Vector2.ZERO
					if state_t <= 0.0:
						state = "charge"
						state_t = 0.45
						_hit_done = false
				"charge":
					velocity = tele_dir * spd * 5.0
					if not _hit_done and global_position.distance_to(p.global_position) < hit_radius + 14.0:
						_hit_done = _strike(p, _dmg(), global_position)
					if state_t <= 0.0:
						state = "recover"
						state_t = 0.6
				"recover":
					velocity = Vector2.ZERO
					if state_t <= 0.0:
						_end_attack()
		_: FoeMoves.think(self, p, to, way, clear)

## The angles its shots leave at, about its aim.
func fan() -> Array:
	var n := int(def.get("shots", 1))
	return range(n).map(func(i: int) -> float: return 0.0 if n == 1 else deg_to_rad(def.spread as float) * (float(i) / (n - 1) - 0.5))

func _dmg() -> float:
	return (def.damage as float) * dmg_mult * (KIND_DMG.get(kind, 1.0) as float) * (1.0 - (SpellWords.SAME.deals as float) if status.has("weak") else 1.0)

func _begin_tele(dir: Vector2) -> void:
	state = "tele"
	state_t = def.tele as float
	tele_dir = dir
	if common(): busy[int(throws())] += 1
	Sfx.play("enemy_telegraph")

var _aim_was: Vector2 = Vector2.RIGHT

## Where its blow points on the screen: an aim that follows him turns evenly, a new one is there at once.
func shown_dir() -> Vector2:
	var turn := _aim_was.angle_to(tele_dir)
	return tele_dir if absf(turn) > 0.4 else _aim_was.rotated(turn * Stage.frac())

## Wind-up progress 0..1 (Boss overrides: its wind-up timer lives in _wind).
func tele_k() -> float:
	return 1.0 - clampf((state_t - Stage.late()) / maxf(def.get("tele", 0.7) as float, 0.01), 0.0, 1.0)

func _end_attack() -> void:
	if def.get("behavior", "") in ["melee", "blink"] and not state.begins_with("t_") and in_sight():      # its blade, or its claws, seen going through the air
		Fx.slash(get_parent(), global_position, tele_dir, float(def.get("reach", def.get("range", 50.0))) + 16.0, 120.0, (def.color as Color).lerp(Color(0.9, 0.86, 0.82), 0.45), 0.17)
	if def.get("behavior", "") != "charger":
		_strike_t = STRIKE
	state = "move"
	cd = def.cd as float

## Is it where the camera looks, or nearly? Who is not is not drawn, and takes no place among the bodies.
func in_sight() -> bool:
	var cam := get_viewport().get_camera_2d()
	if cam == null or self is Boss: return true
	var d := global_position - cam.get_screen_center_position()
	return absf(d.x) < 760.0 and d.y > -440.0 and d.y < 560.0      # (below, its head reaches up into the picture)

func _draw() -> void:
	if is_queued_for_deletion(): return      # it has fallen, and Fallen has its body: another would be made for this one picture
	if not in_sight(): return Puppets.leave(self)
	var col: Color = def.get("color", Color.WHITE) as Color
	if _flash > 0.0:
		col = Color.WHITE
	Telegraph.draw(self)
	CreatureArt.draw(self)
	Telegraph.overlay(self)
	var flat := Fx.solid(get_parent()) == null   # else Auras.marks
	if _burn_t > 0.0 and flat:
		draw_circle(Vector2(0, -hit_radius * 0.5), 5.0, Color(1, 0.5, 0.1))
	var crown := -(float(_sprite_info.get("top_h", 90.0)) - float(_sprite_info.get("feet", hit_radius))) - 4.0
	if stun_t > 0.0 and flat:   # stars round its head
		for i in 4:
			var a := _age * 7.0 + TAU * i / 4.0
			draw_circle(Vector2(cos(a) * 15.0, crown + sin(a) * 5.0), 3.0, Color(1.0, 0.9, 0.45))
	if chill_t > 0.0 and flat:
		draw_circle(Vector2(0, hit_radius + 4.0), hit_radius * 1.2, Color(0.6, 0.88, 1.0, 0.28))
	if self is Boss or (health.current >= health.max_health and not elite):
		return   # bosses use the HUD bar; full-health normals stay clean
	if not flat:
		if not _barred and Stage.turn():
			_barred = true
			Auras.bar(self, Spells.now)
		return
	var w := hit_radius * 2.4
	var by := -hit_radius * (4.2 if def.behavior == "charger" else 6.4)
	var fr := clampf(health.current / health.max_health, 0.0, 1.0)
	draw_rect(Rect2(-w / 2 - 1, by - 1, w + 2, 7), Color(0.9, 0.72, 0.3) if elite else Color(0.04, 0.02, 0.03, 0.95))
	draw_rect(Rect2(-w / 2, by, w, 5), Color(0.14, 0.03, 0.04))
	draw_rect(Rect2(-w / 2, by, w * fr, 5), Color(0.85, 0.15, 0.15))
	draw_rect(Rect2(-w / 2, by, w * fr, 2), Color(1, 0.55, 0.5, 0.6))
