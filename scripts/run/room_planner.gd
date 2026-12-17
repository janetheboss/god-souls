class_name RoomPlanner
extends RefCounted
## Builds the 5 room definitions of a floor from data pools. Slot 5 is always that floor's boss.

static func plan(floor_i: int, seed_val: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + floor_i * 7919
	var fd := FloorsData.get_floor(floor_i)
	var out: Array = []
	for slot in 5:
		var pool: Array = FloorsData.SLOT_POOLS[slot]
		var type: String = pool[rng.randi() % pool.size()]
		var tpls: Array = fd.templates
		var tpl: String = tpls[rng.randi() % tpls.size()]
		var hz := "none"
		if type == "traversal":
			hz = (["band", "pools", "center"] as Array)[rng.randi() % 3] as String
		elif type == "combat" and rng.randf() < 0.3:
			hz = (["band", "pools", "center"] as Array)[rng.randi() % 3] as String
		var enemies: Array[String] = []
		var normals: Array = fd.enemies
		match type:
			"combat":
				for i in 4 + floor_i / 2 + rng.randi() % 2 + (2 if floor_i == 0 else 0):   # floor 1 has a wide, mostly light pool, so it fields more bodies
					enemies.append(normals[rng.randi() % normals.size()] as String)
			"traversal":
				for i in 3:
					enemies.append(normals[rng.randi() % normals.size()] as String)
			"elite":
				enemies.append(fd.elite as String)
				for i in 3:
					enemies.append(normals[rng.randi() % normals.size()] as String)
		out.append({"type": type, "template": "open" if type == "boss" else tpl, "hazard": hz, "enemies": enemies,
			"boss": fd.boss if type == "boss" else "", "floor": floor_i, "slot": slot, "seed": rng.randi()})
	return out
