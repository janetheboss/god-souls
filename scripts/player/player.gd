class_name Player
extends CharacterBody2D
## Top-down player: accelerated movement, invulnerable dash, weapon via WeaponController.

@export var stats: PlayerStats = PlayerStats.new()

var health: Health
var weapons: WeaponController
var mods := Modifiers.new()
var relics: Dictionary = {}   ## slot -> relic id worn this run (RunState.refresh), for drawing
var effects: RelicEffects
var skills: SkillRunner   ## the four abilities on Q W E R
var life_share: float = 1.0   ## what the demon's terms leave him of his life
var _fling_t: float = 0.0  ## seconds of a skill's leap or rush left
var legend: LegendFx      ## what worn legendaries and set tiers do
var boons: Boons
signal dashed
signal orb_taken
var helpers: Helpers      ## who fights at his side
var aura: Node3D = null    ## his sigil and auras in 3D (Auras.hero), and what they were built for
var aura_key: String = ""
signal reached(thing: Dictionary)   ## he has walked up to what he was told to use
signal drank                         ## a potion
var mover := Mover.new()
var potion_cd: float = 0.0
var _hush: bool = false              ## a screen has just closed: the click that closed it is no order
var _want: int = -1                  ## an ability pressed a moment too early
var _want_t: float = 0.0
const POTION_HEAL := 0.6
const POTION_CD := 20.0
signal parried(from: Vector2)   ## a dash timed into an enemy blow (Cyber Samurai)
signal hurt_taken(amount: float)   ## health lost to an enemy blow (Player.hurt); hazards and wager costs are not blows
var _dash_stock: int = 0          ## extra dashes left before the cooldown matters (dash_charges)
var _parried: bool = false        ## one parry per dash
var facing: Vector2 = Vector2.RIGHT
var dash_cooldown_left: float = 0.0
var dash_since: float = 99.0
var controls_enabled: bool = true
var chill_t: float = 0.0   ## seconds slowed by ice
var root_t: float = 0.0    ## seconds held in place
var stun_t: float = 0.0    ## seconds he can do nothing at all
var fear_t: float = 0.0    ## seconds he runs, whether he will or not
var _fear_rest: float = 0.0
var _fear_from: Vector2 = Vector2.ZERO
var _thrown_t: float = 0.0      ## seconds a blow still carries him
var _thrown_v: Vector2 = Vector2.ZERO
var _stun_rest: float = 0.0   ## then for a while nothing stuns him again
var _ringed: Spells = null    ## whose 3D has the ring under his feet
var _marked: Spells = null    ## whose 3D shows it (each room has its own)
const STUN := 0.8
const STUN_REST := 4.0
var slow: float = 1.0  ## set each frame by hazards; reset after use
const PLANT_SPEED := 0.07   ## share of move speed kept until a swing has landed (under the 30 px/s walk threshold, so the ready stance shows)
var _dash_left: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
const SPRINT := 1.5                ## after a dash he runs on, this much faster, as long as he keeps moving
const SPRINT_REST := 0.25          ## seconds he may hesitate without losing it: from the dash to the first step, or at a sharp turn
var _sprint: float = 0.0           ## > 0: he sprints. A blow, a spell or a halt ends it
var _lunge_left: float = 0.0
var _lunge_vel: Vector2 = Vector2.ZERO
var _hurt_flash: float = 0.0
var _trail: Array[Vector2] = []
var _look_x: float = 1.0
var _tilt: float = 0.0
var _bob: float = 0.0
var _last_run_frame: int = -1
var _death_t: float = 0.0
var _form_mat: ShaderMaterial

static var here: Array[Player] = []      ## all heroes there are
signal acted(what: String, i: int, aim: Vector2)      ## a blow, a spell, a dash, a drink has begun (RiftNet tells the others)
var far: bool = false                    ## he is played on another machine: here he is only shown
var called: String = ""                  ## and by whom
var net_at: Vector2 = Vector2.INF        ## where he is there
var net_v: Vector2 = Vector2.ZERO
var pilot := Pilot.new()                 ## who plays him
var lead: bool = true                    ## he who sits at this computer; false: another player's hero, as he is told of over the network

func _enter_tree() -> void:
	for p in here:      # they pass through one another
		if p != self and is_instance_valid(p):
			add_collision_exception_with(p)
			p.add_collision_exception_with(self)
	if not here.has(self): here.append(self)

func _exit_tree() -> void: here.erase(self)

## The hero nearest to it who stands (and is not hidden); of the fallen only if there is no other.
static func near(n: Node2D) -> Player:
	var best: Player = null
	var least := INF
	for p in here:
		var d := p.global_position.distance_squared_to(n.global_position) + (1e14 if p.health == null or p.health.is_dead() else (1e12 if p.skills != null and p.skills.hidden() else 0.0))
		if d < least:
			least = d
			best = p
	return best

## Is it the foe that one of them means?
static func meant(t: Node2D) -> bool: return here.any(func(p: Player) -> bool: return p.means(t))

## A blow of his, by whatever way: one who is only shown strikes nobody.
func smite(t: Node2D, amount: float, from: Vector2) -> bool: return not far and t.has_method("take_hit") and t.take_hit(amount, from)
func shove(t: Node2D, v: Vector2) -> void: if not far and t.has_method("knockback"): t.knockback(v)

func curse(t: Node2D, what: String, much: float, sec: float) -> void: if not far and t is Enemy: (t as Enemy).add_status(what, much, sec)

## What he has done there, done again here.
func again(what: String, i: int, aim: Vector2) -> void:
	match what:
		"blow":
			weapons._cd = 0.0
			weapons.reload_left = 0.0
			if weapons.def.has("mag"): weapons.ammo = weapons.def.mag
			weapons.press_primary(aim)
		"cast":
			if i < 0 or i >= SkillsData.BAR or skills.def(i).is_empty(): return
			_dash_left = 0.0
			_fling_t = 0.0
			weapons.power = WeaponController.POWER_MAX
			skills.cd.erase(skills.def(i).id)
			skills.cast(i, aim)
		"dash":
			dash_cooldown_left = 0.0
			_dash_left = 0.0
			try_dash(aim)
		"drink": Fx.ring(get_parent(), global_position, 70.0, Color(1.0, 0.2, 0.2), 0.4)

## Where he is there, a little behind, without a jerk.
func _follow(delta: float) -> void:
	was = global_position
	net_at += net_v * delta
	velocity = net_v
	var off := net_at - global_position
	global_position += off * minf(delta * 14.0, 1.0) + net_v * delta * 0.85
	if is_dashing():
		_dash_left -= delta
		_trail.append(global_position)
	elif not _trail.is_empty(): _trail.pop_front()
	_fling_t = maxf(_fling_t - delta, 0.0)
	_lunge_left = 0.0
	stun_t = maxf(stun_t - delta, 0.0)
	health.invulnerable = false
	if not Stage.smooth: queue_redraw()

func _ready() -> void:
	InputSetup.ensure()
	add_to_group("player")
	_form_mat = ShaderMaterial.new()
	_form_mat.shader = Shader.new()
	_form_mat.shader.code = FORM_SHADER
	material = _form_mat
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 14.0
	shape.shape = circle
	add_child(shape)
	health = Health.new()
	health.max_health = stats.max_health
	health.hit_invuln_time = stats.hit_invuln_time
	add_child(health)
	weapons = WeaponController.new()
	weapons.player = self
	add_child(weapons)
	effects = RelicEffects.new()
	effects.player = self
	add_child(effects)
	skills = SkillRunner.new()
	skills.player = self
	add_child(skills)
	skills.cast_done.connect(effects.on_ability)
	helpers = Helpers.new()
	helpers.player = self
	add_child(helpers)
	equip("knight")
	legend = LegendFx.new()
	legend.player = self
	add_child(legend)
	boons = Boons.new()
	boons.player = self
	add_child(boons)
	_build_atmosphere()
	weapons.hit_landed.connect(func(_t2: Node2D, _a: float, crit: bool) -> void:
		if weapons.source == "" and _bite <= 0.0 and _held < 0.01 and weapons.def.kind != "projectile": _bite = (0.07 if weapons.is_heavy() else 0.04) * (1.25 if crit else 1.0))
	Stage.actor(self)

const VIGNETTE_SHADER := "shader_type canvas_item;\nvoid fragment() { float d = distance(UV, vec2(0.5)); COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.38, 0.85, d) * 0.55); }"

## Hades-style atmosphere: a warm light pool that follows the hero (lights the dark room tint) and a screen vignette.
func _build_atmosphere() -> void:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	tex.gradient = Gradient.new()
	tex.gradient.set_color(0, Color.WHITE)
	tex.gradient.set_color(1, Color(1, 1, 1, 0))
	var lamp := PointLight2D.new()
	lamp.texture = tex
	lamp.texture_scale = 2.6
	lamp.color = Color(1.0, 0.78, 0.55)
	lamp.energy = 0.85
	lamp.position = Vector2(0, -20)
	add_child(lamp)
	var layer := CanvasLayer.new()
	layer.layer = 2
	var v := ColorRect.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = VIGNETTE_SHADER
	v.material = m
	layer.add_child(v)
	add_child(layer)

const ZOOM := 1.0    ## (the user found 1.22 too close)
const BOSS_ZOOM := 0.92   ## the boss's arena is seen whole
var _sight: Vector2
var _sight_t: float = 0.0
## The camera goes to p for a moment, and comes back.
func behold(p: Vector2, sec: float) -> void:
	_sight = p
	_sight_t = sec

## The camera follows the hero, leaning toward where he aims (Camera2D's limits keep it on the map).
func _lead_camera(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	var rm := get_parent() as Room
	if not lead or cam == null or rm == null and not get_parent() is Hub:
		return
	var aim := (get_global_mouse_position() - global_position).limit_length(260.0) if not pilot.pad else facing * 200.0      # (a gamepad's pointer lies anywhere)
	var here := Stage.where(self)
	var want := here + aim * 0.14
	var near := ZOOM
	if rm != null and rm.state in ["rising", "sealed_in"]:   # the boss fight: hold his whole stage in view
		var mid := rm.arena_rect().get_center() + Vector2(0, 10)
		want = mid + (here - mid) * 0.1 + aim * 0.09
		near = BOSS_ZOOM
	if _sight_t > 0.0:       # something is there that he should see
		_sight_t -= delta
		var k := smoothstep(0.0, 0.5, _sight_t)
		want = want.lerp(_sight, 0.62 * k)
		near += 0.05 * k
	cam.zoom = cam.zoom.lerp(Vector2.ONE * near, 1.0 - exp(-2.5 * delta))
	cam.position = want if cam.position.distance_to(want) > 900.0 else cam.position.lerp(want, 1.0 - exp(-7.0 * delta))

## His outline once more, over foes and fire alike: whatever goes on, one sees where he stands.
var _edge: Node2D = null
func _show_edge(pp: Puppets, b: Dictionary, feet: Vector2) -> void:
	if _edge == null:
		var over := CanvasLayer.new()
		over.layer = 2      # the effects are on 1 (Spells)
		over.follow_viewport_enabled = true
		add_child(over)
		_edge = Node2D.new()
		_edge.material = Outline.his()
		_edge.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		over.add_child(_edge)
		_edge.draw.connect(func() -> void:
			if _edge.has_meta("as"): _edge.draw_texture_rect_region.callv(_edge.get_meta("as")))
	var r := pp.region(b)
	var k: float = b.scale
	_edge.position = Stage.where(self)
	_edge.visible = visible      # (a layer of its own does not follow him in that)
	_edge.modulate.a = 0.25 if skills.hidden() else 1.0
	_edge.set_meta("as", [pp.sheet(b), Rect2(feet - pp.feet(b) * k, r.size * k), r])
	_edge.queue_redraw()

## He is of this class from now on, with what is learned for it, and its own arm in his hands.
func equip(cls: String, tree: Dictionary = {}) -> void:
	skills.change("")
	weapons.equip(ClassData.get_def(cls).arm as String, cls)
	mods.set_layer("class", ClassData.get_def(cls).mods as Dictionary)
	skills.setup(cls, tree if not tree.is_empty() else GemData.fresh(cls))

## Whose body he has now: his class's, or the beast's.
func look_body() -> String:
	var b: String = ClassData.get_def(weapons.cls).body if weapons.form == "" else ClassData.FORMS[weapons.form].body
	return b if Puppets.has(b) else "hero"

## How he moves with what he holds, or as the beast.
func moves() -> Dictionary:
	return MOVES3.get(weapons.form if weapons.form != "" else "sword" if weapons.def.has("hand") else weapons.weapon_id, MOVES3.sword)

## Re-derives health from mods (call after mods change). Raises current by the gain.
func apply_mods() -> void:
	health.set_max(stats.max_health * (1.0 + mods.total("max_health")) * life_share * (boons.worth("life") if boons != null else 1.0))
	health.heal_scale = 1.0 + mods.total("heal_recv")

func move_speed() -> float:
	return 0.0 if root_t > 0.0 or stun_t > 0.0 else stats.move_speed * (boons.worth("haste") if boons != null else 1.0) * (1.0 + mods.total("move_speed") + (0.35 if skills != null and skills.hidden() else 0.0) + (skills.gallop() if skills != null else 0.0)) * slow * (0.55 if chill_t > 0.0 else 1.0) * (SPRINT if _sprint > 0.0 else 1.0)

func dash_cooldown() -> float:
	return stats.dash_cooldown * (1.0 - mods.total("dash_cd"))

func is_dashing() -> bool:
	return _dash_left > 0.0

## Starts a dash toward dir (or facing). Returns false if on cooldown/dead.
func try_dash(dir: Vector2 = Vector2.ZERO) -> bool:
	if is_dashing() or health.is_dead() or root_t > 0.0 or stun_t > 0.0 or flying():
		return false
	if dash_cooldown_left > 0.0:   # extra dash charges let a dash fire while the cooldown runs
		if _dash_stock <= 0:
			return false
		_dash_stock -= 1
	if skills != null: skills._dismount()
	_parried = false
	_dash_dir = (dir if dir != Vector2.ZERO else facing).normalized()
	_dash_left = stats.dash_time * (1.0 + mods.total("dash_dist"))
	dash_cooldown_left = dash_cooldown()
	dash_since = 0.0
	health.invulnerable = true
	collision_layer = 0   # a dash passes through enemies, never through the rock of a rift (layer 4)
	collision_mask = 8
	Sfx.play("dash")
	dashed.emit()
	acted.emit("dash", 0, _dash_dir)
	return true

## Short burst of movement (attack lunges, recoil).
func lunge(dir: Vector2, distance: float) -> void:
	if is_dashing() or flying():   # a dash is just a dash: no attack lunge stacks on top of it or fires when it ends
		return
	_lunge_left = 0.12
	_lunge_vel = dir.normalized() * distance / 0.12

## Thrown along by a skill's leap or rush: untouchable, over foes, never through rock.
func fling(by: Vector2, sec: float) -> void:
	_lunge_left = 0.0
	_fling_t = sec
	_lunge_vel = by / sec
	health.invulnerable = true
	collision_layer = 0
	collision_mask = 8

func flying() -> bool:
	return _fling_t > 0.0

func _land() -> void:
	_fling_t = 0.0
	velocity = Vector2.ZERO
	health.invulnerable = false
	collision_layer = 1
	collision_mask = 1

## Hostile damage entry point. Returns true if the hit landed.
func hurt(amount: float, from: Vector2) -> bool:
	if far:
		if RiftNet.now != null: RiftNet.now.befalls(self, "hurt", [amount, from])
		return not health.is_dead() and not is_dashing()
	if is_dashing() and not _parried and dash_since < 0.12:
		_parried = true   # a dash that meets the blow as it lands: a perfect parry: nothing lands
		parried.emit(from)
		return false
	if randf() < mods.total("dodge"):
		Fx.popup(get_parent(), global_position + Vector2(0, -90), "DODGED", Color(0.8, 1.0, 0.9))
		health.grace(0.2)
		return false
	var rm := get_parent() as Room
	if amount > 0.0 and health._iframes <= 0.0 and not health.invulnerable and helpers != null and helpers.undone(from): return false
	if not health.take_damage(amount * (rm.threat if rm != null else 1.0) * (1.0 - minf(mods.total("armor"), 0.6)) * (1.0 - mods.total("guard")) * (1.0 - (weapons.toughness() if weapons != null else 0.0))):
		return false
	_hurt_flash = 0.2
	hurt_taken.emit(health.hit_taken)
	if mods.total("thorn_chill") + mods.total("thorns") > 0.0:      # the winter bear, the mail of ice, a vow of thorns
		for t in weapons._targets():
			if t is Enemy and t.global_position.distance_to(global_position) < (SpellWords.SAME.thorny as float):
				if mods.total("thorn_chill") > 0.0: skills.sway(t, {"sway": "chill"})
				if mods.total("thorns") > 0.0: skills.hit(t, {"mult": mods.total("thorns"), "el": "frost", "proc": true, "coef": 0.0}, global_position)
	Puppets.struck(self, global_position - from, 0.8)
	velocity += (global_position - from).normalized() * 200.0
	Sfx.play("player_hurt")
	Fx.shake(self, 5.0, 0.22)
	return true

## He is played elsewhere: there it befalls him.
func _elsewhere(what: String, with: Array) -> bool:
	if far and RiftNet.now != null: RiftNet.now.befalls(self, what, with)
	return far

## What a blow leaves on him: "chill" slows him, "root" holds him where he stands (he can still fight), "stun" takes everything from him:
## no step, no blow, no spell, no dash, until it passes.
func hinder(how: String) -> void:
	if _elsewhere("hinder", [how]): return
	if health.is_dead():
		return
	if mods.total("free") > 0.0:
		return
	if how == "stun":
		if _stun_rest > 0.0 or flying():
			return
		stun_t = STUN
		_stun_rest = STUN + STUN_REST
		mover.clear()
		velocity = Vector2.ZERO
		_lunge_left = 0.0
		_want = -1
		skills.stop_whirl()
		weapons.broken()
		Fx.popup(get_parent(), global_position + Vector2(0, -96), "STUNNED", Color(1.0, 0.85, 0.35), true)
		Sfx.play("player_hurt")
	elif how == "chill":
		chill_t = 2.2
	else:
		mover.clear()
		root_t = 1.1
		velocity = Vector2.ZERO
	Fx.ring(get_parent(), global_position, 44.0, Color(0.6, 0.85, 1.0) if how == "chill" else (Color(1.0, 0.8, 0.3) if how == "stun" else Color(0.9, 0.75, 0.4)), 0.4)

## Pulled along by a vortex, stopping at walls.
func drag(by: Vector2) -> void:
	if _elsewhere("drag", [by]): return
	move_and_collide(by)

## Where the cursor points, in the world.
func cursor() -> Vector2:
	return get_global_mouse_position()

func potion_cooldown() -> float:
	return POTION_CD * (1.0 - mods.total("potion_cd"))

func drink() -> bool:
	if potion_cd > 0.0 or health.is_dead() or health.current >= health.max_health:
		return false
	potion_cd = potion_cooldown()
	health.heal(health.max_health * POTION_HEAL * (1.0 + mods.total("potion_heal")))
	Fx.ring(get_parent(), global_position, 70.0, Color(1.0, 0.2, 0.2), 0.4)
	Fx.burst(get_parent(), global_position + Vector2(0, -30), Color(1.0, 0.25, 0.25), 12, 50.0)
	Sfx.play("potion")
	drank.emit()
	acted.emit("drink", 0, Vector2.ZERO)
	return true

## Screens and fight share their buttons (B closes the one and casts in the other). What is still held as a screen closes belonged to the screen: to him it is
## no order until it is let go and pressed anew. Each button by itself, so that he can cast with another at once.
const ORDERS: Array[String] = ["skill_1", "skill_2", "skill_3", "skill_4", "potion", "reload"]
var _deaf: Dictionary = {}
func _told(a: String) -> bool: return pilot.just(a) and not _deaf.has(a)

func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_hush = true
		pilot.look()
		for a in ORDERS: if pilot.pressed(a): _deaf[a] = true
		mover.clear()

## The foe the cursor is on (or nearly), for running up to it.
func _foe_at(at: Vector2) -> Node2D:
	var best: Node2D = null
	var bd := 34.0
	for t in weapons._targets():
		var g := WeaponController.gap(t, at)
		if g < bd:
			bd = g
			best = t
	return best

## A gamepad points a way, not at a place, so he finds his foe by himself, whatever his class: of those he sees the nearest, rather one before him than one
## behind, rather one that is awake; and he stays with it until it falls, hides, or another is far nearer. The right stick chooses another: the one closest to
## that way. Nobody there: just that way.
const PAD_SIGHT := Vector2(650.0, 400.0)      ## from him to the edge of what the camera shows
var aimed: Node2D = null                      ## the foe he means (Auras.aimed marks it)
var pointed: Node2D = null                    ## the one the mouse is on (Pointer)
func means(t: Node2D) -> bool: return t == (aimed if pilot.pad else pointed)
var _closing: float = 0.0                     ## seconds he has been running up to it
func _pad_aim(stick: Vector2) -> Vector2:
	var go := _stick_way()
	var way := stick if stick != Vector2.ZERO else (go if go != Vector2.ZERO else facing)
	var had: Node2D = aimed if is_instance_valid(aimed) else null
	aimed = null
	var least := INF
	var rm := get_parent() as Room
	for t in weapons._targets():
		var to := WeaponController.center_of(t) - global_position
		if absf(to.x) > PAD_SIGHT.x or absf(to.y) > PAD_SIGHT.y: continue
		var l := maxf(to.length(), 1.0)
		var off := absf(way.angle_to(to))
		if stick != Vector2.ZERO and off > 0.5 + 30.0 / l: continue
		var v := l * (1.0 + off * (2.5 if stick != Vector2.ZERO else (0.3 if go != Vector2.ZERO else 0.1))) * (2.0 if t is Enemy and (t as Enemy).asleep else (0.65 if t == had else 1.0))
		if v >= least or rm != null and not rm.sees(global_position, t.global_position): continue
		least = v
		aimed = t
	if aimed == null: return way.normalized() * (120.0 + 240.0 * stick.length())
	var at := WeaponController.center_of(aimed) - global_position
	return at if stick != Vector2.ZERO or go == Vector2.ZERO or _acts() or absf(go.angle_to(at)) < 0.7 else go.normalized() * 240.0      # he only runs: he looks where he goes

func _stick_way() -> Vector2:
	return pilot.vector("move_left", "move_right", "move_up", "move_down")

## Does he strike or cast, or is he about to?
func _acts() -> bool:
	return _want >= 0 or ["attack", "skill_1", "skill_2", "skill_3", "skill_4"].any(func(a: String) -> bool: return pilot.pressed(a))

## Where the foe he means will be when it gets there: a shot by its speed, a stone by the time it falls.
func _ahead(aim: Vector2, s: Dictionary) -> Vector2:
	if not pilot.pad or not is_instance_valid(aimed) or not aimed is Enemy: return aim
	var sec := 0.0
	if s.get("kind", "") == "projectile" or s.get("shape", "") in ["volley", "bomb", "wave"]: sec = aim.length() / maxf(s.get("speed", 0.0) as float, 300.0)
	elif s.get("shape", "") == "rain" and int(s.get("n", 9)) == 1: sec = s.dur
	return aim + (aimed as Enemy).velocity * minf(sec, 0.7)

## How far the blow goes that is wanted now; INF for all that flies, falls, or goes about him.
func _blow_reach() -> float:
	if _want >= 0:
		var s := skills.def(_want)
		if s.has("close"): return (s.get("len", s.get("r", 200.0)) as float) * 0.75 if s.tag in ["strike", "power"] and not s.shape in ["leap", "field", "rain", "orbit"] else INF      # the battle mage's chains are long, but they are arms
		return (s.r as float) * 0.8 if s.get("tag", "") in ["strike", "power"] and s.get("shape", "") in ["cone", "nova"] and (s.r as float) < 200.0 else INF
	return weapons.arm_length() if weapons.def.kind != "projectile" and pilot.pressed("attack") else INF

## With a gamepad and the left stick at rest: the foe he means stands a few steps out of reach of that blow, so he runs up to it first.
func _short() -> bool:
	if not pilot.pad or _closing > 1.0 or not is_instance_valid(aimed) or _stick_way() != Vector2.ZERO or skills.riding() or skills.whirling(): return false
	var far := _blow_reach()
	var gap := WeaponController.gap(aimed, global_position)
	return gap > far and gap < far + 260.0

## Mouse and keys -> the way he goes now. The left button on a foe out of reach runs him to it.
func _steer(delta: float) -> Vector2:
	var input := pilot.vector("move_left", "move_right", "move_up", "move_down")
	if input != Vector2.ZERO:
		mover.clear()
		return input
	if pilot.pad:   # its attack button points at nothing on the floor
		return mover.towards(self, aimed.global_position) if _short() else mover.step(self, delta)
	var at := cursor()
	var par := get_parent()
	for b in ["walk", "attack"]:
		if pilot.just(b) and par.has_method("thing_at"):
			var what: Dictionary = par.thing_at(at)
			if not what.is_empty() and _foe_at(at) == null:
				mover.go(self, what.pos as Vector2, what)
				return mover.step(self, delta)
	if pilot.pressed("walk") and (mover.thing.is_empty() or pilot.just("walk")):
		mover.go(self, at)
	elif pilot.pressed("attack") and mover.thing.is_empty():
		mover.clear()   # an attack is an order of its own
		var foe := _foe_at(at) if weapons.def.kind != "projectile" and not pilot.pressed("stand") else null
		if foe != null and WeaponController.gap(foe, global_position) > weapons.arm_length():
			return mover.towards(self, foe.global_position)
	return mover.step(self, delta, pilot.pressed("walk"))

func reset_for_run() -> void:
	mover.clear()
	potion_cd = 0.0
	chill_t = 0.0
	root_t = 0.0
	stun_t = 0.0
	_stun_rest = 0.0
	fear_t = 0.0
	_fear_rest = 0.0
	_thrown_t = 0.0
	helpers.clear_all()
	legend.clear()
	skills.clear()
	_fling_t = 0.0
	weapons.power = 50.0
	health.reset()
	dash_cooldown_left = 0.0
	dash_since = 99.0
	_dash_left = 0.0
	_sprint = 0.0
	collision_layer = 1
	collision_mask = 1
	velocity = Vector2.ZERO

## A blow throws him `far` px.
func thrown(d: Vector2, how_far: float) -> void:
	if _elsewhere("thrown", [d, how_far]): return
	if mods.total("free") > 0.0 or is_dashing() or flying() or health.is_dead(): return
	mover.clear()
	_thrown_t = 0.2
	_thrown_v = d * how_far / 0.2

## He runs from where that is, and can do nothing else; then nothing frightens him for a while.
func frighten(from: Vector2, sec: float = 1.2) -> void:
	if _elsewhere("frighten", [from, sec]): return
	if mods.total("free") > 0.0 or _fear_rest > 0.0 or flying() or health.is_dead(): return
	fear_t = sec
	_fear_rest = sec + 5.0
	_fear_from = from
	mover.clear()
	_want = -1
	_lunge_left = 0.0
	skills.stop_whirl()
	weapons.broken()
	Fx.popup(get_parent(), global_position + Vector2(0, -96), "AFRAID", Color(0.75, 0.5, 1.0), true)

## A door has taken him (EliteKit).
func sent(to: Vector2, c: Color) -> void:
	if _elsewhere("sent", [to, c]): return
	Fx.burst(get_parent(), global_position, c, 14, 70.0)
	(get_parent() as Room).place(self, to)
	Fx.ring(get_parent(), to, 90.0, c, 0.4)
	Sfx.play("dash")

func _physics_process(delta: float) -> void:
	if far and net_at != Vector2.INF: return _follow(delta)
	pilot.look()
	was = global_position
	dash_cooldown_left = maxf(dash_cooldown_left - delta, 0.0)
	if dash_cooldown_left <= 0.0:   # the cooldown has run out: every extra dash charge is back
		_dash_stock = int(mods.total("dash_charges"))
	dash_since += delta
	chill_t = maxf(chill_t - delta, 0.0)
	root_t = maxf(root_t - delta, 0.0)
	stun_t = maxf(stun_t - delta, 0.0)
	_stun_rest = maxf(_stun_rest - delta, 0.0)
	fear_t = maxf(fear_t - delta, 0.0)
	_fear_rest = maxf(_fear_rest - delta, 0.0)
	if _thrown_t > 0.0:
		_thrown_t -= delta
		move_and_collide(_thrown_v * delta)
	var able := controls_enabled and stun_t <= 0.0 and fear_t <= 0.0
	if (_ringed == null or _ringed != Spells.now) and Fx.solid(get_parent()) != null:
		_ringed = Spells.now
		Auras.feet(self, Spells.now)
		Auras.aimed(self, Spells.now)
	if (_marked == null or _marked != Spells.now) and (stun_t > 0.0 or chill_t > 0.0 or root_t > 0.0) and Fx.solid(get_parent()) != null:
		_marked = Spells.now
		Auras.marks(self, Spells.now, 15.0, 17.0, HERO3_H, func() -> Array: return [stun_t, chill_t, 0.0, root_t], func() -> void: _marked = null)
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	if health.is_dead():
		mover.clear()
		velocity = Vector2.ZERO
		queue_redraw()   # keep drawing so the death animation plays
		return
	potion_cd = maxf(potion_cd - delta, 0.0)
	if _hush and not ["walk", "attack", "dash"].any(func(a: String) -> bool: return pilot.pressed(a)):
		_hush = false
	for a in _deaf.keys(): if not pilot.pressed(a) and not pilot.just(a): _deaf.erase(a)      # (pressed and let go within one step it still counts as pressed)
	var aim := cursor() - global_position
	var stick := pilot.vector("aim_left", "aim_right", "aim_up", "aim_down", 0.3)
	if stick != Vector2.ZERO or pilot.pad: aim = _pad_aim(stick)
	else: aimed = null
	if _short(): _closing += delta
	elif _closing <= 1.0 or not _acts(): _closing = 0.0      # a second without getting there: he strikes from where he is, till the button is let go
	var input := Vector2.ZERO
	if able:
		if not _hush:
			input = _steer(delta)
		if skills.riding() and input == Vector2.ZERO: input = facing      # it does not stand still under him
		if aim.length() > 4.0 and not is_dashing():
			facing = aim.normalized()
	elif fear_t > 0.0 and stun_t <= 0.0:
		input = (global_position - _fear_from).normalized()
		facing = input
	if able and not _hush and pilot.just("dash") and not is_dashing():
		if try_dash(aim if stick == Vector2.ZERO and pilot.vector("move_left", "move_right", "move_up", "move_down") == Vector2.ZERO else input):   # toward the cursor
			mover.clear()
			_lunge_left = 0.0   # a dash cancels an attack lunge instead of being swallowed by it
		_sprint = SPRINT_REST      # (and pressed too soon for another dash, he runs all the same)
	if _sprint > 0.0 and not is_dashing():
		_sprint = SPRINT_REST if input != Vector2.ZERO else _sprint - delta
		if skills.riding() or not able: _sprint = 0.0
	if is_dashing():
		_dash_left -= delta
		velocity = _dash_dir * stats.dash_speed
		_trail.append(global_position)
		if _dash_left <= 0.0:
			if input == Vector2.ZERO: _sprint = minf(_sprint, 0.0)      # nobody holds him to it: a dash stays short
			velocity = _dash_dir * minf(move_speed(), velocity.length())   # stop crisply: no slide carrying the dash's speed on
			health.invulnerable = false
			collision_layer = 1
			collision_mask = 1
	elif _fling_t > 0.0:
		_fling_t -= delta
		velocity = _lunge_vel
		if _fling_t <= 0.0:
			_land()
	elif _lunge_left > 0.0:
		_lunge_left -= delta
		velocity = _lunge_vel
	else:
		# Planted only until the blow lands; from then on a move order takes him away at once, so he strikes on the move.
		var swinging := weapons != null and not skills.whirling() and weapons.anim > 0.0 and not weapons.anim_special and not weapons.anim_dash
		if swinging and input != Vector2.ZERO and weapons.swing_landed():   # the blow has landed: any order cuts the follow-through
			weapons.anim = 0.0
			swinging = false
		if swinging:
			velocity = velocity.move_toward(input * move_speed() * PLANT_SPEED, stats.friction * 2.0 * delta)
		elif input != Vector2.ZERO:
			velocity = velocity.move_toward(input * move_speed(), stats.acceleration * delta)
		else:
			velocity = velocity.move_toward(Vector2.ZERO, stats.friction * delta)
	if able and not is_dashing():
		if pilot.pressed("attack") and not _hush and mover.thing.is_empty() and not skills.riding():
			var foe := _foe_at(cursor()) if weapons.def.kind != "projectile" and stick == Vector2.ZERO and not pilot.pad else null
			if (foe == null or pilot.pressed("stand") or WeaponController.gap(foe, global_position) <= weapons.arm_length()) and not _short():
				var at_ := _ahead(aim, weapons.def)
				if weapons.press_primary(at_):
					acted.emit("blow", 0, at_)
					_sprint = 0.0
		if _told("potion"):
			drink()
		if _told("reload"):
			weapons.start_reload()
		for i in SkillsData.BAR:
			if _told("skill_%d" % (i + 1)) or (skills.def(i).get("tag", "") == "strike" and pilot.pressed("skill_%d" % (i + 1)) and not _deaf.has("skill_%d" % (i + 1))):   # a strike is cast again and again while its key is held
				_want = i
				_want_t = 0.2
		_want_t -= delta
		if _want >= 0 and _short(): _want_t = 0.2      # as soon as he is there
		elif _want >= 0:
			var way := pilot.vector("move_left", "move_right", "move_up", "move_down") if pilot.pad and stick == Vector2.ZERO and skills.def(_want).get("tag", "") == "move" else Vector2.ZERO
			var at_ := _ahead(aim, skills.def(_want)) if way == Vector2.ZERO else way.normalized() * 400.0
			if skills.cast(_want, at_):      # a leap goes where the left stick points, not at the nearest foe
				acted.emit("cast", _want, at_)
				_want = -1
				_sprint = 0.0
				mover.clear()
			elif _want_t <= 0.0:
				_want = -1
	if not _trail.is_empty() and not is_dashing():
		_trail.pop_front()
	move_and_slide()
	slow = 1.0
	if not Stage.smooth: queue_redraw()

var was: Vector2 = Vector2.ZERO     ## where he was a step ago (Stage.where)
var _t: float = 0.0
var _dt: float = 0.0                ## since the last frame
var _stride: float = 0.0            ## how far along a step he is, 0-1: it never jumps, however his speed changes
var _bite: float = 0.0              ## seconds his blade is still held by what it struck
var _held: float = 0.0              ## and how far that has put his body behind the blow; it catches up
var _surge: Vector2 = Vector2.ZERO  ## his weight in a blow, now
var _blow: Array = []               ## [clip, time, its end, how fast it plays, since he left it]: a blow his arms finish while he already runs

func _process(delta: float) -> void:
	_t += delta
	_dt = delta
	if _bite > 0.0:
		_held += minf(delta, _bite) * 0.85
		_bite -= delta
	else: _held *= exp(-11.0 * delta)
	queue_redraw()
	if health != null and health.is_dead():
		_death_t += delta
	else:
		_death_t = 0.0
	# Facing: attacks/charges face the aim, dashes face the dash, walking faces the direction of travel, idle faces the aim.
	var attacking := weapons != null and (weapons.anim > 0.0)
	var speed := velocity.length()
	if is_dashing():
		if absf(_dash_dir.x) > 0.1:
			_look_x = signf(_dash_dir.x)
	elif attacking:
		if absf(facing.x) > 0.05:
			_look_x = signf(facing.x)
	elif speed > 25.0 and absf(velocity.x) > 20.0:
		_look_x = signf(velocity.x)
	elif absf(facing.x) > 0.2:
		_look_x = signf(facing.x)
	_tilt = lerpf(_tilt, clampf(velocity.x / 300.0, -1.0, 1.0) * 0.1, minf(delta * 12.0, 1.0)) if not is_dashing() else _tilt
	_bob = -absf(sin(_t * 11.0)) * 2.4 if (speed > 30.0 and not is_dashing()) else sin(_t * 2.5) * 0.8
	_lead_camera(delta)
	# a dust kick on each footfall of the run cycle (frames 3 and 9 are the push-off frames), not on a timer
	var rf := int(_t * _run_rate(speed)) % 12
	if speed > 150.0 and not is_dashing() and (rf == 3 or rf == 9) and rf != _last_run_frame and get_parent() != null and not (health != null and health.is_dead()):
		Fx.burst(get_parent(), global_position + Vector2(-_look_x * 8.0, 16.0), Color(0.62, 0.56, 0.5), 4, 24.0)
	_last_run_frame = rf

## Run-cycle frames per second, following ground speed (one 12-frame cycle = two strides; ~21 at full sprint).
func _run_rate(speed: float) -> float:
	return clampf(speed / 16.0, 8.0, 26.0)

func _draw() -> void:
	if weapons != null and Puppets.has("hero"):
		_draw_solid()
		return
	if weapons != null and WeaponArt.sheet(weapons.weapon_id) != null and WeaponArt.hero(0) != null:
		_draw_sprites()
		_draw_relic_flair()
		return
	for i in _trail.size():
		var a := float(i + 1) / float(_trail.size() + 1) * 0.4
		draw_circle(to_local(_trail[i]), 12.0, Color(0.5, 0.8, 1.0, a))
	var dead := health != null and health.is_dead()
	var body := Color(0.8, 0.2, 0.2)
	if health and health.invulnerable:
		body = Color(0.6, 0.9, 1.0)
	if _hurt_flash > 0.0:
		body = Color.WHITE
	# body animation: idle breathing, run bob, dash stretch, death collapse
	var speed := velocity.length()
	var bob := sin(_t * (14.0 if speed > 40.0 else 2.5)) * (0.07 if speed > 40.0 else 0.03)
	var sx := 1.0 + bob
	var sy := 1.0 - bob
	var rot := 0.0
	if is_dashing():
		sx = 1.5
		sy = 0.7
		rot = _dash_dir.angle()
	if dead:
		sx = 1.3
		sy = 0.4
		body = body.darkened(0.5)
	draw_set_transform(Vector2.ZERO, rot, Vector2(sx, sy))
	draw_circle(Vector2.ZERO, 14.0, body)
	draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.5), false, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if dead:
		return
	draw_circle(facing * 7.0 + facing.orthogonal() * 4.0, 2.5, Color.WHITE)
	draw_circle(facing * 7.0 - facing.orthogonal() * 4.0, 2.5, Color.WHITE)
	_draw_weapon()

## Weapon silhouette per family; swings/thrusts/recoils using weapons.anim (1 -> 0).
func _draw_weapon() -> void:
	if weapons == null or weapons.def.is_empty():
		return
	var c := weapons.tier_color()
	var k := weapons.anim
	var p := 1.0 - k                 # 0 -> 1 across the swing
	var side := weapons.anim_side
	var kind: String = weapons.def.kind
	var off := 0.0                   # extra rotation
	var push := 0.0                  # forward offset
	var id := weapons.weapon_id
	if k > 0.0:
		match kind:
			"arc":
				off = lerpf(-1.1, 1.1, p) * side * (2.2 if weapons.anim_special else 1.0)
			"thrust":
				push = sin(p * PI) * 34.0
			"slam":
				off = lerpf(-1.9, 0.5, minf(p * 1.6, 1.0))
				push = sin(p * PI) * 8.0
			"projectile":
				push = -sin(p * PI) * 6.0
	elif kind == "arc":
		off = 0.5 * side if id != "whip" else 0.3 * side + sin(_t * 2.0) * 0.1
	draw_set_transform(Vector2.ZERO, facing.angle() + off, Vector2.ONE)
	var o := Vector2(12.0 + push, 0)
	match id:
		"sword":
			draw_line(o, o + Vector2(34, 0), c, 4.0)
			draw_line(o + Vector2(2, -7), o + Vector2(2, 7), c.darkened(0.3), 3.0)
		"spear":
			draw_line(o + Vector2(-8, 0), o + Vector2(52, 0), c.darkened(0.2), 3.0)
			draw_colored_polygon(PackedVector2Array([o + Vector2(52, -6), o + Vector2(66, 0), o + Vector2(52, 6)]), c)
		"hammer":
			draw_line(o, o + Vector2(36, 0), Color(0.6, 0.4, 0.25), 4.0)
			draw_rect(Rect2(o + Vector2(30, -12), Vector2(18, 24)), c)
		"bow":
			draw_arc(o + Vector2(6, 0), 20.0, -1.2, 1.2, 12, c, 3.0)
			draw_line(o + Vector2(6 + 20 * cos(1.2), -20 * sin(1.2)), o + Vector2(6 + 20 * cos(1.2), 20 * sin(1.2)), Color(1, 1, 1, 0.6), 1.5)
		"gun":
			draw_rect(Rect2(o + Vector2(0, -4), Vector2(26, 8)), c.darkened(0.3))
			draw_rect(Rect2(o + Vector2(4, 2), Vector2(7, 10)), c.darkened(0.5))
			if k > 0.6:
				draw_circle(o + Vector2(32, 0), 6.0, Color(1, 0.9, 0.5))
		"daggers":
			draw_line(o + Vector2(0, -8), o + Vector2(20, -8), c, 3.0)
			draw_line(o + Vector2(0, 8), o + Vector2(20, 8), c, 3.0)
		"claws":
			for j in 3:
				draw_line(o + Vector2(0, (j - 1) * 6.0), o + Vector2(24, (j - 1) * 9.0), weapons._combo_color(), 3.0)
		"whip":
			var pts := PackedVector2Array()
			var ext := 40.0 + (90.0 * sin(p * PI) if k > 0.0 else 0.0)
			for j in 9:
				var u := float(j) / 8.0
				pts.append(o + Vector2(u * ext, sin(u * 5.0 + _t * 6.0) * (6.0 + 10.0 * k) * u))
			draw_polyline(pts, c, 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

const HERO_H := 84.0
const BOARD_SCALE := {"hammer": 1.3, "spear": 1.12}   # heavy/long weapons are drawn bigger so their reach reads on screen
const RUN_H := 300.0     # run-sheet frame figure height (same on-screen size as the idle)
const SHEET_H := 270.0   # figure height in the idle/walk sheet frames, so they match the hero's on-screen size

func _draw_hero(i: int, alpha: float = 1.0, mod: Color = Color.WHITE, at: Vector2 = Vector2.ZERO, stretch: Vector2 = Vector2.ONE, lean: float = 0.0) -> void:
	_draw_tex(WeaponArt.hero(i), alpha, mod, at, stretch, lean)

func _draw_tex(tex: Texture2D, alpha: float, mod: Color, at: Vector2, stretch: Vector2, lean: float, ref_h: float = 0.0) -> void:
	var k := HERO_H / (ref_h if ref_h > 0.0 else float(WeaponArt.hero(0).get_height()))
	var w := tex.get_width() * k
	var h := tex.get_height() * k
	# lean shears the top of the sprite toward the facing direction (in world x)
	draw_set_transform_matrix(Transform2D(Vector2(_look_x * stretch.x, 0.0), Vector2(-_look_x * lean, stretch.y), at + Vector2(0, 17.0 - (skills.hop if skills != null else 0.0))))
	var own := Transform2D(Vector2(_look_x * stretch.x, 0.0), Vector2(-_look_x * lean, stretch.y), at + Vector2(0, 17.0 - (skills.hop if skills != null else 0.0)))
	if alpha > 0.9:
		_draw_back(tex, own * Transform2D(Vector2(k, 0.0), Vector2(0.0, k), Vector2(-w * 0.5, -h)), mod)
		draw_set_transform_matrix(own)
	draw_texture_rect(tex, Rect2(-w * 0.5, -h, w, h), false, Color(mod.r, mod.g, mod.b, alpha))
	if alpha > 0.4:
		_draw_worn(tex, own * Transform2D(Vector2(k, 0.0), Vector2(0.0, k), Vector2(-w * 0.5, -h)), Color(mod.r, mod.g, mod.b, alpha))
		draw_set_transform_matrix(own)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## The helm and the near pauldron he wears, over the painted frame. to: frame pixels -> his own space.
func _draw_worn(tex: Texture2D, to: Transform2D, mod: Color) -> void:
	if relics.is_empty() or not tex.has_meta("frame"):
		return
	var a := LookData.anchor(tex.get_meta("frame") as String)
	if a.is_empty():
		return
	var turn := deg_to_rad(a[2] as float)
	var head := to * Transform2D(turn, Vector2(a[0], a[1]))
	var plain := Color(2.0 + mod.r, 2.0 + mod.g, 2.0 + mod.b, mod.a)   # +2: the shader leaves it as painted
	var sh := WeaponArt.worn(LookData.worn(relics, "shoulders"))
	if sh != null:
		var ks := 62.0 / sh.get_height()
		draw_set_transform_matrix(head * Transform2D(turn * 0.4, Vector2(-9.0, 43.0)))
		draw_texture_rect(sh, Rect2(-sh.get_size() * ks * Vector2(0.5, 0.42), sh.get_size() * ks), false, plain)
	var id := LookData.worn(relics, "head")
	var hd := WeaponArt.worn(id)
	if hd != null:
		draw_set_transform_matrix(head)
		if LookData.CROWNS.has(id):
			var kc := 46.0 / hd.get_width()
			draw_texture_rect(hd, Rect2(-23.0, -39.0, 46.0, hd.get_height() * kc * 0.72), false, plain)
		else:
			var kh := 64.0 / hd.get_height()
			draw_texture_rect(hd, Rect2(-hd.get_size() * kh * Vector2(0.5, 0.54), hd.get_size() * kh), false, plain)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## From four pieces of a set on: what it puts on his back, behind him, swaying a little; at six it burns with the set's light.
func _draw_back(tex: Texture2D, to: Transform2D, mod: Color) -> void:
	var sid := LookData.dressed(relics)
	if sid == "" or not tex.has_meta("frame"):
		return
	var n := RelicsData.set_count(relics, sid)
	var a := LookData.anchor(tex.get_meta("frame") as String)
	if n < 4 or a.is_empty():
		return
	var turn := deg_to_rad(a[2] as float)
	var spine := to * Transform2D(turn, Vector2(a[0], a[1])) * Transform2D(0.0, Vector2(-16.0, 52.0))
	if n >= 6:
		_set_light(spine, LookData.SETS[sid].glow)
	var bk := WeaponArt.worn("back_" + sid)
	if bk != null:
		var k := 196.0 / maxf(bk.get_height(), bk.get_width())
		draw_set_transform_matrix(spine * Transform2D(0.05 * sin(_t * 1.7) - 0.12 * clampf(absf(velocity.x) / 385.0, 0.0, 1.0), Vector2(-26.0, -18.0)))
		draw_texture_rect(bk, Rect2(-bk.get_size() * k * Vector2(0.6, 0.72), bk.get_size() * k), false, Color(2.0 + mod.r * 0.92, 2.0 + mod.g * 0.92, 2.0 + mod.b * 0.92, mod.a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Six of a set: its light about him, and rising off him.
func _set_light(spine: Transform2D, g: Color) -> void:
	draw_set_transform_matrix(spine)
	if Fx.solid(get_parent()) != null:   # a soft light; its motes are Auras'
		var z := 190.0 + 8.0 * sin(_t * 3.0)
		draw_texture_rect(WeaponArt.glow(), Rect2(-z, -10.0 - z, z * 2.0, z * 2.0), false, Color(g.r, g.g, g.b, 0.3))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	for i in 4:
		draw_circle(Vector2(0, -10), 150.0 - i * 30.0 + 8.0 * sin(_t * 3.0), Color(g.r, g.g, g.b, 0.05 + 0.015 * i))
	for i in 9:
		var h := fposmod(_t * (0.5 + 0.07 * i) + i * 0.37, 1.0)
		draw_circle(Vector2(sin(i * 2.4 + _t) * 70.0, 90.0 - 230.0 * h), 6.0 * (1.0 - h) + 1.0, Color(g.r, g.g, g.b, 0.8 * (1.0 - h)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## His cloth and steel in the colours of the set that dresses him.
func _dress() -> void:
	var l: Dictionary = LookData.SETS.get(LookData.dressed(relics), {})
	_form_mat.set_shader_parameter("cloth_mix", 0.0 if l.is_empty() else 1.0)
	if not l.is_empty():
		var c: Color = l.cloth
		var m: Color = l.metal
		_form_mat.set_shader_parameter("cloth", Vector3(c.r, c.g, c.b))
		_form_mat.set_shader_parameter("metal", Vector3(m.r, m.g, m.b))
		_form_mat.set_shader_parameter("metal_mix", l.mix)

## A sigil under his feet once four pieces of a set are on, a second ring turning against it at six.
func _draw_relic_flair() -> void:
	if relics.is_empty() or (health != null and health.is_dead()) or Fx.solid(get_parent()) != null:   # Auras lays it in 3D
		return
	for sid in RelicsData.SETS:
		if RelicsData.set_count(relics, sid) >= 4:
			var sc: Color = RelicsData.SETS[sid].color
			draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0, 0.4), Vector2(0, 17)) * Transform2D(_t * 0.5, Vector2.ZERO))   # turned, then laid on the floor
			draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 40, Color(sc.r, sc.g, sc.b, 0.5), 2.0)
			if RelicsData.set_count(relics, sid) >= 6:   # the full six: a second, wider ring turning the other way
				draw_arc(Vector2.ZERO, 50.0, -_t, TAU - _t, 48, Color(sc.r, sc.g, sc.b, 0.4), 3.0)
			for j in 6:
				var aa := TAU * j / 6.0
				draw_line(Vector2.from_angle(aa) * 28.0, Vector2.from_angle(aa) * 40.0, Color(sc.r, sc.g, sc.b, 0.6), 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Per weapon: figure height in its supplied-sheet frames (px, -> on-screen hero height), combo steps, dash-attack and special as [attack name, frames].
const ATTACKS := {
	"sword": {"ref": 135.0, "steps": [["light", [0, 2, 3, 4, 5, 6]], ["upward", [0, 1, 2, 3, 4]], ["heavy", [0, 1, 2, 3, 4]]], "dash": ["dash", [0, 1, 2, 3, 4]], "special": ["spin", [0, 1, 2, 3, 4, 5]]},
	"spear": {"ref": 93.0, "steps": [["pierce", [0]], ["pierce", [1]], ["heavy", [0, 1, 1, 1]]], "dash": ["pierce", [1]], "special": ["ranged", [0, 1, 2]]},   # fallback only: _draw_spear_rig draws the spear
	"bow": {"ref": 120.0, "steps": [["light", [0, 1, 2, 3, 4, 5]]], "dash": ["multi", [0, 1]], "special": ["heavy", [0, 1, 2, 3, 4]]},
	"gun": {"ref": 115.0, "steps": [["light", [0, 1, 2, 3, 4, 5]]], "dash": ["multi", [0, 1, 2]], "special": ["heavy", [1, 0]]},
	"daggers": {"ref": 112.0, "steps": [["light", [0, 1, 2, 3, 4, 5, 6]], ["heavy", [0, 1, 2, 3, 4]]], "dash": ["dash", [0, 1, 2, 3]], "special": ["blades", [0, 1, 2, 3]]},
	"claws": {"ref": 105.0, "steps": [["light", [0, 1, 2, 3, 4, 5, 6]], ["heavy", [0, 1, 2, 3, 4]]], "dash": ["dash", [0, 1, 2, 3]], "special": ["burst", [0, 1]]},
	"hammer": {"ref": 116.0, "tint": false, "steps": [["basic", [0, 1, 2, 3, 4]]], "dash": ["dash", [0, 1, 2, 3]], "special": ["quake", [0, 1, 2, 3]]},   # gold effects: no red-to-form recolour
}
## Weapon look per evolution form (0..7): [effect hue shift, steel colour, steel mix, steel gain]. The form changes the weapon (blade metal and slash effects), never the hero.
const FORM_LOOK := [
	[0.0, Color(1, 1, 1), 0.0, 1.0],        # base steel, red slashes
	[0.0, Color(0.72, 0.76, 0.86), 0.6, 0.9],   # reinforced: dark iron
	[0.6, Color(0.55, 0.78, 1.0), 0.7, 1.1],    # frost blue
	[0.12, Color(1.0, 0.84, 0.4), 0.7, 1.1],    # divine gold
	[0.0, Color(0.85, 0.12, 0.14), 0.8, 1.0],   # blood red
	[0.78, Color(0.6, 0.4, 1.0), 0.8, 1.0],     # spectral violet
	[0.13, Color(1.0, 0.78, 0.18), 0.9, 1.35],  # legendary: radiant gold
	[0.82, Color(0.05, 0.05, 0.07), 0.95, 0.55],# legendary: pure black, violet effects
]
## Recolours (a) the bright red slash effects by hue and (b) bright low-saturation steel pixels in the forward half of the frame (where the weapon is,
## not the face/body). The hero's dark-red cape and armour stay untouched. shift 0 and steel_mix 0 = untouched.
const FORM_SHADER := """
shader_type canvas_item;
uniform float shift = 0.0;
uniform vec3 steel = vec3(1.0);
uniform float steel_mix = 0.0;
uniform float gain = 1.0;
uniform vec3 cloth = vec3(1.0);   // a set's cloth and metal (LookData)
uniform float cloth_mix = 0.0;
uniform vec3 metal = vec3(1.0);
uniform float metal_mix = 0.0;
varying vec4 vcol;
void vertex() { vcol = COLOR; }
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float d = mx - mn + 1e-5;
	float sat = d / (mx + 1e-5);
	if (shift > 0.0 && vcol.r <= 1.9) {
		float h = (mx == c.r) ? mod((c.g - c.b) / d, 6.0) : ((mx == c.g) ? (c.b - c.r) / d + 2.0 : (c.r - c.g) / d + 4.0);
		h = h / 6.0;
		float red = 1.0 - smoothstep(0.07, 0.1, min(h, 1.0 - h));
		float eff = red * smoothstep(0.4, 0.6, sat) * smoothstep(0.42, 0.62, mx);
		vec3 k = vec3(1.0, 2.0 / 3.0, 1.0 / 3.0);
		vec3 rot = mx * mix(vec3(1.0), clamp(abs(fract(vec3(h + shift) + k) * 6.0 - 3.0) - 1.0, 0.0, 1.0), sat);
		c.rgb = mix(c.rgb, rot, eff);
	}
	if (steel_mix > 0.0) {
		float m = smoothstep(0.5, 0.62, mx) * (1.0 - smoothstep(0.25, 0.4, sat)) * smoothstep(0.5, 0.64, UV.x) * steel_mix;
		c.rgb = mix(c.rgb, clamp(steel * mx * gain, 0.0, 1.0), m);
	}
	if (cloth_mix > 0.0) {
		float h2 = (mx == c.r) ? mod((c.g - c.b) / d, 6.0) / 6.0 : 0.5;
		float red2 = (1.0 - smoothstep(0.06, 0.1, min(h2, 1.0 - h2))) * smoothstep(0.34, 0.5, sat) * smoothstep(0.03, 0.08, mx);
		c.rgb = mix(c.rgb, clamp(cloth * pow(mx, 0.65) * 1.55, 0.0, 1.0), red2 * cloth_mix);
		float iron = (1.0 - smoothstep(0.3, 0.5, sat)) * smoothstep(0.03, 0.12, mx);
		c.rgb = mix(c.rgb, clamp(metal * (pow(mx, 0.7) * 1.3 + 0.03), 0.0, 1.0), iron * metal_mix);
	}
	if (vcol.r > 1.9) {   // a painted item he wears: as it is
		c = texture(TEXTURE, UV) * vec4(vcol.rgb - 2.0, vcol.a);
	}
	COLOR = c;
}
"""

## Sword and spear swings drawn from the supplied sheets (see ATTACKS), tinted per weapon tier by the form shader.
## Returns false if the frames are missing (the weapon board is used instead).
func _draw_sheet_attack(id: String, mod: Color) -> bool:
	var def: Dictionary = ATTACKS[id]
	var pick: Array = def.dash if weapons.anim_dash else (def.special if weapons.anim_special else (def.steps as Array)[weapons.anim_step % (def.steps as Array).size()])
	var frames := pick[1] as Array
	var pp := 1.0 - weapons.anim
	var fi := mini(int(pp * frames.size()), frames.size() - 1)
	var stretch := Vector2.ONE
	if id == "hammer" and not weapons.anim_special:
		# heavy timing: the swing frames fill the wind-up and the impact frame lands exactly when the damage does, then squash on contact
		var hit := clampf(float(weapons.def.windup) / maxf(weapons.anim_dur, 0.01), 0.2, 0.9) * 0.9   # a hair early: the blow should land on the impact frame, not after it
		fi = heavy_frame(pp, hit, frames.size())
		var k := 1.0 - clampf((pp - hit) / 0.3, 0.0, 1.0) if pp >= hit else 0.0
		stretch = Vector2(1.0 + 0.14 * k, 1.0 - 0.12 * k) if pp >= hit else Vector2(1.0 - 0.03 * pp / hit, 1.0 + 0.06 * pp / hit)
	var tex := WeaponArt.attack_frame(id, pick[0] as String, frames[fi] as int)
	if tex == null:
		return false
	_form_look(def.get("tint", true))
	var surge := 7.0 * sin(clampf(pp * 1.6, 0.0, 1.0) * PI) * _look_x
	_draw_tex(tex, 1.0, mod, Vector2(surge, 0.0), stretch, 0.0, def.ref as float)
	return true

const SPEAR_HELD := "res://art/hero/spear/held.png"   # tools/make_spear_held.py: painted at hero-sheet pixel size, tip right
const SPEAR_GRIP_PX := Vector2(230.0, 26.0)            # front hand and shaft axis in held.png (make_spear_held.GRIP / AXIS)
const SPEAR_RIG := "res://art/hero/spear_rig/"         # tools/rig_spear.py: full-body frames (24 per move) + hold.json
const SPEAR_FRAMES := 24
static var _rig_holds: Dictionary = {}

## A rig frame's [front hand, weapon angle (degrees, + = tip / muzzle down), rear hand] (hands in canvas px), from <rig>hold.json.
static func rig_hold(rig: String, key: String) -> Array:
	if not _rig_holds.has(rig):
		var f := FileAccess.open(rig + "hold.json", FileAccess.READ)
		_rig_holds[rig] = JSON.parse_string(f.get_as_text()) if f != null else {}
	return (_rig_holds[rig] as Dictionary).get(key, []) as Array

## A rig canvas point -> facing space (feet at the bottom row, frame centred, as _draw_tex draws it at SHEET_H).
static func rig_point(v: Array, sz: Vector2) -> Vector2:
	var k := HERO_H / SHEET_H
	return Vector2(((v[0] as float) - sz.x * 0.5) * k, ((v[1] as float) - sz.y) * k)

static func spear_hold(key: String) -> Array:
	return rig_hold(SPEAR_RIG, key)

## Rig frame for a weapon's current action: its dash or special move, else combo step `step` of `combo`, at progress pp.
static func rig_key(combo: Array, dash: bool, special: bool, step: int, pp: float) -> String:
	var move: String = "dash" if dash else ("special" if special else (combo[step % combo.size()] as String))
	return "%s_%02d" % [move, mini(int(pp * SPEAR_FRAMES), SPEAR_FRAMES - 1)]

## Rig frame for the current spear action: a move's frame at progress pp.
static func spear_key(dash: bool, special: bool, step: int, pp: float) -> String:
	return rig_key(["thrust1", "thrust2", "sweep"], dash, special, step, pp)

## Melee weapons rigged on the hero (tools/rig_spear.py -> art/hero/<id>_rig/), each drawn in his hand from its painted
## sprite (tools/paint_weapons.py; grip = paint_weapons.ANCHORS). dual: a second one in the off hand.
const MELEE_RIG := {
	"sword": {"tex": "res://art/hero/sword/held.png", "grip": Vector2(30.0, 30.0), "combo": ["cut1", "cut2", "cut3"], "dual": false},
	"hammer": {"tex": "res://art/hero/hammer/held.png", "grip": Vector2(104.0, 54.0), "combo": ["slam", "swing", "quake"], "dual": false},
	"daggers": {"tex": "res://art/hero/daggers/held.png", "grip": Vector2(18.0, 17.0), "combo": ["stab1", "stab2", "stab1", "stab3"], "dual": true},
	"claws": {"tex": "res://art/hero/claws/held.png", "grip": Vector2(28.0, 22.0), "combo": ["rake1", "rake2", "rake3"], "dual": true},
}

## Painted attacks (tools/comfy/gen_hero_attacks.py -> tools/install_hero_attacks.py -> art/hero/<id>_paint/): a short
## painted clip of the whole move, weapon in hand, played so its strike frame lands on the hit.
const PAINT_COMBO := {"spear": ["thrust1", "thrust2", "sweep"], "bow": ["shoot"], "gun": ["shot"]}
const GUN_AIM_HOLD := 0.6   ## seconds he keeps the revolver aimed after a shot
static var _paint_idx: Dictionary = {}

static func paint_index(id: String) -> Dictionary:
	if not _paint_idx.has(id):
		var f := FileAccess.open("res://art/hero/%s_paint%s/index.json" % [id, "_real" if WeaponArt.REAL_HERO else ""], FileAccess.READ)
		_paint_idx[id] = JSON.parse_string(f.get_as_text()) if f != null else {}
	return _paint_idx[id]

## The painted move's frame for this swing: [move record, frame index], or [] where there is no painted clip.
func painted_frame(id: String) -> Array:
	var idx := paint_index(id)
	if idx.is_empty():
		return []
	var combo: Array = (MELEE_RIG[id] as Dictionary).combo if MELEE_RIG.has(id) else PAINT_COMBO.get(id, [])
	if combo.is_empty():
		return []
	var move: String = "dash" if weapons.anim_dash else (weapons.anim_move if weapons.anim_move != "" else combo[weapons.anim_step % combo.size()] as String)
	if not idx.has(move) and WeaponArt.REAL_HERO and idx.has(combo[-1]):
		move = combo[-1] as String   # no realistic take of this move: the finisher, so he never drops back to the pixel rig
	if not idx.has(move):
		return []
	if not weapons.anim_dash and weapons.anim_move == "":   # a combo is all painted or all rigged: no style jump mid-combo
		for m in combo:
			if not idx.has(m):
				return []
	var rec: Dictionary = idx[move]
	var n: int = rec.n
	var hit: int = rec.hit
	var pp := 1.0 - weapons.anim
	if weapons.def.get("kind", "") == "projectile":   # the shot leaves at once: from the aimed pose on
		return [rec, clampi(hit + int(pp * float(n - hit)), 0, n - 1), move]
	# the strike frame arrives when the blow deals its damage: after the wind-up, at once for an ability
	var strike := float(weapons.def.get("windup", 0.0))
	if weapons.anim_move != "":
		strike = 0.0
	var ct := clampf(strike / maxf(weapons.anim_dur, 0.01), 0.12, 0.6)
	var f := pp / ct * hit if pp < ct else hit + (pp - ct) / (1.0 - ct) * (n - 1 - hit)
	return [rec, clampi(int(f), 0, n - 1), move]

## The painted gun's shot: a short muzzle flash at the barrel's front-most point in the clip's current frame.
func _draw_painted_flash() -> void:
	var since := (1.0 - weapons.anim) * weapons.anim_dur
	if since >= 0.07:
		return
	var pf := painted_frame("gun")
	var tip: Array = ((pf[0] as Dictionary).tip as Array)[pf[1]] if not pf.is_empty() else []
	if tip.size() < 2:
		return
	var k := HERO_H / SHEET_H
	var m := Vector2(_look_x * (tip[0] as float) * k, 17.0 + (tip[1] as float) * k)
	var a := 1.0 - since / 0.07
	draw_circle(m + Vector2(_look_x * 6.0, 0.0), 9.0 * a + 3.0, Color(0.95, 0.32, 0.05, 0.7 * a))
	draw_circle(m + Vector2(_look_x * 4.0, 0.0), 4.0 * a + 2.0, Color(1.0, 0.93, 0.7, a))

func _draw_painted(id: String, mod: Color, pf_at: Array = []) -> bool:
	var pf := pf_at if not pf_at.is_empty() else painted_frame(id)
	if pf.is_empty():
		return false
	var tex := WeaponArt._load("res://art/hero/%s_paint%s/%s_%02d.png" % [id, "_real" if WeaponArt.REAL_HERO else "", pf[2], pf[1]])
	if tex == null:
		return false
	var feet: Array = ((pf[0] as Dictionary).feet as Array)[pf[1]]
	var k := HERO_H / SHEET_H
	_form_look(true)
	draw_set_transform_matrix(Transform2D(Vector2(_look_x, 0.0), Vector2(0.0, 1.0), Vector2(0.0, 17.0 - (skills.hop if skills != null else 0.0))))
	var own := Transform2D(Vector2(_look_x, 0.0), Vector2(0.0, 1.0), Vector2(0.0, 17.0 - (skills.hop if skills != null else 0.0)))
	_draw_back(tex, own * Transform2D(Vector2(k, 0.0), Vector2(0.0, k), -Vector2(feet[0], feet[1]) * k), mod)
	draw_set_transform_matrix(own)
	draw_texture_rect(tex, Rect2(-Vector2(feet[0], feet[1]) * k, tex.get_size() * k), false, mod)
	_draw_worn(tex, own * Transform2D(Vector2(k, 0.0), Vector2(0.0, k), -Vector2(feet[0], feet[1]) * k), mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

## Where weapon `id`'s tip is (facing space, world px) in rig frame key, frame size sz; rear = the off hand's.
static func melee_tip(id: String, key: String, sz: Vector2, rear: bool = false) -> Vector2:
	var spec: Dictionary = MELEE_RIG[id]
	var hold := rig_hold("res://art/hero/%s_rig/" % id, key)
	var tex := WeaponArt._load(spec.tex as String)
	var reach := (tex.get_width() - (spec.grip as Vector2).x) * HERO_H / SHEET_H
	return rig_point(hold[2 if rear else 0] as Array, sz) + Vector2.from_angle(deg_to_rad(hold[3 if rear else 1] as float)) * reach

## Sword, hammer, daggers, claws: the hero's rigged frames with the weapon (both, for a pair) in his hands, and a smear
## crescent along the blade's strike arc.
func _draw_melee_rig(id: String, mod: Color) -> bool:
	var spec: Dictionary = MELEE_RIG[id]
	var rig := "res://art/hero/%s_rig/" % id
	var pp := 1.0 - weapons.anim
	var key := rig_key(spec.combo as Array, weapons.anim_dash, weapons.anim_special, weapons.anim_step, pp)
	var body := WeaponArt._load(rig + key + ".png")
	var tex := WeaponArt._load(spec.tex as String)
	var hold := rig_hold(rig, key)
	if body == null or tex == null or hold.size() < 4:
		return false
	var k := HERO_H / SHEET_H
	var sz := body.get_size()
	var grip: Vector2 = spec.grip
	var base := Transform2D(Vector2(_look_x, 0.0), Vector2(0.0, 1.0), Vector2(0, 17))
	_form_look(true)
	if spec.dual:   # the off hand's blade is behind the body, shaded like the far arm
		draw_set_transform_matrix(base * Transform2D(deg_to_rad(hold[3] as float), rig_point(hold[2] as Array, sz)))
		draw_texture_rect(tex, Rect2(-grip * k, tex.get_size() * k), false, mod * Color(0.55, 0.55, 0.6))
	_draw_tex(body, 1.0, mod, Vector2.ZERO, Vector2.ONE, 0.0, SHEET_H)
	draw_set_transform_matrix(base * Transform2D(deg_to_rad(hold[1] as float), rig_point(hold[0] as Array, sz)))
	draw_texture_rect(tex, Rect2(-grip * k, tex.get_size() * k), false, mod)
	# crescent smear: the blade's whole strike arc (frames split finely, so a one-frame snap still draws a full curve),
	# white at the leading edge, the weapon's colour behind, gone soon after contact
	var fi := mini(int(pp * SPEAR_FRAMES), SPEAR_FRAMES - 1)
	var move := key.substr(0, key.length() - 3)
	var tc: Color = weapons._combo_color() if id == "claws" else Color(0.6, 0.02, 0.08).lerp(weapons.tier_color(), 0.25)   # deep: the room's warm light lifts it
	var contact := float(weapons.def.windup) / maxf(weapons.anim_dur, 0.01)
	var fade := 1.0
	var j0 := maxi(fi - SPEAR_FRAMES / 4, 0)
	if weapons.anim_special or weapons.anim_dash:
		fade = 1.0 - clampf((pp - 0.45) / 0.15, 0.0, 1.0)
	else:
		j0 = maxi(int(contact * 0.55 * SPEAR_FRAMES), 0)   # from the held coil, never the backswing
		fade = 1.0 - clampf((pp - contact) / 0.2, 0.0, 1.0)
		if pp < contact - 1.5 / SPEAR_FRAMES:
			fade = 0.0
	var reach := (tex.get_width() - grip.x) * k
	draw_set_transform_matrix(base)
	for rear in ([false, true] if spec.dual and fade > 0.0 else ([false] if fade > 0.0 else [])):
		var outer: Array[Vector2] = []
		var inner: Array[Vector2] = []
		for j in range(j0, fi + 1):
			var h0 := rig_hold(rig, "%s_%02d" % [move, j])
			var h1 := rig_hold(rig, "%s_%02d" % [move, mini(j + 1, fi)])
			for q in (10 if j < fi else 1):   # fine steps: a snap of 100 degrees in one frame still draws a round arc
				var u := float(q) / 10.0
				var hand := rig_point(h0[2 if rear else 0] as Array, sz).lerp(rig_point(h1[2 if rear else 0] as Array, sz), u)
				var dir := Vector2.from_angle(deg_to_rad(lerpf(h0[3 if rear else 1] as float, h1[3 if rear else 1] as float, u)))
				outer.append(hand + dir * reach)
				inner.append(hand + dir * reach * 0.45)   # a band along the outer blade, not a filled fan
		var n := outer.size()
		for j in range(1, n):
			if outer[j].distance_to(outer[j - 1]) < 1.5:   # held: no smear where the blade is still
				continue
			var u := float(j) / float(n - 1)
			var col := tc.lerp(Color(1.0, 0.92, 0.85), pow(u, 3.0) * 0.8)
			col.a = 0.9 * fade * pow(u, 0.8)
			var mid0 := inner[j - 1].lerp(outer[j - 1], 0.35 + 0.4 * (1.0 - u))   # thin at the tail, full width at the head
			var mid1 := inner[j].lerp(outer[j], 0.35 + 0.4 * (1.0 - u))
			for tri in [[mid0, outer[j - 1], outer[j]], [mid0, outer[j], mid1]]:   # two triangles: a quad can fold over itself
				if absf((tri[1] - tri[0]).cross(tri[2] - tri[0])) > 1.0:
					draw_colored_polygon(PackedVector2Array(tri), col)
			draw_line(outer[j - 1], outer[j], Color(1.0, 1.0, 1.0, 0.9 * fade * u), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

## Standing still: the weapon's ready stance (the last frame of its first move, which every move settles into) with the
## weapon in hand, breathing. Bow: string straight, no arrow. Returns false where there is no rig.
func _draw_ready(id: String, mod: Color) -> bool:
	if WeaponArt.REAL_HERO:   # the realistic hero holding it lowered (tools/comfy/gen_hero_attacks_real.py), breathing
		var rt := WeaponArt._load("res://art/hero/sheet_real/ready_%s.png" % id)
		if rt != null:
			_draw_tex(rt, mod.a, mod, Vector2.ZERO, Vector2(1.0, 1.0 + 0.012 * sin(_t * 2.2)), 0.0, SHEET_H)
			return true
	var rig: String
	var key: String
	var tex_path: String
	var grip: Vector2
	var dual := false
	if MELEE_RIG.has(id):
		var spec: Dictionary = MELEE_RIG[id]
		rig = "res://art/hero/%s_rig/" % id
		key = "%s_%02d" % [(spec.combo as Array)[0], SPEAR_FRAMES - 1]
		tex_path = spec.tex
		grip = spec.grip
		dual = spec.dual
	elif id == "spear":
		rig = SPEAR_RIG; key = "thrust1_%02d" % (SPEAR_FRAMES - 1); tex_path = SPEAR_HELD; grip = SPEAR_GRIP_PX
	elif id == "gun":
		rig = GUN_RIG; key = "shot_%02d" % (SPEAR_FRAMES - 1); tex_path = GUN_TEX; grip = GUN_GRIP_PX
	elif id == "bow":
		rig = BOW_RIG; key = "draw_00"; tex_path = BOW_TEX; grip = BOW_TEX_GRIP
	else:
		return false
	var body := WeaponArt._load(rig + key + ".png")
	var tex := WeaponArt._load(tex_path)
	var hold := rig_hold(rig, key)
	if body == null or tex == null or hold.size() < 2:
		return false
	var k := HERO_H / SHEET_H
	var sz := body.get_size()
	var breath := 1.0 + 0.012 * sin(_t * 2.2)   # scaled from the feet so he stays planted
	var base := Transform2D(Vector2(_look_x, 0.0), Vector2(0.0, breath), Vector2(0, 17))
	_form_look(true)
	if dual and hold.size() >= 4:
		draw_set_transform_matrix(base * Transform2D(deg_to_rad(hold[3] as float), rig_point(hold[2] as Array, sz)))
		draw_texture_rect(tex, Rect2(-grip * k, tex.get_size() * k), false, mod * Color(0.55, 0.55, 0.6))
	_draw_tex(body, mod.a, mod, Vector2.ZERO, Vector2(1.0, breath), 0.0, SHEET_H)
	var hand := rig_point(hold[0] as Array, sz)
	draw_set_transform_matrix(base * Transform2D(deg_to_rad(hold[1] as float), hand))
	if id == "bow":
		var bsc := Vector2(BOW_TEX_SCALE, BOW_TEX_SCALE)
		draw_polyline(PackedVector2Array([(BOW_TEX_TOP - BOW_TEX_GRIP) * bsc, (BOW_TEX_BOT - BOW_TEX_GRIP) * bsc]), Color(0.95, 0.92, 0.85, 0.95) * mod, 1.2)
		draw_set_transform_matrix(base * Transform2D(deg_to_rad(hold[1] as float), hand) * Transform2D(Vector2(bsc.x, 0.0), Vector2(0.0, bsc.y), -BOW_TEX_GRIP * bsc))
		draw_texture(tex, Vector2.ZERO, mod)
	else:
		draw_texture_rect(tex, Rect2(-grip * k, tex.get_size() * k), false, mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

## Where the spear tip is (facing space, world px) in rig frame key, frame size sz.
static func spear_tip(key: String, sz: Vector2) -> Vector2:
	var hold := spear_hold(key)
	var k := HERO_H / SHEET_H
	var hand := Vector2(((hold[0][0] as float) - sz.x * 0.5) * k, ((hold[0][1] as float) - sz.y) * k)
	var tex := WeaponArt._load(SPEAR_HELD)
	return hand + Vector2.from_angle(deg_to_rad(hold[1] as float)) * (tex.get_width() - SPEAR_GRIP_PX.x) * k

## Spear: the hero's own rigged frames (one fluid motion per move) with the painted spear in his hand.
func _draw_spear_rig(mod: Color) -> bool:
	var pp := 1.0 - weapons.anim
	var key := spear_key(weapons.anim_dash, weapons.anim_special, weapons.anim_step, pp)
	var body := WeaponArt._load(SPEAR_RIG + key + ".png")
	var spear := WeaponArt._load(SPEAR_HELD)
	var hold := spear_hold(key)
	if body == null or spear == null or hold.is_empty():
		return false
	var at := Vector2.ZERO
	_form_look(true)
	_draw_tex(body, 1.0, mod, at, Vector2.ONE, 0.0, SHEET_H)
	var k := HERO_H / SHEET_H
	var sz := body.get_size()
	var hand := Vector2(((hold[0][0] as float) - sz.x * 0.5) * k, ((hold[0][1] as float) - sz.y) * k)
	var ang := deg_to_rad(hold[1] as float)
	var dir := Vector2.from_angle(ang)
	var base := Transform2D(Vector2(_look_x, 0.0), Vector2(0.0, 1.0), at + Vector2(0, 17))
	var tip := hand + dir * (spear.get_width() - SPEAR_GRIP_PX.x) * k
	var tc := weapons.tier_color().lerp(Color(1.0, 0.25, 0.25), 0.55)
	draw_set_transform_matrix(base * Transform2D(ang, hand))
	draw_texture_rect(spear, Rect2(-SPEAR_GRIP_PX * k, spear.get_size() * k), false, mod)
	draw_set_transform_matrix(base)
	var thrust := not key.begins_with("sweep")
	if thrust and pp > 0.12 and pp < 0.45:   # thrust streak trailing the tip
		var a := 1.0 - absf(pp - 0.26) / 0.19
		draw_line(tip - dir * 60.0, tip + dir * 4.0, Color(tc.r, tc.g, tc.b, 0.35 * a), 4.0)
		draw_line(tip - dir * 44.0, tip + dir * 2.0, Color(1.0, 1.0, 0.95, 0.6 * a), 1.2)
	if key.begins_with("sweep") and pp > 0.12 and pp < 0.5:   # the cut's arc, swept by the tip
		var a2 := 1.0 - absf(pp - 0.3) / 0.2
		var r := (tip - hand).length()
		var a1 := ang
		draw_arc(hand, r, a1 - 1.6, a1, 24, Color(tc.r, tc.g, tc.b, 0.5 * a2), 5.0)
		draw_arc(hand, r - 3.0, a1 - 1.2, a1, 24, Color(1.0, 0.95, 0.9, 0.55 * a2), 1.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

func _form_look(tint: bool) -> void:
	var look: Array = FORM_LOOK[clampi(weapons.form_index, 0, 7)]
	var own := LookData.dressed(relics) == ""   # a set has colours of its own
	_form_mat.set_shader_parameter("shift", float(look[0]) if tint and own and not WeaponArt.REAL_HERO else 0.0)   # the painted hero has no red slashes to turn, only a red cape
	_form_mat.set_shader_parameter("steel", Vector3((look[1] as Color).r, (look[1] as Color).g, (look[1] as Color).b))
	_form_mat.set_shader_parameter("steel_mix", float(look[2]) if own else 0.0)
	_form_mat.set_shader_parameter("gain", float(look[3]))

const BOW_RIG := "res://art/hero/bow_rig/"         # tools/rig_spear.py: draw_00..05 by charge, shoot / special 24 each
const BOW_TEX := "res://art/hero/bow/held.png"   # the hero's bow, string left off (tools/paint_weapons.py)
const BOW_TEX_GRIP := Vector2(34.0, 60.0)        # its grip, and the string ends at the tips (paint_weapons.ANCHORS["bow"])
const BOW_TEX_TOP := Vector2(12.0, 6.0)
const BOW_TEX_BOT := Vector2(12.0, 114.0)
const BOW_TEX_SCALE := HERO_H / SHEET_H         # one bow pixel = one hero pixel; tip to tip about 34 world px

## Bow: the hero's rigged frames (the draw hand pulls the string back with the charge; a shot snaps it, the hand flies back,
## then nocks the next arrow) with the painted bow in his bow hand and the string run through his draw hand.
func _draw_bow(mod: Color) -> bool:
	var pull := 0.0
	var pp := 1.0 - weapons.anim
	var since := pp * weapons.anim_dur
	pull = 0.45 if pp > 0.62 else 0.0   # the next arrow is nocked and half drawn
	var key := "%s_%02d" % ["special" if weapons.anim_special else "shoot", mini(int(pp * SPEAR_FRAMES), SPEAR_FRAMES - 1)]
	var body := WeaponArt._load(BOW_RIG + key + ".png")
	var btex := WeaponArt._load(BOW_TEX)
	var hold := rig_hold(BOW_RIG, key)
	if body == null or btex == null or hold.is_empty():
		return false
	var at := Vector2.ZERO
	_form_look(true)
	_draw_tex(body, 1.0, mod, at, Vector2.ONE, 0.0, SHEET_H)
	var sz := body.get_size()
	var hand := rig_point(hold[0] as Array, sz)
	var rear := rig_point(hold[2] as Array, sz)
	var aim := deg_to_rad(hold[1] as float)
	var frame := Transform2D(Vector2(_look_x, 0.0), Vector2(0.0, 1.0), at + Vector2(0, 17)) * Transform2D(aim, hand)   # +x = where the arrow flies
	var tc := weapons.tier_color().lerp(Color(1.0, 0.25, 0.25), 0.55)   # crimson energy, tinted by the weapon tier
	var bsc := Vector2(BOW_TEX_SCALE * (1.0 + 0.22 * pull), BOW_TEX_SCALE * (1.0 - 0.05 * pull))   # limbs flex as it is drawn
	var top := (BOW_TEX_TOP - BOW_TEX_GRIP) * bsc
	var bot := (BOW_TEX_BOT - BOW_TEX_GRIP) * bsc
	var nocked := pull > 0.0
	var quiver := sin(_t * 95.0) * 3.0 * exp(-since * 9.0) if since >= 0.0 else 0.0
	var nock := (rear - hand).rotated(-aim) if nocked else Vector2((top.x + bot.x) * 0.5 + quiver, (top.y + bot.y) * 0.5)
	draw_set_transform_matrix(frame)
	draw_polyline(PackedVector2Array([top, nock, bot]), Color(0.95, 0.92, 0.85, 0.95) * mod, 1.2)
	draw_set_transform_matrix(frame * Transform2D(Vector2(bsc.x, 0.0), Vector2(0.0, bsc.y), -BOW_TEX_GRIP * bsc))
	draw_texture(btex, Vector2.ZERO, mod)
	draw_set_transform_matrix(frame)
	if nocked:   # the arrow, from the draw hand to past the bow
		var head := Vector2(16.0, 0.0)
		draw_line(nock, head, Color(0.75, 0.78, 0.9) * mod, 1.6)
		draw_colored_polygon(PackedVector2Array([head + Vector2(7, 0), head + Vector2(0, -3), head + Vector2(0, 3)]), tc.lightened(0.3))
		draw_colored_polygon(PackedVector2Array([nock + Vector2(1, 0), nock + Vector2(7, -3.5), nock + Vector2(9, 0)]), Color(0.8, 0.12, 0.2) * mod)
		draw_colored_polygon(PackedVector2Array([nock + Vector2(1, 0), nock + Vector2(9, 0), nock + Vector2(7, 3.5)]), Color(0.6, 0.08, 0.15) * mod)
	if since >= 0.0 and since < 0.16:   # release flash, bigger for the charged shot
		var f := since / 0.16
		var big := 2.2 if weapons.anim_special else 1.0
		var c2 := Vector2(12.0, 0.0)
		draw_arc(c2, (6.0 + 26.0 * f) * big, 0.0, TAU, 24, Color(tc.r, tc.g, tc.b, 1.0 - f), 2.5)
		draw_line(c2, c2 + Vector2((30.0 + 60.0 * f) * big, 0.0), Color(1, 1, 1, (1.0 - f) * 0.8), 2.0 * big)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

const GUN_RIG := "res://art/hero/gun_rig/"         # tools/rig_spear.py: shot / special, 24 frames each
const GUN_TEX := "res://art/hero/gun/held.png"   # tools/make_gun_held.py, in the hero's palette
const GUN_GRIP_PX := Vector2(74.0, 14.0)         # front hand on the foregrip, on the barrel line (make_gun_held.FORE / AXIS)
const GUN_MUZZLE_PX := Vector2(123.0, 14.0)
const GUN_PORT_PX := Vector2(52.0, 7.0)

## Gun shots: the hero's rigged frames, both hands on the painted gun. Normal shots: the muzzle climbs a little, a short
## flash, one shell. Special (shotgun burst): the whole body rocks back, a crimson-gold blast cone fans out at the
## real spread and pellet count, embers fly, smoke rolls off the barrel and spent shells spin away.
func _draw_gun_blast(mod: Color) -> bool:
	var pp := 1.0 - weapons.anim
	var big := weapons.anim_special
	var key := "%s_%02d" % ["special" if big else "shot", mini(int(pp * SPEAR_FRAMES), SPEAR_FRAMES - 1)]
	var body := WeaponArt._load(GUN_RIG + key + ".png")
	var gun := WeaponArt._load(GUN_TEX)
	var hold := rig_hold(GUN_RIG, key)
	if body == null or gun == null or hold.is_empty():
		return false
	var since := pp * weapons.anim_dur
	var at := Vector2.ZERO
	_form_look(true)
	_draw_tex(body, 1.0, mod, at, Vector2.ONE, 0.0, SHEET_H)
	var k := HERO_H / SHEET_H
	var hand := rig_point(hold[0] as Array, body.get_size())
	var gang := deg_to_rad(hold[1] as float)
	var base := Transform2D(Vector2(_look_x, 0.0), Vector2(0.0, 1.0), at + Vector2(0, 17))
	draw_set_transform_matrix(base * Transform2D(gang, hand))
	draw_texture_rect(gun, Rect2(-GUN_GRIP_PX * k, gun.get_size() * k), false, mod)
	var port := hand + ((GUN_PORT_PX - GUN_GRIP_PX) * k).rotated(gang)
	draw_set_transform_matrix(base * Transform2D(gang, hand + ((GUN_MUZZLE_PX - GUN_GRIP_PX) * k).rotated(gang)))   # effects fire along the barrel
	var m := Vector2.ZERO
	var sp: Dictionary = weapons.def.special if big else weapons.def
	var n := maxi((sp.count as int) + int(weapons._m("proj_count")), 1)
	var half := maxf(deg_to_rad(sp.spread as float) * 0.5, 0.12)
	var size := 1.0 if big else 0.4
	var flash_t := 0.16 if big else 0.07
	var crimson := Color(0.85, 0.1, 0.16)
	var gold := Color(1.0, 0.8, 0.35)
	var tc := weapons.tier_color().lerp(crimson, 0.6)
	if since < flash_t:   # blast: jagged crimson star, orange body, gold-white core, all inside the real spread
		var f := since / flash_t
		var a := 1.0 - f
		var L := (30.0 + 55.0 * sqrt(f)) * size
		var layers := [[1.0, 1.0, Color(tc.r * 0.85, tc.g * 0.5, tc.b * 0.5, a)], [0.72, 0.7, Color(0.95, 0.32, 0.05, a)], [0.45, 0.4, Color(1.0, 0.93, 0.7, a)]]
		for ly in layers:
			var pts := PackedVector2Array([m + Vector2(-3.0, 0.0)])
			for q in 9:
				var u := lerpf(-1.0, 1.0, float(q) / 8.0)
				var r := L * (ly[0] as float) * (1.0 if q % 2 == 0 else 0.62) * (1.0 - 0.25 * u * u)
				pts.append(m + Vector2.from_angle(u * half * 1.25 * (ly[1] as float + 0.3)) * r)
			draw_colored_polygon(pts, ly[2] as Color)
		draw_circle(m, (3.0 + 4.0 * a) * maxf(size, 0.6), Color(1.0, 0.97, 0.85, a))
		if big:
			draw_arc(m + Vector2(4.0, 0.0), 10.0 + 34.0 * f, -half - 0.35, half + 0.35, 14, Color(1.0, 0.75, 0.4, a), 2.0)
	if since < 0.09:   # pellet tracers at the real spread, one per pellet
		for i in n:
			var ang := lerpf(-half, half, float(i) / float(maxi(n - 1, 1)))
			var dir := Vector2.from_angle(ang)
			var d0 := since * 900.0
			draw_line(m + dir * d0, m + dir * (d0 + 26.0), Color(1.0, 0.9, 0.6, 1.0 - since / 0.09), 2.0)
	for i in (8 if big else 3):   # embers thrown along the cone
		var ea := lerpf(-half * 1.3, half * 1.3, fmod(float(i) * 0.618, 1.0))
		var dist := since * (260.0 + 90.0 * float(i % 3))
		var ep := m + Vector2.from_angle(ea) * dist + Vector2(0.0, 300.0 * since * since)
		var life := 1.0 - clampf(since / 0.3, 0.0, 1.0)
		if life > 0.0:
			draw_circle(ep, 1.4 + float(i % 2), Color(gold.r, gold.g * 0.8, gold.b * 0.5, life))
	for i in (5 if big else 1):   # smoke rolling off the barrel
		var t0 := float(i) * 0.025
		if since > t0:
			var st := since - t0
			var sp2 := m + Vector2(6.0 + float(i) * 9.0 + st * 40.0, -st * 55.0 - float(i % 2) * 4.0)
			var al := 0.55 * (1.0 - clampf(pp * 1.15, 0.0, 1.0))
			draw_circle(sp2, (4.0 + st * 45.0) * maxf(size, 0.6), Color(0.42, 0.38, 0.4, al))
			draw_circle(sp2 + Vector2(-1.5, -1.5), (2.5 + st * 30.0) * maxf(size, 0.6), Color(0.6, 0.55, 0.55, al * 0.6))
	for i in (2 if big else 1):   # spent shells spin up and back
		var st := since - 0.05 * float(i)
		if st > 0.0:
			var sh := port + Vector2(-60.0 * st - 10.0 * float(i), -70.0 * st + 0.5 * 1100.0 * st * st)   # out the side, then down
			var rot := st * 30.0
			draw_set_transform_matrix(Transform2D(Vector2(_look_x, 0.0), Vector2(0.0, 1.0), at + Vector2(0, 17)) * Transform2D(rot, sh))
			draw_rect(Rect2(-3.5, -2.0, 7.0, 4.0), Color(0.05, 0.03, 0.05) * mod)
			draw_rect(Rect2(-2.5, -1.2, 3.5, 2.4), Color(0.7, 0.1, 0.15) * mod)
			draw_rect(Rect2(1.0, -1.2, 1.8, 2.4), gold * mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

## Hammer frame index at progress pp: swing frames spread over [0, hit), the last (impact) frame from hit on.
static func heavy_frame(pp: float, hit: float, n: int) -> int:
	return mini(int(pp / hit * (n - 1)), n - 2) if pp < hit else n - 1

## One weapon-board frame, flipped to face _look_x, with forward offset, squash/stretch and lean.
func _draw_board(id: String, col: int, mod: Color, off: Vector2, stretch: Vector2, lean: float) -> void:
	var sheet := WeaponArt.sheet(id)
	var cell: Vector2 = WeaponArt.CELL[id]
	var sc := HERO_H / (cell.y * 0.8)
	sc *= float(BOARD_SCALE.get(id, 1.0))
	draw_set_transform_matrix(Transform2D(Vector2(_look_x * sc * stretch.x, 0.0), Vector2(-_look_x * lean * sc, sc * stretch.y), Vector2(off.x * _look_x, 17.0 + off.y)))
	draw_texture_rect_region(sheet, Rect2(-cell.x * 0.30, -cell.y * 0.93, cell.x, cell.y), WeaponArt.frame_rect(id, weapons.form_index, col), mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Sprite rendering: hero gif frames for idle/walk/run/dash/hurt/death, weapon-board frames while attacking.
## What his body does: standing, the plain combo (clip, where it starts, where it lands, where it is over), and what an ability's
## shape asks of it. The blow lands when the damage does.
const MOVES3: Dictionary = {
	"sword": {"idle": "SwordGuard", "combo": [["SwordR", 0.0, 0.1, 0.42], ["SwordL", 0.0, 0.1, 0.42], ["SwordOver", 0.0, 0.1, 0.46]],
		"wave": ["SwordOver", 0.0, 0.1, 0.5], "rush": ["SwordR", 0.0, 0.1, 0.42]},
	"spear": {"idle": "SpearIdle", "combo": [["SpearJab", 0.0, 0.1, 0.42], ["SpearLow", 0.0, 0.1, 0.42], ["SpearWheel", 0.0, 0.1, 0.46]], "corpse": ["Call", 0.2, 0.6, 1.1], "rain": ["Slam", 0.2, 0.6, 1.0], "wave": ["SpearJab", 0.0, 0.1, 0.42]},
	"hammer": {"idle": "HammerIdle", "combo": [["HammerFall", 0.0, 0.25, 0.85], ["HammerRound", 0.0, 0.25, 0.85], ["HammerLeap", 0.0, 0.25, 0.85]], "spiral": ["HammerSide", 0.1, 0.42, 0.9], "pull": ["HammerOver", 0.1, 0.42, 0.9], "rain": ["Call", 0.2, 0.6, 1.1]},
	"bow": {"idle": "BowIdle", "combo": [["BowLoose", 0.0, 0.0, 0.5]], "volley": ["BowShot", 0.05, 0.25, 0.55], "bomb": ["BowShot", 0.05, 0.25, 0.55], "rain": ["BowSky", 0.0, 0.25, 0.6], "sentry": ["Interact", 0.1, 0.4, 0.9], "blink": ["BowShot", 0.1, 0.25, 0.5]},
	"gun": {"idle": "GunAim", "combo": [["GunKick", 0.0, 0.0, 0.2]], "chain": ["GunKick", 0.0, 0.02, 0.2], "rain": ["Call", 0.2, 0.6, 1.1], "field": ["Spell_Simple_Shoot", 0.0, 0.1, 0.5]},
	"daggers": {"idle": "DaggerIdle", "combo": [["DagThroat", 0.0, 0.03, 0.2], ["DagBelly", 0.0, 0.03, 0.2], ["DagWheel", 0.0, 0.03, 0.2], ["DagBack", 0.0, 0.07, 0.26]], "volley": ["DagFan", 0.0, 0.08, 0.36], "strikes": ["DagBack", 0.0, 0.07, 0.2], "blink": ["DagBack", 0.03, 0.08, 0.26], "smoke": ["DagSmoke", 0.0, 0.1, 0.4]},
	"claws": {"idle": "ClawIdle", "combo": [["ClawR", 0.0, 0.03, 0.18], ["ClawL", 0.0, 0.03, 0.18], ["ClawBoth", 0.0, 0.035, 0.2]], "wave": ["RakeX", 0.0, 0.12, 0.44], "cone": ["ClawBoth", 0.0, 0.04, 0.3]},
	"axe": {"idle": "HammerIdle", "combo": [["HammerRound", 0.1, 0.25, 0.7], ["HammerSide", 0.2, 0.42, 0.9], ["HammerFall", 0.0, 0.25, 0.85]], "wave": ["HammerRound", 0.1, 0.25, 0.7], "rain": ["Slam", 0.2, 0.6, 1.0], "orb": ["HammerSide", 0.1, 0.42, 0.9]},
	"staff": {"idle": "SpearIdle", "combo": [["Spell_Simple_Shoot", 0.0, 0.1, 0.5]], "rain": ["Call", 0.2, 0.6, 1.1], "field": ["Slam", 0.2, 0.6, 1.0], "sentry": ["Slam", 0.2, 0.6, 1.0]},
	"orb": {"idle": "Idle", "combo": [["Spell_Simple_Shoot", 0.0, 0.1, 0.5]], "rain": ["Call", 0.2, 0.6, 1.1], "field": ["Call", 0.2, 0.6, 1.1], "sentry": ["Call", 0.2, 0.6, 1.1]},
	"bear": {"idle": "ClawIdle", "combo": [["ClawR", 0.0, 0.05, 0.3], ["ClawL", 0.0, 0.05, 0.3], ["Slam", 0.2, 0.6, 1.0]], "wave": ["RakeX", 0.0, 0.12, 0.44], "rain": ["Slam", 0.2, 0.6, 1.0]},
	"wolf": {"idle": "ClawIdle", "combo": [["ClawR", 0.0, 0.03, 0.18], ["ClawL", 0.0, 0.03, 0.18], ["ClawBoth", 0.0, 0.035, 0.2]], "wave": ["RakeX", 0.0, 0.12, 0.44], "rain": ["Slam", 0.2, 0.6, 1.0]},
	"stag": {"idle": "Idle", "combo": [["Spell_Simple_Shoot", 0.0, 0.1, 0.5]], "rain": ["Call", 0.2, 0.6, 1.1]},
}
## A spell's own move, before what its shape asks: [clip, where it starts, where it lands, where it is over].
const BY_MOVE: Dictionary = {"flurry": ["Flurry", 0.0, 0.05, 0.44], "palm": ["Palm", 0.0, 0.1, 0.5], "kick": ["KickTurn", 0.0, 0.11, 0.44], "breath": ["Breath", 0.0, 0.04, 0.9], "pray": ["Pray", 0.0, 0.05, 1.3], "lotus": ["Lotus", 0.0, 0.05, 1.0], "quake": ["Slam", 0.5, 0.6, 1.0], "paw": ["ClawR", 0.0, 0.05, 0.34], "paw_l": ["ClawL", 0.0, 0.05, 0.34], "throw": ["KnifeThrow", 0.0, 0.08, 0.42]}
const SADDLE := 46.0      ## how high he sits on the war horse
const SURGE: Dictionary = {"sword": 11.0, "spear": 15.0, "hammer": 13.0, "daggers": 9.0, "claws": 6.0, "gun": -4.0, "bow": -3.0, "axe": 13.0, "staff": 5.0, "orb": 3.0}   ## px he leans into a blow (or back from a shot)
const SHAPES3: Dictionary = {"form": ["Call", 0.2, 0.6, 1.4], "bomb": ["Spell_Simple_Shoot", 0.0, 0.1, 0.5], "orb": ["Spell_Simple_Shoot", 0.0, 0.1, 0.5], "strafe": ["BowLoose", 0.0, 0.0, 0.5], "pull": ["Slam", 0.2, 0.6, 1.0], "smoke": ["Slam", 0.2, 0.6, 1.0], "cry": ["Call", 0.2, 0.6, 1.4], "hunt": ["Call", 0.2, 0.6, 1.4], "orbit": ["Call", 0.25, 0.6, 1.2], "nova": ["Slam", 0.2, 0.6, 1.0], "vow": ["Call", 0.2, 0.6, 1.4], "blink": ["Dash", 0.0, 0.1, 0.2], "rush": ["Dash", 0.0, 0.1, 0.2]}

## A hero's body (his own, or his double's) with his weapon, his colours and what he wears.
## bare: his masters fight with their hands.
func dress_body(pp: Puppets, b: Dictionary, bare: bool = false) -> void:
	if weapons.form != "":      # a beast holds nothing and wears what grows on it
		pp.arm(b, "none")
		pp.wear(b, "", "", null)
		pp.dye(b, {})
		return
	if bare: pp.arm(b, "none")
	elif weapons.def.has("hand"): pp.arm(b, "chains")      # the battle mage: his staff stays on his back, so to speak
	else: pp.arm(b, weapons.weapon_id, weapons.tier_color() if weapons.form_index > 0 else Color.WHITE, ClassData.get_def(weapons.cls).get("shield", false) as bool, relics.get("weapon", "") as String)
	var sid := LookData.dressed(relics)
	pp.dye(b, LookData.SETS.get(sid, {}), pp.wear(b, LookData.worn(relics, "head"), LookData.worn(relics, "shoulders"), WeaponArt.worn("back_" + sid) if sid != "" and RelicsData.set_count(relics, sid) >= 4 else null))

func _draw_solid() -> void:
	draw_set_transform(Vector2(0, 17), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.45))
	if Fx.solid(get_parent()) == null:
		var tc := weapons.tier_color()
		draw_arc(Vector2.ZERO, 24.0 + sin(_t * 3.0) * 1.2, 0.0, TAU, 28, Color(tc.r, tc.g, tc.b, 0.55), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var way := moves()
	var clip: String = way.idle
	if weapons.swing_t > 3.5 and (weapons.weapon_id in ["sword", "daggers", "claws", "orb"] or weapons.form != ""):
		clip = "Idle"      # the fight is over: he straightens up
	var t := _t
	var to := facing if weapons.anim > 0.0 or velocity.length() < 25.0 else velocity
	var lift := 0.0
	var surge := Vector2.ZERO
	var wheel := Vector2.ZERO
	var shape := weapons.anim_shape
	if skills != null: lift = skills.hop
	var melt := 0.15
	var over: Array = []
	if health.is_dead():
		clip = "Death01"
		t = _death_t * 1.5
		to = Vector2.ZERO
	elif skills != null and skills._leap_t > 0.0:        # up, over, and down with everything
		clip = "Leap"
		t = 0.36 * (1.0 - skills._leap_t / maxf(skills._leap_d, 0.01))
	elif shape == "leap" and weapons.anim > 0.0:
		clip = "HammerOver"
		t = lerpf(0.42, 0.85, 1.0 - weapons.anim)
	elif skills != null and skills._flip_t > 0.0:        # head over heels: backwards, or forwards if that is where he looks
		clip = "Roll"
		var ahead := skills._flip_way.dot(facing) > 0.3
		var k := 1.0 - skills._flip_t / SkillRunner.FLIP_S
		t = lerpf(0.12, 0.78, k if ahead else 1.0 - k)
		to = skills._flip_way if ahead else -skills._flip_way
	elif skills != null and skills.riding():
		clip = "Ride"
		t = fposmod(_t, 0.4)
		to = velocity if velocity.length() > 20.0 else facing
		lift = SADDLE + 4.0 * sin(_t * 15.7)
	elif shape == "whirl" and skills.whirling():
		clip = "Spin"
		to = Vector2.from_angle(_t * 17.0)
	elif is_dashing() or (flying() and shape in ["rush", "blink", ""]):
		clip = "Dash" if weapons.anim_move != "flykick" or is_dashing() else "KickFly"
		t = 0.1
		to = _dash_dir if is_dashing() else facing
		if clip == "KickFly": lift = maxf(lift, 26.0)
	elif weapons.anim > 0.0:
		var m: Array
		if weapons.anim_move != "":
			m = BY_MOVE.get(weapons.anim_move, way.get(shape, SHAPES3.get(shape, way.combo[-1])))
		else:
			m = way.combo[weapons.anim_step % (way.combo as Array).size()]
		var wind: float = weapons.def.get("windup", 0.0) if weapons.anim_move == "" else 0.05
		var past := maxf(weapons.swing_t - _held, minf(weapons.swing_t, wind))
		clip = m[0]
		if past < wind: t = lerpf(m[1], m[2], past / wind)
		else: t = lerpf(m[2], m[3], clampf((past - wind) / maxf(weapons.anim_dur - wind, 0.05), 0.0, 1.0))
		to = facing
		melt = clampf(wind * 0.8, 0.045, 0.1)      # into a blow at once
		_blow = [clip, t, m[3], ((m[3] as float) - (m[2] as float)) / maxf(weapons.anim_dur - wind, 0.05), 0.0]
		if weapons.anim_move == "" and SURGE.has(weapons.weapon_id):      # his weight goes into it and comes back
			surge = facing * (SURGE[weapons.weapon_id] as float) * sin(PI * clampf(past / (wind + 0.17), 0.0, 1.0)) * (1.35 if weapons.is_heavy() and weapons.def.kind != "projectile" else 1.0)
		if clip == "HammerLeap":              # off the ground with it, and down with it
			lift = maxf(lift, 30.0 * sin(PI * clampf(past / wind, 0.0, 1.0)))
		elif clip == "DagWheel":              # on his heel, once round, both blades out
			wheel = facing.rotated(-deg_to_rad(360.0 * (1.0 - pow(1.0 - clampf(past / 0.19, 0.0, 1.0), 1.6))))
		elif clip == "KickTurn":              # he whips round into it
			wheel = facing.rotated(deg_to_rad(230.0 * pow(1.0 - clampf(past / 0.12, 0.0, 1.0), 1.4)))
		elif clip == "Lotus":                 # and hangs there
			lift = maxf(lift, 30.0 * smoothstep(0.0, 0.14, past) * smoothstep(0.0, 0.2, weapons.anim_dur - past))
		elif clip == "SpearWheel":            # right round, the point passing before him as it strikes
			var turn := -100.0 * (1.0 - past / wind) if past < wind else 360.0 * (1.0 - pow(1.0 - clampf((past - wind) / 0.27, 0.0, 1.0), 1.8))
			wheel = facing.rotated(-deg_to_rad(turn))
	elif velocity.length() > 30.0:
		var sp := velocity.length()
		clip = "Sprint" if sp > 230.0 else "Jog_Fwd" if sp > 90.0 else "Walk"
		var long: float = {"Sprint": 0.6667, "Jog_Fwd": 0.9333, "Walk": 1.3333}[clip]
		_stride = fposmod(_stride + _dt * sp / (HERO3_H * ({"Sprint": 5.0, "Jog_Fwd": 2.9, "Walk": 0.95}[clip] as float)) / long, 1.0)
		t = _stride * long
	elif stun_t > 0.0:
		clip = "Zombie_Idle"
		t = _t * 1.3
	elif weapons.reload_left > 0.0:
		clip = "GunLoad"
		t = 1.0 - weapons.reload_left / (weapons.def.reload as float)
	if weapons.anim <= 0.0 and not _blow.is_empty():
		_blow[4] += _dt
		if (_blow[4] as float) < 0.12 and clip == way.idle:      # the next one may begin here: no falling back between
			clip = _blow[0]
			t = _blow[2]
			to = facing
		var left := 1.0 - (_blow[4] as float) / 0.3
		if left <= 0.0 or clip in ["Dash", "Leap", "Spin", "Death01", "KickFly", "Roll", "Ride"]: _blow = []
		else: over = [_blow[0], minf((_blow[1] as float) + (_blow[3] as float) * (_blow[4] as float), _blow[2]), smoothstep(0.0, 1.0, left)]
	_surge = _surge.lerp(surge, 1.0 - exp(-30.0 * _dt))
	surge = _surge
	var mod := Color(1.7, 0.75, 0.75) if _hurt_flash > 0.0 else (Color(0.42, 0.4, 0.62, 0.42) if skills != null and skills.hidden() else skills.shade() if skills != null else Color.WHITE)
	var pp := Puppets.one(self)
	var who := look_body()
	var b := pp.body(self, who)
	b["melt"] = melt
	b["over"] = over
	b["turn"] = 22.0
	b["go"] = velocity if not is_dashing() else Vector2.ZERO
	if material != Outline.solid(): material = Outline.solid()
	dress_body(pp, b)
	if Spells.now != null and Fx.solid(get_parent()) != null: Auras.hero(self, Spells.now)
	var sid := LookData.dressed(relics)
	var many := RelicsData.set_count(relics, sid) if sid != "" else 0
	if many >= 6:
		_set_light(Transform2D(0.0, Vector2.ONE * 0.5, 0.0, Vector2(0, -44.0 - lift)), LookData.SETS[sid].glow)
	if wheel != Vector2.ZERO:
		to = wheel
		b.yaw = atan2(to.x, to.y / sin(Puppets.TILT))
	if clip == "Spin": b.yaw = atan2(to.x, to.y / sin(Puppets.TILT))     # the turning is the blow: no easing
	b["wind"] = clampf(velocity.length() / 385.0, 0.0, 1.15) if clip != "Death01" else 0.0
	if clip in ["Leap", "Dash", "Spin", "KickFly", "Roll", "Ride"]: b["wind"] = 1.25
	var tall := HERO3_H * (TALL.get(who, 1.0) as float) * (skills.girth() if who == "bear" and skills != null else 1.0)
	Puppets.show_on(self, self, who, clip, t, to, tall, Vector2(0, 17.0 - lift) + surge, _t, mod)
	_show_edge(pp, b, Vector2(0, 17.0 - lift) + surge)
	if weapons.def.has("mag") and weapons.reload_left > 0.0:
		draw_arc(Vector2(0, -HERO3_H - 6.0), 10.0, 0.0, TAU * (1.0 - weapons.reload_left / float(weapons.def.reload)), 16, Color(1, 0.9, 0.4), 3.0)

const HERO3_H := 102.0
const TALL: Dictionary = {"bear": 1.32, "wolf": 1.1, "stag": 1.25, "druid": 1.06, "hunter": 0.98, "monk": 0.97}      ## bodies that stand higher than the knight

func _draw_sprites() -> void:
	var dead := health != null and health.is_dead()
	_form_mat.set_shader_parameter("shift", 0.0)
	_form_mat.set_shader_parameter("steel_mix", 0.0)
	draw_set_transform(Vector2(0, 17), 0.0, Vector2(1.0, 0.35))   # ground shadow
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.45))
	var tc := weapons.tier_color() if weapons != null else Color.WHITE
	draw_arc(Vector2.ZERO, 24.0 + sin(_t * 3.0) * 1.2, 0.0, TAU, 28, Color(tc.r, tc.g, tc.b, 0.55), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in _trail.size():   # dash afterimages
		var ghost := WeaponArt.hero_sheet("run", 3)
		if ghost != null:
			_draw_tex(ghost, float(i + 1) / float(_trail.size() + 1) * 0.35, Color(0.6, 0.85, 1.0), to_local(_trail[i]), Vector2.ONE, 0.0, SHEET_H)
	var mod := Color.WHITE
	if _hurt_flash > 0.0:
		mod = Color(1.6, 0.7, 0.7)
	if dead:
		var di := 0 if _death_t < 0.1 else (1 if _death_t < 0.24 else (2 if _death_t < 0.42 else (3 if _death_t < 0.6 else (4 if _death_t < 0.78 else 5))))
		var dtex := WeaponArt.hero_sheet("dead", di)
		if dtex != null:
			_draw_tex(dtex, 1.0, mod, Vector2.ZERO, Vector2.ONE, 0.0, SHEET_H)
		else:
			_draw_hero(12 if _death_t < 0.25 else (13 if _death_t < 0.7 else 14))
		return
	var id := weapons.weapon_id
	var seq: Dictionary = WeaponArt.SEQ[id]
	var col := -1
	var prev := -1
	var pp := 0.0
	if weapons.anim > 0.0 and not is_dashing():
		var chain: Array
		if weapons.anim_special:
			chain = seq.special as Array
		else:
			var basics: Array = seq.basic as Array
			chain = basics[0 if weapons.anim_side > 0.0 else (1 if basics.size() > 1 else 0)] as Array
		pp = 1.0 - weapons.anim
		# strike frames play over the first 78% with ease-out (fast contact, lingering follow-through); the tail recovers to ready
		var fp := 1.0 - pow(1.0 - clampf(pp / 0.78, 0.0, 1.0), 1.6)
		var ci := mini(int(fp * chain.size()), chain.size() - 1)
		col = chain[ci] as int
		if ci > 0:
			prev = chain[ci - 1] as int
	var attacking := weapons.anim > 0.0 and (not is_dashing() or weapons.anim_dash)   # a dash attack plays its own move even mid-dash
	if attacking and (MELEE_RIG.has(id) or PAINT_COMBO.has(id)) and _draw_painted(id, mod):
		if id == "gun":
			_draw_painted_flash()
		var tail := (1.0 - weapons.anim - 0.85) / 0.15   # the clip's last 15%: the ready stance fades in, so the swing ends with no pop
		if tail > 0.0 and id != "gun" and not weapons.anim_dash and weapons.anim_move == "":   # the gun holds its aim (below)
			_draw_ready(id, Color(mod.r, mod.g, mod.b, clampf(tail, 0.0, 1.0)))
		return
	if id == "gun" and WeaponArt.REAL_HERO and weapons.anim <= 0.0 and weapons.swing_t < GUN_AIM_HOLD and velocity.length() < 30.0 and not is_dashing():
		var gi := paint_index("gun")   # between shots he keeps the revolver up, aimed, then lowers it into the stance
		if gi.has("shot"):
			var gr: Dictionary = gi.shot
			if _draw_painted("gun", mod, [gr, int(gr.n) - 1, "shot"]):
				var lower := (weapons.swing_t - GUN_AIM_HOLD + 0.12) / 0.12
				if lower > 0.0:
					_draw_ready(id, Color(mod.r, mod.g, mod.b, clampf(lower, 0.0, 1.0)))
				return
	if id == "bow" and weapons.anim > 0.0 and not is_dashing() and _draw_bow(mod):
		return
	if id == "gun" and weapons.anim > 0.0 and not is_dashing() and _draw_gun_blast(mod):
		return
	if id == "spear" and attacking and _draw_spear_rig(mod):
		return
	if MELEE_RIG.has(id) and attacking and _draw_melee_rig(id, mod):
		return
	if col >= 0 and ATTACKS.has(id) and _draw_sheet_attack(id, mod):
		return
	if col >= 0:
		# wind-up (pull back) -> strike (surge forward) -> settle; frames are held, so body motion carries the swing
		var surge := 0.0
		var sq := Vector2.ONE
		var lean := 0.0
		var kind: String = weapons.def.kind
		var amp := 14.0 if kind in ["thrust", "slam", "arc"] else 5.0
		# anticipation (0-0.12): coil back and down; strike (0.12-0.4): lunge + stretch; recovery (0.4-1): overshoot, settle
		var coil := sin(clampf(pp / 0.12, 0.0, 1.0) * PI * 0.5) * (1.0 - clampf((pp - 0.12) / 0.06, 0.0, 1.0))
		var strike := sin(clampf((pp - 0.1) / 0.3, 0.0, 1.0) * PI * 0.5)
		var settle := 1.0 - clampf((pp - 0.4) / 0.6, 0.0, 1.0)
		surge = amp * strike * settle * settle - 5.0 * coil - amp * 0.18 * sin(clampf((pp - 0.4) / 0.6, 0.0, 1.0) * PI)
		lean = 0.13 * strike * settle - 0.07 * coil
		var dip := 0.035 * sin(clampf((pp - 0.55) / 0.45, 0.0, 1.0) * PI)   # weight drops as the body catches itself
		sq = Vector2(1.0 + 0.07 * strike * settle + 0.03 * coil, 1.0 - 0.04 * strike * settle - 0.04 * coil - dip)
		if prev >= 0 and pp > 0.0 and pp < 0.5:   # smear: previous frame ghosted behind the new one
			_draw_board(id, prev, Color(mod.r, mod.g, mod.b, 0.35 * (1.0 - pp * 2.0)), Vector2(surge - 8.0, 0.0), sq, lean)
		_draw_board(id, col, mod, Vector2(surge, 0.0), sq, lean)
		if pp > 0.78 and col != 0:   # recover: crossfade into the ready stance
			_draw_board(id, 0, Color(mod.r, mod.g, mod.b, (pp - 0.78) / 0.22), Vector2(surge, 0.0), sq, lean)
		return
	var speed := velocity.length()
	if is_dashing():
		for j in 6:   # speed streaks trailing behind the dash
			var off := _dash_dir.orthogonal() * (float(j) - 2.5) * 6.0 + Vector2(0, -26)
			var ln := 26.0 + float((j * 7) % 5) * 8.0
			draw_line(off - _dash_dir * 8.0, off - _dash_dir * ln, Color(0.7, 0.9, 1.0, 0.45), 2.0)
		var dp := 1.0 - clampf(_dash_left / maxf(stats.dash_time, 0.01), 0.0, 1.0)   # 0 -> 1 across the dash
		var df := 0 if dp < 0.12 else (1 if dp < 0.55 else (2 if dp < 0.85 else 3))
		var dsh := WeaponArt.hero_sheet("run", 3)   # a long-stride run frame, stretched and leaned into the dash
		if dsh != null:
			_draw_tex(dsh, 1.0, mod, Vector2.ZERO, Vector2(1.14, 0.94), 0.12, SHEET_H if WeaponArt.REAL_HERO else RUN_H)
		else:
			_draw_hero(3, 1.0, mod, Vector2.ZERO, Vector2(1.18, 0.92), 0.18)
	elif _hurt_flash > 0.12:
		var hs := WeaponArt.hero_sheet("idle", 0)
		if hs != null:
			_draw_tex(hs, 1.0, mod, Vector2(-_look_x * 3.0, 0.0), Vector2(1.04, 0.95), -0.08, SHEET_H)
		else:
			_draw_hero(12, 1.0, mod)
	elif speed > 30.0:
		# 12-frame cycles from the supplied sheet (two strides each), the rate following ground speed, mirrored to face
		# the travel direction: the sprint at speed, the walk while he is only getting going or slowed
		var rate := _run_rate(speed)
		var rt := WeaponArt.hero_sheet("run", int(_t * rate) % 12)
		var wt := WeaponArt.hero_sheet("walk", int(_t * rate) % 12)
		if rt != null and speed > 180.0:
			var lift := absf(sin(_t * rate / 12.0 * TAU))   # airborne mid-stride
			_draw_tex(rt, 1.0, mod, Vector2(0.0 if WeaponArt.REAL_HERO else _look_x * 6.0, -lift * 3.0), Vector2.ONE, 0.0, SHEET_H if WeaponArt.REAL_HERO else RUN_H)   # the run frames sit his body left of centre (the cape streams behind)
		elif wt != null:
			# a walk, not a run: upright, feet stay down, only a small rise as each leg passes under the body
			var st := absf(sin(_t * rate / 12.0 * TAU))
			_draw_tex(wt, 1.0, mod, Vector2(0.0, -st * 1.5), Vector2.ONE, 0.02, SHEET_H)
		else:
			_draw_hero(1 if sin(_t * 9.0) > 0.0 else 0, 1.0, mod, Vector2.ZERO, Vector2.ONE, 0.07)
	elif _draw_ready(weapons.weapon_id, mod):
		pass
	else:
		var it := WeaponArt.hero_sheet("idle", 0)   # the supplied idle frames are each redrawn (head, cape, stance shift), so cycling them made him wander
		if it != null:
			_draw_tex(it, 1.0, mod, Vector2.ZERO, Vector2(1.0, 1.0 + 0.012 * sin(_t * 2.2)), 0.0, SHEET_H)   # breathing, scaled from the feet so he stays planted
		else:
			_draw_hero(0, 1.0, mod, Vector2(0, _bob), Vector2(1.0, 1.0 + 0.012 * sin(_t * 2.5)))
	if weapons.def.has("mag") and weapons.reload_left > 0.0:
		draw_arc(Vector2(0, -60), 10.0, 0.0, TAU * (1.0 - weapons.reload_left / float(weapons.def.reload)), 16, Color(1, 0.9, 0.4), 3.0)
