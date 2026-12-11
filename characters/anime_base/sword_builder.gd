@tool
class_name AnimeSwordBuilder
extends RefCounted

## Builds a small toon-shaded broadsword from primitives. Local space: grip centred on the
## origin, blade pointing along +Y (about 0.62 m long overall, sized for the chibi rig).


static func build_sword() -> Node3D:
	var root := Node3D.new()
	root.name = "Sword"

	var steel := _mat(Color(0.84, 0.90, 0.97), 0.7, 0.25)
	var steel_dark := _mat(Color(0.55, 0.64, 0.76), 0.7, 0.35)
	var gold := _mat(Color(0.94, 0.74, 0.28), 0.8, 0.3)
	var leather := _mat(Color(0.36, 0.2, 0.13), 0.0, 0.8)

	var grip := CylinderMesh.new()
	grip.top_radius = 0.014
	grip.bottom_radius = 0.014
	grip.height = 0.12
	_add(root, grip, leather, Vector3(0, 0.0, 0))

	var pommel := SphereMesh.new()
	pommel.radius = 0.024
	pommel.height = 0.048
	_add(root, pommel, gold, Vector3(0, -0.07, 0))

	var guard := BoxMesh.new()
	guard.size = Vector3(0.13, 0.022, 0.034)
	_add(root, guard, gold, Vector3(0, 0.07, 0))

	var blade := BoxMesh.new()
	blade.size = Vector3(0.05, 0.43, 0.012)
	_add(root, blade, steel, Vector3(0, 0.295, 0))

	var fuller := BoxMesh.new()
	fuller.size = Vector3(0.012, 0.36, 0.016)
	_add(root, fuller, steel_dark, Vector3(0, 0.285, 0))

	var tip := PrismMesh.new()
	tip.size = Vector3(0.05, 0.07, 0.012)
	_add(root, tip, steel, Vector3(0, 0.545, 0))

	return root


static func _add(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)


static func _mat(color: Color, metallic: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = rough
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	return m
