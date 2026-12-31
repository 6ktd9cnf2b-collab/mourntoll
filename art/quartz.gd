extends RefCounted

const Ashlar = preload("res://art/ashlar.gd")

static var _mesh: ArrayMesh
static var _ice: ShaderMaterial


# Sechskantige Prismen mit ungleich hoch angesetzten Pyramidenflächen.
# Die UV-Höhe steuert den Übergang von der dunklen Basis zur hellen Spitze.
static func cluster(parent: Node3D, at: Vector3, height: float, angle: float) -> void:
	if not _mesh:
		var facets := SurfaceTool.new()
		facets.begin(Mesh.PRIMITIVE_TRIANGLES)
		facets.set_smooth_group(-1)
		_prism(facets, Vector3.ZERO, Vector3(0.074, 1.0, -0.035), 0.139)
		for i in 7:
			var ray := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i)
			var stem := ray * (0.18 + 0.056 * (i % 3)) + Vector3.UP * (0.36 + 0.106 * (i % 4))
			_prism(facets, ray * 0.1, stem, 0.082 + (i % 2) * 0.02)
		facets.generate_normals()
		_mesh = facets.commit()
		_ice = ShaderMaterial.new()
		_ice.shader = preload("res://art/quartz.gdshader")
		_ice.set_shader_parameter("grain", Ashlar.grain())
	var rock := MeshInstance3D.new()
	rock.mesh = _mesh
	rock.material_override = _ice
	rock.position = at
	rock.scale = Vector3.ONE * height
	rock.rotation.y = angle
	parent.add_child(rock)


static func _prism(facets: SurfaceTool, origin: Vector3, stem: Vector3, width: float) -> void:
	var axis := stem.normalized()
	var arm := (Vector3.RIGHT - axis * axis.x).normalized() * width
	var top := origin + stem
	for i in 6:
		var a := arm.rotated(axis, TAU * i / 6)
		var b := arm.rotated(axis, TAU * (i + 1) / 6)
		var p := origin + a
		var q := origin + b
		var r := top + a - axis * width * (1.3 + i % 2 * 0.33)
		var s := top + b - axis * width * (1.3 + (i + 1) % 2 * 0.33)
		_facet(facets, p, r, q, Vector2.ZERO, Vector2(0, 0.78), Vector2.RIGHT)
		_facet(facets, q, r, s, Vector2.RIGHT, Vector2(0, 0.78), Vector2(1, 0.78))
		_facet(facets, r, top, s, Vector2(0, 0.78), Vector2(0.5, 1.0), Vector2(1, 0.78))


static func _facet(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		u: Vector2, v: Vector2, w: Vector2) -> void:
	mesh.set_uv(u)
	mesh.add_vertex(a)
	mesh.set_uv(v)
	mesh.add_vertex(b)
	mesh.set_uv(w)
	mesh.add_vertex(c)
