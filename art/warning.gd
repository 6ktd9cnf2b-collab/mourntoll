extends Node3D

const Hall = preload("res://game/hall.gd")
const CODE := """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://art/stairs.gdshaderinc"

uniform vec4 ink : source_color;
uniform vec4 light_edge : source_color;
uniform float radius;
uniform float inner_radius;
uniform float half_length;
uniform float charge;
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
	VERTEX.y += floor_offset((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	// Der Abstand zur Strecke ergibt bei Länge null einen Kreis.
	float d = length(point - vec2(clamp(point.x, -half_length, half_length), 0.0));
	float inside = radius - d;
	if (inner_radius > 0.0) {
		inside = min(inside, d - inner_radius);
	}
	float pos = d;
	float front = mix(inner_radius, radius, charge);
	float marks = 0.0;
	if (half_length > 0.0) {
		pos = point.x;
		front = (2.0 * charge - 1.0) * (half_length + radius);
		float dash = abs(fract((point.x + half_length) / 0.5) - 0.5);
		marks = (1.0 - smoothstep(0.26, 0.31, dash)) * (1.0 - smoothstep(0.025, 0.045, abs(point.y)));
	}
	float aa = max(fwidth(d), 0.001);
	float rim = 1.0 - smoothstep(0.045, 0.045 + aa, inside);
	float pulse = 1.0 - smoothstep(0.02, 0.02 + aa, abs(pos - front));
	float highlight = max(max(marks, rim), pulse * 0.8);
	ALBEDO = mix(ink.rgb, light_edge.rgb, highlight);
	ALPHA = smoothstep(0.0, aa, inside) * mix(0.2 + 0.3 * step(pos, front), 1.0, highlight);
}
"""

static var _shader: Shader
var _plane := PlaneMesh.new()
var _material := ShaderMaterial.new()


func _init() -> void:
	if not _shader:
		_shader = Shader.new()
		_shader.code = CODE
	_material.shader = _shader
	_material.set_shader_parameter("ink", Color("ff5424"))
	_material.set_shader_parameter("light_edge", Color("ffe6a5"))
	_plane.material = _material
	var area := MeshInstance3D.new()
	area.mesh = _plane
	area.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(area)


func tint(color: Color) -> void:
	_material.set_shader_parameter("ink", color)
	_material.set_shader_parameter("light_edge", Color.WHITE)


func fit_floor(hall: Hall, halo: PlaneMesh, goal: PlaneMesh) -> void:
	var stairs := hall != null and not hall.treads.is_empty()
	for plane: PlaneMesh in [_plane, halo, goal]:
		var divisions := 63 if plane == _plane else 15
		plane.subdivide_width = divisions if stairs else 0
		plane.subdivide_depth = plane.subdivide_width
		var surface := plane.material as ShaderMaterial
		if not stairs:
			surface.set_shader_parameter("landing_height", 0.0)
			continue
		var top := hall.treads[-1]
		var p := top.get_center()
		surface.set_shader_parameter("landing", Vector4(p.x, p.z, top.size.x * 0.5, top.size.z * 0.5))
		surface.set_shader_parameter("landing_height", top.end.y)
		surface.set_shader_parameter("gradient", Hall.RISE / Hall.RUN)


func update_area(center: Vector2, radius: float, inner: float, line: bool, end: Vector2,
		charge: float, height: float) -> void:
	var span := end - center if line else Vector2.ZERO
	var middle := center + span * 0.5
	position = Vector3(middle.x, height + (0.12 if height > 0 else 0.025), middle.y)
	rotation.y = -span.angle()
	var length := span.length()
	var size := Vector2(length + 2.0 * radius, 2.0 * radius)
	if _plane.size != size:
		_plane.size = size
	_material.set_shader_parameter("radius", radius)
	_material.set_shader_parameter("inner_radius", inner)
	_material.set_shader_parameter("half_length", length * 0.5)
	_material.set_shader_parameter("charge", charge)
