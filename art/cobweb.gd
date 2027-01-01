extends RefCounted

# Die äußeren Fäden hängen zwischen Pfeiler und Bogen durch. Alle Winkel
# eines Mauerabschnitts teilen ein Netz, das nur an drei Punkten anliegt.
static var _web: ArrayMesh
static var _silk: StandardMaterial3D


static func mount(parent: Node3D, corners) -> void:
	if not _web:
		_web = _weave()
		_silk = StandardMaterial3D.new()
		_silk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_silk.cull_mode = BaseMaterial3D.CULL_DISABLED
		_silk.albedo_color = Color("c4c6bc82")
		_silk.emission_enabled = true
		_silk.emission = Color("595d65")
	var threads: MultiMeshInstance3D = corners.build(parent, _web, _silk)
	threads.name = "Cobweb"
	threads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _weave() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_normal(Vector3.BACK)
	var pin := Vector3.ZERO
	var last: Vector3
	for i in 10:
		var t := i / 9.0
		var sag := t * (1.0 - t)
		var tip := Vector3(t - 0.72 * sag, t - 1.0 + 0.63 * sag, 0.24 * sag)
		tip *= 1.0 + sin(3.1 * i) * 0.11 * sag
		_thread(mesh, pin, tip, 0.004)
		if i > 0:
			for j in range(2, 10):
				if j < 9 and (i * 3 + j * 7) % 11 < 2:
					continue
				var r := (j + 0.26 * sin(4.0 * j)) / 9.0 if j < 9 else 1.0
				var a := last * r
				var b := tip * r
				var middle := a.lerp(b, 0.49) * 0.97 - Vector3.UP * 0.014
				var width := 0.006 if j == 9 else 0.003
				_thread(mesh, a, middle, width)
				_thread(mesh, middle, b, width)
		last = tip
	return mesh.commit()


static func _thread(mesh: SurfaceTool, a: Vector3, b: Vector3, width: float) -> void:
	var side := (b - a).cross(Vector3.BACK).normalized() * width
	for vertex in [a - side, b - side, b + side, a - side, b + side, a + side]:
		mesh.add_vertex(vertex)
