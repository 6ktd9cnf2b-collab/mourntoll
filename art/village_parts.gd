extends Node3D

const Ashlar = preload("res://art/ashlar.gd")

# Eine Baugruppe arbeitet in ihrem eigenen Koordinatensystem, +Z ist die
# Fassade. Alle Teile landen in zwei Netzen für feste und leuchtende Flächen.
var _frame := Transform3D.IDENTITY
var _solid := SurfaceTool.new()
var _lit := SurfaceTool.new()


func _init() -> void:
	for surface in [_solid, _lit]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)


func _place(point: Vector2, angle := 0.0) -> void:
	_frame = Transform3D(Basis(Vector3.UP, angle), Vector3(point.x, 0, point.y))


func _finish() -> void:
	var masonry := Ashlar.material()
	masonry.set_shader_parameter("depth", -1)
	var light := StandardMaterial3D.new()
	light.vertex_color_use_as_albedo = true
	light.vertex_color_is_srgb = true
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color(2.4, 2.4, 2.4)
	for surface in [_solid, _lit]:
		var part := MeshInstance3D.new()
		surface.generate_normals()
		part.mesh = surface.commit()
		part.material_override = light if surface == _lit else masonry
		add_child(part)
		surface.clear()


func _box(point: Vector3, size: Vector3, tint: Color, rotation := Basis.IDENTITY,
		glowing := false) -> void:
	var mesh := _lit if glowing else _solid
	var frame := _frame.basis * rotation * Basis.from_scale(size * 0.5)
	var center := _frame * point
	mesh.set_color(tint if glowing else tint.srgb_to_linear())
	for axis in 3:
		var u := frame[(axis + 1) % 3]
		var v := frame[(axis + 2) % 3]
		for side in range(-1, 2, 2):
			var p := center + frame[axis] * side
			var a := p - u * side
			var b := p + u * side
			for vertex in [a - v, a + v, b + v, b + v, b - v, a - v]:
				mesh.add_vertex(vertex)


func _beam(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var axis := b - a
	var up := Vector3.RIGHT if axis.x == 0 and axis.z == 0 else Vector3.UP
	_box((a + b) * 0.5, Vector3(width, width, axis.length()), color, Basis.looking_at(axis, up))


func _post(foot: Vector3, base: float, rim: float, height: float, color: Color,
		sides := 8, glowing := false) -> void:
	var mesh := _lit if glowing else _solid
	var a := _frame * foot
	var b := a + Vector3.UP * height
	var previous := _frame.basis.x
	mesh.set_color(color if glowing else color.srgb_to_linear())
	for i in range(1, sides + 1):
		var radial := _frame.basis.x.rotated(Vector3.UP, TAU * i / sides)
		var p := a + previous * base
		var q := a + radial * base
		var r := b + previous * rim
		var s := b + radial * rim
		for vertex in [a, p, q, b, s, r, p, r, q, q, r, s]:
			mesh.add_vertex(vertex)
		previous = radial


func _light(point: Vector3, color: Color, energy: float, radius: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = _frame * point
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = radius
	add_child(lamp)
