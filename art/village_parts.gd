extends Node3D

const Models = preload("res://art/models.gd")
const Ashlar = preload("res://art/ashlar.gd")
const StainedGlass = preload("res://art/stained_glass.gd")
const HALO = preload("res://art/lamp_halo.gdshader")

const STORY_PROPS = preload("res://art/story_props.glb")
const COAST = preload("res://art/coast.glb")
const FLORA = preload("res://art/flora.glb")
const Architecture = preload("res://art/architecture.gd")
const SECTION_SIZE := 8.0
const SMALL_GROUP := 128

# Eine Baugruppe arbeitet in ihrem eigenen Koordinatensystem, +Z ist die
# Fassade. Gleiche Blender-Teile teilen sich einen Zeichenaufruf je Baugruppe.
static var _cube := BoxMesh.new()
var _joinery := Ashlar.material(preload("res://art/joinery.gdshader"))
var _frame := Transform3D.IDENTITY
var _boxes := Architecture.Parts.new()
var _bright := Architecture.Parts.new()
var _contacts := Architecture.Parts.new()
var _halos := Architecture.Parts.new()
var _scattered: Dictionary[PackedScene, Dictionary] = {}
var _posts: Dictionary[bool, SurfaceTool] = {}


func _place(point: Vector2, angle := 0.0) -> void:
	_frame = Transform3D(Basis(Vector3.UP, angle), Vector3(point.x, 0, point.y))


static func _luminous(gain := 1.29) -> StandardMaterial3D:
	var light := StandardMaterial3D.new()
	light.vertex_color_use_as_albedo = true
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color(gain, gain, gain)
	return light


func _scatter(kit: PackedScene, key: StringName, at: Vector3, basis := Basis.IDENTITY,
		tint := Color.WHITE) -> void:
	if not _scattered.has(kit):
		_scattered[kit] = {}
	var group := _scattered[kit]
	if not group.has(key):
		group[key] = Architecture.Parts.new()
	# Parts speichert lineare Farben, der Shader der Modelle erwartet normierte Farbcodes.
	group[key].add(Transform3D(basis, at), tint.linear_to_srgb())


func _stem(at: Vector3, tip: Vector3, tall := false, tint := Color.WHITE) -> void:
	var turn := Basis(Quaternion(Vector3.UP, at.direction_to(tip)))
	var size := Basis.from_scale(Vector3(1, at.distance_to(tip), 1))
	_scatter(FLORA, "Cattail" if tall else "Reed", at, turn * size, tint)


func _pavement(stones: Architecture.Parts) -> void:
	var square := preload("res://art/square.glb")
	var surface := Ashlar.material(preload("res://art/paving.gdshader"))
	stones.build(self, Models.mesh(square, "Cobble"), surface).name = "Pavement"


func _thicket(at: Vector3, size: float, phase: float, flowers := false) -> void:
	var turn := Basis(Vector3.UP, phase).scaled(Vector3.ONE * size)
	_scatter(FLORA, "Briar", at, turn)
	for i in 4:
		var height := 0.39 + 0.33 * absf(sin(i * 3.8 + phase))
		var frame := turn * Basis(Vector3.UP, i * 2.4)
		_scatter(FLORA, "Fern", at + frame.x * 0.16, frame.scaled(Vector3.ONE * height))
		if flowers and i < 3:
			_scatter(FLORA, "Foxglove", at + frame.z * 0.32,
				frame.scaled(Vector3.ONE * (height + 0.63)), Color("ffd2c9") if i else Color.WHITE)


func _mosaic(kit: PackedScene, key: StringName, center: Vector3, turn := Basis.IDENTITY) -> void:
	var finish := Models.Sculpture.raiment()
	finish.set_shader_parameter("fill", 0.22)
	var inset := Models.place(self, kit, key, center, turn, finish)
	inset.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _contact(at: Vector3, width: float, depth: float, frame := Basis.IDENTITY) -> void:
	var size := Basis.from_scale(Vector3(width, 1, depth))
	_contacts.add(Transform3D(frame * size, at + Vector3.UP * 0.008), Color.WHITE)


func _halo(at: Vector3, diameter: float, tint: Color, strength: float) -> void:
	var size := Basis.from_scale(Vector3.ONE * diameter)
	_halos.add(Transform3D(size, at), Color(tint, strength))


static func _soft_light(parent: Node3D, parts: Architecture.Parts, key: StringName,
		mesh: Mesh, shader: Shader) -> void:
	var surface := ShaderMaterial.new()
	surface.shader = shader
	var group := parts.build(parent, mesh, surface)
	group.name = key
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.transforms.clear()
	parts.colors.clear()


func _block_material() -> ShaderMaterial:
	return Ashlar.material(preload("res://art/village.gdshader"))


func _finish(gain := 2.4) -> void:
	if not _contacts.transforms.is_empty():
		var floor_patch := PlaneMesh.new()
		floor_patch.size = Vector2.ONE
		_soft_light(self, _contacts, "Contacts", floor_patch, preload("res://art/contact.gdshader"))
	if not _halos.transforms.is_empty():
		_soft_light(self, _halos, "Halos", QuadMesh.new(), HALO)
	for kit in _scattered:
		var finish := Models.Sculpture.raiment()
		if kit == FLORA:
			finish.set_shader_parameter("foliage", true)
		for key in _scattered[kit]:
			var parts: Architecture.Parts = _scattered[kit][key]
			parts.build(self, Models.mesh(kit, key), finish).name = key
	_scattered.clear()
	var masonry := _block_material()
	var light := _luminous(gain)
	for glowing in _posts:
		var surface := _posts[glowing]
		var part := MeshInstance3D.new()
		surface.generate_normals()
		part.mesh = surface.commit()
		part.material_override = light if glowing else masonry
		add_child(part)
	_posts.clear()
	for section in _sections():
		section.build(self, _cube, masonry)
	if not _bright.transforms.is_empty():
		_bright.build(self, _cube, light)
	for batch in [_boxes, _bright]:
		batch.transforms.clear()
		batch.colors.clear()


# Godot wählt die Punktlichter pro MultiMesh. Die großen Grundplatten
# sollen den Lichtbereich des Pflasters nicht auf den ganzen Ort ausdehnen.
func _sections() -> Array[Architecture.Parts]:
	if _boxes.transforms.is_empty():
		return []
	# Kleine Gruppen wie Fähre und Wasserrad bleiben in einem Zeichenaufruf.
	if _boxes.transforms.size() <= SMALL_GROUP:
		return [_boxes]
	var sections: Dictionary[Vector2i, Architecture.Parts] = {}
	var foundations := Architecture.Parts.new()
	for i in _boxes.transforms.size():
		var part := _boxes.transforms[i]
		var span := part.basis.get_scale().abs()
		var group := foundations
		if maxf(span.x, span.z) <= 2.0 * SECTION_SIZE:
			var key := Vector2i(floori(part.origin.x / SECTION_SIZE), floori(part.origin.z / SECTION_SIZE))
			if not sections.has(key):
				sections[key] = Architecture.Parts.new()
			group = sections[key]
		group.transforms.append(part)
		group.colors.append(_boxes.colors[i])
	var result: Array[Architecture.Parts] = []
	result.assign(sections.values())
	if not foundations.transforms.is_empty():
		result.append(foundations)
	return result


func _box(point: Vector3, size: Vector3, tint: Color, rotation := Basis.IDENTITY,
		glowing := false) -> void:
	var batch := _bright if glowing else _boxes
	batch.add(_frame * Transform3D(rotation * Basis.from_scale(size), point), tint)


func _beam(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var axis := b - a
	var up := Vector3.RIGHT if axis.x == 0 and axis.z == 0 else Vector3.UP
	_box((a + b) * 0.5, Vector3(width, width, axis.length()), color, Basis.looking_at(axis, up))


func _post(foot: Vector3, base: float, rim: float, height: float, color: Color,
		sides := 8, glowing := false) -> void:
	if not _posts.has(glowing):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)
		_posts[glowing] = surface
	var mesh := _posts[glowing]
	var a := _frame * foot
	var b := a + Vector3.UP * height
	var previous := _frame.basis.x
	mesh.set_color(color.srgb_to_linear())
	for i in range(1, sides + 1):
		var radial := _frame.basis.x.rotated(Vector3.UP, TAU * i / sides)
		var p := a + previous * base
		var q := a + radial * base
		var r := b + previous * rim
		var s := b + radial * rim
		for vertex in [a, p, q, b, s, r, p, r, q, q, r, s]:
			mesh.add_vertex(vertex)
		previous = radial


func _fixture(at: Vector3, tint: Color, frame := Basis.IDENTITY) -> void:
	const Library = preload("res://art/models.gd")
	const FIXTURES = preload("res://art/fixtures.glb")
	Library.place(self, FIXTURES, "Cage", at, frame)
	var lamp := StandardMaterial3D.new()
	lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp.albedo_color = tint * Color(1.5, 1.5, 1.5)
	Library.place(self, FIXTURES, "Glass", at, frame, lamp)


func _light(point: Vector3, color: Color, energy: float, radius: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = _frame * point
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = radius
	add_child(lamp)
