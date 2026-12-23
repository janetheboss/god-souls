class_name EliteKit
extends Node2D
## Runs an elite's (or an enhanced boss's) powers: a child of the enemy that uses each on its own clock while it is awake,
## and draws what the hero must see. Every harmful one is announced on the ground before it hurts.

var powers: Array[String] = []
var foe: Enemy
var shield: float = 0.0            ## seconds of immunity left
var _cd: Dictionary = {}
var _spark: float = 0.0
var _pull: float = -1.0            ## vortex wind-up
var _wheel: float = 0.0            ## arcane: seconds of the wheel left
var _wheel_a: float = 0.0
var _shot: float = 0.0
var _t: float = 0.0
var _tag: Node2D = null            ## name and powers over its head, clear of the creature's outline shader

const PULL_R := 330.0
const K := {"molten": 6.0, "burst": 18.0, "frozen": 13.0, "mortar": 13.0, "blighted": 8.0, "spark": 7.0, "arcane": 9.0}   ## damage before the floor's threat

func _ready() -> void:
	foe = get_parent() as Enemy
	show_behind_parent = true
	for p in powers:
		_cd[p] = (AffixData.POWERS[p].every as float) * randf_range(0.35, 0.8)
	foe.died.connect(_on_death)
	if not foe is Boss:
		_tag = Node2D.new()
		_tag.z_index = 20
		_tag.draw.connect(_draw_tag)
		add_child(_tag)
	if powers.has("vampiric"):
		var hero := foe.player_ref()
		if hero != null:
			hero.hurt_taken.connect(_drink)

func _drink(_amount: float) -> void:
	if is_instance_valid(foe) and not foe.asleep and not foe.health.is_dead() and foe.global_position.distance_to(foe.player_ref().global_position) < 520.0:
		foe.health.heal(foe.health.max_health * (0.015 if foe is Boss else 0.08))
		Fx.ring(foe.get_parent(), foe.global_position, 46.0, _col("vampiric"), 0.35)

func _col(p: String) -> Color:
	return AffixData.POWERS[p].color as Color

func _zone(at: Vector2, r: float, delay: float, dmg: float, p: String) -> AoeZone:
	var rm := foe.get_parent() as Room
	if rm != null and rm.solid_at(at) and not foe is Boss:
		return null
	return AoeZone.spawn(foe.get_parent(), at, r, delay, dmg, _col(p))

func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _tag != null:
		_tag.queue_redraw()
	if foe.asleep or foe.health.is_dead():
		return
	shield = maxf(shield - delta, 0.0)
	_spark = maxf(_spark - delta, 0.0)
	var hero := foe.player_ref()
	if hero == null or hero.health.is_dead():
		return
	var to := hero.global_position - foe.global_position
	if _pull >= 0.0:
		_pull += delta
		if _pull >= 0.8:
			_pull = -1.0
			if to.length() < PULL_R and not hero.is_dashing():
				hero.drag(-to.normalized() * maxf(to.length() - 60.0, 0.0))
				Sfx.play("special_hammer")
	if _wheel > 0.0:
		_wheel -= delta
		_wheel_a += delta * 1.9
		_shot -= delta
		if _shot <= 0.0:
			_shot = 0.16
			for i in 3:
				var d := Vector2.from_angle(_wheel_a + TAU * i / 3.0)
				Projectile.spawn(foe.get_parent(), foe.global_position + d * foe.hit_radius, d * 210.0, K.arcane, _col("arcane"), true)
	for p in powers:
		var every := AffixData.POWERS[p].every as float
		if every <= 0.0:
			continue
		_cd[p] = (_cd[p] as float) - delta
		if (_cd[p] as float) <= 0.0 and to.length() < 760.0:
			_cd[p] = every * randf_range(0.85, 1.2)
			_use(p, hero, to)

func _use(p: String, hero: Player, to: Vector2) -> void:
	match p:
		"molten":
			if foe.velocity.length() > 15.0:
				var z := _zone(foe.global_position, 34.0, 0.7, K.molten, p)
				if z != null:
					z.linger = 2.2
		"frozen":
			for i in 3:
				var z2 := _zone(hero.global_position + Vector2.from_angle(TAU * i / 3.0 + randf()) * randf_range(20.0, 60.0 if i == 0 else 130.0), 78.0, 1.5, K.frozen, p)
				if z2 != null:
					z2.effect = "chill"
		"vortex":
			if to.length() < PULL_R:
				_pull = 0.0
				Sfx.play("enemy_telegraph")
		"jailer":
			var z3 := _zone(hero.global_position, 62.0, 0.95, 4.0, p)
			if z3 != null:
				z3.effect = "root"
		"teleporter":
			if to.length() > 130.0:
				var rm := foe.get_parent() as Room
				var at := hero.global_position + Vector2.from_angle(randf() * TAU) * 100.0
				if rm == null or not rm.solid_at(at):
					Fx.burst(foe.get_parent(), foe.global_position, _col(p), 12, 50.0)
					foe.global_position = at
					foe.cd = maxf(foe.cd, 0.6)   # never strikes the moment it lands
					Fx.ring(foe.get_parent(), at, 60.0, _col(p), 0.4)
		"shielding":
			shield = 1.2 if foe is Boss else 2.2
			Sfx.play("special_sword")
		"mortar":
			if to.length() > 170.0:
				for i in 2:
					_zone(hero.global_position + Vector2(randf_range(-70, 70), randf_range(-70, 70)) * i, 56.0, 1.1, K.mortar, p)
		"blighted":
			var z4 := _zone(hero.global_position, 82.0, 1.0, K.blighted, p)
			if z4 != null:
				z4.linger = 3.5
		"arcane":
			_wheel = 2.4
			_wheel_a = randf() * TAU
			_shot = 0.7   # the glow turns before the first bolts

## The foe was struck. False = the blow does nothing (shield).
func struck() -> bool:
	if shield > 0.0:
		return false
	if powers.has("electrified") and _spark <= 0.0 and randf() < 0.4:
		_spark = 0.8
		var a := randf() * TAU
		for i in 5:
			var d := Vector2.from_angle(a + TAU * i / 5.0)
			Projectile.spawn(foe.get_parent(), foe.global_position + d * foe.hit_radius, d * 230.0, K.spark, _col("electrified"), true)
	return true

func _on_death(_e: Enemy) -> void:
	if powers.has("molten"):
		AoeZone.spawn(foe.get_parent(), foe.global_position, 120.0, 1.3, K.burst, _col("molten"))

func _draw_tag() -> void:
	if not foe.titled:
		return
	var bar := -foe.hit_radius * (4.2 if foe.def.behavior == "charger" else 6.4)
	var top := minf(-(float(foe._sprite_info.get("top_h", 90.0)) - float(foe._sprite_info.get("feet", foe.hit_radius))), bar) - 10.0
	var f := UiTheme.get_theme().default_font
	for ln in [[foe.display_name, 17, Color(1.0, 0.85, 0.4) if foe.kind == "leader" else Color(0.6, 0.82, 1.0), -17.0], [AffixData.names(powers), 14, Color(1.0, 0.95, 0.85), 0.0]]:
		var w := f.get_string_size(ln[0] as String, HORIZONTAL_ALIGNMENT_LEFT, -1, ln[1] as int).x
		var at := Vector2(-w * 0.5, top + (ln[3] as float))
		_tag.draw_string_outline(f, at, ln[0] as String, HORIZONTAL_ALIGNMENT_LEFT, -1, ln[1] as int, 5, Color(0, 0, 0, 0.9))
		_tag.draw_string(f, at, ln[0] as String, HORIZONTAL_ALIGNMENT_LEFT, -1, ln[1] as int, ln[2] as Color)

func _draw() -> void:
	if foe == null:
		return
	var r := foe.hit_radius
	draw_set_transform(Vector2(0, r + 6.0), 0.0, Vector2(1.0, 0.34))
	for i in powers.size():   # one slow ring of light per power, so what it can do is visible from afar
		var c := _col(powers[i])
		var a := _t * (0.9 + 0.25 * i) * (1.0 if i % 2 == 0 else -1.0)
		draw_arc(Vector2.ZERO, r * 1.7 + i * 7.0, a, a + TAU * 0.72, 30, Color(c.r, c.g, c.b, 0.75), 3.0)
	draw_circle(Vector2.ZERO, r * 1.7, Color(_col(powers[0]).r, _col(powers[0]).g, _col(powers[0]).b, 0.14))
	if _pull >= 0.0:
		var k := _pull / 0.8
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var vc := _col("vortex")
		for i in 3:
			draw_arc(Vector2.ZERO, PULL_R * (1.0 - fmod(k + i / 3.0, 1.0)), 0.0, TAU, 48, Color(vc.r, vc.g, vc.b, 0.6), 3.0)
		draw_arc(Vector2.ZERO, PULL_R, 0.0, TAU, 48, Color(vc.r, vc.g, vc.b, 0.9), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _wheel > 0.0:
		var ac := _col("arcane")
		for i in 3:
			var d := Vector2.from_angle(_wheel_a + TAU * i / 3.0)
			draw_line(d * r, d * 420.0, Color(ac.r, ac.g, ac.b, 0.28), 6.0)
	if shield > 0.0:
		var sc := _col("shielding")
		draw_circle(Vector2(0, -r), r * 2.3, Color(sc.r, sc.g, sc.b, 0.22))
		draw_arc(Vector2(0, -r), r * 2.3, 0.0, TAU, 40, Color(1, 1, 1, 0.8), 2.5)
