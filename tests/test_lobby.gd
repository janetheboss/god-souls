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
	check(h.thing_at(Vector2(640, 500)).is_empty(), "a click on the bare floor means nothing")
	var from: Array = h.spots.map(func(s: Dictionary) -> Vector2: return s.pos) + [Vector2(640, 520)]
	for s in h.spots:
		for at: Vector2 in from:
			if at == s.pos: continue
			p.global_position = at
			p.velocity = Vector2.ZERO
			got[0] = ""
			p.mover.go(p, s.pos, s)
			for i in 420:
				await physics_frame
				if got[0] != "": break
			check(got[0] == s.id, "from %s he reaches %s (stood at %s)" % [at, s.id, p.global_position.round()])
	h.queue_free()
	print("%d checks\nFAILURES: %d" % [checks, fails])
	quit(1 if fails > 0 else 0)
