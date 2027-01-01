class_name BossMovesMore
extends RefCounted
## Two more signatures for each of the thirty-eight old bosses and all five of each of the twelve new ones (BossMoves.MOVES says whose each is). What they are made of,
## beside the plain Hazards: what is thrown and lands (lob), rings one stands inside or outside of (in_out), cracks that run after him (fissure), blades of force that
## fly out in an arc (crescent), chains that hold him to a place (leash), light one hides from behind a stone (behind), patches that creep (go).

static func lob(put: Callable, from: Vector2, at: Vector2, d: Dictionary) -> void:
	d["lob"] = from
	put.call(at, "circle", d)

## Round `at`, in this order: each pair [inner, outer] falls `step` seconds after the one before.
static func in_out(put: Callable, at: Vector2, rings: Array, warn: float, step: float, d: Dictionary) -> void:
	for i in rings.size():
		var q := d.duplicate()
		q.merge({"hole": rings[i][0], "r": rings[i][1], "warn": warn + step * i, "dur": 0.35})
		put.call(at, "circle", q)

## It runs along the ground from a, n patches long, and bends after him as it goes.
static func fissure(b: Boss, p: Node2D, put: Callable, a: Vector2, way: float, n: int, bend: float, d: Dictionary) -> void:
	var at := [a, way]
	for i in n:
		b.later(0.11 * i, func() -> void:
			var want := (p.global_position - (at[0] as Vector2)).angle()
			at[1] = (at[1] as float) + clampf(wrapf(want - (at[1] as float), -PI, PI), -bend, bend)
			at[0] = (at[0] as Vector2) + Vector2.from_angle(at[1]) * 62.0
			var q := d.duplicate()
			q.merge({"warn": 0.5, "dur": 0.45, "r": 42.0})
			put.call(at[0], "circle", q))

static func crescent(put: Callable, at: Vector2, way: float, half: float, warn: float, v: float, d: Dictionary) -> void:
	var q := d.duplicate()
	q.merge({"warn": warn, "dur": 800.0 / v, "v": v, "r0": 50.0, "gaps": [[way + PI, PI - half]]})
	if not q.has("thick"): q["thick"] = 30.0
	put.call(at, "ring", q)

static func cast(b: Boss, p: Node2D, id: String, amp: bool, put: Callable, spot: Callable) -> void:
	var a := b.arena
	var mid := a.get_center()
	var me := b.global_position
	var him := p.global_position
	var to := (him - me).normalized() if him != me else Vector2.RIGHT
	var ang := to.angle()
	var c: Color = b.def.color
	var one := 1.0 if randf() < 0.5 else -1.0
	var near := func(far: float) -> Vector2: return (him + Vector2.from_angle(randf() * TAU) * randf_range(0.2, 1.0) * far).clamp(a.position + Vector2(50, 50), a.end - Vector2(50, 50))
	## n stones between `from` and the far side, for one to hide behind.
	var stones := func(from: Vector2, n: int, far: float, r: float) -> Array:
		var out: Array = []
		var turn := randf() * TAU
		for i in n: out.append([(from + Vector2.from_angle(turn + TAU * i / n) * far * Vector2(1.0, 0.72)).clamp(a.position + Vector2(90, 90), a.end - Vector2(90, 90)), r])
		return out
	match id:
		# --- the Warden of the Sealed Gate
		"gates_drop":      # bars across the hall, and then something comes down the lane he has chosen
			for i in 4: put.call(Vector2(a.position.x + a.size.x * (i + 1) / 5.0, mid.y), "box", {"skin": "iron", "warn": 0.9 + 0.12 * i, "dur": 3.0, "size": Vector2(30.0, a.size.y), "dmg": 12.0, "tick": 0.6})
			for i in 3 if amp else 2:
				b.later(1.3 + 1.0 * i, func() -> void:
					var lane := clampi(int((p.global_position.x - a.position.x) / (a.size.x / 5.0)), 0, 4)
					var w := a.size.x / 5.0 - 40.0
					put.call(Vector2(a.position.x + a.size.x * (lane + 0.5) / 5.0 + w * 0.25 * (1.0 if i % 2 == 0 else -1.0), a.position.y), "beam", {"warn": 0.75, "dur": 0.3, "a0": PI * 0.5, "len": a.size.y, "w": w * 0.5, "dmg": 20.0}))
		"key_ring":      # he whirls them, and lets go
			put.call(me, "orbit", {"on": b, "warn": 0.6, "dur": 2.6, "n": 6, "rr": 18.0, "r0": 90.0, "r1": 270.0, "spin": 2.6 * one, "dmg": 13.0})
			b.later(3.1, func() -> void:
				var d := (p.global_position - b.global_position).angle()
				for i in 5 if amp else 3: put.call(b.global_position, "fling", {"skin": "key", "warn": 0.3, "dur": 1.3, "d": Vector2.from_angle(d + (i - (2.0 if amp else 1.0)) * 0.5), "len": 560.0, "curve": 30.0 * one, "r": 30.0, "dmg": 16.0}))
		# --- the Cinder Widow
		"on_her_thread":      # tied to her, while her brood drops about her
			put.call(me, "leash", {"on": b, "warn": 0.8, "dur": 4.2, "r": 290.0, "dmg": 9.0, "tick": 0.5})
			for i in 9 if amp else 6: b.later(0.7 + 0.45 * i, func() -> void: lob(put, b.global_position, p.global_position, {"warn": 0.85, "dur": 0.4, "r": 62.0, "dmg": 15.0}))
		"brood_rain":
			for i in 11 if amp else 7: lob(put, me, him if i == 0 else near.call(300.0), {"warn": 0.9 + 0.14 * i, "dur": 2.8, "r": 52.0, "dmg": 9.0, "tick": 0.6})
		# --- the Pyre Saint
		"wings_of_fire":      # left, right, and both
			for i in 5 if amp else 3: b.later(0.7 * i, func() -> void:
				var d := (p.global_position - b.global_position).angle()
				if i % 3 != 2: crescent(put, b.global_position, d + 0.45 * (1.0 if i % 3 == 0 else -1.0), 0.75, 0.55, 340.0, {"dmg": 15.0})
				else: for s in [-1.0, 1.0]: crescent(put, b.global_position, d + 1.0 * s, 0.72, 0.65, 340.0, {"dmg": 15.0}))
		"last_sermon":
			put.call(mid, "doom", {"warn": 2.5 if not amp else 2.1, "dur": 0.6, "box": a, "behind": [me, stones.call(me, 4, 230.0, 62.0)], "dmg": 34.0})
		# --- the Forge Titan
		"quench":      # the steam goes out from him in rings, then back in
			var r := [[0.0, 150.0], [150.0, 270.0], [270.0, 390.0], [390.0, 520.0]]
			in_out(put, me, r, 0.9, 0.55, {"dmg": 18.0})
			if amp:
				r.reverse()
				in_out(put, me, r, 3.2, 0.5, {"dmg": 18.0})
		"hammer_rain":
			for i in 7 if amp else 4: b.later(0.55 * i, func() -> void:
				var at := p.global_position
				lob(put, b.global_position, at, {"skin": "stone", "warn": 0.95, "dur": 0.35, "r": 78.0, "dmg": 20.0})
				b.later(0.97, func() -> void: for k in 4: put.call(at + Vector2.from_angle(PI * 0.5 * k + 0.78) * 118.0, "circle", {"warn": 0.25, "dur": 0.3, "r": 40.0, "dmg": 11.0})))
		# --- the Bellows Drake
		"furnace_sweep":
			put.call(me, "cone", {"from": b, "warn": 1.0, "dur": 2.6, "a0": ang - 1.5 * one, "spin": 1.15 * one, "arc": 0.75, "len": 520.0, "dmg": 15.0, "tick": 0.5})
			if amp: put.call(me, "cone", {"from": b, "warn": 1.0, "dur": 2.6, "a0": ang - 1.5 * one + PI, "spin": 1.15 * one, "arc": 0.75, "len": 520.0, "dmg": 15.0, "tick": 0.5})
		"coal_belly":      # it coughs up what it has eaten, and throws itself after
			for i in 8 if amp else 5: lob(put, me, near.call(260.0), {"skin": "stone", "warn": 0.8 + 0.1 * i, "dur": 3.4, "r": 56.0, "dmg": 9.0, "tick": 0.6})
			b.later(1.5, func() -> void:
				var at := p.global_position
				put.call(at, "circle", {"warn": 0.8, "dur": 0.4, "r": 130.0, "dmg": 24.0})
				b.leap(at, 0.8, 170.0, Callable()))
		# --- the Brass Magistrate
		"weights":      # eight plates; the pairs that go down leave the others up
			for i in 6 if amp else 4: for q in 4: if q != (i * 3 + int(one)) % 4 and q != (i * 3 + int(one) + 2 + i % 2) % 4:
				for row in 2: put.call(a.position + Vector2(a.size.x * (((q + row) % 4) + 0.5) / 4.0, a.size.y * (row + 0.5) / 2.0), "box", {"warn": 0.95 + 0.85 * i, "dur": 0.3, "size": Vector2(a.size.x / 4.0 - 16.0, a.size.y / 2.0 - 16.0), "dmg": 21.0})
		"verdict":      # within or without: he says which
			for i in 3 if amp else 2: b.later(1.25 * i, func() -> void:
				var at := p.global_position
				if randf() < 0.5: put.call(at, "circle", {"warn": 1.0, "dur": 0.35, "r": 175.0, "dmg": 22.0})
				else: put.call(at + Vector2.from_angle(randf() * TAU) * 130.0, "circle", {"warn": 1.0, "dur": 0.35, "hole": 105.0, "r": 430.0, "dmg": 22.0}))
		# --- the Heart-Tree
		"sap_tide":
			for i in 6 if amp else 4:
				var at: Vector2 = a.position + Vector2(a.size.x * (i + 0.5) / (6 if amp else 4), 40.0 if i % 2 == 0 else a.size.y - 40.0)
				put.call(at, "circle", {"skin": "thorn", "warn": 0.9, "dur": 6.0, "r": 66.0, "go": (him - at).normalized() * 74.0, "dmg": 9.0, "tick": 0.6, "col": Color(0.6, 0.8, 0.25)})
		"branches_fall":      # three of them across where he stands
			for k in 3 if amp else 2: b.later(1.1 * k, func() -> void:
				var at := p.global_position
				var turn := randf() * TAU
				for i in 3: put.call(at - Vector2.from_angle(turn + PI * i / 3.0) * 430.0, "beam", {"skin": "thorn", "warn": 0.95, "dur": 0.35, "a0": turn + PI * i / 3.0, "len": 860.0, "w": 66.0, "dmg": 18.0, "col": Color(0.55, 0.95, 0.3)}))
		# --- the Antlered Hunger
		"antler_rake":      # low and wide, three times, and a step with each
			for i in 5 if amp else 3: b.later(0.62 * i, func() -> void:
				var d := (p.global_position - b.global_position)
				put.call(b.global_position, "cone", {"from": b, "warn": 0.55, "dur": 0.28, "a0": d.angle(), "arc": 1.5, "len": 250.0, "dmg": 18.0})
				b.later(0.56, func() -> void: if b.state == "move": b.leap(b.global_position + d.limit_length(150.0), 0.2, 10.0, Callable())))
		"the_herd":      # what it has eaten still runs
			for k in 3 if amp else 2:
				var s := one * (1.0 if k % 2 == 0 else -1.0)
				for i in 6: put.call(Vector2(a.position.x + 20.0 if s > 0.0 else a.end.x - 20.0, a.position.y + a.size.y * (i + 0.25 + 0.5 * (k % 2)) / 6.0), "ball", {"skin": "wind", "warn": 0.8 + 1.1 * k + 0.13 * absf(i - 2.5), "dur": 3.6, "v": Vector2(s * 400.0, 0), "r": 24.0, "dmg": 15.0, "col": Color(0.9, 0.85, 0.7)})
		# --- the Rot Matron
		"she_retches":
			put.call(me, "cone", {"warn": 0.85, "dur": 0.5, "a0": ang, "arc": 0.95, "len": 430.0, "dmg": 18.0})
			for i in 8 if amp else 5: lob(put, me, me + Vector2.from_angle(ang + randf_range(-0.5, 0.5)) * randf_range(150.0, 420.0), {"warn": 1.0 + 0.08 * i, "dur": 4.0, "r": 50.0, "dmg": 9.0, "tick": 0.6, "col": Color(0.6, 0.9, 0.2)})
		"ring_of_rot":      # it grows inward, and she sits in the middle
			put.call(mid, "circle", {"skin": "thorn", "warn": 1.2, "dur": 4.2, "hole": 300.0, "r": 1000.0, "dmg": 9.0, "tick": 0.5, "col": Color(0.6, 0.9, 0.2)})
			for i in 5 if amp else 3: b.later(1.3 + 0.85 * i, func() -> void: put.call(p.global_position, "circle", {"warn": 0.75, "dur": 0.35, "r": 78.0, "dmg": 17.0, "col": Color(0.6, 0.9, 0.2)}))
		# --- the Storm Archon
		"forked_lightning":      # it runs to him in corners
			for k in 4 if amp else 3: b.later(0.5 * k, func() -> void:
				var at := b.global_position
				var goal := p.global_position
				for i in 5:
					var next := at.lerp(goal + (goal - b.global_position).normalized() * 120.0, (i + 1) / 5.0) + ((goal - at).orthogonal().normalized() * randf_range(-70.0, 70.0) if i < 4 else Vector2.ZERO)
					put.call(mid, "line", {"skin": "storm", "warn": 0.65 + 0.06 * i, "dur": 0.3, "a": at, "b": next, "w": 36.0, "dmg": 17.0})
					at = next)
		"eye_of_the_storm":      # calm only in the middle of it, and the middle wanders
			var eye := him.lerp(mid, 0.3)
			put.call(eye, "circle", {"skin": "storm", "warn": 1.3, "dur": 4.6 if amp else 3.6, "hole": 150.0, "r": 1000.0, "go": (mid - eye).normalized().rotated(0.6 * one) * (78.0 if amp else 58.0), "dmg": 9.0, "tick": 0.5})
		# --- the Eclipse Oracle
		"waning_moons":
			for i in 6 if amp else 4: b.later(0.42 * i, func() -> void:
				var from := p.global_position + Vector2.from_angle(ang + PI * 0.5 * i) * 330.0
				crescent(put, from.clamp(a.position, a.end), (p.global_position - from).angle(), 0.55, 0.7, 300.0, {"dmg": 14.0, "col": Color(0.85, 0.88, 1.0)}))
		"black_sun":
			put.call(mid, "doom", {"skin": "stone", "warn": 2.6 if not amp else 2.1, "dur": 0.6, "box": a, "behind": [mid, stones.call(mid, 3, 250.0, 64.0)], "dmg": 36.0, "col": Color(1.0, 0.8, 0.35)})
		# --- the Comet Serpent
		"the_loop":      # it closes round him: in, out, in
			for k in 2 if amp else 1: b.later(1.9 * k, func() -> void: in_out(put, p.global_position, [[95.0, 260.0], [0.0, 105.0], [105.0, 290.0]], 0.95, 0.6, {"dmg": 17.0}))
		"tail_lash":
			for i in 4 if amp else 2:
				for s in [0.0, PI]: put.call(me, "cone", {"from": b, "warn": 0.85 + 0.75 * i, "dur": 0.3, "a0": ang + s + PI * 0.5 * i, "arc": PI * 0.52, "len": 390.0, "dmg": 21.0})
		# --- the God-King
		"his_swords_fall":      # rank on rank, and a gap in each
			for row in 5 if amp else 4:
				var hole := randi() % 8
				for i in 9: if i != hole and i != hole + 1: lob(put, Vector2(a.position.x + a.size.x * (i + 0.5) / 9.0, a.position.y - 300.0), Vector2(a.position.x + a.size.x * (i + 0.5) / 9.0, a.position.y + a.size.y * (row + 0.5) / (5 if amp else 4)), {"skin": "iron", "warn": 0.95 + 0.5 * row, "dur": 0.35, "r": 64.0, "dmg": 18.0})
		"iron_court":      # the walls of his court close on a corridor that is never the same
			for i in 4 if amp else 3:
				var x := randf_range(0.2, 0.8) * a.size.x
				var w := 75.0
				for s in 2:
					var size := Vector2((x - w) if s == 0 else a.size.x - x - w, a.size.y)
					put.call(Vector2(a.position.x + (size.x * 0.5 if s == 0 else a.size.x - size.x * 0.5), mid.y), "box", {"warn": 1.25 + 1.15 * i, "dur": 0.3, "size": size, "dmg": 24.0})
		# --- the Mirror Queen
		"broken_glass":      # the floor cracks from under him, and the cracks stay sharp
			for k in 2 if amp else 1: b.later(1.3 * k, func() -> void:
				var at := p.global_position
				put.call(at, "circle", {"warn": 0.8, "dur": 0.35, "r": 70.0, "dmg": 18.0})
				var turn := randf() * TAU
				for i in 7: put.call(at, "beam", {"warn": 0.9, "dur": 2.6, "a0": turn + TAU * i / 7.0 + randf_range(-0.16, 0.16), "len": randf_range(260.0, 520.0), "w": 16.0, "skip": 30.0, "dmg": 11.0, "tick": 0.6, "col": Color(0.9, 0.8, 1.0)}))
		"false_queen":      # two of her, and both strike
			var other := (mid * 2.0 - me).clamp(a.position + Vector2(110, 110), a.end - Vector2(110, 110))
			b.image(other, 3.4)
			for i in 4 if amp else 3: b.later(0.75 * i, func() -> void: for from: Vector2 in [b.global_position, other]: put.call(from, "cone", {"warn": 0.75, "dur": 0.3, "a0": (p.global_position - from).angle(), "arc": 0.6, "len": 620.0, "dmg": 17.0, "col": Color(0.9, 0.8, 1.0)}))
		# --- the Headsman of Saints
		"the_block":      # first the irons, then the axe along the line he lies on
			for k in 2 if amp else 1: b.later(1.9 * k, func() -> void:
				var at := p.global_position
				put.call(at, "circle", {"skin": "chain", "warn": 0.85, "dur": 0.3, "r": 62.0, "dmg": 6.0, "effect": "root"})
				var way := randf() * PI
				put.call(at - Vector2.from_angle(way) * 800.0, "beam", {"warn": 1.5, "dur": 0.3, "a0": way, "len": 1600.0, "w": 110.0, "dmg": 27.0, "col": Color(0.95, 0.95, 1.0)}))
		"long_swing":      # one half of the world, then the other
			for i in 4 if amp else 2: put.call(me, "cone", {"from": b, "warn": 0.95 + 0.8 * i, "dur": 0.3, "a0": ang + PI * 0.5 * one * (1.0 if i % 2 == 0 else -1.0), "arc": PI, "len": 400.0, "dmg": 24.0})
		# --- the Abyss Priest
		"undertow":      # it draws him out, and the waves come in
			put.call(Vector2(mid.x + a.size.x * 0.42 * one, mid.y), "well", {"warn": 0.7, "dur": 4.4, "pull": 105.0, "reach": 1400.0, "r": 60.0, "dmg": 18.0, "tick": 0.6, "col": Color(0.2, 0.65, 0.75)})
			for i in 4 if amp else 3: b.later(0.5 + 1.0 * i, func() -> void:
				var from := Vector2(mid.x + a.size.x * 0.42 * one, mid.y)
				crescent(put, from, (p.global_position - from).angle() + randf_range(-0.5, 0.5), 0.8, 0.55, 300.0, {"dmg": 14.0, "col": Color(0.4, 0.9, 0.9)}))
		"drowned_hands":      # they come up where he has been, and hold
			for i in 15 if amp else 10: b.later(0.3 * i, func() -> void: put.call(p.global_position, "circle", {"warn": 0.7, "dur": 0.5, "r": 46.0, "dmg": 9.0, "effect": "root" if i % 4 == 3 else "chill", "col": Color(0.3, 0.75, 0.7)}))
		# --- the Tidebound Hydra
		"geysers":
			for i in 5 if amp else 4: for k in 6:
				put.call(me + Vector2.from_angle(TAU * (k + 0.5 * (i % 2)) / 6.0) * (110.0 + 105.0 * i), "circle", {"warn": 0.8 + 0.3 * i, "dur": 0.4, "r": 58.0, "dmg": 17.0, "col": Color(0.3, 0.95, 0.75)})
		"three_tides":      # one from each neck
			for i in 6 if amp else 3: crescent(put, me, ang + ((i % 3) - 1) * 0.85, 0.34, 0.65 + 0.45 * i, 320.0, {"dmg": 16.0, "col": Color(0.3, 0.95, 0.75), "thick": 36.0})
		# --- the Casket Saint
		"pallbearers":      # four coffins on their way to one grave
			for i in 8 if amp else 4: b.later(0.65 * (i / 4) * 2.0, func() -> void:
				var from: Vector2 = [Vector2(a.position.x, p.global_position.y), Vector2(a.end.x, p.global_position.y), Vector2(p.global_position.x, a.position.y), Vector2(p.global_position.x, a.end.y)][i % 4]
				put.call(from, "ball", {"skin": "stone", "warn": 0.8 + 0.22 * (i % 4), "dur": 4.0, "v": (p.global_position - from).normalized() * 330.0, "r": 34.0, "dmg": 18.0}))
		"bound_to_your_grave":
			put.call(him, "leash", {"warn": 0.9, "dur": 4.4, "r": 190.0, "dmg": 9.0, "tick": 0.5})
			for i in 7 if amp else 5: b.later(0.9 + 0.62 * i, func() -> void: put.call(him + Vector2.from_angle(ang + i * 2.4) * 95.0, "circle", {"skin": "bone", "warn": 0.7, "dur": 0.35, "r": 92.0, "dmg": 17.0}))
		# --- the Rime Colossus
		"ice_breaks":      # the floor goes, floe by floe
			var all := range(15)
			all.shuffle()
			for i in 9 if amp else 7: put.call(a.position + Vector2(a.size.x * ((all[i] % 5) + 0.5) / 5.0, a.size.y * ((all[i] / 5) + 0.5) / 3.0), "box", {"skin": "ice", "warn": 0.9 + 0.22 * i, "dur": 3.6, "size": Vector2(a.size.x / 5.0 - 14.0, a.size.y / 3.0 - 14.0), "dmg": 10.0, "tick": 0.6, "effect": "chill"})
		"hail":
			for i in 14 if amp else 9: lob(put, me + Vector2(0, -120), him if i % 4 == 0 else near.call(270.0), {"skin": "ice", "warn": 0.75 + 0.17 * i, "dur": 0.4, "r": randf_range(48.0, 74.0), "dmg": 15.0, "effect": "chill"})
		# --- the Pale Huntress
		"snares":      # she has been here before him
			for i in 11 if amp else 8: put.call(near.call(330.0) if i % 2 == 0 else spot.call(70.0), "circle", {"skin": "iron", "warn": 0.9, "dur": 6.0, "r": 27.0, "dmg": 11.0, "tick": 1.2, "effect": "root"})
			b.later(1.6, func() -> void: put.call(b.global_position, "beam", {"warn": 0.8, "dur": 0.22, "a0": (p.global_position - b.global_position).angle(), "len": 1300.0, "w": 30.0, "dmg": 20.0}))
		"split_arrow":      # it finds him, and from there six more
			for k in 3 if amp else 2: b.later(1.15 * k, func() -> void:
				var at := p.global_position
				put.call(mid, "line", {"warn": 0.7, "dur": 0.22, "a": b.global_position, "b": at, "w": 26.0, "dmg": 20.0})
				for i in 6: put.call(at, "beam", {"warn": 1.1, "dur": 0.25, "a0": TAU * i / 6.0 + ang, "len": 700.0, "w": 24.0, "skip": 20.0, "dmg": 15.0}))
		# --- the Frozen Choir
		"round_for_three":      # each voice comes in one bar later
			for i in 3:
				var at := mid + Vector2.from_angle(TAU * i / 3.0 + 0.5) * Vector2(330.0, 180.0)
				b.image(at, 3.6)
				in_out(put, at, [[0.0, 120.0], [120.0, 230.0]] + ([[230.0, 340.0]] if amp else []), 0.8 + 0.5 * i, 0.55, {"skin": "ice", "dmg": 16.0})
		"shatter_note":
			put.call(mid, "doom", {"skin": "ice", "warn": 2.5 if not amp else 2.0, "dur": 0.6, "box": a, "behind": [me, stones.call(me, 4, 210.0, 60.0)], "dmg": 32.0, "effect": "chill", "col": Color(0.65, 0.88, 1.0)})
		# --- the Carrion Regent
		"the_feast":      # it throws carrion, and the rot goes looking for more
			for i in 7 if amp else 5:
				var at: Vector2 = near.call(280.0) if i > 0 else him
				lob(put, me, at, {"skin": "bone" if i % 2 == 0 else "", "warn": 0.9 + 0.12 * i, "dur": 4.6, "r": 54.0, "go": Vector2.from_angle(randf() * TAU) * 46.0, "dmg": 9.0, "tick": 0.6})
		"wing_shadow":      # something passes over: above it or below it he is safe
			for i in 3 if amp else 2:
				var s := one * (1.0 if i % 2 == 0 else -1.0)
				var high := i % 2 == 0
				put.call(Vector2(a.position.x - 90.0 if s > 0.0 else a.end.x + 90.0, a.position.y + a.size.y * (0.31 if high else 0.69)), "box", {"warn": 0.9 + 1.25 * i, "dur": (a.size.x + 180.0) / 560.0, "size": Vector2(190.0, a.size.y * 0.62), "go": Vector2(560.0 * s, 0), "look": "shadow", "dmg": 21.0, "tick": 2.0, "col": Color(0.4, 0.42, 0.38)})
		# --- the Bell Tyrant
		"the_clapper":      # it swings on its rope through the whole hall
			for i in 4 if amp else 3: b.later(1.0 * i, func() -> void:
				put.call(Vector2(mid.x, a.position.y + 40.0), "fling", {"warn": 0.55, "dur": 1.5, "d": (p.global_position - Vector2(mid.x, a.position.y + 40.0)).normalized(), "len": 620.0, "curve": 64.0 * (1.0 if i % 2 == 0 else -1.0), "r": 58.0, "dmg": 21.0, "tick": 0.9}))
		"the_echo":      # out it went; now it comes back from the walls
			for i in 4 if amp else 3: put.call(me, "ring", {"warn": 0.9 + 0.85 * i, "dur": 2.5, "v": -245.0, "r0": 660.0, "thick": 30.0, "gaps": [[ang + 1.3 * i, 0.5], [ang + 1.3 * i + PI, 0.5]], "dmg": 15.0})
		# --- the Thousandfold Eye
		"iris":      # wide, narrow, wide
			for k in 3 if amp else 2: b.later(1.5 * k, func() -> void: in_out(put, p.global_position, [[80.0, 215.0], [0.0, 90.0]], 0.9, 0.55, {"dmg": 17.0}))
		"tears":
			for i in 9 if amp else 6:
				var at: Vector2 = near.call(300.0)
				lob(put, me, at, {"warn": 0.85 + 0.15 * i, "dur": 4.2, "r": 48.0, "go": (him - at).normalized() * 52.0, "dmg": 9.0, "tick": 0.6})
		# --- Gravewing
		"bone_dive":      # down on him, and the floor splinters away from where it lands
			for i in 4 if amp else 3: b.later(1.15 * i, func() -> void:
				var at := p.global_position
				put.call(at, "circle", {"skin": "bone", "warn": 0.75, "dur": 0.4, "r": 112.0, "dmg": 22.0})
				b.leap(at, 0.75, 260.0, func() -> void: for k in 3: crescent(put, b.global_position, TAU * k / 3.0 + randf(), 0.38, 0.25, 330.0, {"skin": "bone", "dmg": 13.0})))
		"tail_storm":      # once round, and its tail with it
			put.call(me, "cone", {"from": b, "warn": 0.9, "dur": 2.5, "a0": ang + PI * 0.75 * one, "spin": -2.5 * one, "arc": 0.85, "len": 330.0, "dmg": 19.0, "tick": 0.8})
			if amp: in_out(put, me, [[330.0, 520.0]], 3.1, 0.0, {"skin": "bone", "dmg": 18.0})
		# --- the Hungering Maw
		"gnashing":      # teeth from both sides, and they fit
			for k in 2 if amp else 1:
				var g := randf_range(-a.size.y * 0.3, a.size.y * 0.3)
				for s in [1.0, -1.0]: put.call(Vector2(a.position.x if s > 0.0 else a.end.x, mid.y), "wall", {"skin": "bone", "warn": 1.0 + 2.1 * k, "dur": a.size.x * 0.5 / 270.0, "v": Vector2(270.0 * s, 0), "len": a.size.y, "thick": 40.0, "gaps": [[g * s, 74.0]], "dmg": 20.0})
		"it_gives_back":      # not all of it dead
			for i in 8 if amp else 5: lob(put, me, near.call(310.0) if i % 3 != 0 else him, {"warn": 0.9 + 0.12 * i, "dur": 3.2, "r": 58.0, "dmg": 9.0, "tick": 0.6})
			b.later(1.3, func() -> void: if b.spawn_cb.is_valid(): for i in 3 if amp else 2: b.spawn_cb.call("spawnling", b.global_position + Vector2.from_angle(i * 2.1) * 130.0))
		# --- the Flayed King
		"meat_hooks":      # whoever is caught is brought to him
			for i in 5 if amp else 3: b.later(0.7 * i, func() -> void:
				var d := (p.global_position - b.global_position).angle() + (0.0 if i % 2 == 0 else randf_range(-0.3, 0.3))
				put.call(b.global_position, "beam", {"skin": "iron", "warn": 0.6, "dur": 0.2, "a0": d, "len": 680.0, "w": 34.0, "dmg": 13.0, "then": func() -> void:
					var h := p as Player
					if h != null: h.drag((b.global_position - h.global_position).limit_length(maxf(h.global_position.distance_to(b.global_position) - 130.0, 0.0)))}))
			b.later(2.6 if not amp else 4.0, func() -> void: put.call(b.global_position, "circle", {"warn": 0.7, "dur": 0.4, "r": 180.0, "dmg": 24.0}))
		"the_thread_tightens":
			put.call(me, "leash", {"on": b, "warn": 0.8, "dur": 4.0, "r": 260.0, "dmg": 9.0, "tick": 0.5})
			for i in 5 if amp else 3: b.later(0.9 + 0.95 * i, func() -> void: put.call(b.global_position, "cone", {"from": b, "warn": 0.7, "dur": 0.3, "a0": (p.global_position - b.global_position).angle(), "arc": 1.5, "len": 300.0, "dmg": 20.0}))
		# --- the Blind Archivist
		"shelves_topple":      # one brings down the next
			for k in 2 if amp else 1:
				for i in 7:
					var x := i if (one > 0.0) == (k == 0) else 6 - i
					put.call(Vector2(a.position.x + a.size.x * (x + 0.5) / 7.0, mid.y), "box", {"warn": 1.0 + 0.3 * i + 2.9 * k, "dur": 0.28, "size": Vector2(a.size.x / 7.0 - 8.0, a.size.y), "dmg": 20.0})
		"spilled_ink":      # it knows where he is, slowly
			for i in 6 if amp else 4:
				var at: Vector2 = spot.call(100.0)
				lob(put, me, at, {"warn": 0.9 + 0.1 * i, "dur": 6.5, "r": 60.0 + 8.0 * (i % 3), "go": (him - at).normalized() * 66.0, "dmg": 9.0, "tick": 0.6, "effect": "chill", "col": Color(0.3, 0.38, 0.75)})
		# --- the Wax Matriarch
		"the_fuse":      # it burns along the floor to where it was laid
			var at := me
			var way := ang + 0.7 * one
			var n := 20 if amp else 15
			for i in n:
				way += sin(i * 0.9) * 0.45
				at = (at + Vector2.from_angle(way) * 52.0)
				if not a.grow(-60.0).has_point(at): way = (mid - at).angle()
				at = at.clamp(a.position + Vector2(50, 50), a.end - Vector2(50, 50))
				put.call(at, "circle", {"warn": 0.6 + 0.12 * i, "dur": 0.35, "r": 34.0, "dmg": 12.0})
			put.call(at, "circle", {"warn": 0.8 + 0.12 * n, "dur": 0.45, "r": 230.0, "dmg": 27.0})
			put.call(at, "ring", {"warn": 0.9 + 0.12 * n, "dur": 1.8, "v": 260.0, "r0": 230.0, "gaps": [[randf() * TAU, 0.6], [randf() * TAU, 0.6]], "dmg": 12.0})
		"candelabrum":      # five arms, and it turns by one notch at a time
			for i in 6 if amp else 4: put.call(me, "beam", {"from": b, "warn": 0.9 + 0.62 * i, "dur": 0.34, "n": 5, "a0": ang + 0.26 * one * i, "len": 820.0, "w": 48.0, "skip": 40.0, "dmg": 16.0})
		# --- the Buried Sun-King
		"noon":
			put.call(mid, "doom", {"warn": 2.5 if not amp else 2.0, "dur": 0.7, "box": a, "behind": [Vector2(mid.x, a.position.y - 120.0), [[a.position + Vector2(a.size.x * randf_range(0.14, 0.26), 190.0), 50.0], [a.position + Vector2(a.size.x * randf_range(0.42, 0.58), 260.0), 50.0], [a.position + Vector2(a.size.x * randf_range(0.74, 0.86), 190.0), 50.0]]], "dmg": 34.0, "col": Color(1.0, 0.85, 0.45)})
		"burial_sand":      # it pours in from both ends
			for s in [1.0, -1.0]: put.call(Vector2(a.position.x - 40.0 if s > 0.0 else a.end.x + 40.0, mid.y), "box", {"warn": 1.0, "dur": 5.6, "size": Vector2(240.0, a.size.y), "look": "sand", "go": Vector2(s * (64.0 if amp else 52.0), 0), "dmg": 9.0, "tick": 0.5})
			for i in 6 if amp else 4: b.later(1.5 + 0.8 * i, func() -> void: lob(put, b.global_position, p.global_position, {"skin": "stone", "warn": 0.9, "dur": 0.35, "r": 66.0, "dmg": 16.0}))
		# --- the Ossuary Giant
		"bone_hail":
			for i in 12 if amp else 8: lob(put, me, him if i % 3 == 0 else near.call(280.0), {"skin": "bone", "warn": 0.8 + 0.16 * i, "dur": 0.45, "r": 62.0, "dmg": 16.0})
		"grave_march":      # under the floor, and it turns when he turns
			for i in 3 if amp else 2: fissure(b, p, put, me, ang + (i - (1.0 if amp else 0.5)) * 1.3, 20, 0.2, {"skin": "bone", "dmg": 15.0})
		# --- the Sirocco
		"scimitars":
			for i in 8 if amp else 5: crescent(put, me, ang + (i - (3.5 if amp else 2.0)) * 0.42 * one, 0.24, 0.55 + 0.17 * i, 470.0, {"dmg": 14.0, "thick": 24.0})
		"the_sand_swallows":
			for i in 4 if amp else 3:
				var at: Vector2 = spot.call(170.0) if i > 0 else him
				put.call(at, "well", {"warn": 0.9 + 0.2 * i, "dur": 3.0, "pull": 95.0, "reach": 300.0, "r": 42.0, "dmg": 12.0, "tick": 0.6})
				put.call(at, "circle", {"warn": 4.0 + 0.2 * i, "dur": 0.4, "r": 140.0, "dmg": 20.0})
		# --- the Red Cardinal
		"blood_tithe":      # he marks his due, and what is spilled follows
			for i in 4 if amp else 3: b.later(0.9 * i, func() -> void:
				put.call(p.global_position, "circle", {"mark": true, "chase": 420.0, "warn": 1.3, "lock": 0.5, "dur": 0.4, "r": 84.0, "dmg": 20.0})
				b.later(1.35, func() -> void: put.call(b.last_mark, "circle", {"warn": 0.3, "dur": 3.4, "r": 44.0, "go": (p.global_position - b.last_mark).limit_length(70.0), "dmg": 8.0, "tick": 0.6})))
			b.last_mark = him
		"confessional":      # a box within a box, and the doors are not in line
			var g := randf() * TAU
			put.call(him, "cage", {"skin": "iron", "warn": 0.8, "dur": 4.6, "r0": 130.0, "r1": 96.0, "gap": [g, 0.62], "turn": 0.7, "dmg": 14.0})
			put.call(him, "cage", {"skin": "iron", "warn": 0.8, "dur": 4.6, "r0": 290.0, "r1": 210.0, "gap": [g + PI, 0.4], "turn": -0.8 if not amp else -1.2, "dmg": 14.0})
			put.call(him, "circle", {"warn": 3.6 if not amp else 3.0, "dur": 0.4, "r": 150.0, "dmg": 24.0})
		# --- the Abbess of Thorns
		"thorn_maze":      # hedges, and the scourge comes through them
			for i in 7 if amp else 5:
				var at: Vector2 = spot.call(130.0)
				var d := Vector2.from_angle(PI * 0.5 * (i % 2)) * 170.0
				put.call(mid, "line", {"skin": "thorn", "warn": 0.9, "dur": 5.0, "a": at - d, "b": at + d, "w": 28.0, "dmg": 11.0, "tick": 0.7, "col": Color(0.55, 0.85, 0.3)})
			for i in 4 if amp else 3: b.later(1.3 + 1.0 * i, func() -> void: crescent(put, b.global_position, (p.global_position - b.global_position).angle(), 0.5, 0.55, 360.0, {"dmg": 15.0}))
		"scourge":      # left, right, left, and straight down
			for i in 8 if amp else 5: put.call(me, "beam", {"from": b, "warn": 0.6 + 0.26 * i, "dur": 0.2, "a0": ang + 0.28 * (1.0 if i % 2 == 0 else -1.0) * (1.0 - float(i) / (8 if amp else 5)) * 2.2, "len": 560.0, "w": 52.0, "dmg": 16.0})
		# --- the Grand Organist
		"the_pedals":      # the floor is the keyboard
			for i in 5 if amp else 3:
				var free := [randi() % 10, randi() % 10, randi() % 10]
				for k in 10: if not k in free: put.call(Vector2(a.position.x + a.size.x * (k + 0.5) / 10.0, mid.y), "box", {"warn": 0.95 + 0.95 * i, "dur": 0.26, "size": Vector2(a.size.x / 10.0 - 10.0, a.size.y), "dmg": 18.0})
		"swell":      # out from him, in from the walls; they cross
			for i in 3 if amp else 2:
				put.call(me, "ring", {"warn": 0.8 + 1.2 * i, "dur": 2.4, "v": 240.0, "r0": 50.0, "gaps": [[ang + i, 0.5], [ang + i + PI, 0.5]], "dmg": 13.0})
				put.call(me, "ring", {"warn": 0.8 + 1.2 * i, "dur": 2.4, "v": -240.0, "r0": 640.0, "gaps": [[ang + i + 0.5, 0.45], [ang + i + 0.5 + PI, 0.45]], "dmg": 13.0})
		# --- Old Lanternjaw
		"needle_teeth":      # they close where he stands
			for k in 2 if amp else 1: b.later(1.6 * k, func() -> void:
				put.call(p.global_position, "cage", {"skin": "bone", "warn": 0.85, "dur": 1.5, "r0": 210.0, "r1": 40.0, "gap": [randf() * TAU, 0.5], "turn": 0.5 * one, "dmg": 17.0})
				put.call(p.global_position, "circle", {"skin": "bone", "warn": 2.3, "dur": 0.4, "r": 96.0, "dmg": 20.0}))
		"bile":
			put.call(me, "cone", {"from": b, "warn": 0.95, "dur": 2.4, "a0": ang - 1.1 * one, "spin": 0.95 * one, "arc": 0.6, "len": 560.0, "dmg": 14.0, "tick": 0.5})
			for i in 6 if amp else 4: lob(put, me, near.call(320.0), {"warn": 1.3 + 0.3 * i, "dur": 3.0, "r": 50.0, "dmg": 9.0, "tick": 0.6})
		# --- the Geode Queen
		"behind_the_facets":
			put.call(mid, "doom", {"skin": "ice", "warn": 2.5 if not amp else 2.0, "dur": 0.6, "box": a, "behind": [me, stones.call(me, 5, 240.0, 52.0)], "dmg": 33.0})
		"shard_wheel":      # it turns about her, and then it does not
			put.call(me, "orbit", {"on": b, "warn": 0.7, "dur": 2.8, "n": 8, "rr": 17.0, "r0": 80.0, "r1": 210.0, "spin": 2.2 * one, "dmg": 13.0})
			b.later(3.5, func() -> void: for i in 12 if amp else 8: put.call(b.global_position, "beam", {"skin": "ice", "warn": 0.55, "dur": 0.28, "a0": TAU * i / (12 if amp else 8) + ang, "len": 760.0, "w": 30.0, "skip": 60.0, "dmg": 16.0}))
		# --- the Moth Empress
		"silk_rain":
			put.call(me, "leash", {"on": b, "warn": 0.9, "dur": 3.8, "r": 320.0, "dmg": 8.0, "tick": 0.5})
			for i in 10 if amp else 7: lob(put, me, near.call(230.0), {"warn": 0.9 + 0.28 * i, "dur": 2.6, "r": 50.0, "dmg": 8.0, "tick": 0.6, "effect": "chill"})
		"moonlit_dance":      # there is light for two steps, then for two more
			for k in 3 if amp else 2:
				var at: Vector2 = him if k == 0 else spot.call(170.0)
				put.call(at, "doom", {"warn": 1.35 + 1.45 * k, "dur": 0.45, "box": a, "safe": [[at, 105.0]], "dmg": 22.0})

		# ============ the six new places ================================================================================
		# --- the Wrecker King: lamps, anchors, guns
		"false_lights":      # three lamps, and one of them is a harbour
			var true_one: Vector2 = spot.call(170.0)
			for i in 2: put.call(spot.call(150.0), "circle", {"warn": 2.1 if not amp else 1.7, "dur": 0.5, "r": 110.0, "dmg": 20.0, "col": Color(1.0, 0.75, 0.3)})
			put.call(mid, "doom", {"warn": 2.3 if not amp else 1.9, "dur": 0.5, "box": a, "safe": [[true_one, 96.0]], "dmg": 30.0})
		"the_anchor":      # out, round, and home with whatever it has caught
			for i in 2 if amp else 1: put.call(me, "fling", {"warn": 0.6 + 0.5 * i, "dur": 2.0, "d": to.rotated(0.4 * i), "len": 600.0, "curve": 150.0 * one, "r": 56.0, "dmg": 21.0, "tick": 0.9, "then": func() -> void:
				var h := p as Player
				if h != null: h.drag((b.global_position - h.global_position).limit_length(210.0))})
		"broadside":      # the guns of a ship that is not there
			for k in 3 if amp else 2:
				var hole := randi() % 6
				for i in 7: if i != hole: lob(put, Vector2(a.position.x + a.size.x * (i + 0.5) / 7.0, a.end.y + 420.0), Vector2(a.position.x + a.size.x * (i + 0.5) / 7.0, clampf(him.y + randf_range(-60, 60) + 90.0 * (k - 0.5), a.position.y + 60.0, a.end.y - 60.0)), {"skin": "stone", "warn": 1.1 + 0.75 * k, "dur": 0.4, "r": 78.0, "dmg": 20.0})
		"breakers":      # from the sea, one after another
			for i in 4 if amp else 3:
				var g := randf_range(-a.size.x * 0.38, a.size.x * 0.38)
				put.call(Vector2(mid.x, a.end.y), "wall", {"warn": 0.9 + 1.0 * i, "dur": a.size.y / 250.0, "v": Vector2(0, -250.0), "len": a.size.x, "thick": 42.0, "gaps": [[-g, 88.0]], "dmg": 18.0, "col": Color(0.45, 0.75, 0.8)})
		"boarding_hooks":
			for i in 4 if amp else 3: b.later(0.6 * i, func() -> void:
				var from := Vector2(a.position.x if i % 2 == 0 else a.end.x, p.global_position.y)
				put.call(from, "beam", {"skin": "iron", "warn": 0.7, "dur": 0.22, "a0": 0.0 if i % 2 == 0 else PI, "len": a.size.x, "w": 40.0, "dmg": 16.0}))
			if amp: b.later(2.6, func() -> void: put.call(p.global_position, "circle", {"warn": 0.8, "dur": 0.4, "r": 130.0, "dmg": 22.0}))
		# --- Old Barnacle: claws and a house of his own
		"pincers":      # one from the left, one from the right, and then together
			for i in 6 if amp else 3:
				var s := one * (1.0 if i % 3 == 0 else -1.0)
				if i % 3 < 2: put.call(me, "cone", {"from": b, "warn": 0.7 + 0.6 * i, "dur": 0.3, "a0": ang + 0.62 * s, "arc": 1.2, "len": 330.0, "dmg": 19.0})
				else: put.call(me + to * 150.0, "circle", {"warn": 0.7 + 0.6 * i, "dur": 0.35, "r": 120.0, "dmg": 23.0})
		"he_shuts_the_door":      # into the hull, and rolling
			b.bounce(to, 560.0 if not amp else 660.0, 4 if not amp else 6, 21.0)
		"barnacle_shot":
			for i in 9 if amp else 6: lob(put, me, near.call(260.0) if i % 3 != 0 else him, {"skin": "stone", "warn": 0.8 + 0.18 * i, "dur": 3.0, "r": 50.0, "dmg": 10.0, "tick": 0.7})
		"foam":      # bubbles; they are in no hurry
			for i in 9 if amp else 6: put.call(me, "ball", {"warn": 0.5 + 0.22 * i, "dur": 6.0, "v": Vector2.from_angle(ang + (i - 3) * 0.55) * 125.0, "home": 0.7, "r": 26.0 + 4.0 * (i % 3), "bounce": 99, "dmg": 12.0, "col": Color(0.65, 0.85, 0.9)})
		"under_the_sand":      # he digs; the sand shows where
			b.vanish(2.6)
			fissure(b, p, put, me, ang, 18, 0.3, {"skin": "stone", "dmg": 13.0})
			b.later(2.3, func() -> void:
				var at := p.global_position
				put.call(at, "circle", {"warn": 0.75, "dur": 0.4, "r": 150.0, "dmg": 25.0})
				b.later(0.3, func() -> void:
					b.global_position = at.clamp(a.position + Vector2(80, 90), a.end - Vector2(80, 60))
					Stage.jumped(b)))
		# --- the Bog Mother
		"her_tongue":      # three licks, each where he was going
			for i in 5 if amp else 3: b.later(0.55 * i, func() -> void: put.call(b.global_position, "beam", {"warn": 0.55, "dur": 0.22, "a0": (p.global_position + (p as Player).velocity * 0.25 - b.global_position).angle(), "len": 700.0, "w": 46.0, "dmg": 16.0, "col": Color(0.95, 0.5, 0.5)}))
		"belly_flop":
			for i in 3 if amp else 2: b.later(1.5 * i, func() -> void:
				var at := p.global_position
				put.call(at, "circle", {"warn": 0.95, "dur": 0.4, "r": 145.0, "dmg": 25.0})
				b.leap(at, 0.95, 320.0, func() -> void: in_out(put, b.global_position, [[145.0, 250.0], [250.0, 370.0]], 0.3, 0.35, {"dmg": 14.0})))
		"spawn_clutch":      # eggs; do not stand near them when they are ready
			for i in 8 if amp else 5: put.call(near.call(330.0) if i > 0 else him + to * 70.0, "mine", {"warn": 0.9 + 0.1 * i, "dur": 3.0 + 0.2 * i, "r": 24.0, "n": 7, "dmg": 11.0, "col": Color(0.7, 0.85, 0.4)})
			b.later(1.5, func() -> void: if amp and b.spawn_cb.is_valid(): for i in 2: b.spawn_cb.call("bog_toad", b.global_position + Vector2.from_angle(i * PI) * 140.0))
		"the_reeds_close":
			put.call(him, "cage", {"skin": "thorn", "warn": 0.9, "dur": 4.2, "r0": 250.0, "r1": 100.0, "gap": [randf() * TAU, 0.42], "turn": 0.8 * one, "dmg": 14.0, "col": Color(0.6, 0.75, 0.3)})
			for i in 5 if amp else 3: b.later(1.3 + 0.8 * i, func() -> void: lob(put, b.global_position, p.global_position, {"warn": 0.8, "dur": 0.35, "r": 58.0, "dmg": 15.0}))
		"marsh_gas":      # it drifts, and then it is lit
			for i in 7 if amp else 5:
				var at: Vector2 = spot.call(110.0) if i > 0 else him
				var go := Vector2.from_angle(randf() * TAU) * 40.0
				put.call(at, "circle", {"warn": 0.9, "dur": 3.0, "r": 70.0, "go": go, "dmg": 7.0, "tick": 0.6, "col": Color(0.65, 0.85, 0.3)})
				put.call(at + go * 3.0, "circle", {"warn": 4.0 + 0.1 * i, "dur": 0.4, "r": 125.0, "dmg": 20.0, "col": Color(1.0, 0.7, 0.3)})
		# --- the Last Ferryman
		"the_pole":      # a long reach, all the way round
			put.call(me, "beam", {"from": b, "warn": 0.95, "dur": 2.6 if not amp else 3.6, "n": 1 if not amp else 2, "a0": ang + 1.2 * one, "spin": -2.2 * one if not amp else -1.7 * one, "len": 470.0, "w": 46.0, "skip": 30.0, "dmg": 19.0, "tick": 0.7})
		"pay_the_toll":      # two coins; both are for him
			for i in 3 if amp else 2: put.call(him, "circle", {"mark": true, "chase": 300.0 + 60.0 * i, "warn": 2.0 + 0.9 * i, "lock": 0.55, "dur": 0.45, "r": 112.0, "dmg": 26.0})
		"the_river_rises":      # from two banks, and a raft's width stays dry
			for s in [1.0, -1.0]: put.call(Vector2(mid.x, a.position.y - 20.0 if s > 0.0 else a.end.y + 20.0), "box", {"warn": 1.0, "dur": 5.0, "size": Vector2(a.size.x, 170.0), "look": "water", "go": Vector2(0, s * (40.0 if amp else 32.0)), "dmg": 9.0, "tick": 0.5, "effect": "chill", "col": Color(0.4, 0.6, 0.5)})
			for i in 5 if amp else 3: b.later(1.7 + 0.9 * i, func() -> void: put.call(Vector2(a.position.x, clampf(p.global_position.y, mid.y - 90.0, mid.y + 90.0)), "beam", {"warn": 0.75, "dur": 0.25, "a0": 0.0, "len": a.size.x, "w": 44.0, "dmg": 16.0}))
		"his_lantern":
			put.call(him, "light", {"warn": 1.3, "dur": 5.0, "r": 165.0 if not amp else 135.0, "v": Vector2.from_angle(randf() * TAU) * 105.0, "box": a, "dmg": 8.0, "tick": 0.5, "col": Color(1.0, 0.8, 0.45)})
		"cast_off":      # his rope round his neck, and the boat is leaving
			put.call(me, "leash", {"on": b, "warn": 0.8, "dur": 4.4, "r": 240.0, "dmg": 9.0, "tick": 0.5})
			for i in 3 if amp else 2: b.later(1.0 + 1.25 * i, func() -> void:
				var at: Vector2 = spot.call(170.0)
				b.leap(at, 0.9, 30.0, func() -> void: put.call(b.global_position, "circle", {"warn": 0.45, "dur": 0.35, "r": 125.0, "dmg": 18.0})))
		# --- the Salamander Queen
		"breath_of_the_mountain":
			for i in 2 if amp else 1: put.call(me, "cone", {"from": b, "warn": 0.95 + 2.3 * i, "dur": 2.0, "a0": ang - 1.2 * one * (1.0 if i == 0 else -1.0), "spin": 1.25 * one * (1.0 if i == 0 else -1.0), "arc": 0.7, "len": 560.0, "dmg": 15.0, "tick": 0.45})
		"coiled_tail":      # near is bad, then far is
			for k in 2 if amp else 1: b.later(1.9 * k, func() -> void: in_out(put, b.global_position, [[0.0, 190.0], [190.0, 420.0], [0.0, 190.0]], 0.85, 0.6, {"dmg": 19.0}))
		"she_spits":
			for i in 11 if amp else 7: lob(put, me, near.call(280.0) if i % 3 != 0 else him, {"warn": 0.8 + 0.15 * i, "dur": 3.4, "r": 54.0, "dmg": 9.0, "tick": 0.6})
		"she_sheds":      # the old skin bursts
			for i in 4 if amp else 3: put.call(me, "ring", {"from": b, "warn": 0.7 + 0.65 * i, "dur": 2.8, "v": 265.0, "r0": 60.0, "thick": 28.0, "gaps": [[ang + 0.9 * i * one, 0.45], [ang + 0.9 * i * one + PI, 0.45]], "dmg": 15.0})
		"wallow":      # through the lava and out of it, burning
			for i in 4 if amp else 3: b.later(0.95 * i, func() -> void:
				var from := b.global_position
				var end := (from + (p.global_position - from).normalized() * 620.0).clamp(a.position + Vector2(70, 80), a.end - Vector2(70, 60))
				put.call(from, "beam", {"warn": 0.6, "dur": 2.6, "a0": (end - from).angle(), "len": from.distance_to(end), "w": 62.0 if false else 54.0, "dmg": 13.0, "tick": 0.6})
				b.later(0.55, func() -> void: b.leap(end, 0.34, 20.0, Callable())))
		# --- the Mountain Smith
		"stand_behind_me":      # the mountain opens; there are pillars
			put.call(mid, "doom", {"skin": "stone", "warn": 2.6 if not amp else 2.1, "dur": 0.7, "box": a, "behind": [me, stones.call(me, 4, 230.0, 66.0)], "dmg": 36.0})
		"eruption":
			for i in 18 if amp else 12: lob(put, Vector2(mid.x, a.position.y - 200.0), him if i % 5 == 0 else spot.call(70.0), {"skin": "stone", "warn": 0.9 + 0.17 * i, "dur": 0.4, "r": randf_range(58.0, 92.0), "dmg": 18.0})
		"fault_lines":
			for i in 4 if amp else 3: fissure(b, p, put, me, ang + (i - (1.5 if amp else 1.0)) * 0.9, 17, 0.14, {"dmg": 15.0})
		"the_great_hammer":      # once, and the ring of it; twice, and the other
			for i in 3 if amp else 2: b.later(1.35 * i, func() -> void:
				var at := b.global_position + (p.global_position - b.global_position).limit_length(300.0)
				put.call(at, "circle", {"warn": 0.9, "dur": 0.4, "r": 130.0, "dmg": 25.0, "effect": "stun"})
				var g := randf() * TAU
				put.call(at, "ring", {"warn": 0.95, "dur": 2.2, "v": 270.0, "r0": 130.0, "thick": 30.0, "gaps": [[g, 0.5], [g + PI, 0.5]], "dmg": 14.0}))
		"crust_breaks":
			var all := range(24)
			all.shuffle()
			for i in 13 if amp else 10: put.call(a.position + Vector2(a.size.x * ((all[i] % 6) + 0.5) / 6.0, a.size.y * ((all[i] / 6) + 0.5) / 4.0), "box", {"warn": 0.95 + 0.17 * i, "dur": 3.6, "size": Vector2(a.size.x / 6.0 - 10.0, a.size.y / 4.0 - 10.0), "dmg": 11.0, "tick": 0.6})
		# --- the Last General
		"loose":      # a cloud of arrows walks over the field
			for i in 3 if amp else 2:
				var s := one * (1.0 if i % 2 == 0 else -1.0)
				put.call(Vector2(a.position.x - 60.0 if s > 0.0 else a.end.x + 60.0, a.position.y + a.size.y * (0.3 if i % 2 == 0 else 0.7)), "box", {"warn": 0.9 + 1.3 * i, "dur": (a.size.x + 120.0) / 430.0, "size": Vector2(150.0, a.size.y * 0.6), "look": "arrows", "go": Vector2(430.0 * s, 0), "dmg": 18.0, "tick": 1.2})
		"the_cavalry":      # they died here, and they still ride
			for k in 3 if amp else 2:
				var s := one * (1.0 if k % 2 == 0 else -1.0)
				var hole := randi() % 5
				for i in 6: if i != hole: put.call(Vector2(a.position.x + 20.0 if s > 0.0 else a.end.x - 20.0, a.position.y + a.size.y * (i + 0.5) / 6.0), "ball", {"skin": "wind", "warn": 0.9 + 1.2 * k, "dur": 3.4, "v": Vector2(s * 430.0, 0), "r": 30.0, "dmg": 17.0})
		"rally_to_the_banner":      # his banner stands somewhere; under it nobody shoots
			for k in 2 if amp else 1:
				var at: Vector2 = spot.call(160.0)
				put.call(mid, "doom", {"skin": "iron", "warn": 2.0 + 1.9 * k, "dur": 0.5, "box": a, "safe": [[at, 100.0]], "dmg": 28.0})
		"earthworks":      # he has the ground dug up between them
			for i in 3: put.call(Vector2(mid.x, a.position.y + a.size.y * (i + 1) / 4.0), "box", {"warn": 0.9 + 0.15 * i, "dur": 3.4, "look": "stone", "size": Vector2(a.size.x, 34.0), "dmg": 11.0, "tick": 0.6})
			for i in 4 if amp else 3: b.later(1.4 + 0.75 * i, func() -> void:
				var lane := clampi(int((p.global_position.y - a.position.y) / (a.size.y / 4.0)), 0, 3)
				var s := 1.0 if i % 2 == 0 else -1.0
				put.call(Vector2(mid.x + a.size.x * 0.25 * (1.0 if p.global_position.x > mid.x else -1.0), a.position.y + a.size.y * (lane + 0.5) / 4.0), "box", {"warn": 0.9, "dur": 0.3, "size": Vector2(a.size.x * 0.5, a.size.y / 4.0 - 44.0), "dmg": 19.0}))
		"single_combat":      # a chain from wrist to wrist
			put.call(me, "leash", {"on": b, "warn": 0.8, "dur": 4.6, "r": 230.0, "dmg": 9.0, "tick": 0.5})
			for i in 6 if amp else 4: b.later(0.9 + 0.75 * i, func() -> void: put.call(b.global_position, "cone", {"from": b, "warn": 0.55, "dur": 0.25, "a0": (p.global_position - b.global_position).angle(), "arc": 1.15 if i % 2 == 0 else 2.2, "len": 260.0 if i % 2 == 1 else 400.0, "dmg": 17.0}))
		# --- the Gravemaker
		"the_ram":
			for i in 3 if amp else 2: b.later(1.2 * i, func() -> void:
				var d := (p.global_position - b.global_position).angle()
				put.call(b.global_position, "beam", {"warn": 0.85, "dur": 0.3, "a0": d, "len": 620.0, "w": 130.0, "dmg": 24.0, "effect": "stun"}))
		"lost_wheels":
			for i in 6 if amp else 4: put.call(me + Vector2.from_angle(TAU * i / 4.0) * 60.0, "ball", {"skin": "stone", "warn": 0.6 + 0.2 * i, "dur": 6.5, "v": to.rotated((i - 1.5) * 0.5) * 310.0, "r": 30.0, "bounce": 4, "box": a, "dmg": 17.0})
		"shield_wall":      # they march from both sides; there is a door in each
			for k in 2 if amp else 1: for s in [1.0, -1.0]:
				var g := randf_range(-a.size.x * 0.36, a.size.x * 0.36)
				put.call(Vector2(mid.x, a.position.y if s > 0.0 else a.end.y), "wall", {"skin": "iron", "warn": 1.0 + 2.4 * k + (0.0 if s > 0.0 else 0.9), "dur": a.size.y / 190.0, "v": Vector2(0, s * 190.0), "len": a.size.x, "thick": 40.0, "gaps": [[g, 90.0]], "dmg": 18.0})
		"scrap_rain":
			for i in 13 if amp else 9: lob(put, me, near.call(300.0) if i % 4 != 0 else him, {"skin": "iron", "warn": 0.8 + 0.15 * i, "dur": 0.4, "r": 60.0, "dmg": 16.0})
		"it_falls_apart":      # pieces of it, outward; then it wants them back
			in_out(put, me, [[0.0, 130.0], [130.0, 250.0], [250.0, 380.0]], 0.8, 0.45, {"skin": "iron", "dmg": 18.0})
			for i in 2 if amp else 1: put.call(me, "ring", {"skin": "iron", "warn": 2.6 + 0.9 * i, "dur": 2.2, "v": -255.0, "r0": 600.0, "thick": 30.0, "gaps": [[ang + i, 0.5], [ang + i + PI, 0.5]], "dmg": 15.0})
		# --- the Bell-Keeper
		"the_great_bell":      # out with the stroke, in with the echo
			for i in 3 if amp else 2:
				var g := ang + 1.1 * i
				put.call(me, "ring", {"warn": 0.7 + 1.9 * i, "dur": 1.9, "v": 300.0, "r0": 60.0, "thick": 32.0, "gaps": [[g, 0.48], [g + PI, 0.48]], "dmg": 15.0})
				put.call(me, "ring", {"warn": 2.0 + 1.9 * i, "dur": 1.8, "v": -300.0, "r0": 560.0, "thick": 32.0, "gaps": [[g + 0.4, 0.48], [g + 0.4 + PI, 0.48]], "dmg": 15.0})
		"he_swings_the_rope":
			for i in 3 if amp else 2: put.call(me, "fling", {"warn": 0.6 + 0.8 * i, "dur": 1.9, "d": to.rotated(0.5 * (i - 0.5) * one), "len": 540.0, "curve": 240.0 * (1.0 if i % 2 == 0 else -1.0), "r": 52.0, "dmg": 20.0, "tick": 0.9})
		"his_beads":
			put.call(me, "orbit", {"on": b, "warn": 0.7, "dur": 6.0, "n": 7 if amp else 5, "rr": 22.0, "r0": 130.0, "r1": 400.0, "sway": 40.0, "spin": 1.3 * one, "two": amp, "dmg": 14.0})
		"down_the_steps":      # from above, and they do not stop
			for i in 12 if amp else 8: b.later(0.33 * i, func() -> void: put.call(Vector2(a.position.x + randf_range(60.0, a.size.x - 60.0) if i % 3 != 0 else p.global_position.x, a.position.y + 30.0), "ball", {"skin": "stone", "warn": 0.65, "dur": 3.0, "v": Vector2(randf_range(-40, 40), 330.0), "r": 30.0, "dmg": 17.0}))
		"not_a_sound":      # while it rings on, he must not move; then he must
			put.call(mid, "still", {"warn": 1.0, "dur": 1.1, "dmg": 17.0, "tick": 0.8})
			b.later(1.6, func() -> void: put.call(p.global_position, "circle", {"warn": 0.9, "dur": 0.4, "r": 150.0, "dmg": 23.0}))
			if amp: put.call(mid, "still", {"warn": 3.6, "dur": 1.0, "dmg": 17.0, "tick": 0.8})
		# --- the Step Colossus
		"columns_fall":      # across each other, and then across him
			for i in 6 if amp else 4: b.later(0.55 * i, func() -> void:
				var way := (PI * 0.5 if i % 2 == 0 else 0.0) + randf_range(-0.25, 0.25)
				put.call(p.global_position - Vector2.from_angle(way) * 330.0, "beam", {"skin": "stone", "warn": 0.9, "dur": 0.35, "a0": way, "len": 660.0, "w": 84.0, "dmg": 20.0}))
		"its_tread":      # foot after foot towards him
			for i in 7 if amp else 5: b.later(0.5 * i, func() -> void:
				var at := b.global_position.lerp(p.global_position, minf(0.35 + 0.16 * i, 1.0)) + to.orthogonal() * 46.0 * (1.0 if i % 2 == 0 else -1.0)
				put.call(at, "circle", {"warn": 0.7, "dur": 0.35, "r": 88.0, "dmg": 19.0})
				b.later(0.72, func() -> void: crescent(put, at, (p.global_position - at).angle(), 0.5, 0.2, 300.0, {"dmg": 11.0})))
		"the_old_face":      # it opens its eyes
			for s in [-1.0, 1.0]: put.call(me, "beam", {"from": b, "warn": 1.1, "dur": 3.2, "a0": ang + 0.95 * s, "spin": -0.52 * s if not amp else -0.66 * s, "len": 860.0, "w": 34.0, "skip": 40.0, "dmg": 17.0, "tick": 0.6})
			b.later(1.9, func() -> void: put.call(b.global_position + to * 220.0, "circle", {"warn": 0.8, "dur": 0.4, "r": 120.0, "dmg": 18.0}))
		"the_temple_falls":
			put.call(mid, "doom", {"skin": "stone", "warn": 2.6 if not amp else 2.1, "dur": 0.7, "box": a, "behind": [Vector2(mid.x, a.position.y - 140.0), [[a.position + Vector2(a.size.x * randf_range(0.15, 0.3), 210.0), 54.0], [a.position + Vector2(a.size.x * randf_range(0.65, 0.85), 250.0), 54.0]]], "dmg": 36.0})
		"the_steps_shift":      # every other one sinks, then the others
			for i in 6 if amp else 4: for k in 6: if k % 2 == i % 2: put.call(Vector2(mid.x, a.position.y + a.size.y * (k + 0.5) / 6.0), "box", {"warn": 1.0 + 0.8 * i, "dur": 0.3, "size": Vector2(a.size.x, a.size.y / 6.0 - 8.0), "dmg": 20.0})
		# --- the Clockmaker
		"the_hour":      # the long hand and the short hand, notch by notch
			for i in 14 if amp else 10: put.call(mid, "beam", {"warn": 0.8 + 0.34 * i, "dur": 0.24, "a0": ang + TAU / 12.0 * i * one, "len": 740.0, "w": 74.0, "dmg": 18.0})
			for i in 5 if amp else 3: put.call(mid, "beam", {"warn": 0.8 + 1.02 * i, "dur": 0.24, "a0": ang + PI - TAU / 12.0 * i * one, "len": 330.0, "w": 96.0, "dmg": 18.0})
		"second_hand":      # thin, and it does not wait
			put.call(mid, "beam", {"warn": 1.0, "dur": 5.0, "n": 1 if not amp else 2, "a0": (him - mid).angle() + PI, "spin": 1.9 * one if not amp else 1.5 * one, "len": 760.0, "w": 20.0, "dmg": 14.0, "tick": 0.5})
		"the_pendulum":
			for i in 5 if amp else 4: put.call(Vector2(mid.x, a.position.y + a.size.y * (0.25 + 0.5 * (i % 2))), "box", {"warn": 0.8 + 0.8 * i, "dur": 0.55, "size": Vector2(a.size.x * 0.3, a.size.y * 0.46), "look": "sand", "go": Vector2((1.0 if i % 2 == 0 else -1.0) * one * 520.0, 0), "dmg": 20.0, "tick": 1.0})
		"rewind":      # whatever he did, he will have done again
			var been: Array = []
			for i in 14: b.later(0.14 * i, func() -> void: been.append(p.global_position))
			b.later(2.05, func() -> void: for i in been.size(): put.call(been[i], "circle", {"warn": 0.55 + 0.09 * i, "dur": 0.4, "r": 54.0, "dmg": 15.0}))
			b.later(2.4, func() -> void:
				var at := p.global_position
				put.call(at, "circle", {"warn": 1.3, "dur": 0.4, "r": 120.0 if not amp else 160.0, "dmg": 21.0}))
		"escapement":      # tick: within. tock: without.
			for i in 6 if amp else 4: put.call(mid, "circle", {"warn": 0.95 + 0.85 * i, "dur": 0.3, "hole": 0.0 if i % 2 == 0 else 235.0, "r": 235.0 if i % 2 == 0 else 900.0, "dmg": 21.0})
		# --- the Iron Regent
		"pistons":
			for i in 5 if amp else 3:
				var free := randi() % 3
				for k in 15: if (k + k / 5 + i) % 3 != free: put.call(a.position + Vector2(a.size.x * ((k % 5) + 0.5) / 5.0, a.size.y * ((k / 5) + 0.5) / 3.0), "box", {"warn": 0.95 + 0.95 * i, "dur": 0.28, "size": Vector2(a.size.x / 5.0 - 16.0, a.size.y / 3.0 - 16.0), "dmg": 20.0})
		"steam_valves":
			for i in 4 if amp else 3: put.call(me, "cone", {"from": b, "warn": 0.95, "dur": 3.2, "a0": ang + 0.9 + TAU * i / (4 if amp else 3), "spin": 0.85 * one, "arc": 0.5, "len": 520.0, "dmg": 14.0, "tick": 0.5})
		"thrown_gears":
			for i in 5 if amp else 3: put.call(me, "ball", {"skin": "stone", "warn": 0.5 + 0.28 * i, "dur": 6.0, "v": to.rotated((i - 1.0) * 0.45) * 370.0, "r": 28.0, "bounce": 5, "box": a, "dmg": 17.0})
		"overpressure":      # close to him it is cold
			put.call(mid, "doom", {"warn": 1.9 if not amp else 1.55, "dur": 0.6, "box": a, "near": 185.0, "dmg": 30.0})
			b.later(2.5 if not amp else 2.1, func() -> void: put.call(b.global_position, "circle", {"from": b, "warn": 0.75, "dur": 0.4, "r": 210.0, "dmg": 23.0}))
		"the_press":      # wall to wall, with one tooth missing
			for k in 2 if amp else 1:
				var g := randf_range(-a.size.y * 0.3, a.size.y * 0.3)
				for s in [1.0, -1.0]: put.call(Vector2(a.position.x if s > 0.0 else a.end.x, mid.y), "wall", {"skin": "iron", "warn": 1.1 + 2.5 * k, "dur": a.size.x * 0.5 / 230.0, "v": Vector2(230.0 * s, 0), "len": a.size.y, "thick": 46.0, "gaps": [[g * s, 76.0]], "dmg": 21.0})
