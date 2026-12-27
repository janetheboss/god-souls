extends SceneTree
## tools/_gen/kit/<name>.bin (tools/kit.py) -> art/models/kit/<name>_<material>.res, one mesh for each material a part is made of.
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://art/models/kit")
	for file in DirAccess.get_files_at("res://tools/_gen/kit"):
		var f := FileAccess.open("res://tools/_gen/kit/" + file, FileAccess.READ)
		for part in f.get_32():
			var k := char(f.get_8())
			var n := f.get_32()
			var ni := f.get_32()
			var pos := f.get_buffer(n * 12).to_vector3_array()
			var nor := f.get_buffer(n * 12).to_vector3_array()
			var dark := f.get_buffer(n * 4).to_float32_array()
			var idx := f.get_buffer(ni * 4).to_int32_array()
			var col := PackedColorArray()
			for d in dark: col.append(Color(d, d, d))
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = pos
			a[Mesh.ARRAY_NORMAL] = nor
			a[Mesh.ARRAY_COLOR] = col
			a[Mesh.ARRAY_INDEX] = idx
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			ResourceSaver.save(m, "res://art/models/kit/%s_%s.res" % [file.get_basename(), k], ResourceSaver.FLAG_COMPRESS)
		print("KITRES ", file)
	quit()
