extends RefCounted

# UV enthält Rauheit und Metallanteil. Die Textur folgt stattdessen den
# lokalen Modellkoordinaten, auch an den beweglichen Gelenken.
const CLOTH := Vector2(0.88, 0)
const HIDE := Vector2(0.58, 0)
const METAL := Vector2(0.427, 0.48)
const TRIM := Vector2(0.366, 0.61)
const SKIN := Vector2(0.67, 0)
const RAIMENT = preload("res://art/raiment.gdshader")

static var _weave: ImageTexture
var surface := SurfaceTool.new()


# Alle Figuren teilen die Körnung. Für Treffer braucht jeder Kämpfer
# ein eigenes Material, damit sein Aufleuchten lokal bleibt.
static func raiment(shader := RAIMENT) -> ShaderMaterial:
	if not _weave:
		var noise := FastNoiseLite.new()
		noise.seed = 1873
		noise.frequency = 0.15
		var grain := noise.get_seamless_image(256, 256)
		grain.generate_mipmaps()
		_weave = ImageTexture.create_from_image(grain)
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("weave", _weave)
	return material


func begin() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_uv(CLOTH)


func finish() -> ArrayMesh:
	surface.generate_normals()
	surface.index()
	return surface.commit()


# Die drei Komponenten eines Querschnitts sind Höhe, halbe Breite und
# halbe Tiefe. Die Ellipsen laufen entlang der angegebenen Achse.
func lathe(origin: Vector3, direction: Vector3, sections: Array[Vector3], tint: Color,
		finish_type: Vector2, sides := 16, pleats := 0.0) -> void:
	var axis := direction.normalized()
	var z := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.99 else Vector3.UP).normalized()
	var x := z.cross(axis)
	surface.set_uv(finish_type)
	surface.set_color(tint)
	var previous := PackedVector3Array()
	for row in sections.size():
		var cut: Vector3 = sections[row]
		var center := origin + axis * cut.x
		var ring := PackedVector3Array()
		for i in sides:
			var angle := TAU * i / sides
			var weight := 1.0 + pleats * sin(angle * 7.0 + cut.x * 2.8)
			ring.append(center + (x * cos(angle) * cut.y + z * sin(angle) * cut.z) * weight)
		if row == 0 or row == sections.size() - 1:
			surface.set_smooth_group(-1)
			for i in sides:
				surface.add_vertex(center)
				surface.add_vertex(ring[i - 1] if row == 0 else ring[i])
				surface.add_vertex(ring[i] if row == 0 else ring[i - 1])
		if row > 0:
			surface.set_smooth_group(-1 if sides <= 6 else 0)
			for i in sides:
				surface.add_vertex(previous[i - 1])
				surface.add_vertex(ring[i - 1])
				surface.add_vertex(previous[i])
				surface.add_vertex(previous[i])
				surface.add_vertex(ring[i - 1])
				surface.add_vertex(ring[i])
		previous = ring


func oval(center: Vector3, size: Vector3, tint: Color, finish_type: Vector2, sides := 12) -> void:
	var sections: Array[Vector3] = []
	for i in 7:
		var angle := (i - 3) * 0.495
		sections.append(Vector3(size.y * sin(angle), size.x * cos(angle), size.z * cos(angle)))
	lathe(center, Vector3.UP, sections, tint, finish_type, sides)


# Zwei dünne Stofflagen mit gefasstem Rand und Falten ab den Schultern.
func mantle(tint: Color, trim: Color, length: float, width: float, fringe: float) -> void:
	var prev := PackedVector3Array()
	surface.set_smooth_group(0)
	const STEPS := 40
	for row in 14:
		var t := minf(1.0, row / 12.0)
		if row == 12:
			t = 0.976
		var ring := PackedVector3Array()
		for i in 2 * STEPS + 2:
			var outer := i <= STEPS
			var u := (i if outer else 2 * STEPS + 1 - i) * 2.0 / STEPS - 1.0
			var wave := cos(13.0 * u + 0.55 * sin(t * PI + 2.0 * u)) + 0.24 * sin(32 * u + t * 2.1)
			var x := u * lerpf(0.225, width, pow(t, 0.7))
			var tail := fringe * (0.25 + 0.32 * wave - 0.18 * cos(39 * u))
			var y := 0.01 - t * (length - 0.12 * u * u + tail * t * t * t)
			var z := 0.21 * t + 0.071 + wave * (0.019 + 0.024 * t) - u * u * (0.105 + 0.064 * t)
			ring.append(Vector3(x, y, z - (0.0 if outer else 0.012)))
		if row:
			for i in ring.size():
				var border := i in [0, 1, STEPS, STEPS + 1, STEPS + 2, 2 * STEPS + 1] or row == 13
				var shadow := 0.17 * (1.0 - cos((i - STEPS / 2.0) * 0.65)) + 0.16 * t * t
				surface.set_color(trim if border else tint.darkened(shadow))
				surface.set_uv(METAL if border else CLOTH)
				_stitch(prev, ring, i)
		prev = ring


func _stitch(previous: PackedVector3Array, ring: PackedVector3Array, i: int) -> void:
	surface.add_vertex(previous[i - 1])
	surface.add_vertex(previous[i])
	surface.add_vertex(ring[i - 1])
	surface.add_vertex(previous[i])
	surface.add_vertex(ring[i])
	surface.add_vertex(ring[i - 1])


# Die Kontur läuft vom offenen Saum rund um das Gesicht nach hinten zu.
func hood(tint: Color, trim: Color) -> void:
	var previous := PackedVector3Array()
	surface.set_smooth_group(0)
	for j in range(-1, 13):
		var ring := PackedVector3Array()
		var t := maxf(j, 0) / 12.0
		var profile := 1.015 - 0.779 * smoothstep(0.643, 1.07, t)
		for i in 40:
			var a := i * TAU / 40
			var fold := 1.0 - 0.046 * sin(8 * a + t * 4)
			var x := 0.158 * sin(a) * profile * fold
			var y := 0.833 + 0.204 * cos(a) * profile * fold
			var z := -0.114 + t * 0.323 - 0.081 * cos(a) * profile * (1.0 - t)
			if j < 0:
				# Dunkles Futter zwischen der vorderen Naht und dem Gesicht.
				x *= 0.604
				y = lerpf(0.833, y, 0.66)
				z += 0.117
			elif j == 0:
				x *= 0.847
				z -= 0.003
			ring.append(Vector3(x, y, z))
		if j >= 0:
			var fabric := tint.darkened(0.59) if j == 0 else tint
			surface.set_color(trim if j == 1 else fabric)
			surface.set_uv(METAL if j == 1 else CLOTH)
			for i in ring.size():
				_stitch(previous, ring, i)
		previous = ring
	oval(Vector3(0, 0.828, 0.19), Vector3(0.058, 0.079, 0.058), tint, CLOTH)
