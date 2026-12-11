extends SceneTree
## One-off converter: reads characters/puka/cat_skin.glb (non-indexed, vertex-coloured, 4-joint skin data)
## and writes characters/puka/puka_skin.res, an ArrayMesh ready to be bound to the Puka skeleton.
## Run:  Godot --headless --path . --script res://tools/build_puka_mesh.gd

const SRC := "res://characters/puka/cat_skin.glb"
const DST := "res://characters/puka/puka_skin.res"


func _init() -> void:
	var b := FileAccess.get_file_as_bytes(SRC)
	assert(b.size() > 20)
	var jlen := b.decode_u32(12)
	var json: Dictionary = JSON.parse_string(b.slice(20, 20 + jlen).get_string_from_utf8())
	var bin_start := 20 + jlen + 8
	var accs: Array = json["accessors"]
	var views: Array = json["bufferViews"]
	var attrs: Dictionary = json["meshes"][0]["primitives"][0]["attributes"]

	var read := func(acc_idx: int, comps: int, kind: String) -> Array:
		var a: Dictionary = accs[acc_idx]
		var v: Dictionary = views[a["bufferView"]]
		var off: int = bin_start + int(v.get("byteOffset", 0)) + int(a.get("byteOffset", 0))
		var out := []
		for i in int(a["count"]):
			var row := []
			for c in comps:
				if kind == "f":
					row.append(b.decode_float(off + (i * comps + c) * 4))
				else:
					row.append(b.decode_u8(off + i * comps + c))
			out.append(row)
		return out

	var pos: Array = read.call(attrs["POSITION"], 3, "f")
	var col: Array = read.call(attrs["COLOR_0"], 3, "f")
	var jts: Array = read.call(attrs["JOINTS_0"], 4, "u")
	var wts: Array = read.call(attrs["WEIGHTS_0"], 4, "f")
	print("vertices: ", pos.size())

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for t in pos.size() / 3:
		var p: Array = []
		for k in 3:
			var r: Array = pos[t * 3 + k]
			p.append(Vector3(r[0], r[1], r[2]))
		var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()  # outward for the glTF CCW order
		for k in [0, 2, 1]:  # Godot's front faces are clockwise
			var i: int = t * 3 + k
			verts.append(p[k])
			norms.append(n)
			cols.append(Color(col[i][0], col[i][1], col[i][2], 1.0))
			var wsum: float = wts[i][0] + wts[i][1] + wts[i][2] + wts[i][3]
			for j in 4:
				bones.append(jts[i][j])
				weights.append(wts[i][j] / maxf(wsum, 0.0001))

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.resource_name = "puka_skin"
	print("save: ", ResourceSaver.save(mesh, DST))
	quit()
