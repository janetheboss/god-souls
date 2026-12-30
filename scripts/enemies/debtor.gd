class_name Debtor
extends Enemy
## Somebody who owes the Keeper of Wagers, on the run with a sack full of it. He sleeps somewhere on a floor (Room._build_debtor), not on every one. Whoever comes near
## wakes him, and he runs: he never strikes, stops now and then for breath, and is gone through a hole of his own after a while. For each third of his life that he
## loses something falls out of the sack, and all the rest where he falls (RunController._settle).

signal spilled(at: Vector2)

## Who it may be: whose body, how fast, how much of a leader's life, seconds until he is gone, how often he turns up among them, his colour. Things: pieces and legendaries; purse:
## shards; key: a keystone.
const KINDS: Dictionary = {
	"debtor": {"name": "The Debtor", "body": "carrion_rat", "speed": 268.0, "life": 0.75, "stays": 17.0, "often": 50, "big": 1.35, "col": Color(1.0, 0.8, 0.35)},
	"cutter": {"name": "The Purse-Cutter", "body": "spawnling", "speed": 292.0, "life": 0.6, "stays": 15.0, "often": 30, "big": 1.3, "col": Color(1.0, 0.3, 0.2)},
	"thief": {"name": "The Key Thief", "body": "lantern_ghoul", "speed": 246.0, "life": 0.9, "stays": 19.0, "often": 20, "big": 1.2, "col": Color(0.45, 0.7, 1.0)},
}
var who: String = "debtor"
static func which(dice: RandomNumberGenerator) -> String:
	var x := dice.randi() % 100
	for k in KINDS:
		x -= KINDS[k].often as int
		if x < 0: return k
	return "debtor"

const CHANCE := 0.22            ## that there is one on a floor
const SEES := 400.0

var left: float = 17.0
var _spills: int = 0
var _pick_t: float = 0.0
var _run_t: float = 3.2
var _breath: float = 0.0
var _dir := Vector2.ZERO
var _coin_t: float = 0.0
var _sacked: int = 0

func _init_def() -> Dictionary:
	var d := super().duplicate()
	d.merge({"name": KINDS[who].name, "speed": KINDS[who].speed, "damage": 0.0, "behavior": "flee", "hp": 150.0, "color": KINDS[who].col}, true)
	return d

func dress(kind_: String) -> void:
	who = kind_ if KINDS.has(kind_) else "debtor"
	left = KINDS[who].stays
	setup(KINDS[who].body as String, true)

func _ready() -> void:
	super()
	size_k = KINDS[who].big
	asleep = true
	health.damaged.connect(func(_much: float) -> void:
		if asleep: wake_up()
		while _spills < 2 and health.current < health.max_health * (1.0 - (_spills + 1) / 3.0) and not health.is_dead():
			_spills += 1
			spilled.emit(global_position))

func wake_up() -> void:
	asleep = false
	Sfx.play("loot")
	Fx.popup(get_parent(), global_position + Vector2(0, -110), "%s! Get him!" % KINDS[who].name, KINDS[who].col as Color, true)

func _physics_process(delta: float) -> void:
	if mirror: return super._physics_process(delta)
	if asleep and not health.is_dead():
		var hero := player_ref()
		var rm := get_parent() as Room
		if hero != null and hero.global_position.distance_to(global_position) < SEES and (rm == null or rm.sees(global_position, hero.global_position)): wake_up()
	super(delta)
	if asleep or health.is_dead(): return
	left -= delta
	_coin_t -= delta
	if _coin_t <= 0.0 and Fx.solid(get_parent()) != null and in_sight():      # coins run out of it all the way
		_coin_t = 0.1
		Spells.now.sparks(global_position, 26.0, 3, 26.0, KINDS[who].col as Color, -_dir, 0.6)
	if left <= 0.0 and get_parent() is Room:
		Fx.ring(get_parent(), global_position, 120.0, Color(0.6, 0.4, 1.0), 0.6)
		Fx.popup(get_parent(), global_position + Vector2(0, -110), "%s got away" % KINDS[who].name, Color(0.75, 0.7, 0.68), true)
		(get_parent() as Room).banish(self)

## Away from him, by whatever way is free; in a corner, past him.
func _think(delta: float, p: Node2D, _to: Vector2) -> void:
	state = "move"
	if _breath > 0.0:
		_breath -= delta
		velocity = Vector2.ZERO
		return
	_run_t -= delta
	if _run_t <= 0.0:
		_run_t = randf_range(2.6, 3.8)
		_breath = 0.45
	_pick_t -= delta
	if _pick_t <= 0.0:
		_pick_t = 0.22
		_dir = way(p.global_position)
	velocity = _dir * (def.speed as float) * (0.6 if chill_t > 0.0 else 1.0)

func way(from: Vector2) -> Vector2:
	var rm := get_parent() as Room
	var best := (global_position - from).normalized()
	if rm == null: return best
	var most := -INF
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		var free := 0.0
		for l in [70.0, 150.0, 240.0, 330.0]:
			if not rm.map.clear_line(global_position, global_position + d * l): break
			free = l
		if free == 0.0: continue
		var at := global_position + d * free
		var v := at.distance_to(from) + free * 0.7 + 70.0 * d.dot(_dir) - (260.0 if global_position.distance_to(from) < 200.0 and d.dot((from - global_position).normalized()) > 0.75 else 0.0)
		if v > most:
			most = v
			best = d
	return best

func _process(_delta: float) -> void:
	super(_delta)
	if DisplayServer.get_name() == "headless": return
	var b: Dictionary = Puppets.one(self)._live.get(get_instance_id(), {})
	if b.is_empty() or not is_instance_valid(b.node) or _sacked == (b.node as Node).get_instance_id(): return
	_sacked = (b.node as Node).get_instance_id()
	var sk := (b.node as Node).find_children("*", "Skeleton3D", true, false)
	if sk.is_empty() or (b.node as Node).has_meta("sack"): return
	(b.node as Node).set_meta("sack", true)
	for bone in ["DEF-spine.003", "DEF-spine.002", "DEF-spine"]:
		if (sk[0] as Skeleton3D).find_bone(bone) < 0: continue
		var ba := BoneAttachment3D.new()
		ba.bone_name = bone
		sk[0].add_child(ba)
		var s: Node3D = (load("res://art/models/w_sack.glb") as PackedScene).instantiate()
		s.position = Vector3(0.05, -0.1, -0.27)
		s.rotation_degrees = Vector3(-30, 0, 14)
		s.scale = Vector3.ONE * 0.74
		for m in s.find_children("*", "MeshInstance3D", true, false):      # the light the bodies stand in would bleach it
			for i in (m as MeshInstance3D).mesh.get_surface_count():
				var skin := (m as MeshInstance3D).get_active_material(i).duplicate() as StandardMaterial3D
				skin.albedo_color = skin.albedo_color * Color(0.42, 0.42, 0.42)
				(m as MeshInstance3D).set_surface_override_material(i, skin)
		ba.add_child(s)
		break
