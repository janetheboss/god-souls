extends SceneTree
## Every hero's boots go with their own legs: once a leg that stands back in the model hung on the cloak's bones and trailed behind her as she ran.
## godot --headless --path . -s tests/test_legs.gd
## bodies from another folder, not yet the game's own
func _from(path: String) -> Node:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(path, st)
	return doc.generate_scene(st)

func _initialize() -> void:
	var bad := 0
	for id in Puppets.BY_THE_HERO:
		var n: Node = (load("res://art/models/%s.glb" % id) as PackedScene).instantiate() if OS.get_cmdline_user_args().is_empty() else _from(OS.get_cmdline_user_args()[0] + "/%s.glb" % id)
		var sk := n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var mi := n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var tall := mi.get_aabb().size.y
		var names: Array[String] = []
		var home := {}      # bone -> where it sits in the body as it was made, not in the library's stance
		for k in mi.skin.get_bind_count():
			names.append(String(mi.skin.get_bind_name(k)) if mi.skin.get_bind_name(k) != &"" else sk.get_bone_name(mi.skin.get_bind_bone(k)))
			home[names[-1]] = mi.skin.get_bind_pose(k).affine_inverse().origin
		for side in ["L", "R"]:
			var ankle: Vector3 = home["DEF-foot." + side]
			var toe: Vector3 = home["DEF-toe." + side]
			var all := 0
			var own := 0
			for s in mi.mesh.get_surface_count():
				var a := mi.mesh.surface_get_arrays(s)
				var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
				var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
				var per := bones.size() / at.size()
				for v in at.size():
					if at[v].distance_to(Geometry3D.get_closest_point_to_segment(at[v], ankle, toe)) > 0.04 * tall: continue
					all += 1
					var got := 0.0
					for k in per:
						var bone := names[bones[v * per + k]]
						if bone.ends_with("." + side) and (bone.contains("shin") or bone.contains("foot") or bone.contains("toe")): got += w[v * per + k]
					if got > 0.9: own += 1
			var ok := all > 100 and own > all * 0.85
			print("%s %s %s: %d of %d points of the boot go with the leg" % ["ok  " if ok else "FAIL", id, side, own, all])
			if not ok: bad += 1
		n.free()
	print("FAILURES: %d" % bad)
	quit(1 if bad > 0 else 0)
