class_name Auras
extends RefCounted
## What hangs about someone for as long as it is so, with a body: the bands under an elite and all its powers show, the sigil and
## the aura of a set, the spirits and the disc of a relic, the teeth of a raised wall. Pieces are Spells' own; whatever passes behind
## a fighter is moved to the floor's layer, which is drawn under him, and back over him when it comes round.

const SQUASH := 0.62   ## how flat a band lies under a fighter (his own shadow's shape)
const FAR := 1100.0    ## past this nobody sees it

static func _layer(n: Node, over: bool) -> void:
	var l := Spells.OVER if over else 1
	if n is VisualInstance3D and (n as VisualInstance3D).layers != l: (n as VisualInstance3D).layers = l
	for c in n.get_children(): _layer(c, over)

static func _set_a(m: MeshInstance3D, a1: float, a2: float = 1.0) -> MeshInstance3D:
	m.set_instance_shader_parameter("a1", a1)
	m.set_instance_shader_parameter("a2", a2)
	return m

## A raised, cut band r px out and tall px high; share: how much of the round it covers. studs: stones set on it.
static func band(sp: Spells, r: float, tall: float, c: Color, share: float = 1.0, studs: int = 0, bright: float = 1.0) -> Node3D:
	var hub := Node3D.new()
	var u := r * Spells.U
	hub.add_child(_set_a(sp._piece(Spells.mesh("hoop"), Spells._mat("hoop", false), Vector3.ZERO, Vector3(u, Spells.high(tall), u), Vector3.ZERO, c), share, bright))
	for i in studs:
		var a := TAU * share * (i + (1.0 if share < 1.0 else 0.0)) / studs
		var s := sp._piece(Spells.mesh("spike"), Spells._stuff(c.darkened(0.35), 0.4, 0.3), Vector3(cos(a) * u, 0, sin(a) * u), Vector3(0.2, Spells.high(tall * 2.2), 0.2))
		hub.add_child(s)
	return hub

## A steady breath of fire, smoke or sparks out of a ball r px wide.
static func breath(sp: Spells, kind: String, c: Color, r: float, n: int, sec: float) -> GPUParticles3D:
	var g := sp._cloud(kind)
	var pm: ParticleProcessMaterial = g.process_material
	var u := r * Spells.U
	g.one_shot = false
	g.explosiveness = 0.0
	g.amount = n
	g.lifetime = sec
	pm.color = c
	pm.direction = Vector3.UP
	pm.spread = 40.0
	pm.emission_sphere_radius = u
	pm.initial_velocity_min = u * 0.4
	pm.initial_velocity_max = u * 1.4
	if kind != "spark":
		pm.scale_min = u * 0.5
		pm.scale_max = u * 1.1
	return g

## Things that circle: node i of n at a, half in front of him and half behind.
static func _orbit(n: Node3D, a: float, r: float, up: float) -> void:
	n.position = Vector3(cos(a) * r * Spells.U, Spells.high(up), sin(a) * r * Spells.U * SQUASH)
	n.rotation.y = -a
	_layer(n, sin(a) > 0.0)

# --- elites --------------------------------------------------------------------------------------------------------
static func elite(kit: EliteKit, sp: Spells) -> void:
	var foe := kit.foe
	var r := foe.hit_radius
	var hub := Node3D.new()
	var floor_ := Node3D.new()
	floor_.scale.z = SQUASH
	hub.add_child(floor_)
	if foe.elite:   # gold for a leader, blue for a champion
		floor_.add_child(band(sp, r * 1.45, 5.0, Color(0.35, 0.6, 1.0) if foe.kind == "champion" else Color(1.0, 0.75, 0.2), 1.0, 0, 1.5))
	for i in kit.powers.size():
		floor_.add_child(band(sp, r * 1.45 + (i + 1) * 9.0, 6.0 + 2.0 * (i % 2), kit._col(kit.powers[i]), 0.72, 1))
	var parts := {}
	var add := func(key: String, n: Node3D) -> void:
		hub.add_child(n)
		parts[key] = n
	var has := func(ps: Array) -> bool: return ps.any(func(p: String) -> bool: return kit.powers.has(p))
	if has.call(["molten", "erupting", "firechain"]):
		add.call("fire", breath(sp, "fire", kit._col("erupting"), r * 1.1, 14, 0.8))
	if has.call(["frozen", "pulsing"]):
		var ice := Node3D.new()
		for i in 6: ice.add_child(sp._piece(Spells.mesh("chunk"), Spells._stuff(Color(0.6, 0.8, 1.0), 0.25, 0.2), Vector3.ZERO, Vector3(0.035, 0.07, 0.035)))
		add.call("ice", ice)
	if has.call(["thorned"]):
		var th := Node3D.new()
		for i in 12: th.add_child(sp._piece(Spells.mesh("spike"), Spells._stuff(Color(0.55, 0.12, 0.1), 0.35, 0.4, 0.3), Vector3.ZERO, Vector3(r * 0.016, r * 0.016, r * 0.016)))
		add.call("thorns", th)
	if has.call(["shielding"]):
		add.call("shield", _set_a(sp._piece(Spells.mesh("ball"), Spells._mat("shell"), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, kit._col("shielding")), 0.0, 1.0))
	if has.call(["avenger"]):
		add.call("anger", breath(sp, "fire", Color(1.0, 0.1, 0.06, 0.6), r * 1.5, 16, 0.7))
	if has.call(["arcane"]):
		var wheel := Node3D.new()
		for i in 3: wheel.add_child(_set_a(sp._piece(Spells.mesh("rod"), Spells._mat("beam"), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, kit._col("arcane")), 0.6, 0.0))
		add.call("wheel", wheel)
	if has.call(["vortex"]):
		var pull := Node3D.new()
		for i in 4: pull.add_child(band(sp, 100.0, 12.0 if i else 7.0, kit._col("vortex")))
		add.call("pull", pull)
	if has.call(["linked"]):
		var bond := Node3D.new()
		for i in 5: bond.add_child(_set_a(sp._piece(Spells.mesh("rod"), Spells._mat("beam"), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, kit._col("linked")), 0.35, 0.6))
		add.call("bond", bond)
	if has.call(["hushing"]):
		var air := Node3D.new()
		air.add_child(band(sp, EliteKit.WARD_R, 7.0, kit._col("hushing"), 1.0, 0, 0.8))
		air.add_child(band(sp, EliteKit.WARD_R * 0.97, 26.0, Color(kit._col("hushing"), 0.35), 0.4, 0, 0.5))
		air.scale.z = SQUASH
		add.call("air", air)
	if has.call(["dread"]): add.call("dark", breath(sp, "smoke", Color(0.16, 0.05, 0.26, 0.5), r * 1.4, 12, 1.3))
	if has.call(["gravecall"]): add.call("souls", breath(sp, "spark", kit._col("gravecall"), r * 1.5, 10, 1.4))
	var storm: bool = has.call(["electrified", "thunder", "orbiter"])
	var next := [0.0]
	sp.ride(kit, hub, 0.0, func(t: Node3D, _q: Node2D, delta: float) -> void:
		var hero := foe.player_ref()
		t.visible = not foe.health.is_dead() and foe.visible and hero != null and hero.global_position.distance_squared_to(foe.global_position) < FAR * FAR
		for g in ["fire", "anger", "dark", "souls"]:
			if parts.has(g): (parts[g] as GPUParticles3D).emitting = t.visible and (g != "anger" or kit.anger > 0)
		if not t.visible: return
		var tt := Stage.seen(kit._t)
		var feet := Stage.where(foe) + Vector2(0, r + 6.0)
		t.position = Stage.at(feet, 0.0)
		for i in floor_.get_child_count():
			(floor_.get_child(i) as Node3D).rotation.y = -tt * (0.9 + 0.25 * i) * (1.0 if i % 2 == 0 else -1.0)
		if parts.has("fire"): (parts.fire as Node3D).position = Vector3(0, Spells.high(r * 1.6), 0)
		if parts.has("anger"): (parts.anger as Node3D).position = Vector3(0, Spells.high(r * 1.9), 0)
		if parts.has("dark"): (parts.dark as Node3D).position = Vector3(0, Spells.high(r * 0.8), 0)
		if parts.has("air"): (parts.air.get_child(1) as Node3D).rotation.y = tt * 0.7
		if parts.has("bond"):      # a thread of blood to each of the others
			var them := kit.mates() if Engine.get_process_frames() % 3 == 0 or not hub.has_meta("bound") else hub.get_meta("bound") as Array
			hub.set_meta("bound", them)
			for i in 5:
				var m := parts.bond.get_child(i) as MeshInstance3D
				m.visible = i < them.size() and is_instance_valid(them[i])
				if m.visible: Spells.span(m, Vector2(0, -r - 6.0), r * 1.6, Stage.where(them[i] as Node2D) - Stage.where(foe) + Vector2(0, -r - 6.0), r * 1.6 + 6.0 * sin(tt * 5.0 + i), 5.0 + 2.0 * sin(tt * 7.0 + i))
		if parts.has("ice"):
			for i in 6:
				var h := fposmod(tt * 0.45 + i * 0.17, 1.0)
				var n := parts.ice.get_child(i) as Node3D
				_orbit(n, i * 2.4 + tt * 0.9, r * 1.5, r * 4.2 * (1.0 - h))
				n.scale = Vector3(0.04, 0.085, 0.04) * sin(h * PI)
				n.rotation = Vector3(tt * 2.0 + i, tt * 3.0, 0)
		if parts.has("thorns"):
			parts.thorns.visible = kit.thorns > 0.0
			for i in 12 if kit.thorns > 0.0 else 0:
				var n := parts.thorns.get_child(i) as Node3D
				var a := TAU * i / 12.0 + tt
				var big := r * 0.02 * clampf(kit.thorns * 4.0, 0.0, 1.0)
				_orbit(n, a, r * 1.5, r * 2.0)
				n.basis = Basis(Quaternion(Vector3.UP, Vector3(cos(a), 0.25, sin(a)).normalized())) * Basis.from_scale(Vector3(big * 1.3, big * 0.85, big * 1.3))
		if parts.has("shield"):
			var sh := parts.shield as MeshInstance3D
			sh.visible = kit.shield > 0.0
			var s := r * 2.3 * Spells.U * (1.0 + 0.02 * sin(tt * 9.0))
			sh.scale = Vector3(s, s * 1.25, s)
			sh.position = Vector3(0, Spells.high(r * 2.0), 0)
			sh.set_instance_shader_parameter("a2", clampf(kit.shield * 5.0, 0.0, 1.0))
		if parts.has("wheel"):
			parts.wheel.visible = kit._wheel > 0.0
			for i in 3 if kit._wheel > 0.0 else 0:
				var d := Vector2.from_angle(kit._wheel_a + EliteKit.WHEEL * Stage.late() + TAU * i / 3.0)
				var m := parts.wheel.get_child(i) as MeshInstance3D
				Spells.span(m, d * r, 20.0, d * 420.0, 20.0, 26.0)
				Spells._k(m, 0.35 + 0.1 * sin(tt * 20.0 + i))
		if parts.has("pull"):
			parts.pull.visible = kit._pull >= 0.0
			for i in 4 if kit._pull >= 0.0 else 0:   # one stands where it reaches, three close in
				var k := 1.0 if i == 0 else 1.0 - fmod(Stage.seen(kit._pull) / 0.8 + i / 3.0, 1.0)
				var n := parts.pull.get_child(i) as Node3D
				n.position = Stage.at(Vector2(0, -r - 6.0), 0.0)
				n.scale = Vector3(k * EliteKit.PULL_R / 100.0, 1.0, k * EliteKit.PULL_R / 100.0 / sin(Stage.PITCH))
		if storm:
			next[0] -= delta
			if next[0] <= 0.0:
				next[0] = randf_range(0.07, 0.16)
				var x := randf_range(-1.0, 1.0) * r * 1.2
				var h := randf() * r * 2.6
				sp.beam(feet + Vector2(x, 0), h, feet + Vector2(-x * randf_range(0.2, 0.9), 0), h + r * randf_range(0.5, 1.6), 3.5, kit._col("electrified"), 0.13, 16.0))
	foe.queue_redraw()   # his painted ring goes
	_layer(floor_, false)
	if parts.has("pull"): _layer(parts.pull, false)

## A door in the floor: a hole that turns, in a ring of its light, for as long as the Hazard lies there.
static func door(z: Hazard, sp: Spells, c: Color) -> void:
	var r := z.f("r", 46.0) * 1.25
	var hub := Node3D.new()
	var hole := sp._piece(Spells.mesh("disc"), Spells._mat("swirl", false), Vector3.ZERO, Spells.flat(r), Vector3.ZERO, c)
	Spells._k(hole, 0.5)
	hub.add_child(hole)
	var rim := Node3D.new()
	rim.scale.z = SQUASH
	rim.add_child(band(sp, r, 16.0, c.lightened(0.15), 1.0, 8, 1.5))
	hub.add_child(rim)
	sp.flash(z.global_position, 20.0, r, c, 0.3)
	sp.ride(z, hub, 1.0, func(_t: Node3D, _q: Node2D, delta: float) -> void:
		rim.rotation.y += delta * 1.6
		var left := z.warn() + z.f("dur", 5.0) - z.t
		hub.scale = Vector3.ONE * clampf(left * 3.0, 0.01, 1.0))
	_layer(hub, false)

# --- his life over his head ----------------------------------------------------------------------------------------
## The practice dummy: it rocks away from every blow and settles again.
static func dummy(d: TrainingDummy, sp: Spells) -> bool:
	const AT := "res://art/models/wr_dummy.glb"
	if not ResourceLoader.exists(AT):
		return false
	var hub := Node3D.new()
	var it: Node3D = (load(AT) as PackedScene).instantiate()
	hub.add_child(it)
	it.scale = Vector3.ONE * 1.3
	it.position.y = 0.65       # it is one tall about its middle: it stands on its foot
	var lean := [Vector2.ZERO, Vector2.ZERO]      # how far it is over, and how fast it goes
	sp.ride(d, hub, 0.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		t.position = Stage.at(Stage.where(q) + Vector2(0, 24.0), 0.0)
		if d.struck != Vector2.ZERO:
			lean[1] = (lean[1] as Vector2) + d.struck * 3.4
			d.struck = Vector2.ZERO
		var dt := minf(delta, 0.03)
		lean[1] = (lean[1] as Vector2) + (-(lean[0] as Vector2) * 210.0 - (lean[1] as Vector2) * 7.0) * dt
		lean[0] = (lean[0] as Vector2) + (lean[1] as Vector2) * dt
		var o: Vector2 = lean[0]
		t.basis = Basis.from_euler(Vector3(clampf(o.y, -0.5, 0.5) - 0.5, 0.0, clampf(-o.x, -0.5, 0.5)))   # leaning back, its target turned up to us
		var hero := d.get_tree().get_first_node_in_group("player") as Node2D
		_layer(t, hero == null or hero.global_position.y < q.global_position.y))
	return true

## A trough of dark iron with a glass of blood lying in it, which runs dry from the right; what was just lost stays pale a moment.
## An elite's is of gold, with points at its ends.
static func bar(e: Enemy, sp: Spells) -> void:
	var up := -e.hit_radius * (4.2 if e.def.behavior == "charger" else 6.4)
	up = minf(up, -(float(e._sprite_info.get("top_h", 0.0)) - float(e._sprite_info.get("feet", e.hit_radius))))   # clear of its head
	life_bar(e, e.health, sp, e.hit_radius * 2.4, up - 2.0, e.elite)

## Over a helper: green, so he is never taken for a foe; and under his feet a band that runs out with the time he has left.
static func helper(a: Ally, sp: Spells) -> void:
	var r: float = a.def.size as float
	var tall := Player.HERO3_H * 0.96 if a.kind == "double" else r * (3.6 if a.kind == "spider" else 3.9)
	if a.def.ai != "stand": life_bar(a, a.health, sp, maxf(r * 2.0, 26.0), -(tall + (r * 1.2 if a.def.get("fly", false) else 0.0)) - 4.0, false, Color(0.05, 0.42, 0.09))
	if a.life <= 0.0:
		return
	var hub := Node3D.new()
	hub.add_child(band(sp, r * 1.15 + 4.0, 3.0, a.def.color as Color, 1.0, 0, 1.3))
	sp.ride(a, hub, 0.0, func(t: Node3D, q: Node2D, _d: float) -> void:
		t.position = Stage.at(Stage.where(q) + Vector2(0, 4.0), 0.0)
		t.scale.z = SQUASH
		(t.get_child(0).get_child(0) as MeshInstance3D).set_instance_shader_parameter("a1", clampf(a.life / maxf(a.def.get("dur", 15.0) as float, 0.1), 0.0, 1.0)))
	_layer(hub, false)

## wide: px; up: px from who's own place; whole: shown even when nothing is missing (and of gold).
static func life_bar(who: Node2D, health: Health, sp: Spells, wide: float, up: float, whole: bool, blood: Color = Color(0.55, 0.01, 0.02)) -> void:
	var w := wide * Spells.U
	var rim := Spells._stuff(Color(0.72, 0.48, 0.14) if whole else Color(0.3, 0.28, 0.31), 0.06 if whole else 0.0, 0.35, 0.3)
	var box := func(size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
		return sp._piece(Spells.mesh("block"), m, at, size)
	var hub := Node3D.new()
	hub.add_child(box.call(Vector3(w + 0.03, 0.075, 0.02), Vector3(0, 0, -0.03), Spells._stuff(Color(0.07, 0.015, 0.02), 0.0)))
	hub.add_child(box.call(Vector3(w + 0.05, 0.018, 0.06), Vector3(0, 0.05, 0), rim))
	hub.add_child(box.call(Vector3(w + 0.05, 0.018, 0.06), Vector3(0, -0.05, 0), rim))
	for s in [-1.0, 1.0]:
		hub.add_child(box.call(Vector3(0.036, 0.13, 0.13), Vector3(s * (w * 0.5 + 0.022), 0, 0.02), rim))
		if whole: hub.add_child(sp._piece(Spells.mesh("spike"), rim, Vector3(s * (w * 0.5 + 0.03), 0, 0), Vector3(0.22, 0.13, 0.22), Vector3(0, 0, -s * PI * 0.5)))
	var pale := sp._piece(Spells.mesh("rod"), Spells._stuff(Color(0.7, 0.44, 0.33), 0.2), Vector3.ZERO, Vector3.ONE, Spells.LIE)
	var life := sp._piece(Spells.mesh("rod"), Spells._stuff(blood, 0.14, 0.08), Vector3.ZERO, Vector3.ONE, Spells.LIE)
	for n in [pale, life]:
		n.position.z = 0.035      # the glass bulges out of its trough
		hub.add_child(n)
	var last := [1.0]
	var eye := sp.stage.cam.global_basis
	hub.basis = eye * Basis.from_euler(Vector3(0.34, 0.0, 0.0))    # tipped a little, so its upper edge is seen
	sp.ride(who, hub, 0.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		t.visible = who.visible and not health.is_dead() and (whole or health.current < health.max_health)
		if not t.visible: return
		t.position = Stage.at(Stage.where(q) + Vector2(0, up), 0.0) + eye.z * 20.0   # before every body, behind the numbers
		var k := clampf(health.current / health.max_health, 0.0, 1.0)
		last[0] = maxf(k, move_toward(last[0], k, delta * 0.55))
		for p in [[life, 0.0, k, 0.042], [pale, k, last[0], 0.034]]:
			var n := p[0] as Node3D
			var long: float = (p[2] as float) - (p[1] as float)
			n.visible = long > 0.004
			n.position.x = w * ((p[1] as float) + long * 0.5 - 0.5)
			n.scale = Vector3(p[3], maxf(w * long, 0.001), p[3]))

# --- what holds or burns someone -----------------------------------------------------------------------------------
static var _fires: int = 0

## Stars round a stunned head, ice grown up round chilled feet, bone round held ones, fire on what burns.
## at(): [stun, chill, burn, root]
## seconds left. It goes, and says so with gone(), when none is left.
static func marks(who: Node2D, sp: Spells, r: float, feet: float, tall: float, at: Callable, gone: Callable) -> void:
	var hub := Node3D.new()
	var stars := Node3D.new()
	var ice := Node3D.new()
	var bone := Node3D.new()
	for n in [stars, ice, bone]: hub.add_child(n)
	var make := func(k: int) -> void:      # each when it is first seen: a chilled pack had its stars and bones made too, and the game stopped for it
		var n: Node3D = [stars, ice, bone][k]
		if n.get_child_count() > 0: return
		for i in [5, 9, 9][k]: n.add_child(sp._piece(Spells.mesh(["star", "spike", "spike"][k]), [Spells._stuff(Color(1.0, 0.74, 0.22), 0.7, 0.3, 0.2), Spells._stuff(Color(0.5, 0.75, 1.0), 0.22, 0.15), Spells._stuff(Color(0.62, 0.57, 0.47), 0.0, 0.5)][k], Vector3.ZERO, Vector3.ONE))
		for m in n.get_children(): (m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_layer(n, true)
	var fire: Array = [null]
	var grown := [0.0, 0.0, 0.0]
	var tt := [randf() * 9.0]
	sp.ride(who, hub, 0.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		var s: Array = at.call()
		if (s.max() as float) <= 0.0 and (grown.max() as float) <= 0.02:
			t.queue_free()
			gone.call()
			return
		tt[0] += delta
		t.position = Stage.at(Stage.where(q) + Vector2(0, feet), 0.0)
		for i in 3:
			grown[i] = move_toward(grown[i], 1.0 if (s[[0, 1, 3][i]] as float) > 0.0 else 0.0, delta * 7.0)
			if grown[i] > 0.0: make.call(i)
		stars.visible = grown[0] > 0.0
		for i in 5 if stars.visible else 0:
			var n := stars.get_child(i) as Node3D
			_orbit(n, tt[0] * 4.2 + TAU * i / 5.0, clampf(tall * 0.22, 16.0, 40.0), tall + 8.0 + 3.0 * sin(tt[0] * 5.0 + i * 2.0))
			n.rotation = Vector3(0.9, tt[0] * 6.0 + i, 0.0)
			n.scale = Vector3.ONE * grown[0] * clampf(tall / 100.0, 0.8, 1.7)
		for k in 2:
			var grove: Node3D = [ice, bone][k]
			var g: float = grown[k + 1]
			grove.visible = g > 0.0
			for i in 9 if grove.visible else 0:
				var n := grove.get_child(i) as Node3D
				var h := fposmod(i * 0.618, 1.0)
				var a := TAU * i / 9.0 + h
				_orbit(n, a, r * (1.05 + 0.3 * h), 0.0)
				n.basis = Basis(Vector3(sin(a), 0, -cos(a)), (0.25 + 0.35 * h) * (1.0 if k == 0 else -0.7)) * Basis(Vector3.UP, i * 2.4) * Basis.from_scale(Vector3(r * 0.02, Spells.high(r * (0.55 + 0.9 * h) * (1.0 if k == 0 else 2.2)) * g, r * 0.02))
		var burns := (s[2] as float) > 0.0
		if burns and fire[0] == null and _fires < 24:   # past this many the crowd is ablaze anyway
			_fires += 1
			fire[0] = breath(sp, "fire", Color(1.0, 0.42, 0.1, 0.3), maxf(r * 1.1, tall * 0.18), 9, 0.7)      # thin enough for whoever burns to be seen in it: a whole pack ablaze was one white spot
			_layer(fire[0], true)
			t.add_child(fire[0])
			(fire[0] as Node3D).tree_exited.connect(func() -> void: _fires -= 1)
			(fire[0] as Node3D).position = Vector3(0, Spells.high(tall * 0.3), 0)
		if fire[0] != null: (fire[0] as GPUParticles3D).emitting = burns)

## Under a boss: a cut band, mist of his colour crawling off it, and his light on the floor; a second band and more of it all with
## each phase he passes.
static func boss(b: Boss, sp: Spells) -> void:
	var c: Color = b.def.get("color", Color.WHITE)
	var r := b.hit_radius * 1.75
	var hub := Node3D.new()
	var floor_ := Node3D.new()
	floor_.scale.z = SQUASH
	hub.add_child(floor_)
	floor_.add_child(band(sp, r, 9.0, c, 1.0, 8, 1.7))
	floor_.add_child(band(sp, r * 1.2, 12.0, c, 0.7, 4, 1.7))
	var mist := breath(sp, "smoke", Color(c.r, c.g, c.b, 0.16), r * 0.95, 12, 1.6)
	var motes := breath(sp, "fire", Color(c.r, c.g, c.b, 0.5), r * 0.8, 10, 1.0)
	(motes.process_material as ParticleProcessMaterial).scale_min = 0.08
	(motes.process_material as ParticleProcessMaterial).scale_max = 0.2
	hub.add_child(mist)
	hub.add_child(motes)
	var light := OmniLight3D.new()
	light.light_color = c.lerp(Color.WHITE, 0.15)
	light.omni_range = r * 5.0 * Spells.U
	light.position.y = 0.5
	light.layers = 3   # for both eyes
	hub.add_child(light)
	sp.ride(b, hub, 0.0, func(t: Node3D, _q: Node2D, _delta: float) -> void:
		t.visible = b.visible and b.gone_t <= 0.0 and not b.health.is_dead()
		mist.emitting = t.visible
		motes.emitting = t.visible and b.phase > 0
		if not t.visible: return
		t.position = Stage.at(Stage.where(b) + Vector2(0, float(b._sprite_info.get("feet", b.hit_radius))), 0.0)
		var wide := maxf(b.body_rx * 1.25 / r, 1.0)   # round all he covers, not only his feet
		floor_.scale = Vector3(wide, 1.0, wide * SQUASH)
		var age := Stage.seen(b._age)
		var pulse := 0.5 + 0.5 * sin(age * 3.0)
		(floor_.get_child(0) as Node3D).rotation.y = age * 0.35
		(floor_.get_child(1) as Node3D).rotation.y = -age * (0.5 + 0.3 * b.phase)
		(floor_.get_child(1) as Node3D).visible = b.phase > 0
		light.light_energy = 1.3 + 0.5 * pulse + 0.7 * b.phase)
	for n in [floor_, mist, motes]: _layer(n, false)   # all of it under him
	if b.def_id == "lantern_jaw":   # what he fishes with
		var lamp := Node3D.new()
		lamp.add_child(sp._halo(0.3, Color(0.2, 0.75, 0.72, 0.55)))
		lamp.add_child(sp._piece(Spells.mesh("ball"), Spells._mat("ball"), Vector3.ZERO, Vector3.ONE * 0.12, Vector3.ZERO, Color(0.45, 1.0, 0.92)))
		var shine := OmniLight3D.new()
		shine.light_color = Color(0.4, 1.0, 0.95)
		shine.omni_range = 4.5
		shine.layers = 3
		lamp.add_child(shine)
		sp.ride(b, lamp, 0.0, func(t: Node3D, _q: Node2D, _delta: float) -> void:
			t.visible = b.visible and b.gone_t <= 0.0 and not b.health.is_dead() and b._sprite_info.has("body")
			if not t.visible: return
			var q: Vector2 = Puppets.one(b).spot(b._sprite_info.body, "glow0")
			t.position = Stage.at(Stage.where(b) + Vector2(q.x, float(b._sprite_info.feet) + 2.0), -q.y)
			shine.light_energy = 2.2 + 0.7 * sin(Stage.seen(b._age) * 3.1))
	if b.def_id == "sirocco":   # he stands in his own storm
		sp.ride(b, HazardBody.funnel(sp, c), 0.0, func(t: Node3D, _q: Node2D, _delta: float) -> void:
			t.visible = b.visible and b.gone_t <= 0.0 and not b.health.is_dead()
			t.position = Stage.at(Stage.where(b) + Vector2(0, float(b._sprite_info.get("feet", b.hit_radius))), 0.0)
			HazardBody.gyre(t, Stage.seen(b._age), 92.0, 78.0, 0.5))

# --- his sets ------------------------------------------------------------------------------------------------------
## Called every frame by the Player: builds what he should have about him now, and only when that has changed.
static func hero(p: Player, sp: Spells) -> void:
	var full: Array = []
	var key := str(sp.get_instance_id())
	var by := RelicsData.counts(p.relics)
	if not (p.health != null and p.health.is_dead()):
		for sid in RelicsData.SETS:
			var n: int = by.get(sid, 0)
			if n >= 4: key += "|%s%d" % [sid, 6 if n >= 6 else 4]
			if n >= 6:
				var on := p.legend.in_great()
				full.append([sid, on])
				key += "|%s%s" % [sid, on]
	if p.aura_key == key:
		return
	p.aura_key = key
	if is_instance_valid(p.aura): p.aura.queue_free()
	p.aura = null
	if not key.contains("|"):
		return
	var hub := Node3D.new()
	p.aura = hub
	var moves: Array[Callable] = []
	# the sigil: a band under his feet from four pieces, a second turning against it at six
	var sigil := Node3D.new()
	sigil.scale.z = SQUASH
	hub.add_child(sigil)
	for sid in RelicsData.SETS:
		var n: int = by.get(sid, 0)
		if n < 4: continue
		var c: Color = RelicsData.SETS[sid].color
		sigil.add_child(band(sp, 34.0 + 6.0 * sigil.get_child_count(), 6.0, c, 1.0, 6))
		if n >= 6:
			sigil.add_child(band(sp, 52.0 + 6.0 * (sigil.get_child_count() - 1), 8.0, c, 0.78, 3))
			var motes := breath(sp, "spark", c.lightened(0.2), 46.0, 9, 1.3)   # light coming off him
			(motes.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.5, 0)
			motes.position = Vector3(0, Spells.high(34.0), 0)
			hub.add_child(motes)
	for f in full: _set_aura(sp, f[0], f[1], p, hub, moves)
	sp.ride(p, hub, 0.0, func(t: Node3D, q: Node2D, _delta: float) -> void:
		t.position = Stage.at(Stage.where(q) + Vector2(0, 17.0), 0.0)
		for i in sigil.get_child_count(): (sigil.get_child(i) as Node3D).rotation.y = Stage.seen(p._t) * (0.5 if i % 2 == 0 else -0.9)
		for m in moves: m.call(Stage.seen(p._t)))
	_layer(sigil, false)

## One set's own sign about him, stronger for a while after a great spell (on).
static func _set_aura(sp: Spells, sid: String, on: bool, p: Player, hub: Node3D, moves: Array[Callable]) -> void:
	var col: Color = RelicsData.SETS[sid].color
	var ring := func(n: int, make: Callable) -> Array:
		var out := []
		for i in n:
			var x: Node3D = make.call(i)
			hub.add_child(x)
			out.append(x)
		return out
	var shell := func(c: Color, r: float, a: float) -> MeshInstance3D:
		var s := _set_a(sp._piece(Spells.mesh("ball"), Spells._mat("shell"), Vector3(0, Spells.high(58.0), 0), Vector3(r, r * 1.35, r) * Spells.U, Vector3.ZERO, c), 0.0, a)
		hub.add_child(s)
		return s
	match sid:
		"holy":   # the broken halo, a sphere of grace while the saint walks
			var halo := Node3D.new()
			halo.add_child(band(sp, 17.0, 3.0, Color(1.0, 0.8, 0.35), 0.86, 5, 1.6))
			hub.add_child(halo)
			moves.append(func(t: float) -> void:
				halo.position = Vector3(0, Spells.high(122.0 + 2.0 * sin(t * 2.0)), 0)
				halo.rotation = Vector3(0.3, t * 0.8, 0.12))
			if on: shell.call(Color(1.0, 0.75, 0.3), 50.0, 0.55)
		"dragon":   # embers off his shoulders, a spectral tail behind him
			for x in [-15.0, 15.0]:
				var b := breath(sp, "fire", Color(1.0, 0.45, 0.12), 9.0 if not on else 14.0, 10, 0.6)
				b.position = Vector3(x * Spells.U, Spells.high(88.0), 0)
				hub.add_child(b)
			if on:
				var tail: Array = ring.call(11, func(_i: int) -> Node3D: return sp._piece(Spells.mesh("spike"), Spells._stuff(Color(0.1, 0.5, 0.22), 0.5), Vector3.ZERO, Vector3.ONE))
				moves.append(func(t: float) -> void:
					var back := -signf(p._look_x)
					for i in 11:
						var n := tail[i] as Node3D
						var big := 0.4 - 0.024 * i
						n.position = Vector3(back * (0.14 + 0.085 * i), Spells.high(34.0 + 22.0 * sin(i * 0.42 - t * 3.0) * i / 10.0), 0.06 * sin(t * 2.0 + i * 0.5))
						n.basis = Basis(Vector3(0, 0, 1), -back * 1.42) * Basis.from_scale(Vector3(big * 1.3, big * 0.7, big * 1.3))
						_layer(n, false))
		"demon":   # black horns turning round a violet pit
			var pit := band(sp, 30.0, 9.0, Color(0.6, 0.2, 1.0), 1.0, 0)
			pit.scale.z = SQUASH
			hub.add_child(pit)
			_layer.call_deferred(pit, false)
			var horns: Array = ring.call(5, func(_i: int) -> Node3D: return sp._piece(Spells.mesh("spike"), Spells._stuff(Color(0.3, 0.1, 0.5), 0.5, 0.3), Vector3.ZERO, Vector3.ONE))
			moves.append(func(t: float) -> void:
				for i in 5:
					_orbit(horns[i], t * 1.4 + TAU * i / 5.0, 40.0, 4.0 + 5.0 * sin(t * 3.0 + i))
					(horns[i] as Node3D).scale = Vector3(0.45, 0.34 if on else 0.24, 0.45))
		"berserker":   # rage that smokes off him
			var b := breath(sp, "fire", Color(1.0, 0.12, 0.05, 0.45), 34.0 if on else 24.0, 20 if on else 10, 0.8)
			b.position = Vector3(0, Spells.high(46.0), 0)
			hub.add_child(b)
			if on: shell.call(Color(0.85, 0.06, 0.04), 48.0, 0.55)
		"cyber":   # bands of current that run up and down him
			var bands: Array = ring.call(3, func(_i: int) -> Node3D:
				var h := Node3D.new()
				h.add_child(band(sp, 26.0, 2.5, Color(0.35, 0.8, 1.0), 0.5, 0, 1.6 if on else 0.9))
				h.scale.z = SQUASH
				return h)
			moves.append(func(t: float) -> void:
				for i in 3:
					(bands[i] as Node3D).position.y = Spells.high(52.0 + 40.0 * sin(t * (3.0 if on else 1.6) + i * 2.1)))
		"metal":   # a chain that circles him
			var links: Array = ring.call(12, func(_i: int) -> Node3D:
				var tm := TorusMesh.new()
				tm.inner_radius = 0.028
				tm.outer_radius = 0.055
				tm.rings = 14
				tm.ring_segments = 6
				return sp._piece(tm, Spells._stuff(Color(0.55, 0.56, 0.62), 0.05, 0.3, 0.6), Vector3.ZERO, Vector3.ONE))
			moves.append(func(t: float) -> void:
				for i in 12:
					var a := t * 1.8 + TAU * i / 12.0
					_orbit(links[i], a, 42.0, 60.0 + 8.0 * sin(a * 2.0 + t))
					(links[i] as Node3D).rotation = Vector3(PI * 0.5 * (i % 2), -a, 0)
					(links[i] as Node3D).scale = Vector3(1.0, 1.0, 1.7))
			if on: shell.call(Color(0.85, 0.3, 0.9), 54.0, 0.7)
		"revenant":   # what he has buried rises round him
			var b := breath(sp, "fire", Color(0.25, 0.9, 0.5, 0.8), 24.0 if on else 16.0, 14 if on else 7, 1.1)
			b.position = Vector3(0, Spells.high(14.0), 0)
			hub.add_child(b)
			var souls: Array = ring.call(4 if on else 2, func(_i: int) -> Node3D: return spirit(sp, Color(0.45, 1.0, 0.6), 0.55))
			moves.append(func(t: float) -> void:
				for i in souls.size(): _orbit(souls[i], t * 1.3 + TAU * i / souls.size(), 48.0, 46.0 + 10.0 * sin(t * 2.0 + i * 2.0)))
		"wildhunt":   # leaves and thorns run after him
			var leaves: Array = ring.call(9 if on else 6, func(_i: int) -> Node3D: return sp._piece(Spells.mesh("chunk"), Spells._stuff(Color(0.25, 0.6, 0.25), 0.25), Vector3.ZERO, Vector3.ONE))
			moves.append(func(t: float) -> void:
				for i in leaves.size():
					_orbit(leaves[i], t * (2.4 + 0.3 * (i % 3)) + i * 2.4, 34.0 + 5.0 * (i % 3), 10.0 + 26.0 * (0.5 + 0.5 * sin(t * 1.7 + i)))
					(leaves[i] as Node3D).rotation = Vector3(t * 3.0 + i, t * 2.0, i)
					(leaves[i] as Node3D).scale = Vector3(0.075, 0.014, 0.036))
		"tempest":
			if on:   # arrows of storm standing round him, points outward
				var rods: Array = ring.call(8, func(_i: int) -> Node3D: return sp._piece(Spells.mesh("lance"), Spells._mat("lance"), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(0.45, 0.6, 1.0)))
				moves.append(func(_t: float) -> void:
					for i in 8:
						var a := p._t * 3.0 + TAU * i / 8.0
						_orbit(rods[i], a, 50.0, 56.0)
						(rods[i] as Node3D).basis = Basis(Quaternion(Vector3.UP, Vector3(cos(a), 0.0, sin(a) * SQUASH).normalized())) * Basis.from_scale(Vector3(0.05, 0.42, 0.05)))

## A grenade on the floor and the band that closes as it goes off.
static func grenade(sp: Spells, at: Vector2, r: float, c: Color, sec: float) -> void:
	var ball := sp._put(Spells.mesh("rock"), Spells._stuff(c.darkened(0.4), 0.6), at, 9.0, sec, func(m: MeshInstance3D, k: float) -> void: m.scale = Vector3.ONE * 0.075 * (1.0 + 0.25 * sin(k * k * 60.0)))
	var h := sp._halo(2.2, c)
	h.layers = Spells.OVER
	ball.add_child(h)
	var b := sp._put(Spells.mesh("hoop"), Spells._mat("hoop", false), at, 0.0, sec, func(m: MeshInstance3D, k: float) -> void: m.set_instance_shader_parameter("a1", k), c, false)
	b.scale = Spells.flat(r) * Vector3(1, Spells.high(8.0), 1)

## What he leaves in the air where he was.
static func echo(sp: Spells, p: Vector2) -> void:
	var m := sp._put(Spells.mesh("ball"), Spells._mat("shell"), p + Vector2(0, 17.0), 52.0, 0.28, func(n: MeshInstance3D, k: float) -> void: n.set_instance_shader_parameter("a2", 0.7 * (1.0 - k)), Color(0.3, 0.75, 1.0))
	m.scale = Vector3(0.2, 0.6, 0.2)

# --- what lies and stands in a room --------------------------------------------------------------------------------
## The thin band under his feet, in the colour of his weapon's form.
static func feet(p: Player, sp: Spells) -> void:
	var hub := Node3D.new()
	hub.add_child(band(sp, 25.0, 3.0, Color.WHITE, 1.0, 0, 0.8))
	sp.ride(p, hub, 0.0, func(t: Node3D, q: Node2D, _d: float) -> void:
		t.visible = not p.health.is_dead()
		t.position = Stage.at(Stage.where(q) + Vector2(0, 17.0), 0.0)
		t.scale.z = SQUASH
		(t.get_child(0).get_child(0) as MeshInstance3D).set_instance_shader_parameter("col", p.weapons.tier_color()))
	_layer(hub, false)

## The foe he means with a gamepad: a red ring about its feet with four teeth that point at it. It runs over to the next one.
static func aimed(p: Player, sp: Spells) -> void:
	var hub := Node3D.new()
	var red := Color(1.0, 0.24, 0.12)
	hub.add_child(band(sp, 30.0, 2.6, red, 1.0, 0, 1.5))
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		hub.add_child(sp._piece(Spells.mesh("spike"), Spells._stuff(red, 2.2, 0.4), Vector3(cos(a) * 43.0 * Spells.U, 0.05, sin(a) * 43.0 * Spells.U), Vector3(0.07, 0.17, 0.07), Vector3(0, -a, PI * 0.5)))
	var at := [Vector2.INF, 0.0]
	sp.ride(p, hub, 0.0, func(t: Node3D, _q: Node2D, d: float) -> void:
		var e := p.aimed
		var on: bool = is_instance_valid(e) and InputSetup.pad and not p.health.is_dead() and not e is TrainingDummy
		at[1] = move_toward(at[1] as float, 1.0 if on else 0.0, d * 7.0)
		t.visible = (at[1] as float) > 0.01
		if not on: return
		var to := Stage.where(e) + Vector2(0, 6.0)
		at[0] = to if at[0] == Vector2.INF or not t.visible or (at[1] as float) < 0.2 else (at[0] as Vector2).lerp(to, 1.0 - exp(-22.0 * d))
		t.position = Stage.at(at[0] as Vector2, 0.0)
		var big := clampf((e.get("hit_radius") as float) / 20.0, 0.8, 3.0) * (1.0 + 0.05 * sin(Time.get_ticks_msec() * 0.008)) * (2.0 - (at[1] as float))
		t.scale = Vector3(big, 1.0, big * SQUASH)
		t.rotation.y = 0.0)
	_layer(hub, false)

## Spilled life: a heavy wet drop that never quite holds its shape, beads circling it; it draws out as it flies to him.
static func orb(o: BloodOrb, sp: Spells) -> void:
	var hub := Node3D.new()
	var drop := sp._piece(Spells.mesh("ball"), Spells._stuff(Color(0.5, 0.01, 0.035), 0.35, 0.08), Vector3.ZERO, Vector3.ONE)
	hub.add_child(drop)
	hub.add_child(sp._halo(0.145, Color(0.5, 0.02, 0.03)))
	for i in 3: hub.add_child(sp._piece(Spells.mesh("ball"), Spells._stuff(Color(0.6, 0.02, 0.04), 0.4, 0.1), Vector3.ZERO, Vector3.ONE * 0.022))
	sp.ride(o, hub, 0.0, func(t: Node3D, q: Node2D, _d: float) -> void:
		var tt := o._t + float(q.get_instance_id() % 7)
		t.position = Stage.at(Stage.where(q) + Vector2(0, 10.0), 15.0 + 3.0 * sin(tt * 2.6))
		var fly := clampf(o._v / 500.0, 0.0, 1.0)
		var w := 0.088 * (1.0 + 0.1 * sin(tt * 5.0))
		drop.scale = Vector3(w * (1.0 + 0.9 * fly), 0.088 * (1.0 - 0.1 * sin(tt * 5.0)) * (1.0 - 0.3 * fly), w * (1.0 - 0.3 * fly))
		if fly > 0.0: drop.rotation.y = Spells.turn(o.room.player.global_position - q.global_position)
		for i in 3:
			var a := tt * 3.2 + TAU * i / 3.0
			(t.get_child(2 + i) as Node3D).position = Vector3(cos(a) * 0.16, 0.05 * sin(tt * 4.0 + i * 2.0), sin(a) * 0.16))

## The light an item stands in: a tapering shaft with bands winding up it, a cut ring on the floor, motes; more of all for one worth stopping for.
static func loot(l: Loot, sp: Spells, c: Color) -> void:
	var hub := Node3D.new()
	var tall := Spells.high(300.0 if l.great else 165.0)
	var ring := band(sp, 25.0, 6.0, c, 1.0, 4, 1.4)
	ring.scale.z = SQUASH
	hub.add_child(ring)
	for w in ([0.17, 0.07] if not l.great else [0.24, 0.12, 0.05]):   # wide and bright at the foot
		hub.add_child(sp._piece(Spells.mesh("tail"), Spells._mat("tail", false), Vector3(0, tall * 0.5, 0), Vector3(w, tall, w), Vector3(PI, 0, 0), c))
	var wind := _set_a(sp._piece(Spells.mesh("ribbon"), Spells._mat("ribbon", false), Vector3(0, tall * 0.4, 0), Vector3(0.17, tall * 0.8, 0.17), Vector3.ZERO, c), 0.3)
	hub.add_child(wind)
	var motes := breath(sp, "spark", c.lightened(0.2), 20.0, 14 if l.great else 6, 1.3)
	(motes.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.7, 0)
	hub.add_child(motes)
	if l.great:
		var light := OmniLight3D.new()
		light.light_color = c
		light.light_energy = 1.6
		light.omni_range = 2.4
		light.position.y = 0.6
		hub.add_child(light)
	sp.ride(l, hub, 0.0, func(t: Node3D, q: Node2D, _d: float) -> void:
		t.visible = l._fall >= 1.0
		motes.emitting = t.visible
		t.position = Stage.at(Stage.where(q) + Vector2(0, 8.0), 0.0)
		(ring.get_child(0) as Node3D).rotation.y = -l._t * 0.7   # the band turns; its stones stand
		wind.rotation.y = l._t * 1.4
		Spells._k(wind, 0.25 + 0.5 * fposmod(l._t * 0.4, 1.0)))
	_layer(hub, false)   # all of it behind the item, and behind whoever stands before it

static var _shapes: Dictionary = {}   ## item id -> [model, tint] (art/models/loot.json, tools/match_loot.py)
static var _steel: Dictionary = {}    ## tinted skins, shared by like items

const MODEL := "res://art/models/%s.glb"
static var _models: Dictionary = {}   ## their models, kept: read from the disk for every item that fell, each held the game up for 5 ms, a new one for up to 99
static func _rows() -> Dictionary:
	if _shapes.is_empty():
		_shapes = JSON.parse_string(FileAccess.get_file_as_string("res://art/models/loot.json"))
	return _shapes

## All of them are read on other cores, once, while he is in the lobby.
static func fetch() -> void:
	if DisplayServer.get_name() == "headless": return
	for row: Array in _rows().values():
		if _models.has(row[0]) or not ResourceLoader.exists(MODEL % row[0]): continue
		_models[row[0]] = null
		ResourceLoader.load_threaded_request(MODEL % row[0])

static func _model(name: String) -> PackedScene:
	if _models.get(name) == null:
		_models[name] = ResourceLoader.load_threaded_get(MODEL % name) if _models.has(name) else load(MODEL % name)
	return _models[name]

## The item itself, one unit tall about its middle, or null when there is no model for it.
static func thing(id: String) -> Node3D:
	var row: Array = _rows().get(id, [])
	if row.is_empty() or not ResourceLoader.exists(MODEL % row[0]):
		return null
	var hub := Node3D.new()
	var it: Node3D = _model(row[0]).instantiate()
	hub.add_child(it)
	var box := AABB()
	for m in it.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		box = box.merge(mi.get_aabb()) if box.has_volume() else mi.get_aabb()
		for i in mi.mesh.get_surface_count():
			var key := "%s %d %s" % [row[0], i, row[1]]
			if not _steel.has(key):
				var skin := (mi.mesh.surface_get_material(i) as StandardMaterial3D).duplicate() as StandardMaterial3D
				skin.cull_mode = BaseMaterial3D.CULL_DISABLED      # an empty cuirass shows its inside
				if skin.albedo_texture != null:
					skin.albedo_color = Color.html(row[1])
					skin.emission_enabled = true       # it gleams a little of itself: it must be seen on the darkest floor
					skin.emission_texture = skin.albedo_texture
					skin.emission_energy_multiplier = 0.55
				elif not skin.emission_enabled:      # of one colour (tools/orbs.py); what burns in it burns already
					skin.emission_enabled = true
					skin.emission = skin.albedo_color
					skin.emission_energy_multiplier = 0.12
				_steel[key] = skin
			mi.set_surface_override_material(i, _steel[key])
	var k := 1.0 / maxf(box.get_longest_axis_size(), 0.01)
	it.scale = Vector3.ONE * k
	it.position = -box.get_center() * k
	if (row[0] as String).begins_with("w_"):   # blades lie along z: stood up, aslant
		it.basis = Basis(Vector3(0, 0, 1), -0.45) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3.ONE * k)
		it.position = -(it.basis * box.get_center())
	return hub

const LEAN := 0.62      ## how far what floats leans back, so that its front is turned up to us (radians)
## It is thrown out of what died, tumbling, and then hangs turning over its ring. False when it has no model.
static func item(l: Loot, sp: Spells) -> bool:
	var it := thing(l.id)
	if it == null:
		return false
	var orb: bool = RelicsData.get_def(l.id).kind == "weapon" and RelicsData.get_def(l.id).weapon == "orb"
	var blade: bool = RelicsData.get_def(l.id).kind == "weapon" and not orb
	var big := 0.98 if blade else (0.46 if RelicsData.get_def(l.id).kind in ["ring", "amulet"] else 0.62)
	if l.great: big *= 1.25
	sp.ride(l, it, 0.0, func(t: Node3D, q: Node2D, _d: float) -> void:
		var f := l._fall
		t.position = Stage.at(Stage.where(q) + l._from * (1.0 - f), 30.0 * f + 70.0 * sin(f * PI) + (3.0 * sin(l._t * 2.2) if f >= 1.0 else 0.0))
		# a blade only sways: edge on it would be nothing. An orb sways too: it has a face. And all but blades lean back: we look down on them, and would see a helm's hole
		t.basis = Basis(Vector3.RIGHT, 0.0 if blade else -LEAN * f) * Basis.from_euler(Vector3((1.0 - f) * 9.0 + 0.12, 0.6 * sin(l._t * 1.3) if blade or orb else l._t * 1.5, (1.0 - f) * 4.0))
		t.scale = Vector3.ONE * big
		var hero := l.get_tree().get_first_node_in_group("player") as Node2D
		var off := hero.global_position - q.global_position if hero != null else Vector2.INF
		_layer(t, not (absf(off.x) < 46.0 and off.y > 6.0 and off.y < 90.0)))   # he stands right before it: it is behind him
	return true

const GIFTS: Array = [Color(1.0, 0.36, 0.2), Color(1.0, 0.62, 0.15), Color(0.4, 1.0, 0.55)]   ## a blessing, a thing, another blessing
const HOLY := Color(1.0, 0.84, 0.45)

## A stone that helps: a crystal taller than he is, out of a broken rock, in the colour of what it gives, splinters turning about it. lit: false = spent, and grey.
const STONE := 128.0            ## px
static func stone(who: Node2D, sp: Spells, c: Color, lit: Callable) -> void:
	var hub := Node3D.new()
	var rock := Spells._stuff(Color(0.2, 0.185, 0.19), 0.0, 0.95)
	for q in [["r1", Vector3(0.0, 0.0, 0.0), 0.95, 0.4], ["r3", Vector3(0.42, 0.0, 0.18), 0.5, 2.1], ["r5", Vector3(-0.4, 0.0, 0.12), 0.46, 4.0]]:
		var b := MeshInstance3D.new()
		b.mesh = Terrain._stone(q[0])
		b.material_override = rock
		b.position = q[1]
		b.scale = Vector3.ONE * (q[2] as float) * Vector3(1.0, 0.55, 1.0)
		b.rotation.y = q[3]
		hub.add_child(b)
	var bright := Spells._stuff(c.darkened(0.35), 1.15, 0.18, 0.1)
	var tall := Spells.high(STONE) * 0.5
	var teeth: Array[MeshInstance3D] = []
	for q in [[Vector3(0, 0.1, 0), 1.0, 0.24, 0.0, 0.0], [Vector3(0.2, 0.1, 0.05), 0.55, 0.15, -0.42, 0.3], [Vector3(-0.2, 0.1, 0.02), 0.62, 0.15, 0.36, -0.2]]:
		var t := sp._piece(Spells.mesh("spike"), bright, q[0], Vector3(q[2], tall * (q[1] as float), q[2]), Vector3(q[4], 0.0, q[3]))
		hub.add_child(t)
		teeth.append(t)
	var live := Node3D.new()        # all that goes out when it is spent
	hub.add_child(live)
	var ring := band(sp, 58.0, 5.0, c, 1.0, 0, 1.5)
	ring.scale.z = SQUASH
	live.add_child(ring)
	var far := Spells.high(420.0)
	live.add_child(_set_a(sp._piece(Spells.mesh("rod"), Spells._mat("shaft", false), Vector3(0, far * 0.5, 0), Vector3(0.34, far, 0.34), Vector3.ZERO, c), 0.0, 0.55))
	var bits: Array[MeshInstance3D] = []
	for i in 5:
		var s := sp._piece(Spells.mesh("spike"), bright, Vector3.ZERO, Vector3(0.05, 0.11, 0.05))
		live.add_child(s)
		bits.append(s)
	var motes := breath(sp, "spark", c.lightened(0.2), 34.0, 12, 1.6)
	(motes.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.8, 0)
	live.add_child(motes)
	var light := OmniLight3D.new()
	light.light_color = c
	light.omni_range = 4.6
	light.position = Vector3(0, tall * 1.3, 0.5)
	live.add_child(light)
	var clock := [0.0, 1.0]
	sp.ride(who, hub, 0.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		clock[0] += delta
		var tt: float = clock[0]
		var was: float = clock[1]
		clock[1] = move_toward(was, 1.0 if lit.call() else 0.0, delta * 2.0)
		var on: float = clock[1]
		if on == 0.0 and was > 0.0: for tooth in teeth: tooth.material_override = Spells._stuff(Color(0.24, 0.24, 0.26), 0.0, 0.6)
		live.visible = on > 0.01
		motes.emitting = on > 0.5
		light.light_energy = on * (2.3 + 0.35 * sin(tt * 2.4))
		t.position = Stage.at(Stage.where(q), 0.0)
		(ring.get_child(0) as Node3D).rotation.y = tt * 0.4
		for i in 5:
			var a := tt * 0.8 + TAU * i / 5.0
			bits[i].position = Vector3(cos(a) * 0.5, tall * (0.9 + 0.55 * sin(tt * 0.9 + i * 1.7)), sin(a) * 0.5 * SQUASH)
			bits[i].rotation = Vector3(0.5, tt * 1.4 + i, 0.3)
		var hero := q.get_tree().get_first_node_in_group("player") as Node2D
		_layer(t, hero == null or hero.global_position.y < q.global_position.y))

## The Burning Tree (tools/burning_tree.py grows it): charred wood with embers in its furrows and leaves of flame. on: 1 it burns, 0 only the black wood is
## left; thin: how much of it is left out round him (him: where he is), so that he is seen when he stands behind it.
const VEIL := "instance uniform float on = 1.0;\ninstance uniform float thin = 0.0;\ninstance uniform vec3 him = vec3(0.0);\nbool gone(vec2 at, vec2 from) { vec2 q = mod(floor(at), 2.0); return thin * smoothstep(0.95, 0.45, length(from)) > (abs(q.x - q.y) * 2.0 + q.y + 0.5) * 0.25; }\n"
const WOOD := "shader_type spatial;\nrender_mode diffuse_burley, specular_schlick_ggx;\n" + VEIL + """
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D bark_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 o;
void vertex() { p = VERTEX; o = NORMAL; }
void fragment() {
	if (gone(FRAGCOORD.xy, VERTEX.xy - (VIEW_MATRIX * vec4(him, 1.0)).xy)) discard;
	vec3 n = normalize(o);
	vec3 w = pow(abs(n), vec3(5.0)); w /= w.x + w.y + w.z;
	vec2 a = p.zy * vec2(1.5, 0.8); vec2 b = p.xz * 1.2; vec2 c = p.xy * vec2(1.5, 0.8);
	vec3 wood = texture(bark, a).rgb * w.x + texture(bark, b).rgb * w.y + texture(bark, c).rgb * w.z;
	vec2 x = texture(bark_n, a).rg * 2.0 - 1.0; vec2 y = texture(bark_n, b).rg * 2.0 - 1.0; vec2 z = texture(bark_n, c).rg * 2.0 - 1.0;
	n = normalize(n + 1.3 * (vec3(0.0, -x.y, x.x) * w.x + vec3(y.x, 0.0, y.y) * w.y + vec3(z.x, -z.y, 0.0) * w.z));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = wood * mix(vec3(1.05, 0.95, 0.88), vec3(0.3, 0.22, 0.2), COLOR.r);
	ROUGHNESS = 0.88; SPECULAR = 0.25;
	// embers: in the furrows, and in long cracks of their own that open and close
	vec2 s = vec2(1.1, 0.22);
	float r = texture(noise, p.zy * s + 0.3).r * w.x + texture(noise, p.xz * 0.6).r * w.y + texture(noise, p.xy * s).r * w.z;
	float slow = texture(noise, p.xy * 0.35 + vec2(0.0, -TIME * 0.06)).r;
	float crack = 1.0 - smoothstep(0.0, 0.035 + 0.05 * slow, abs(r - 0.5));
	float hot = max(crack, smoothstep(0.35, 0.95, COLOR.r)) * smoothstep(0.34, 0.7, slow) * (1.0 - 0.75 * smoothstep(0.25, 0.7, COLOR.g)) * on;
	EMISSION = mix(vec3(0.9, 0.07, 0.005), vec3(1.0, 0.4, 0.07), hot) * hot * 1.7;
}
"""
const LEAF := "shader_type spatial;\nrender_mode unshaded, cull_disabled;\n" + VEIL + """
void vertex() {
	float t = TIME * (2.0 + COLOR.r * 1.5);
	VERTEX += vec3(sin(t + COLOR.r * 40.0), 0.6 * sin(t * 1.7 + COLOR.r * 23.0), cos(t * 1.3 + COLOR.r * 31.0)) * 0.035 * UV.y;
}
void fragment() {
	if (UV.y > on * 1.7 - COLOR.r * 0.7 || gone(FRAGCOORD.xy, VERTEX.xy - (VIEW_MATRIX * vec4(him, 1.0)).xy)) discard;      // they burn down from their tips, not all at once
	float beat = 0.5 + 0.5 * sin(TIME * (3.0 + 5.0 * COLOR.r) + COLOR.r * 60.0);
	float mid = 1.0 - abs(UV.x - 0.5) * 2.0;
	vec3 c = mix(vec3(1.0, 0.42, 0.06), vec3(0.72, 0.045, 0.004), smoothstep(0.0, 0.8, UV.y - 0.35 * mid * beat));
	ALBEDO = c * (0.5 + 0.6 * mid + 0.3 * beat) * mix(0.5, 1.1, COLOR.g);
}
"""
static var _tree: Array = []
static func tree() -> Array:      ## [[mesh, material]: the wood, the leaves]
	if _tree.is_empty():
		var it: Node = (load("res://art/models/burning_tree.glb") as PackedScene).instantiate()
		for part: Array in [["wood", WOOD], ["fire", LEAF]]:
			var m := ShaderMaterial.new()
			m.shader = Shader.new()
			m.shader.code = part[1]
			if part[0] == "wood":
				for q in ["bark", "bark_n"]: m.set_shader_parameter(q, load("res://art/world/%s.jpg" % q))
				m.set_shader_parameter("noise", Spells.noise())
			_tree.append([(it.find_child(part[0]) as MeshInstance3D).mesh, m])
		it.free()
	return _tree

## It stands there twice as tall as he, the three gifts going round its trunk, and out of its crown a shaft of light to the top of the screen and beyond.
## The same on every floor, so it is known at once. lit: false = spent.
static func shrine(who: Node2D, sp: Spells, lit: Callable) -> void:
	var hub := Node3D.new()
	var parts: Array[MeshInstance3D] = []
	for q in tree():
		var m := sp._piece(q[0], q[1], Vector3.ZERO, Vector3.ONE)
		hub.add_child(m)
		parts.append(m)
	var live := Node3D.new()        # all that goes out when it is spent
	hub.add_child(live)
	var flame := Vector3(0, 2.4, -0.3)
	var shaft := Node3D.new()       # always behind the fighters: it must never hide a fight
	live.add_child(shaft)
	var far := Spells.high(1500.0)
	for w: Array in [[0.85, 0.35], [0.4, 0.5], [0.13, 1.0]]:    # wide and faint, narrow and bright
		shaft.add_child(_set_a(sp._piece(Spells.mesh("rod"), Spells._mat("shaft", false), flame + Vector3(0, far * 0.5 - 0.6, 0), Vector3(w[0], far, w[0]), Vector3.ZERO, HOLY), 0.0, w[1]))
	var flames: Array = []          # [each, where it is on the screen, seen from the foot]
	for q: Array in [[-1.0, 2.15, 0.2, 0.6], [-0.4, 3.15, -0.2, 0.8], [0.45, 3.5, -0.1, 0.75], [1.0, 2.45, 0.3, 0.65], [0.1, 2.7, 0.0, 0.7]]:      # flames in its crown
		var card := QuadMesh.new()
		card.size = Vector2(q[3] as float * 0.8, q[3] as float * 1.7)
		var m := Dressing.mat("flame", Dressing.FLAME, {"noise": Spells.noise(), "col": Color(1.0, 0.36, 0.07), "seed": (q[1] as float) * 7.3})
		var f := sp._piece(card, m, Vector3(q[0], (q[1] as float) + 0.35, q[2]), Vector3.ONE, Vector3(-0.5, 0, 0))
		live.add_child(f)
		flames.append([f, Vector2(f.position.x, f.position.z * sin(Stage.PITCH) - f.position.y * cos(Stage.PITCH)) / Spells.U])
	var gifts: Array[Node3D] = []
	for i in 3:
		var g := Node3D.new()
		var c: Color = GIFTS[i]
		var core: Node3D = thing("w_sword_durendal") if i == 1 else null      # a legendary, as one falls; beside it two cut stones
		if core == null: core = sp._piece(Shrines._crystal(), Spells._stuff(c.darkened(0.3), 0.8, 0.12, 0.1), Vector3.ZERO, Vector3.ONE * 0.52)
		else: core.scale = Vector3.ONE * 0.95
		g.add_child(core)
		var wind := _set_a(sp._piece(Spells.mesh("ribbon"), Spells._mat("ribbon", false), Vector3(0, Spells.high(330.0), 0), Vector3(0.42, Spells.high(420.0), 0.42), Vector3(0, TAU * i / 3.0, 0), c), 0.33 * i)
		shaft.add_child(wind)
		live.add_child(g)
		gifts.append(g)
		g.set_meta("wind", wind)
	var motes := breath(sp, "spark", Color(1.0, 0.6, 0.2), 130.0, 34, 2.2)
	(motes.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.9, 0)
	motes.position = Vector3(0, 2.4, 0)
	live.add_child(motes)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.66, 0.32)
	light.omni_range = 6.5
	light.position = Vector3(0, 1.5, 1.3)      # before the trunk: it shows its bark
	live.add_child(light)
	var clock := [0.0, 1.0, 0.0]
	sp.ride(who, hub, 0.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		clock[0] += delta
		var tt: float = clock[0]
		clock[1] = move_toward(clock[1], 1.0 if lit.call() else 0.0, delta * 1.5)
		var on: float = clock[1]
		live.visible = on > 0.01
		motes.emitting = on > 0.5
		live.scale = Vector3(on, 1.0, on) if on < 1.0 else Vector3.ONE
		light.light_energy = on * (2.3 + 0.4 * sin(tt * 7.0) + 0.25 * sin(tt * 17.0))
		t.position = Stage.at(Stage.where(q), 0.0)
		for i in 3:
			var a := tt * 0.9 + TAU * i / 3.0
			gifts[i].position = Vector3(cos(a), Spells.high(56.0 + 8.0 * sin(tt * 2.0 + i * 2.1)), sin(a))
			(gifts[i].get_child(0) as Node3D).rotation.y = tt * 1.6 if i != 1 else 0.7 * sin(tt * 1.3)
			var wind := gifts[i].get_meta("wind") as MeshInstance3D
			wind.rotation.y = tt * 0.8 + TAU * i / 3.0
			Spells._k(wind, 0.2 + 0.6 * fposmod(tt * 0.22 + i / 3.0, 1.0))
		var hero := q.get_tree().get_first_node_in_group("player") as Node2D
		var off := hero.global_position - q.global_position if hero != null else Vector2(0, 999)
		_layer(t, off.y < 0.0)
		_layer(shaft, false)
		clock[2] = move_toward(clock[2], 1.0 if absf(off.x) < 175.0 and off.y < 0.0 and off.y > -300.0 else 0.0, delta * 3.0)
		for f in flames: (f[0] as Node3D).visible = off.y >= 0.0 or (f[1] as Vector2).distance_to(off + Vector2(0, -48)) > 95.0      # none before his face
		for m in parts:
			m.set_instance_shader_parameter("on", on)
			m.set_instance_shader_parameter("thin", clock[2])
			if hero != null: m.set_instance_shader_parameter("him", Stage.at(Stage.where(hero), 48.0)))
	light.layers = 3
	parts[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

## The way on: a ring of cut metal standing in the air, and the dark turning inside it.
static func portal(who: Node2D, sp: Spells, bright: Color) -> void:
	var hub := Node3D.new()
	var c := Color.from_hsv(bright.h, maxf(bright.s, 0.55), 0.62)   # its own light is on it already
	var eye := sp.stage.cam.global_basis
	var up := Basis(eye.x, eye.z, eye.y).rotated(eye.y, 0.42)   # a disc's plane stood up and turned a little aside
	var hole := sp._piece(Spells.mesh("disc"), Spells._mat("swirl", false), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c.darkened(0.35))
	hub.add_child(hole)
	Spells._k(hole, 0.5)
	hole.basis = up * Basis.from_scale(Vector3(0.46, 1.0, 0.64))
	var rim := sp._piece(Spells.mesh("hoop"), Spells._mat("hoop", false), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c)
	hub.add_child(_set_a(rim, 1.0, 1.6))
	rim.basis = up * Basis.from_scale(Vector3(0.47, 0.13, 0.66))
	for i in 8:
		var a := TAU * i / 8.0
		var s := sp._piece(Spells.mesh("spike"), Spells._stuff(c.darkened(0.45), 0.35, 0.3, 0.3), Vector3.ZERO, Vector3.ONE)
		var out := up * Vector3(cos(a) * 0.47, 0, sin(a) * 0.66)
		s.basis = Basis(Quaternion(Vector3.UP, out.normalized())) * Basis.from_scale(Vector3(0.3, 0.2, 0.3))
		s.position = out
		hub.add_child(s)
	var floor_ := Node3D.new()
	floor_.add_child(band(sp, 58.0, 7.0, c, 1.0, 6, 1.4))
	hub.add_child(floor_)
	var motes := breath(sp, "spark", c.lightened(0.3), 40.0, 12, 1.4)
	(motes.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.6, 0)
	hub.add_child(motes)
	var born := [0.0]
	sp.ride(who, hub, 0.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		born[0] += delta
		var g := minf(born[0] * 1.8, 1.0)
		t.scale = Vector3.ONE * (1.0 - pow(1.0 - g, 3.0))
		t.position = Stage.at(Stage.where(q), 58.0 + 3.0 * sin(born[0] * 1.7))
		floor_.global_position = Stage.at(Stage.where(q) + Vector2(0, 6.0), 0.0)
		(floor_.get_child(0) as Node3D).rotation.y = born[0] * 0.5
		floor_.scale = Vector3(1, 1, SQUASH))
	_layer(hub, false)

# --- relics and walls ----------------------------------------------------------------------------------------------
## A hooded dead: a robe that frays away, two eyes. Looks along +x.
static func spirit(sp: Spells, c: Color, size: float = 1.0) -> Node3D:
	var n := Node3D.new()
	var s := Vector3(0.34, 0.62, 0.34) * size
	n.add_child(sp._piece(Spells.mesh("hood"), Spells._mat("ghost"), Vector3(0, -0.3 * size, 0), s, Vector3.ZERO, c))
	for z in [-0.045, 0.045]: n.add_child(sp._piece(Spells.mesh("ball"), Spells._stuff(Color(1.0, 1.0, 0.95), 2.0), Vector3(0.1, 0.16, z) * size, Vector3.ONE * 0.02 * size))
	return n

## Called every frame by RelicEffects.
static func relics(fx: RelicEffects, sp: Spells) -> void:
	var key := "%d %d %s" % [sp.get_instance_id(), fx.ghosts(), fx._m("sp_chakra") > 0.0]
	if fx.body_key == key:
		return
	fx.body_key = key
	if is_instance_valid(fx.body): fx.body.queue_free()
	fx.body = null
	if fx.ghosts() == 0 and fx._m("sp_chakra") <= 0.0:
		return
	var hub := Node3D.new()
	fx.body = hub
	for i in fx.ghosts(): hub.add_child(spirit(sp, fx.ghost_color))
	var disc: Node3D = null
	if fx._m("sp_chakra") > 0.0:
		var pts := PackedVector2Array()
		for k in 32: pts.append(Vector2.from_angle(k * TAU / 32.0 + (0.12 if k % 2 == 0 else 0.0)) * (0.17 if k % 2 == 0 else 0.115))
		disc = Node3D.new()
		disc.add_child(sp._piece(HazardBody._slab(pts, 0.03), Spells._stuff(Color(0.62, 0.42, 0.12), 0.12, 0.3, 0.3), Vector3.ZERO, Vector3.ONE))
		hub.add_child(disc)
	var n := fx.ghosts()
	sp.ride(fx, hub, 0.0, func(t: Node3D, q: Node2D, _delta: float) -> void:
		t.position = Vector3.ZERO
		for i in n:
			var g := t.get_child(i) as Node3D
			g.position = Stage.at(Stage.where(q) + Vector2(fx.ghost_pos(i).x, 17.0), -fx.ghost_pos(i).y + 17.0)
			g.rotation.y = -PI * 0.5 + 0.4 * sin(fx._t + i)
		if disc != null:
			disc.position = Stage.at(Stage.where(q) + fx.chakra_pos(), 22.0)
			disc.rotation.y -= 0.23)

## Teeth of rock that come up out of the floor and go down again. up(): 0 to 1.
static func teeth(who: Node2D, sp: Spells, d: Vector2, long: float, c: Color, up: Callable) -> void:
	var hub := Node3D.new()
	for i in 18:
		hub.add_child(sp._piece(Spells.mesh("spike" if i % 3 else "rock"), Spells._stuff(Color(0.27, 0.25, 0.25).lerp(c, 0.12 + 0.06 * (i % 3)), 0.0, 0.9), Vector3.ZERO, Vector3.ONE))
	sp.ride(who, hub, 0.0, func(t: Node3D, q: Node2D, _delta: float) -> void:
		t.position = Vector3.ZERO
		var k: float = up.call()
		for i in 18:
			var h := fposmod(i * 0.618, 1.0)
			var n := t.get_child(i) as Node3D
			n.position = Stage.at(Stage.where(q) + d * long * ((i + 0.5) / 18.0 - 0.5) + d.orthogonal() * (h - 0.5) * 18.0, 0.0)
			n.rotation = Vector3((h - 0.5) * 0.5, i * 2.4, (0.5 - h) * 0.4)
			n.scale = (Vector3(0.75, 0.95 + 0.45 * h, 0.75) if i % 3 else Vector3(0.14, 0.3 + 0.2 * h, 0.14)) * Vector3(1, maxf(k, 0.01), 1))

## So many small things circling somebody, as many as `count` says (below nought: it is over). teeth: bones and blades, else lights.
static func pips(who: Node2D, sp: Spells, most: int, c: Color, r: float, up: float, speed: float, count: Callable, teeth_: bool = false, cols: Array = [], size: float = 1.0) -> void:
	var hub := Node3D.new()
	for i in most:
		var k: Color = cols[i] if i < cols.size() else c
		hub.add_child(sp._piece(Spells.mesh("spike" if teeth_ else "ball"), Spells._stuff(k.lightened(0.25), 0.9 if not teeth_ else 0.45, 0.35, 0.2), Vector3.ZERO, Vector3(0.17, 0.3, 0.17) * size if teeth_ else Vector3.ONE * 0.062 * size))
	var tt := [randf() * TAU, 0.0]
	sp.ride(who, hub, 0.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		var n: int = count.call()
		if n < 0:
			t.queue_free()
			return
		tt[0] += delta * speed
		tt[1] = lerpf(tt[1], float(n), 1.0 - exp(-12.0 * delta))
		t.position = Stage.at(Stage.where(q))
		for i in most:
			var m := t.get_child(i) as Node3D
			m.visible = i < n
			if not m.visible: continue
			var a: float = tt[0] + TAU * i / maxf(tt[1], 1.0)
			_orbit(m, a, r, up + 5.0 * sin(tt[0] * 1.7 + i * 2.1))
			if teeth_: m.rotation = Vector3(0.0, -a, 0.35))
