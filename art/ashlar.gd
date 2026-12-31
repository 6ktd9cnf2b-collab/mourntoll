extends RefCounted

const MASONRY = preload("res://art/masonry.gdshader")
const SURFACES = preload("res://art/surfaces.png")

static var _grain: ImageTexture


static func grain() -> ImageTexture:
	if not _grain:
		var noise := FastNoiseLite.new()
		noise.seed = 1873
		noise.frequency = 0.052
		noise.fractal_gain = 0.65
		var image := noise.get_seamless_image(512, 512)
		image.generate_mipmaps()
		_grain = ImageTexture.create_from_image(image)
	return _grain


static func material(shader := MASONRY) -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = shader
	surface.set_shader_parameter("grain", grain())
	surface.set_shader_parameter("surfaces", SURFACES)
	return surface


# Jede Ecke wird durch ein Dreieck ersetzt. Die drei Eckpunkte liegen auf
# je einer Außenfläche und teilen sich ihre Normale mit der jeweiligen Fläche.
static func build() -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in 8:
		var corner := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		for axis in 3:
			var normal := Vector3.ZERO
			normal[axis] = corner[axis]
			points.append(corner * 0.44 + normal * 0.06)
			normals.append(normal)
		_face(points, indices, [i * 3, i * 3 + 1, i * 3 + 2])
	for axis in 3:
		var a := (axis + 1) % 3
		var b := (axis + 2) % 3
		for i in 8:
			if (i & (1 << axis)) == 0:
				var j := i | (1 << axis)
				_face(points, indices, [i * 3 + a, i * 3 + b, j * 3 + b, j * 3 + a])
		for side in [0, 1]:
			var start: int = side << axis
			var u := 1 << a
			var v := 1 << b
			_face(points, indices, [start * 3 + axis, (start + u) * 3 + axis,
				(start + u + v) * 3 + axis, (start + v) * 3 + axis])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _face(points: PackedVector3Array, indices: PackedInt32Array, face: Array[int]) -> void:
	var a := points[face[0]]
	if (points[face[1]] - a).cross(points[face[2]] - a).dot(a) > 0:
		face.reverse()
	for i in range(2, face.size()):
		indices.append_array(PackedInt32Array([face[0], face[i - 1], face[i]]))
