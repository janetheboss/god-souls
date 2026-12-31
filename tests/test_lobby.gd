extends SceneTree
## The lobby: a click on a thing means that thing, and he gets there on foot from everywhere else, past all that stands in the way.
## Run: godot --headless --fixed-fps 60 --path . -s tests/test_lobby.gd

var fails := 0
var checks := 0
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL ", what)

func _init() -> void:
	var h := Hub.new()
	h.save = SaveService.defaults()
	root.add_child(h)
	await process_frame
	var p := h.player
	p.equip("knight", GemData.fresh("knight"))
	var got := [""]
	h.interacted.connect(func(id: String) -> void: got[0] = id)
	for s in h.spots:
		check(h.thing_at((s.box as Rect2).get_center()).get("id", "") == s.id, "a click on %s means it" % s.id)
		for o in h.spots: check(o == s or not (o.box as Rect2).intersects(s.box), "%s and %s do not share a click" % [s.id, o.id])
	check(h.thing_at(Hub.START + Vector2(0, 90)).is_empty(), "a click on the bare floor means nothing")
	for s in h.spots:      # used from every side where there is floor
		if not s.has("round"): continue
		var deaf := []
		var tried := 0
		for i in 8:
			var q: Vector2 = (s.round as Rect2).get_center() + Vector2.from_angle(TAU * i / 8.0) * 170.0
			if h.map.at(h.map.cell_of(q)) != 1: continue
			tried += 1
			p.global_position = q
			p.velocity = Vector2.ZERO
			got[0] = ""
			p.mover.go(p, s.pos, s)
			for k in 150:
				await physics_frame
				if got[0] != "": break
			if got[0] != s.id or p.global_position.distance_to(q) > 215.0: deaf.append([i, got[0], q.round(), p.global_position.round()])
		check(deaf.is_empty() and tried >= 4, "%s is used from every side he comes from (%d) %s" % [s.id, tried, deaf])
	var on_foot := func(id: String) -> Vector2: return h.spots.filter(func(s: Dictionary) -> bool: return s.id == id)[0].pos
	var things: Array = ["chest", "cube", "table", "ferryman", "veteran"].map(on_foot)
	var spells: Array = ["altar", "paragon", "keeper"].map(on_foot) + [Hub.AT.dummy]
	check(things.all(func(p_: Vector2) -> bool: return p_.x < 960.0) and spells.all(func(p_: Vector2) -> bool: return p_.x > 1920.0), "everything about things in one yard, everything about spells in the other")
	for s in h.spots: check(h.map.at(h.map.cell_of(s.pos)) == 1 and h.map.dist[h.map._i(h.map.cell_of(s.pos))] >= 0 and Hub.START.distance_to(s.pos) < p.stats.move_speed * 3.6, "%s stands where one can walk, no farther than three and a half seconds" % s.id)
	for t in Hub.THINGS: if not t[3]: check(h.map.at(h.map.cell_of(t[1])) == 1 or h._laid[0].at(h.map.cell_of(t[1])) == 1, "%s stands on the floor" % [t.slice(0, 2)])
	var from: Array = h.spots.map(func(s: Dictionary) -> Vector2: return s.pos) + [Hub.START, (Hub.AT.dummy as Vector2) + Vector2(60, 40), Vector2(230, 700), Vector2(2650, 300), Vector2(1440, 860)]
	for s in h.spots:
		for at: Vector2 in from:
			if at == s.pos: continue
			p.global_position = at
			p.velocity = Vector2.ZERO
			got[0] = ""
			p.mover.go(p, s.pos, s)
			for i in 900:
				await physics_frame
				if got[0] != "": break
			check(got[0] == s.id, "from %s he reaches %s (stood at %s)" % [at, s.id, p.global_position.round()])
	h.queue_free()
	print("%d checks\nFAILURES: %d" % [checks, fails])
	quit(1 if fails > 0 else 0)
