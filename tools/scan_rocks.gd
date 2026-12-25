extends SceneTree
## Scanned boulders (tools/scans.py fetch) made light enough to lie about by the hundred -> art/models/stones/<n>.res: one unit wide, their foot at
## nought, no picture of their own (the place's rock is laid over them).   godot --headless --path . -s tools/scan_rocks.gd
const FROM := "res://tools/_gen/scans/models/%s/%s.gltf"
const WHICH: Array = ["rock_07", "rock_09", "moon_rock_02", "moon_rock_03", "moon_rock_04", "moon_rock_06", "stone_01", "namaqualand_boulder_02", "rock_moss_set_01"]
const TRIS := 520

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/models/stones"))
	var k := 0
	for name in WHICH:
		var st := GLTFState.new()
		var doc := GLTFDocument.new()
		if doc.append_from_file(ProjectSettings.globalize_path(FROM % [name, name]), st) != OK: print("no ", name); continue
		for gm in st.meshes.slice(0, 3):
			var im := (gm as GLTFMesh).mesh
			var a := im.get_surface_arrays(0)
			var one := ImporterMesh.new()
			one.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
			one.generate_lods(60.0, 25.0, [])
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for l in one.get_surface_lod_count(0):
				var li := one.get_surface_lod_indices(0, l)
				if li.size() / 3 >= TRIS * 0.6 or idx.size() / 3 > TRIS * 3: idx = li
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var box := AABB(v[idx[0]], Vector3.ZERO)
			for i in idx: box = box.expand(v[i])
			var s := 1.0 / maxf(box.size.x, box.size.z)
			var mid := Vector3(box.get_center().x, box.position.y, box.get_center().z)
			var to := {}
			var vv := PackedVector3Array()
			var nn := PackedVector3Array()
			var ii := PackedInt32Array()
			for i in idx:
				if not to.has(i):
					to[i] = vv.size()
					vv.append((v[i] - mid) * s)
					nn.append(n[i])
				ii.append(to[i])
			var out := []
			out.resize(Mesh.ARRAY_MAX)
			out[Mesh.ARRAY_VERTEX] = vv
			out[Mesh.ARRAY_NORMAL] = nn
			out[Mesh.ARRAY_INDEX] = ii
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
			ResourceSaver.save(m, "res://art/models/stones/%d.res" % k)
			print(k, " ", name, " ", ii.size() / 3, " tris, ", snappedf(box.size.y * s, 0.01), " high")
			k += 1
	quit()
