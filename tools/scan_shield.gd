extends SceneTree
## The knight's shield: Poly Haven's scanned kite shield (CC0, see docs/CREDITS_SCANS.md) set on the left arm as Puppets.arm() wants what a fist
## holds: y the fingers, z the thumb's side, its painted face to the back of the hand.
## Run: godot --headless --path . -s tools/scan_shield.gd -- <kite_shield_1k.gltf>   -> art/models/w_shield.glb
const HIGH := 0.92
func _init() -> void:
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	assert(doc.append_from_file(OS.get_cmdline_user_args()[0], st) == OK)
	var n: Node3D = doc.generate_scene(st)
	var box := AABB(); var first := true
	var all := n.find_children("*", "MeshInstance3D", true, false)
	for m: MeshInstance3D in all:
		var bb: AABB = m.transform * m.get_aabb()
		box = bb if first else box.merge(bb); first = false
	var turn := Transform3D(Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)) * (HIGH / box.size.y), Vector3(-0.05, -0.1, 0.0)) * Transform3D(Basis.IDENTITY, -box.get_center())
	var out := Node3D.new(); out.name = "w_shield"
	for m: MeshInstance3D in all:
		var mesh := ArrayMesh.new()
		for i in m.mesh.get_surface_count():
			var a: Array = m.mesh.surface_get_arrays(i)
			var by := turn * m.transform
			var ps: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var ts: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
			var rot := by.basis.orthonormalized()
			for k in ps.size(): ps[k] = by * ps[k]; ns[k] = rot * ns[k]
			for k in ts.size() / 4: var t := rot * Vector3(ts[k * 4], ts[k * 4 + 1], ts[k * 4 + 2]); ts[k * 4] = t.x; ts[k * 4 + 1] = t.y; ts[k * 4 + 2] = t.z
			a[Mesh.ARRAY_VERTEX] = ps; a[Mesh.ARRAY_NORMAL] = ns
			if not ts.is_empty(): a[Mesh.ARRAY_TANGENT] = ts
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			var mt: BaseMaterial3D = m.mesh.surface_get_material(i).duplicate()
			for slot in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_METALLIC, BaseMaterial3D.TEXTURE_ROUGHNESS, BaseMaterial3D.TEXTURE_NORMAL, BaseMaterial3D.TEXTURE_AMBIENT_OCCLUSION]:
				var tx := mt.get_texture(slot)
				if tx == null: continue
				var im := tx.get_image(); im.resize(512, 512, Image.INTERPOLATE_LANCZOS); mt.set_texture(slot, ImageTexture.create_from_image(im))
			mesh.surface_set_material(i, mt)
		var mi := MeshInstance3D.new(); mi.name = m.name; mi.mesh = mesh; out.add_child(mi); mi.owner = out
	var o := GLTFDocument.new(); var t2 := GLTFState.new(); o.image_format = "JPEG"
	assert(o.append_from_scene(out, t2) == OK)
	print(o.write_to_filesystem(t2, "res://art/models/w_shield.glb"), " ", out.get_child_count()); quit()
