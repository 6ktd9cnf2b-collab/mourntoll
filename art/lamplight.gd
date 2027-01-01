extends RefCounted

const Architecture = preload("res://art/architecture.gd")
const Ashlar = preload("res://art/ashlar.gd")

var _patches := Architecture.Parts.new()
var _ground: float
var _bounds := Vector4.ZERO


func _init(ground := 0.001) -> void:
	_ground = ground


func on_landing(step: AABB) -> void:
	# Die nasse Steinkante ragt knapp über den Tritt, der Teppich bleibt trocken.
	_ground = step.end.y + 0.003
	_bounds = Vector4(step.position.x, step.position.z, step.end.x, step.end.z)


# Die Kamera blickt entlang der Platzdiagonale. Der Abstand zum Spiegelbild
# ergibt sich aus der Höhe über dem Boden und der festen Kameraneigung.
func add(source: Vector3, width: float, length: float, strength: float) -> void:
	var turn := Basis(Vector3.UP, PI / 4)
	var center := source + turn.z * (source.y - _ground) * 1.73
	center.y = 0.0
	var frame := turn * Basis.from_scale(Vector3(width, 1, length))
	_patches.add(Transform3D(frame, center), Color(Color("ff9c46"), strength))


func mount(parent: Node3D) -> void:
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://art/lamplight.gdshader")
	surface.set_shader_parameter("grain", Ashlar.grain())
	surface.set_shader_parameter("landing", _bounds)
	var patch := PlaneMesh.new()
	patch.size = Vector2.ONE
	var reflections := _patches.build(parent, patch, surface)
	reflections.name = "Lamplight"
	reflections.position.y = _ground
	reflections.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
