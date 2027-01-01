class_name CreatureArt
extends RefCounted
## Code-drawn, animated creature art for enemies and bosses (no enemy art was supplied). Layered shapes with outlines,
## glow and per-state animation. Replace by sprites later by changing only Enemy._draw. All coords are in "unit space"
## (1 unit = hit_radius/16 px), facing right, flipped by the enemy's look direction.

## Enemy/boss sprites are baked at 4 px per design unit (tools/gen_enemies.py, PE_K=4); 0.25 maps them back to world size.
const ART_SCALE := 0.25
## On-screen fit box (w, h) in px for the floor-1 sprites cut from the supplied enemy boards (baked 2x, shared canvas per enemy).
const FIT := {"ash_thrall": Vector2(120, 70), "cinder_archer": Vector2(120, 70), "gate_hound": Vector2(120, 62), "chain_warden": Vector2(120, 70),
	"soul_wraith": Vector2(120, 70), "cursed_sentinel": Vector2(120, 70), "spawnling": Vector2(80, 44), "soul_leaper": Vector2(120, 62),
	"infernal_slime": Vector2(110, 48), "voidbeast": Vector2(120, 66),
	"forge_cultist": Vector2(120, 70), "ash_archer": Vector2(120, 70), "lava_hound": Vector2(120, 62), "forge_sentinel": Vector2(120, 70), "soulforge_mage": Vector2(120, 70),
	"thorn_crawler": Vector2(120, 70), "spore_shaman": Vector2(120, 70), "root_stalker": Vector2(120, 70), "bramble_brute": Vector2(120, 70),
	"astral_sentinel": Vector2(120, 70), "storm_wisp": Vector2(120, 70), "gilded_lancer": Vector2(120, 70), "seraph_knight": Vector2(120, 70),
	"void_acolyte": Vector2(120, 70), "throne_guard": Vector2(120, 70), "shade_stalker": Vector2(120, 70), "fallen_champion": Vector2(120, 70)}

const MOTIF: Dictionary = {
	"ash_thrall": "embers", "chain_warden": "chains", "drowned_acolyte": "tendrils", "root_stalker": "thorns", "bramble_brute": "thorns",
	"seraph_knight": "halo", "throne_guard": "crest", "cinder_archer": "embers", "reliquary_guard": "tendrils", "astral_sentinel": "halo",
	"void_acolyte": "void", "brine_spitter": "tendrils", "spore_shaman": "spores", "storm_wisp": "lightning", "fallen_champion": "crest",
	"gate_hound": "flame", "tide_lurker": "fins", "thorn_crawler": "thorns", "gilded_lancer": "lance", "shade_stalker": "void",
}

static var _ci: CanvasItem
static var _u: float = 1.0
static var _L: float = 1.0

# --- primitives ------------------------------------------------------------------
static func _p(v: Vector2) -> Vector2:
	return Vector2(v.x * _L, v.y) * _u

static func _poly(pts: Array, col: Color, outline: Color = Color(0, 0, 0, 0.7)) -> void:
	var a := PackedVector2Array()
	for v in pts:
		a.append(_p(v as Vector2))
	_ci.draw_colored_polygon(a, col)
	if outline.a > 0.0:
		a.append(a[0])
		_ci.draw_polyline(a, outline, 1.6)

static func _ell(c: Vector2, rx: float, ry: float, col: Color, outline: Color = Color(0, 0, 0, 0.7)) -> void:
	var pts: Array = []
	for i in 18:
		var a := TAU * i / 18.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	_poly(pts, col, outline)

static func _ln(a: Vector2, b: Vector2, col: Color, w: float = 3.0) -> void:
	_ci.draw_line(_p(a), _p(b), col, w * _u)

static func _glow(c: Vector2, r: float, col: Color) -> void:
	_ci.draw_circle(_p(c), r * _u, Color(col.r, col.g, col.b, 0.18))
	_ci.draw_circle(_p(c), r * 0.55 * _u, Color(col.r, col.g, col.b, 0.35))
	_ci.draw_circle(_p(c), r * 0.22 * _u, Color(1, 1, 1, 0.9) if col.get_luminance() > 0.2 else col.lightened(0.6))

static func _tone(c: Color, flash: bool) -> Color:
	return Color.WHITE if flash else c

# --- entry -----------------------------------------------------------------------
static func draw(e: Enemy) -> void:
	_ci = e
	_L = e._look
	if e is Boss:
		_u = e.hit_radius / 40.0 * 1.5
		var bph := e._age * (6.0 if e.velocity.length() > 10.0 else 2.0)
		if _boss_rig(e as Boss):
			pass
		elif not _sprite(e, e.velocity.length() > 10.0, bph, e._flash > 0.0):
			_boss(e as Boss)
		elif e._stun > 0.0:
			_ci.draw_arc(Vector2.ZERO, e.hit_radius * 1.6, 0.0, TAU, 28, Color(1, 1, 1, 0.8), 3.0)
		return
	_u = e.hit_radius / 16.0 * 1.7
	var c: Color = e.def.get("color", Color.WHITE)
	var moving := e.velocity.length() > 10.0
	var ph := e._age * (11.0 if moving else 2.4)
	var pop := clampf(e._age / 0.3, 0.0, 1.0)
	_u *= pop
	var k := 0.0
	if e.state == "tele":
		k = 1.0 - clampf(e.state_t / maxf(e.def.get("tele", 0.7) as float, 0.01), 0.0, 1.0)
	var flash := e._flash > 0.0
	var motif: String = MOTIF.get(e.def_id, "")
	var shadow := _p(Vector2(0, 17))
	_ci.draw_set_transform(shadow, 0.0, Vector2(1.0, 0.3))
	_ci.draw_circle(Vector2.ZERO, 15.0 * _u, Color(0, 0, 0, 0.45))
	_ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _sprite(e, moving, ph, flash):
		return
	match e.def.behavior as String:
		"melee", "burst", "leap", "quake", "blink":
			_humanoid(e, c, motif, ph, k, flash)
		"ranged":
			_caster(e, c, motif, ph, k, flash, false)
		"lobber", "beam", "call", "mend":
			_caster(e, c, motif, ph, k, flash, true)
		"charger":
			_beast(e, c, motif, ph, k, flash)
	if e.elite:   # gold crown spikes + trim
		for i in 5:
			var x := -8.0 + i * 4.0
			_poly([Vector2(x - 1.5, -22), Vector2(x, -28 - (4 if i % 2 == 0 else 0)), Vector2(x + 1.5, -22)], Color(1.0, 0.8, 0.25))

static func _eyes(at: Vector2, col: Color) -> void:
	_glow(at, 4.0, col)

static func _motif_back(m: String, t: float, c: Color) -> void:
	match m:
		"tendrils":
			for i in 3:
				var pts := PackedVector2Array()
				for j in 6:
					var f := float(j) / 5.0
					pts.append(_p(Vector2(-6 - f * 12, -2 + i * 5 + sin(t * 3.0 + f * 4.0 + i) * 4.0 * f)))
				_ci.draw_polyline(pts, c.lightened(0.2), 2.5 * _u)
		"thorns":
			for i in 4:
				_poly([Vector2(-8 - i * 2, -8 + i * 4), Vector2(-17 - i * 2, -12 + i * 4), Vector2(-9 - i * 2, -3 + i * 4)], c.darkened(0.3))
		"void":
			for i in 4:
				_ci.draw_circle(_p(Vector2(-10 - i * 4, -4 + sin(t * 4.0 + i) * 5)), (4.0 - i * 0.7) * _u, Color(c.r, c.g, c.b, 0.35 - i * 0.07))
		"flame":
			for i in 4:
				_poly([Vector2(-6, -6 + i * 3), Vector2(-16 - sin(t * 9.0 + i) * 3, -9 + i * 3), Vector2(-7, -2 + i * 3)], Color(1.0, 0.45, 0.1, 0.8), Color(0, 0, 0, 0))

static func _humanoid(e: Enemy, c: Color, m: String, ph: float, k: float, flash: bool) -> void:
	var body := _tone(c, flash)
	var dark := _tone(c.darkened(0.55), flash)
	var t := e._age
	var step := sin(ph) * 5.0
	var bob := -absf(cos(ph)) * 1.5 if e.velocity.length() > 10.0 else sin(t * 2.4) * 0.8
	var lean := 3.0 if e.state == "charge" else 0.0
	_motif_back(m, t, c)
	_ln(Vector2(-3, 6 + bob), Vector2(-3 + step, 16), dark, 4.5)   # legs
	_ln(Vector2(4, 6 + bob), Vector2(4 - step, 16), dark, 4.5)
	_ln(Vector2(-7, -4 + bob), Vector2(-12, 3 + bob - step * 0.3), dark, 3.5)   # rear arm
	var tors: Array = [Vector2(-8, -7 + bob), Vector2(8, -7 + bob), Vector2(6 + lean, 8 + bob), Vector2(-6, 8 + bob)]
	_poly(tors, body)
	_ln(Vector2(-7, 3 + bob), Vector2(7, 3 + bob), dark, 2.0)
	if m == "chains" or m == "crest":   # pauldrons
		_ell(Vector2(-8, -6 + bob), 4.5, 3.5, dark)
		_ell(Vector2(8, -6 + bob), 4.5, 3.5, dark)
	_ell(Vector2(1 + lean, -13 + bob), 6.0, 6.5, dark)   # head / hood
	if m == "halo":
		_ci.draw_arc(_p(Vector2(1, -23 + bob)), 6.0 * _u, 0.0, TAU, 20, Color(1.0, 0.9, 0.5, 0.9), 2.0 * _u)
	if m == "crest":
		_poly([Vector2(-2, -18 + bob), Vector2(2, -27 + bob + sin(t * 6.0)), Vector2(5, -18 + bob)], Color(0.9, 0.15, 0.2))
	if m == "embers":
		for i in 3:
			_ci.draw_circle(_p(Vector2(-4 + i * 4, -22 - fmod(t * 14.0 + i * 5.0, 10.0))), 1.4 * _u, Color(1.0, 0.55, 0.15, 0.9))
	_eyes(Vector2(5 + lean, -14 + bob), Color(1.0, 0.3 + 0.4 * k, 0.15))
	# weapon arm: raises during the telegraph, swings on strike
	var raise := -k * 16.0
	var hand := Vector2(13, -2 + bob + raise + sin(ph) * 2.0)
	_ln(Vector2(7, -4 + bob), hand, body.darkened(0.2), 3.5)
	var weapon_col := Color(0.8, 0.8, 0.85) if m != "thorns" else Color(0.35, 0.25, 0.15)
	_ln(hand, hand + Vector2(8, -10 + raise * 0.3), weapon_col, 3.0)
	_poly([hand + Vector2(6, -14 + raise * 0.3), hand + Vector2(11, -8), hand + Vector2(5, -6)], weapon_col.lightened(0.2))
	if m == "chains":
		for i in 4:
			_ci.draw_circle(_p(Vector2(10 + i * 3, 4 + sin(t * 5.0 + i) * 2.0)), 1.6 * _u, Color(0.7, 0.7, 0.75))
	if k > 0.0:
		_glow(hand + Vector2(7, -9), 8.0 * k + 3.0, Color(1.0, 0.3, 0.2))

static func _caster(e: Enemy, c: Color, m: String, ph: float, k: float, flash: bool, lob: bool) -> void:
	var body := _tone(c.darkened(0.15), flash)
	var dark := _tone(c.darkened(0.6), flash)
	var t := e._age
	var bob := sin(t * 3.0) * 2.5 - 2.0
	if lob:   # bulbous belly
		_ell(Vector2(0, 2 + bob), 11.0 + 1.0 * sin(t * 4.0), 11.0, body)
	var hem: Array = [Vector2(-2, -8 + bob), Vector2(8, -8 + bob)]
	for i in 7:
		var f := float(i) / 6.0
		hem.append(Vector2(10 - f * 20.0, 12 + bob + sin(t * 5.0 + f * 6.0) * 2.0))
	_poly(hem, body)
	_ln(Vector2(-6, 2 + bob), Vector2(6, 2 + bob), dark, 1.6)
	_ell(Vector2(1, -11 + bob), 6.5, 7.0, dark)   # hood
	_ell(Vector2(3, -11 + bob), 3.5, 4.0, Color(0.02, 0.02, 0.03))
	_eyes(Vector2(4, -11 + bob), Color(c.r + 0.3, c.g + 0.3, c.b + 0.3).clamp())
	match m:
		"halo":
			_ci.draw_arc(_p(Vector2(1, -22 + bob)), 7.0 * _u, 0.0, TAU, 20, Color(1.0, 0.9, 0.5, 0.9), 2.0 * _u)
		"lightning":
			for i in 3:
				var a := t * 5.0 + i * TAU / 3.0
				_ln(Vector2(cos(a) * 11.0, sin(a) * 9.0 + bob), Vector2(cos(a + 0.5) * 15.0, sin(a + 0.5) * 12.0 + bob), Color(0.7, 0.85, 1.0), 2.0)
		"spores":
			for i in 4:
				_ci.draw_circle(_p(Vector2(-8 + i * 5, -16 - fmod(t * 9.0 + i * 3.0, 10.0))), 1.6 * _u, Color(0.8, 1.0, 0.4, 0.8))
		"embers":
			for i in 3:
				_ci.draw_circle(_p(Vector2(-4 + i * 4, -22 - fmod(t * 13.0 + i * 5.0, 9.0))), 1.4 * _u, Color(1.0, 0.55, 0.15, 0.9))
		"void":
			for i in 3:
				_ci.draw_circle(_p(Vector2(-10 - i * 4, 4 + sin(t * 4.0 + i) * 5 + bob)), (4.0 - i) * _u, Color(0.6, 0.2, 0.9, 0.4))
		"tendrils":
			_motif_back("tendrils", t, c)
		"crest":
			_poly([Vector2(-2, -17 + bob), Vector2(2, -27 + bob), Vector2(5, -17 + bob)], Color(1.0, 0.75, 0.2))
	# staff / orb
	var hand := Vector2(11, 0 + bob)
	if lob:
		var r := 5.0 + 9.0 * k
		_glow(Vector2(11, -12 + bob), r + 4.0, c.lightened(0.3))
	else:
		_ln(Vector2(9, 14 + bob), Vector2(12, -16 + bob), Color(0.35, 0.28, 0.2), 2.5)
		_glow(Vector2(12, -18 + bob), 5.0 + 8.0 * k, c.lightened(0.35))
	_ln(Vector2(5, -2 + bob), hand, dark, 3.0)

static func _beast(e: Enemy, c: Color, m: String, ph: float, k: float, flash: bool) -> void:
	var body := _tone(c, flash)
	var dark := _tone(c.darkened(0.55), flash)
	var t := e._age
	var crouch := 4.0 * k
	var stretch := 1.25 if e.state == "charge" else 1.0
	var moving := e.velocity.length() > 10.0
	var s := sin(ph) * 5.0 if moving else 0.0
	_motif_back(m, t, c)
	_ln(Vector2(-11, 3 + crouch), Vector2(-17, -2 + sin(t * 6.0) * 3.0), dark, 3.0)   # tail
	for lx in [-9.0, -3.0, 5.0, 11.0]:   # four legs, alternating phase
		var sgn := 1.0 if int(lx) % 2 == 0 else -1.0
		_ln(Vector2(lx, 5 + crouch), Vector2(lx + s * sgn, 16), dark, 3.5)
	_ell(Vector2(0, 0 + crouch), 14.0 * stretch, 8.0 - k * 1.5, body)
	if m == "thorns" or m == "fins":
		for i in 4:
			var x := -9.0 + i * 5.5
			_poly([Vector2(x - 2, -6 + crouch), Vector2(x, -13 + crouch), Vector2(x + 2, -6 + crouch)], dark.lightened(0.15))
	_ell(Vector2(14 * stretch, -2 + crouch), 7.0, 6.0, body)   # head
	_poly([Vector2(17 * stretch, -4 + crouch), Vector2(24 * stretch, -1 + crouch), Vector2(17 * stretch, 2 + crouch)], dark)   # snout
	if m == "lance":
		_poly([Vector2(20 * stretch, -4 + crouch), Vector2(36 * stretch, -5 + crouch), Vector2(20 * stretch, -2 + crouch)], Color(1.0, 0.85, 0.3))
	else:
		_poly([Vector2(12, -7 + crouch), Vector2(10, -15 + crouch), Vector2(16, -7 + crouch)], Color(0.9, 0.85, 0.7))   # horn
	_eyes(Vector2(15 * stretch, -4 + crouch), Color(1.0, 0.25 + 0.5 * k, 0.1))
	if e.state == "charge":
		for i in 3:
			_ln(Vector2(-14 - i * 6, -4 + i * 4), Vector2(-26 - i * 6, -4 + i * 4), Color(1, 1, 1, 0.3), 2.0)
	if k > 0.0:
		_glow(Vector2(15 * stretch, -4 + crouch), 6.0 + 8.0 * k, Color(1.0, 0.2, 0.15))

## Hero-derived sprite (art/enemies, baked by tools/bake_enemies.py). Returns false if the art is missing.
## A creature stands as tall as it weighs (its radius): vermin at his knee, men eye to eye with him, brutes half as tall again. Long beasts are measured by their length. Bosses are exempt.
const HERO_PX := 86.0
static func stature(radius: float, aspect: float) -> float:
	var h := HERO_PX * clampf(pow(radius / 15.0, 1.15), 0.62, 1.8)
	return minf(h, h * 1.8 / aspect)

static var _anim_meta: Dictionary = {}
static func _meta(id: String) -> Variant:
	var dir := "res://art/enemies/anim/%s/" % id
	if not _anim_meta.has(dir):
		var f := FileAccess.open(dir + "meta.json", FileAccess.READ)
		_anim_meta[dir] = JSON.parse_string(f.get_as_text()) if f != null else null
	return _anim_meta[dir]

## The painted animation of this enemy (tools/install_foes.py): {"tex", "meta"} for what it is doing, or {} without one.
static func _anim(e: Enemy, moving: bool) -> Dictionary:
	var dir := "res://art/enemies/anim/%s/" % e.def_id
	var m = _meta(e.def_id)
	if m == null:
		return {}
	var hit := int(m.hit)
	var last := int(m.attack) - 1
	var name := "idle_0"
	if e.state == "tele":
		name = "attack_%d" % mini(int(e.tele_k() * hit), hit - 1)
	elif e.state == "charge" or e._strike_t > 0.0:
		name = "attack_%d" % (hit if e.state == "charge" else clampi(hit + int((1.0 - e._strike_t / Enemy.STRIKE) * (last - hit + 1)), hit, last))
	elif moving:
		name = "walk_%d" % (int(e._age * 11.0 * int(m.walk) / 8.0) % int(m.walk))   # one cycle in 0.73 s, however many frames
	return {"tex": WeaponArt._load(dir + name + ".png"), "meta": m}

# --- real bodies (Puppets) -----------------------------------------------------------------------------------------
## How a body moves: idle, walk (and at what floor speed that clip steps, for a body as tall as a man), and its blows: the clip, when
## the wind-up starts, when it lands, when it is over. Ids not named here go by what they do.
const SWORD := ["Sword_Attack", 0.0, 0.42, 1.0]
const CUT := ["Sword_Regular_A", 0.0, 0.24, 0.43]
const CLEAVE := ["Sword_Regular_C", 0.0, 0.62, 1.15]
const CLAW := ["Zombie_Scratch", 0.0, 0.62, 1.2]
const THROW := ["OverhandThrow", 0.0, 0.42, 0.95]
const SLAM := ["Slam", 0.0, 0.6, 1.1]
const CALL := ["Call", 0.0, 0.6, 1.3]
const THRUST := ["Thrust", 0.0, 0.52, 1.0]
const OVER := ["HammerOver", 0.0, 0.42, 0.85]
const SWEEP := ["HammerSide", 0.0, 0.42, 0.85]
const SHOT := ["BowShot", 0.0, 0.25, 0.55]
const BOLT := ["Spell_Simple_Enter", 0.0, 0.5, 0.53]
const WAYS: Dictionary = {
	"melee": {"idle": "Sword_Idle", "walk": "Walk", "blow": SWORD},
	"charger": {"idle": "Sword_Idle", "walk": "Jog_Fwd", "blow": CLAW},
	"ranged": {"idle": "Idle", "walk": "Walk", "blow": BOLT},
	"lobber": {"idle": "Idle", "walk": "Walk", "blow": CALL},
	"boss": {"idle": "Idle", "walk": "Walk", "blow": CALL, "bash": SLAM},
	"burst": {"idle": "Zombie_Idle", "walk": "Zombie_Walk_Fwd", "blow": CALL},
	"leap": {"idle": "Zombie_Idle", "walk": "Jog_Fwd", "blow": CLAW},
	"flee": {"idle": "Zombie_Idle", "walk": "Sprint", "blow": CLAW},
	"beam": {"idle": "Idle", "walk": "Walk", "blow": BOLT},
	"quake": {"idle": "Zombie_Idle", "walk": "Walk", "blow": SLAM},
	"blink": {"idle": "Sword_Idle", "walk": "Walk", "blow": CUT},
	"call": {"idle": "Zombie_Idle", "walk": "Walk", "blow": CALL},
	"mend": {"idle": "Idle", "walk": "Walk", "blow": CALL},
	"drowned_mate": {"idle": "Zombie_Idle", "walk": "Zombie_Walk_Fwd", "blow": CLAW},
	"net_hag": {"idle": "Idle", "walk": "Idle", "blow": CALL},
	"peat_hulk": {"idle": "Zombie_Idle", "walk": "Walk", "blow": SLAM},
	"obsidian_guard": {"idle": "Idle", "walk": "Walk", "blow": CLEAVE},
	"cinder_shaman": {"idle": "Idle", "walk": "Walk", "blow": CALL},
	"trench_dead": {"idle": "Sword_Idle", "walk": "Walk", "blow": SWORD},
	"dead_bowman": {"idle": "BowIdle", "walk": "Walk", "blow": SHOT},
	"war_boar": {"idle": "Zombie_Idle", "walk": "Jog_Fwd", "blow": CLAW},
	"step_pilgrim": {"idle": "Idle", "walk": "Walk", "blow": OVER},
	"sky_monk": {"idle": "Idle", "walk": "Walk", "blow": THRUST},
	"brass_soldier": {"idle": "Idle", "walk": "Walk_Formal", "blow": SWORD},
	"boiler_brute": {"idle": "Idle", "walk": "Walk", "blow": THROW},
	"wrecker_king": {"idle": "Idle", "walk": "Walk", "blow": CALL, "bash": SWEEP},
	"last_ferryman": {"idle": "Idle", "walk": "Walk_Formal", "blow": CALL, "bash": SWEEP},
	"mountain_smith": {"idle": "Zombie_Idle", "walk": "Walk", "blow": CALL, "bash": SLAM},
	"last_general": {"idle": "Sword_Idle", "walk": "Walk_Formal", "blow": CALL, "bash": CLEAVE},
	"gravemaker": {"idle": "Zombie_Idle", "walk": "Walk", "blow": CALL, "bash": SLAM},
	"bell_keeper": {"idle": "Idle", "walk": "Walk", "blow": CALL, "bash": OVER},
	"step_colossus": {"idle": "Idle", "walk": "Walk", "blow": CALL, "bash": SLAM},
	"clockmaker": {"idle": "Idle", "walk": "Walk_Formal", "blow": CALL, "bash": THRUST},
	"iron_regent": {"idle": "Idle", "walk": "Walk", "blow": CALL, "bash": SLAM},
	"toll_warden": {"idle": "Zombie_Idle", "walk": "Walk", "blow": OVER},
	"spine_spitter": {"idle": "Zombie_Idle", "walk": "Walk", "blow": THROW},
	"stitched_ogre": {"idle": "Zombie_Idle", "walk": "Walk", "blow": SWEEP},
	"iron_scribe": {"idle": "Idle", "walk": "Walk_Formal", "blow": BOLT},
	"plague_doctor": {"idle": "Idle", "walk": "Walk", "blow": THROW},
	"ash_thrall": {"idle": "Sword_Idle", "walk": "Walk", "blow": SWORD},
	"cinder_archer": {"idle": "BowIdle", "walk": "Walk", "blow": SHOT},
	"ash_archer": {"idle": "BowIdle", "walk": "Walk", "blow": SHOT},
	"root_stalker": {"idle": "Zombie_Idle", "walk": "Zombie_Walk_Fwd", "blow": CLAW},
	"chain_warden": {"idle": "Zombie_Idle", "walk": "Walk", "blow": SLAM},
	"bramble_brute": {"idle": "Zombie_Idle", "walk": "Walk", "blow": SLAM},
	"forge_cultist": {"idle": "Sword_Idle", "walk": "Walk", "blow": CUT},
	"throne_guard": {"idle": "Sword_Idle", "walk": "Walk", "blow": THRUST},
	"seraph_knight": {"idle": "Sword_Idle", "walk": "Walk", "blow": CLEAVE},
	"gilded_lancer": {"idle": "Sword_Idle", "walk": "Jog_Fwd", "blow": THRUST},
	"fallen_champion": {"idle": "Sword_Idle", "walk": "Walk", "blow": CLEAVE},
	"headsman": {"idle": "Idle", "walk": "Walk", "blow": SWEEP, "bash": OVER},
	"gate_warden": {"idle": "Idle", "walk": "Walk", "blow": SWEEP, "bash": OVER},
	"soul_wraith": {"idle": "Idle", "walk": "Idle", "blow": CALL},
	"storm_wisp": {"idle": "Idle", "walk": "Idle", "blow": CALL},
	"astral_sentinel": {"idle": "Idle", "walk": "Walk", "blow": THROW},
	"forge_sentinel": {"idle": "Idle", "walk": "Walk", "blow": THROW},
	"spawnling": {"idle": "Zombie_Idle", "walk": "Jog_Fwd", "blow": CLAW},
	"voidbeast": {"idle": "Zombie_Idle", "walk": "Jog_Fwd", "blow": CLAW},
	"rime_colossus": {"idle": "Idle", "walk": "Walk_Formal", "blow": CLEAVE, "bash": SWORD},
	"forge_titan": {"idle": "Idle", "walk": "Walk", "blow": SLAM, "bash": CLEAVE},
	"god_king": {"idle": "Idle", "walk": "Walk_Formal", "blow": CALL, "bash": CLEAVE},
	"brass_magistrate": {"idle": "Idle", "walk": "Walk_Formal", "blow": CALL, "bash": CLEAVE},
	"pale_huntress": {"idle": "Idle", "walk": "Walk", "blow": THROW, "bash": CLAW},
	"abyss_priest": {"idle": "Idle", "walk": "Walk", "blow": CALL, "bash": CLEAVE},
	"eclipse_oracle": {"idle": "Idle", "walk": "Idle", "blow": CALL},
	"storm_archon": {"idle": "Idle", "walk": "Walk", "blow": CALL, "bash": CLEAVE},
	"heart_tree": {"idle": "Idle", "walk": "Walk", "blow": CALL, "bash": SLAM},
	"carrion_regent": {"idle": "Idle", "walk": "Walk", "blow": CALL, "bash": CLEAVE},
	"bell_tyrant": {"idle": "Idle", "walk": "Walk", "blow": CALL, "bash": SLAM},
	"hungering_maw": {"idle": "Zombie_Idle", "walk": "Zombie_Walk_Fwd", "blow": CALL, "bash": CLAW},
	"stitched_king": {"idle": "Sword_Idle", "walk": "Walk", "blow": CLEAVE, "bash": SWORD},
	"blind_archivist": {"idle": "Idle", "walk": "Walk_Formal", "blow": CALL},
	"wax_matriarch": {"idle": "Idle", "walk": "Walk_Formal", "blow": CALL, "bash": CLEAVE},
	"sun_king": {"idle": "Idle", "walk": "Walk_Formal", "blow": CALL, "bash": CLEAVE},
	"ossuary_giant": {"idle": "Idle", "walk": "Walk", "blow": SLAM, "bash": SWEEP},
	"sirocco": {"idle": "Idle", "walk": "Idle", "blow": CALL, "bash": CLEAVE},
	"red_cardinal": {"idle": "Idle", "walk": "Walk_Formal", "blow": CALL},
	"thorn_abbess": {"idle": "Idle", "walk": "Walk_Formal", "blow": CALL, "bash": SWEEP},
	"grand_organist": {"idle": "Idle", "walk": "Walk_Formal", "blow": CALL},
	"lantern_jaw": {"idle": "Zombie_Idle", "walk": "Walk", "blow": CALL, "bash": CLAW},
	"geode_queen": {"idle": "Idle", "walk": "Walk_Formal", "blow": CALL},
	"moth_empress": {"idle": "Idle", "walk": "Walk_Formal", "blow": CALL},
	"antlered_hunger": {"idle": "Zombie_Idle", "walk": "Zombie_Walk_Fwd", "blow": CALL, "bash": CLAW},
}
const BURNS: Dictionary = {"pyre_saint": ["head0", "robe0"], "forge_titan": ["DEF-hand.L", "DEF-hand.R"]}   ## bones that are on fire
const OWN: Dictionary = {"idle": "Idle", "walk": "Walk", "blow": ["Call", 0.0, 0.66, 1.1], "bash": ["Blow", 0.0, 0.55, 0.9]}   ## bodies with bones of their own
const STEP: Dictionary = {"Walk": 0.95, "Jog_Fwd": 2.9, "Sprint": 5.2, "Walk_Formal": 0.9, "Zombie_Walk_Fwd": 0.6}   ## heights of ground a second

## Draws e's 3D body, `h` px tall with its feet at `feet`. False when it has none.
static func _solid(e: Enemy, h: float, feet: float, off: Vector2, col: Color) -> bool:
	if not Puppets.has(e.def_id):
		return false
	var pp := Puppets.one(e)
	if not e is Boss and not pp._live.has(e.get_instance_id()) and not pp._free.is_empty() and not Stage.turn(): return true      # one body a picture: a pack that came into sight at once stopped the game
	var fine := 3 if e is Boss else (2 if e.hit_radius * e.size_k >= 20.0 and (e.elite or pp._free.size() > 60) else 1)       # the larger, the more finely it is painted, while there is room
	var b := pp.body(e, e.def_id, fine)
	while b.is_empty() and fine > 1:
		fine -= 1
		b = pp.body(e, e.def_id, fine)
	if b.is_empty():
		return false
	var boss := e as Boss
	var way: Dictionary = WAYS.get(e.def_id, WAYS["boss" if boss != null else e.def.behavior])
	if b.own:
		way = OWN
	var blow: Array = way.blow
	if boss == null and b.own and e.def.behavior in ["melee", "charger", "leap", "quake", "blink", "burst"]: blow = OWN.bash
	if boss != null and way.has("bash"):
		var what := str(boss._pending.get("t", "")) if e.state == "tele" else boss.last_t
		if BODY_MOVES.has(what) or what == "slam": blow = way.bash
	var now := e.clock()
	var past := now - (b.get("then", now) as float)      # since it was last drawn
	b["then"] = now
	var man: bool = not b.own
	var speed := e.velocity.length()
	var to := e.velocity
	var clip: String = way.idle
	var t := now + (e.get_instance_id() % 97) * 0.07      # no two breathe as one
	var over: Array = []
	var melt := 0.2
	# its legs: how far along a step it is never jumps, however its speed changes
	var gait: String = way.walk
	if man and gait == "Walk" and speed > h * 1.5: gait = "Jog_Fwd"
	if man and speed > h * 3.4: gait = "Sprint"
	b["stride"] = (b.get("stride", 0.0) as float) + past * minf(speed / (h * (STEP.get(gait, 1.0) as float)), 2.6)
	if e.state == "tele":            # drawn back slowly, all of it in the time the warning takes
		var k := e.tele_k()
		clip = blow[0]
		t = lerpf(blow[1], (blow[2] as float) * 0.72, 1.0 - (1.0 - k) * (1.0 - k))
		to = e.tele_dir
		melt = 0.13
	elif e._strike_t > 0.0:          # and let go at once
		var left := clampf((e._strike_t - Stage.late()) / (Boss.STRIKE_B if boss != null else Enemy.STRIKE), 0.0, 1.0)
		clip = blow[0]
		t = lerpf(blow[3], (blow[2] as float) * 0.72, left)
		to = e.tele_dir
		melt = 0.05
		if man and left < 0.62 and speed > 25.0 and e.state != "dash":      # its legs go on already, its arms finish
			over = [clip, t, smoothstep(0.0, 0.62, left)]
			clip = gait
			t = b.stride
			to = e.velocity
			melt = 0.16
	elif e.state in ["charge", "bounce"]:      # it runs at him, arms thrown out before it
		clip = gait
		t = b.stride
		to = e.tele_dir
		if man: over = [blow[0], blow[2], 0.85]
	elif e.state == "leap":
		clip = blow[0]
		t = lerpf(blow[2], (blow[1] as float) + (blow[2] as float) * 0.5, clampf(e.state_t / 0.5, 0.0, 1.0))
		to = e.tele_dir
	elif e.stun_t > 0.0 and e._flash <= 0.0:   # out on its feet: slumped and swaying, or stock still
		clip = "Zombie_Idle" if not b.own else way.idle
		t = e._age * 1.3 if not b.own else 0.0
		to = Vector2.ZERO
	elif boss != null and boss._stun > 0.0:      # its first life is spent: it reels
		clip = "Hit_Knockback" if man else "Hit_Chest"
		t = (1.0 - clampf(boss._stun, 0.0, 1.0)) * (0.8 if man else 0.34)
		to = Vector2.ZERO
	elif speed > 10.0:
		clip = gait
		t = b.stride
	if e.state.begins_with("t_"):
		var c := FoeTricks.clip(e, man)
		if not c.is_empty():
			clip = c[0]
			t = c[1]
			melt = 0.12
			if e.state != "t_roll" and is_instance_valid(e._player): to = e._player.global_position - e.global_position
	if to.length() < 5.0 and e.state != "tele":
		to = Vector2(_L, 0.35) if b.clip == "" else Vector2.ZERO
	var edge := Outline.meant() if Player.meant(e) else Outline.solid()
	if e.material != edge: e.material = edge
	b["over"] = over
	b["melt"] = melt
	b["turn"] = 9.0 if boss != null else 12.0
	b["go"] = e.velocity if e.state in ["move", "charge", "dash"] else Vector2.ZERO
	b["wind"] = clampf(e.velocity.length() / 300.0, 0.0, 1.0) if clip != blow[0] else 0.7
	pp.skin(b, e)
	Puppets.show_on(_ci, e, e.def_id, clip, t, to, h, Vector2(0, feet) + off, now, col, b.span, e._holds)
	if e.def_id == "grand_organist": pp.pipes(b, now, 1.0 if boss.state == "tele" or boss._strike_t > 0.0 or not e.get_tree().get_nodes_in_group("hazard").is_empty() else 0.0)
	if BURNS.has(e.def_id) and e._age - (b.get("lit", -1.0) as float) > 0.07:
		b["lit"] = e._age
		var sp := Fx.solid(e.get_parent())
		if sp != null:      # real fire, off the bones that burn
			for bone in BURNS[e.def_id]:
				var q := pp.spot(b, bone)
				sp.fire(e.global_position + Vector2(q.x, feet), -q.y + (46.0 if bone == "head0" else 8.0), 6, 26.0, Color(1.0, 0.45, 0.12), 0.55)
	e.body_c = Vector2(0, feet - h * 0.5)
	e.body_rx = maxf(h * 0.3, e.hit_radius)
	e.body_ry = maxf(h * 0.46, e.hit_radius)
	e._sprite_info = {"body": b, "scale": b.scale, "h": h, "w": h * 0.6, "feet": feet, "L": _L, "top_h": h}
	return true

static var _figs: Dictionary = {}      ## id -> how large its first painting is
## How large it was painted, for a body in 3D to stand as tall: out of the picture's head alone, or a fight would stop to read paintings nobody sees.
const HIT := Color(1.4, 1.28, 1.18)      ## how bright a foe flares up under a blow
static func _figure(id: String) -> Vector2:
	if not _figs.has(id):
		var m = _meta(id)
		_figs[id] = Vector2(m.fig[0], m.fig[1]) if m != null else Vector2.ZERO
		for d in ["real/", "detail/", ""]:
			var f := FileAccess.open("res://art/enemies/%s%s_0.png" % [d, id], FileAccess.READ) if _figs[id] == Vector2.ZERO else null
			if f == null: continue
			f.big_endian = true
			f.seek(16)      # a png's width and height
			_figs[id] = Vector2(f.get_32(), f.get_32())
	return _figs[id]

static func _sprite(e: Enemy, moving: bool, ph: float, flash: bool) -> bool:
	var solid := Puppets.has(e.def_id) and _figure(e.def_id) != Vector2.ZERO
	var an := {} if e is Boss or solid else _anim(e, moving)
	var k := 0
	if e.state == "tele" or e.state == "charge":
		k = 2
	elif e._flash > 0.0:
		k = 3
	elif moving and sin(ph) > 0.0:
		k = 1
	var tex: Texture2D = null if solid else an.tex if not an.is_empty() else WeaponArt.enemy(e.def_id, k)
	if tex == null and not solid:
		return false
	var fig := _figure(e.def_id) if solid else Vector2(tex.get_size()) if an.is_empty() else Vector2(an.meta.fig[0], an.meta.fig[1])   # the figure's own size: a swing's canvas is larger
	var h := fig.y * ART_SCALE * ((e.hit_radius * 6.0 / 250.0) if e is Boss else (e.hit_radius / 15.0 * 1.1)) * clampf(e._age / 0.3, 0.0, 1.0)
	if FIT.has(e.def_id) and not e is Boss:
		var fit: Vector2 = (FIT[e.def_id] as Vector2) * 1.25
		h = minf(fit.y, fit.x * fig.y / fig.x) * clampf(e._age / 0.3, 0.0, 1.0)
	if e is Boss:
		h = minf(h, 280.0 * clampf(e._age / 0.3, 0.0, 1.0))   # tall bosses (Heart-Tree) must not clip the top of the room
	else:
		h = minf(stature(e.hit_radius, fig.x / fig.y) * e.size_k * clampf(e._age / 0.3, 0.0, 1.0), 200.0) * e.grown
	var w := fig.x * h / fig.y
	var bob := -absf(sin(ph)) * 2.0 if moving else sin(e._age * 2.4) * 1.0
	var feet := e.hit_radius + (14.0 if e is Boss else 6.0) + bob
	var col := HIT if flash else Color.WHITE
	# --- pose: anticipation (crouch + lean away) -> strike (surge + stretch) -> recover (slump); walking leans and squashes
	var sx := 1.0
	var sy := 1.0
	var lean := 0.0
	var off := Vector2.ZERO
	var td: Vector2 = e.tele_dir
	var side := signf(td.x) if absf(td.x) > 0.1 else _L
	if e.state == "tele":
		var tk: float = e.tele_k()
		var ez := tk * tk
		sx = 1.0 + 0.07 * ez
		sy = 1.0 - 0.1 * ez
		lean = -0.16 * ez * side
		off = -td * 7.0 * ez + Vector2(0, 2.0 * ez)
		if tk > 0.8:   # tremble just before the hit
			off.x += sin(e._age * 90.0) * 1.5
	elif e.state == "charge":
		sx = 1.22
		sy = 0.88
		lean = 0.22 * side
		off = td * 5.0
	elif e.state == "recover":
		sy = 0.94
		lean = 0.04 * side
	elif e._strike_t > 0.0:
		var s := e._strike_t / Enemy.STRIKE
		sx = 1.0 + 0.16 * s
		sy = 1.0 - 0.09 * s
		lean = 0.2 * s * side
		off = td * 16.0 * s
	elif moving:
		lean = (0.06 + 0.02 * sin(ph)) * _L
		sy = 1.0 - 0.035 * (1.0 - absf(sin(ph)))
	else:
		sy = 1.0 + 0.014 * sin(e._age * 2.2)   # idle breathing
	if e._flash > 0.0 and e.state != "tele":
		sx *= 1.06
		sy *= 0.94
		off.x -= td.x * 3.0
	if e.state == "tele" and e.def.behavior == "burst": h *= 1.0 + 0.22 * e.tele_k() + 0.05 * sin(e._age * 40.0)     # it swells
	if _solid(e, h, feet - bob, Vector2(0, -e.hop), col):
		_elite_ring(e, feet)
		return true
	if solid:      # no room for his body: his painting after all
		an = _anim(e, moving) if not e is Boss else {}
		tex = an.tex if not an.is_empty() else WeaponArt.enemy(e.def_id, k)
		if tex == null: return false
	e.body_c = Vector2(0, feet - h * 0.5)
	e.body_rx = maxf(w * 0.42, e.hit_radius)
	e.body_ry = maxf(h * 0.46, e.hit_radius)
	var r := Rect2(-w * 0.5, -h, w, h)
	if not an.is_empty():   # the whole canvas, its anchor (the figure's bottom centre) on the feet; the frames carry the pose, so bend less
		var s := h / fig.y
		r = Rect2(Vector2(an.meta.anchor[0], an.meta.anchor[1]) * -s, Vector2(tex.get_size()) * s)
		sx = lerpf(1.0, sx, 0.4)
		sy = lerpf(1.0, sy, 0.4)
		lean *= 0.4
	e._sprite_info = {"tex": tex, "w": r.size.x, "h": r.size.y, "feet": feet + r.end.y, "L": _L, "top_h": h + r.end.y}
	_ci.draw_set_transform_matrix(Transform2D(Vector2(_L * sx, 0.0), Vector2(-lean, sy), Vector2(0, feet) + off))
	_ci.draw_texture_rect(tex, r, false, col)
	_ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_elite_ring(e, feet)
	return true

static func _elite_ring(e: Enemy, feet: float) -> void:
	if e.elite and (e.kit == null or not e.kit._bodied):   # gold ground ring marks elites (Auras lays it in 3D)
		_ci.draw_set_transform(Vector2(0, feet), 0.0, Vector2(1.0, 0.3))
		_ci.draw_arc(Vector2.ZERO, e.hit_radius * 1.5, 0.0, TAU, 28, Color(0.35, 0.6, 1.0, 0.9) if e.kind == "champion" else Color(1.0, 0.8, 0.25, 0.9), 3.0)
		_ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# --- posed boss frames (art/bosses/<id>/, e.g. tools/paint_gate_warden.py) ---------
static var _rig_meta: Dictionary = {}
const BOSS_FIG_H := 250.0   ## on-screen height of a posed boss, feet to helm

## The pose for what the boss is doing: winding up (by attack), striking, charging, staggered, walking or idle.
## Phase two and on uses the "broken" set. Returns [pose, frame].
const BODY_MOVES: Array[String] = ["long_swing", "antler_rake", "pincers", "tail_lash", "tail_storm", "the_pole", "the_ram", "the_great_hammer", "meat_hooks", "single_combat", "its_tread", "the_anchor", "scourge", "he_swings_the_rope", "the_block", "hammer_rain", "her_tongue", "blow", "charge", "pounce", "ricochet", "tongue", "hop_quake", "star_trail", "returning_axe", "guillotine", "snapping_necks", "thrown_key", "three_blows", "inhale",
	"toll", "crystal_strafe", "swallow", "four_cleavers", "falling_bells", "skull_bowling", "the_lash", "snapping_jaws"]
static func boss_pose(b: Boss, counts: Dictionary) -> Array:
	var t := str(b._pending.get("t", "")) if b.state == "tele" else b.last_t
	var k := b.tele_k()
	var at := func(pose: String, u: float) -> Array:   # frame of `pose` at progress u
		var c := maxi(int(counts.get(pose, 1)), 1)
		return [pose, clampi(int(u * c), 0, c - 1)]
	var body := BODY_MOVES.has(t)
	if b._stun > 0.0:
		return ["hurt", 0]
	if b.state == "tele":
		return at.call("slam_wind" if t == "slam" and counts.has("slam_wind") else ("bash_wind" if body or t == "slam" else "cast_wind"), k)
	if b.state in ["charge", "bounce", "leap"]:
		return at.call("bash", fmod(b._age * 5.0, 1.0) if b.state != "leap" else 0.4)
	if b._strike_t > 0.0 and t != "charge":
		return at.call("slam_hit" if t == "slam" and counts.has("slam_hit") else ("bash" if body or t == "slam" else "cast"), 1.0 - b._strike_t / Boss.STRIKE_B)
	var idle := maxi(int(counts.get("idle", 1)), 1)
	if b.velocity.length() > 10.0 and counts.has("walk"):
		return ["walk", int(b._age * (14.0 if b.state == "dash" else 8.0) * int(counts.walk) / 8.0) % int(counts.walk)]
	return ["idle", int(b._age * idle / 1.9) % idle]

const TOWERS := 1.24      ## how much taller than they were painted
static func _boss_rig(b: Boss) -> bool:
	var dir := "res://art/bosses/%s/" % b.def_id
	var real := "res://art/bosses_real/%s/" % b.def_id   # the painted boss (tools/install_foes.py) brings its own canvas and frame counts
	if not _rig_meta.has(dir):
		var f := FileAccess.open((real if FileAccess.file_exists(real + "frames.json") else dir) + "frames.json", FileAccess.READ)
		_rig_meta[dir] = JSON.parse_string(f.get_as_text()) if f != null else null
	var meta = _rig_meta[dir]
	if meta == null:
		return false
	var pz := boss_pose(b, meta.frames as Dictionary)
	var tex := WeaponArt._load(real + "%s_%s_%d.png" % ["broken" if b.phase >= 1 else "sealed", pz[0], pz[1]])
	if tex == null:
		tex = WeaponArt._load(real + "%s_%d.webp" % [pz[0], pz[1]])   # the later ones: one set of frames, the second phase is light
	if tex == null:
		tex = WeaponArt._load(dir + "%s_%s_%d.png" % ["broken" if b.phase >= 1 else "sealed", pz[0], pz[1]])
	if tex == null:
		tex = WeaponArt._load(real + "idle_0.webp")      # one painting: the body in 3D has the poses
	if tex == null:
		return false
	var anchor := Vector2((meta.anchor as Array)[0], (meta.anchor as Array)[1])
	var fig_h := minf(float(b.def.get("tall", meta.get("screen_h", BOSS_FIG_H))) * TOWERS, 335.0) * b.grown
	var s := fig_h / float(meta.get("fig_h", 770.0)) * clampf(b._age / 0.3, 0.0, 1.0)   # fig_h: the figure's height in its canvas (the Warden's ~770)
	var feet := b.hit_radius + 14.0
	var hue: Color = b.def.color
	# --- the body behind the frames: breath, weight thrown back before a blow and forward with it, squash where it lands
	var sx := 1.0 + 0.012 * sin(b._age * 2.6)
	var sy := 1.0 - 0.016 * sin(b._age * 2.6)
	var lean := 0.0
	var off := Vector2(0, -b.hop)
	var side := signf(b.tele_dir.x) if absf(b.tele_dir.x) > 0.1 else _L
	if meta.get("floats", false):
		off.y -= 12.0 + 7.0 * sin(b._age * 1.9)
		lean = 0.03 * sin(b._age * 1.3) + clampf(b.velocity.x / 900.0, -0.12, 0.12)
	if b.state == "tele":
		var ez := b.tele_k() * b.tele_k()
		sx += 0.05 * ez
		sy -= 0.07 * ez
		lean -= 0.09 * ez * side
		off -= b.tele_dir * 10.0 * ez
		if b.tele_k() > 0.75:
			off.x += sin(b._age * 95.0) * 2.0
	elif b.state in ["charge", "bounce", "dash"]:
		sx += 0.1
		sy -= 0.06
		lean += 0.13 * side
	elif b.state == "leap":
		sx -= 0.05
		sy += 0.08
	elif b._strike_t > 0.0:
		var u := b._strike_t / Boss.STRIKE_B
		sx += 0.09 * u
		sy -= 0.07 * u
		lean += 0.1 * u * side
		off += b.tele_dir * 20.0 * u
	_ci.draw_set_transform(Vector2(0, feet), 0.0, Vector2(1.0, 0.3))   # shadow
	_ci.draw_circle(Vector2.ZERO, b.hit_radius * 1.9 * (1.0 - clampf(b.hop / 500.0, 0.0, 0.5)), Color(0, 0, 0, 0.5))
	_ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if b.phase >= 1:   # its second life: it burns from within
		var gr := fig_h * 0.62 * (1.0 + 0.05 * sin(b._age * 5.0))
		_ci.draw_texture_rect(WeaponArt.glow(), Rect2(Vector2(-gr, feet - fig_h * 0.55 - gr) + off, Vector2(gr, gr) * 2.0), false, Color(hue.r, hue.g, hue.b, 0.34))
	var tint := HIT if b._flash > 0.0 else (Color(1.12, 0.98, 0.94) if b.phase >= 1 else Color.WHITE)
	if _solid(b, fig_h * clampf(b._age / 0.3, 0.0, 1.0), feet, Vector2(0, -b.hop) + (Vector2(0, -12.0 - 7.0 * sin(b._age * 1.9)) if meta.get("floats", false) else Vector2.ZERO), tint):
		var pp := Puppets.one(b)
		var it := pp.body(b, b.def_id, 3)
		for im in b.images:   # likenesses: pale, of the same body
			var r := pp.region(it)
			var k: float = it.scale
			_ci.draw_texture_rect_region(pp.sheet(it), Rect2(b.to_local(im[0] as Vector2) + Vector2(0, feet) - pp.feet(it) * k, r.size * k), r, Color(hue.r * 0.6 + 0.4, hue.g * 0.6 + 0.4, hue.b * 0.6 + 0.4, 0.6 * minf(im[1] as float, 1.0)))
		return true
	for im in b.images:   # likenesses: pale, a little out of step
		_ci.draw_set_transform(b.to_local(im[0] as Vector2) + Vector2(0, feet), 0.0, Vector2(s * -_L, s))
		_ci.draw_texture(tex, -anchor, Color(hue.r * 0.6 + 0.4, hue.g * 0.6 + 0.4, hue.b * 0.6 + 0.4, 0.5 * minf(im[1] as float, 1.0)))
	if b.state in ["charge", "bounce", "leap", "dash"]:   # what it leaves behind it as it goes
		var v := b.velocity if b.state != "leap" else ((b._leap[1] as Vector2) - (b._leap[0] as Vector2)) / maxf(b._leap[2] as float, 0.05)
		for i in [3, 2, 1]:
			_ci.draw_set_transform(Vector2(0, feet) + off - v * 0.035 * i, lean, Vector2(s * _L * sx, s * sy))
			_ci.draw_texture(tex, -anchor, Color(hue.r, hue.g, hue.b, 0.26 - 0.06 * i))
	var col := HIT if b._flash > 0.0 else (Color(1.12, 0.98, 0.94) if b.phase >= 1 else Color.WHITE)
	_ci.draw_set_transform(Vector2(0, feet) + off, lean, Vector2(s * _L * sx, s * sy))
	_ci.draw_texture(tex, -anchor, col)
	_ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if b.phase >= 1:
		for i in 9:
			var h2 := fposmod(b._age * (0.45 + 0.06 * i) + i * 0.37, 1.0)
			_ci.draw_circle(Vector2(sin(i * 2.4 + b._age) * fig_h * 0.26, feet - fig_h * h2) + off, 4.0 * (1.0 - h2) + 1.0, Color(hue.r, hue.g, hue.b, 0.9 * (1.0 - h2)))
	var h := fig_h
	b.body_c = Vector2(0, feet - h * 0.5)
	b.body_rx = maxf(h * 0.28, b.hit_radius)
	b.body_ry = maxf(h * 0.46, b.hit_radius)
	b._sprite_info = {"tex": tex, "w": tex.get_width() * s, "h": tex.get_height() * s, "feet": feet + (tex.get_height() - anchor.y) * s, "L": _L, "top_h": h + (tex.get_height() - anchor.y) * s}   # the death ghost redraws the whole canvas
	return true

# --- bosses (each a distinct silhouette) -------------------------------------------
static func _boss(b: Boss) -> void:
	var c: Color = b.def.color
	var t := b._age
	var flash := b._flash > 0.0
	var ph := b.phase
	var cast := b.state == "tele"
	var aura := 0.5 + 0.5 * sin(t * 3.0)
	var shadow := _p(Vector2(0, 40))
	_ci.draw_set_transform(shadow, 0.0, Vector2(1.0, 0.3))
	_ci.draw_circle(Vector2.ZERO, 44.0 * _u, Color(0, 0, 0, 0.5))
	_ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	match b.def_id:
		"gate_warden": _warden(b, c, t, flash, ph, cast)
		"forge_titan": _leviathan(b, c, t, flash, ph, cast)
		"heart_tree": _tree(b, c, t, flash, ph, cast)
		"storm_archon": _archon(b, c, t, flash, ph, cast)
		"god_king": _king(b, c, t, flash, ph, cast)
		_:
			_ell(Vector2.ZERO, 36.0, 36.0, _tone(c, flash))
	if b._stun > 0.0:
		_ci.draw_arc(Vector2.ZERO, b.hit_radius * (1.6 + 0.3 * aura), 0.0, TAU, 28, Color(1, 1, 1, 0.8), 3.0)

static func _warden(b: Boss, c: Color, t: float, f: bool, ph: int, cast: bool) -> void:
	var iron := _tone(Color(0.22, 0.2, 0.24), f)
	var plate := _tone(Color(0.35, 0.32, 0.36), f)
	var walk := sin(t * 5.0) * 4.0 if b.velocity.length() > 10.0 else 0.0
	_ln(Vector2(-14, 18), Vector2(-16 + walk, 40), iron, 12.0)   # legs
	_ln(Vector2(14, 18), Vector2(16 - walk, 40), iron, 12.0)
	_poly([Vector2(-30, -18), Vector2(30, -18), Vector2(22, 24), Vector2(-22, 24)], plate)   # torso
	_poly([Vector2(-12, -8), Vector2(12, -8), Vector2(9, 18), Vector2(-9, 18)], iron)
	for sx in [-1.0, 1.0]:   # pauldrons with spikes
		_ell(Vector2(sx * 32, -16), 13.0, 10.0, plate)
		_poly([Vector2(sx * 28, -24), Vector2(sx * 36, -42), Vector2(sx * 40, -20)], iron.lightened(0.2))
	for i in 6:   # hanging chains
		var x := -26.0 + i * 10.0
		for j in 4:
			_ci.draw_circle(_p(Vector2(x + sin(t * 3.0 + i + j) * 2.0, 22 + j * 5.0)), 2.2 * _u, Color(0.6, 0.6, 0.65))
	_ell(Vector2(0, -28), 14.0, 15.0, iron)   # helm
	_poly([Vector2(-12, -34), Vector2(-26, -52), Vector2(-8, -42)], Color(0.85, 0.8, 0.7))   # horns
	_poly([Vector2(12, -34), Vector2(26, -52), Vector2(8, -42)], Color(0.85, 0.8, 0.7))
	_ln(Vector2(-8, -28), Vector2(8, -28), Color(0.02, 0.02, 0.03), 5.0)
	_glow(Vector2(-5, -28), 6.0 + (4.0 if cast else 0.0), Color(1.0, 0.3, 0.1))
	_glow(Vector2(5, -28), 6.0 + (4.0 if cast else 0.0), Color(1.0, 0.3, 0.1))
	for i in (3 + ph * 3):   # glowing cracks, more in phase 2
		var x := -18.0 + i * (36.0 / (3 + ph * 3))
		_ln(Vector2(x, -10 + (i % 3) * 8), Vector2(x + 4, 2 + (i % 3) * 8), Color(1.0, 0.4, 0.1, 0.9), 2.0)
	_ln(Vector2(34, -4), Vector2(46, 14 - (10 if cast else 0)), iron, 9.0)   # arm + great blade
	_poly([Vector2(44, 12), Vector2(50, -34), Vector2(56, 12)], Color(0.75, 0.75, 0.8))

static func _leviathan(b: Boss, c: Color, t: float, f: bool, ph: int, cast: bool) -> void:
	var body := _tone(c, f)
	var dark := _tone(c.darkened(0.55), f)
	for i in range(9, -1, -1):   # serpentine body trailing behind the head
		var x := -8.0 - i * 9.0
		var y := sin(t * 2.5 + i * 0.7) * 9.0 + 6.0
		var r := 15.0 - i * 0.9
		_ell(Vector2(x, y), r, r * 0.85, body if i % 2 == 0 else body.darkened(0.12))
		_poly([Vector2(x - 4, y - r * 0.7), Vector2(x, y - r * 1.6), Vector2(x + 4, y - r * 0.7)], dark.lightened(0.2))   # dorsal spines
		if i % 3 == 0:
			_glow(Vector2(x, y + 2), 4.0, Color(0.5, 1.0, 0.9))
	var hy := sin(t * 2.5) * 5.0
	_ell(Vector2(10, hy), 24.0, 19.0, body)   # head
	_poly([Vector2(20, hy - 6), Vector2(46, hy - (2 + (12 if cast else 0))), Vector2(20, hy + 2)], dark)   # upper jaw
	_poly([Vector2(20, hy + 6), Vector2(44, hy + (8 + (10 if cast else 0))), Vector2(18, hy + 12)], dark)    # lower jaw
	for i in 4:
		_poly([Vector2(26 + i * 5, hy + 2), Vector2(28 + i * 5, hy + 8), Vector2(30 + i * 5, hy + 2)], Color(0.95, 0.95, 0.85))
	_poly([Vector2(-4, hy - 16), Vector2(6, hy - 40), Vector2(18, hy - 16)], dark.lightened(0.25))   # crest fin
	_eyes(Vector2(14, hy - 8), Color(1.0, 0.9, 0.3))
	for i in (2 + ph * 2):
		_ci.draw_circle(_p(Vector2(-18 + i * 10, -34 - fmod(t * 20.0 + i * 7.0, 14.0))), 2.0 * _u, Color(0.6, 1.0, 1.0, 0.7))

static func _tree(b: Boss, c: Color, t: float, f: bool, ph: int, cast: bool) -> void:
	var bark := _tone(Color(0.3, 0.2, 0.12), f)
	var leaf := _tone(c, f)
	for i in 7:   # roots
		var a := PI * (0.12 + 0.76 * i / 6.0)
		var pts := PackedVector2Array()
		for j in 6:
			var fr := float(j) / 5.0
			pts.append(_p(Vector2(cos(a) * (14 + fr * 36), 30 + sin(a) * fr * 14 + sin(t * 2.0 + i + fr * 3.0) * 3.0 * fr)))
		_ci.draw_polyline(pts, bark.darkened(0.2), (7.0 - i * 0.3) * _u)
	_poly([Vector2(-18, 34), Vector2(-12, -14), Vector2(12, -14), Vector2(18, 34), Vector2(0, 38)], bark)
	for i in 6:   # bark ridges
		_ln(Vector2(-12 + i * 5, -10), Vector2(-14 + i * 5.6, 30), bark.darkened(0.35), 1.5)
	for sx in [-1.0, 1.0]:   # grasping branches that sway; raise when casting
		for j in 3:
			var sway := sin(t * 1.8 + j + (0.0 if sx > 0 else 1.5)) * 6.0
			var raise := -12.0 if cast else 0.0
			var tip := Vector2(sx * (34 + j * 8), -24 - j * 12 + sway + raise)
			_ln(Vector2(sx * 8, -4 - j * 6), tip, bark, 6.0 - j)
			_ell(tip, 12.0, 10.0, leaf.darkened(0.2 * j))
	_ell(Vector2(0, -34), 26.0, 20.0, leaf)   # crown
	_ell(Vector2(-14, -40), 14.0, 11.0, leaf.lightened(0.12))
	var pulse := 0.5 + 0.5 * sin(t * (4.0 + ph * 3.0))
	_glow(Vector2(0, 6), 14.0 + 6.0 * pulse + (6.0 if cast else 0.0), Color(0.5, 1.0, 0.3))   # the heart
	_glow(Vector2(-7, -8), 4.0, Color(1.0, 0.9, 0.3))   # eyes in the bark
	_glow(Vector2(7, -8), 4.0, Color(1.0, 0.9, 0.3))
	for i in 5:
		_ci.draw_circle(_p(Vector2(-30 + i * 15, -50 - fmod(t * 10.0 + i * 4.0, 12.0))), 1.8 * _u, Color(0.8, 1.0, 0.4, 0.8))

static func _archon(b: Boss, c: Color, t: float, f: bool, ph: int, cast: bool) -> void:
	var robe := _tone(Color(0.85, 0.88, 1.0), f)
	var dark := _tone(Color(0.25, 0.3, 0.55), f)
	var bob := sin(t * 2.0) * 4.0
	for sx in [-1.0, 1.0]:   # wings of light
		for j in 4:
			var fl := sin(t * 3.0 + j) * 3.0
			_poly([Vector2(sx * 10, -10 + bob), Vector2(sx * (50 + j * 6), -40 + j * 16 + fl + bob), Vector2(sx * 14, 2 + j * 8 + bob)], Color(0.6, 0.75, 1.0, 0.55 - j * 0.08), Color(0.9, 0.95, 1.0, 0.4))
	_poly([Vector2(-12, -14 + bob), Vector2(12, -14 + bob), Vector2(26, 38 + bob), Vector2(-26, 38 + bob)], robe)   # robe
	for i in 5:
		_ln(Vector2(-16 + i * 8, -4 + bob), Vector2(-20 + i * 10, 36 + bob), dark, 1.6)
	_ell(Vector2(0, -24 + bob), 11.0, 12.0, dark)
	_ell(Vector2(2, -24 + bob), 6.0, 7.0, Color(0.9, 0.95, 1.0))
	_glow(Vector2(-3, -25 + bob), 4.0, Color(0.5, 0.8, 1.0))
	_glow(Vector2(6, -25 + bob), 4.0, Color(0.5, 0.8, 1.0))
	for i in 5:   # crown
		_poly([Vector2(-10 + i * 5, -34 + bob), Vector2(-8 + i * 5, -46 + bob - (4 if i == 2 else 0)), Vector2(-6 + i * 5, -34 + bob)], Color(1.0, 0.85, 0.35))
	var n := 3 + ph * 2   # orbiting lightning arcs
	for i in n:
		var a := t * (2.0 + ph) + i * TAU / n
		var p0 := Vector2(cos(a) * 46.0, sin(a) * 32.0 + bob)
		var p1 := Vector2(cos(a + 0.35) * 52.0, sin(a + 0.35) * 36.0 + bob)
		_ln(p0, p1, Color(0.8, 0.9, 1.0), 2.5)
		_glow(p0, 5.0, Color(0.5, 0.7, 1.0))
	if cast:
		_glow(Vector2(0, -4 + bob), 24.0, Color(0.6, 0.8, 1.0))

static func _king(b: Boss, c: Color, t: float, f: bool, ph: int, cast: bool) -> void:
	var plate := _tone(Color(0.1, 0.07, 0.12), f)
	var trim := _tone(Color(0.95, 0.75, 0.25), f)
	var cape := _tone(Color(0.6, 0.06, 0.12), f)
	var walk := sin(t * 4.0) * 3.0 if b.velocity.length() > 10.0 else 0.0
	var pts: Array = [Vector2(-20, -16), Vector2(20, -16)]   # flowing cape behind
	for i in 8:
		var fr := float(i) / 7.0
		pts.append(Vector2(34 - fr * 68.0, 44 + sin(t * 3.0 + fr * 5.0) * 4.0))
	_poly(pts, cape, Color(0, 0, 0, 0.5))
	_ln(Vector2(-12, 20), Vector2(-14 + walk, 42), plate, 12.0)
	_ln(Vector2(12, 20), Vector2(14 - walk, 42), plate, 12.0)
	_poly([Vector2(-26, -18), Vector2(26, -18), Vector2(18, 26), Vector2(-18, 26)], plate)
	_ln(Vector2(-18, -14), Vector2(18, -14), trim, 3.0)
	_ln(Vector2(-14, 20), Vector2(14, 20), trim, 3.0)
	_ln(Vector2(0, -14), Vector2(0, 20), trim, 2.0)
	for sx in [-1.0, 1.0]:
		_ell(Vector2(sx * 28, -16), 12.0, 10.0, plate)
		_ci.draw_arc(_p(Vector2(sx * 28, -16)), 12.0 * _u, 0.0, TAU, 16, trim, 2.0 * _u)
		_poly([Vector2(sx * 26, -24), Vector2(sx * 34, -40), Vector2(sx * 38, -20)], trim)
	_ell(Vector2(0, -28), 13.0, 14.0, plate)
	for i in 7:   # crown
		var x := -14.0 + i * 4.7
		_poly([Vector2(x - 2, -38), Vector2(x, -52 - (6 if i % 2 == 0 else 0) - ph * 2), Vector2(x + 2, -38)], trim)
	_ln(Vector2(-8, -27), Vector2(8, -27), Color(0, 0, 0), 4.0)
	_glow(Vector2(-4, -27), 5.0 + (3.0 if cast else 0.0), Color(1.0, 0.15, 0.2))
	_glow(Vector2(5, -27), 5.0 + (3.0 if cast else 0.0), Color(1.0, 0.15, 0.2))
	_ln(Vector2(30, -4), Vector2(44, 10 - (14 if cast else 0)), plate, 8.0)   # greatsword
	_poly([Vector2(42, 12), Vector2(48, -44), Vector2(54, 12)], Color(0.85, 0.85, 0.95))
	_ln(Vector2(40, 12), Vector2(56, 12), trim, 4.0)
	var halo_n := 6 + ph * 4   # fractured halo: more shards each phase
	for i in halo_n:
		var a := t * 0.8 + i * TAU / halo_n
		_poly([Vector2(cos(a) * 52.0, sin(a) * 38.0 - 30.0), Vector2(cos(a + 0.08) * 60.0, sin(a + 0.08) * 44.0 - 30.0), Vector2(cos(a + 0.16) * 52.0, sin(a + 0.16) * 38.0 - 30.0)], Color(1.0, 0.3 + 0.2 * ph, 0.2, 0.7), Color(0, 0, 0, 0))
