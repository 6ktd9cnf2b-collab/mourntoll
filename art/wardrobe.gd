extends RefCounted

const MODELS = preload("res://art/characters.glb")
const BESTIARY = preload("res://art/bestiary.glb")
const GUARDIANS = preload("res://art/guardians.glb")
const RIVERFOLK = preload("res://art/riverfolk.glb")
const NIGHT = preload("res://art/nightwood.glb")
const ARMS = preload("res://art/skeleton_weapons.glb")
const SETS := {"hero": "Pilgrim", "warden": "Warden", "boss": "Sovereign"}
const SUITS := {"jerkin": "Jerkin", "plate": "Plate", "mail": "Mail"}
const NECK := Vector3(0, 0.679, -0.024)
const SHADOW_LAYER := 1 << 1

static var _parts: Dictionary[StringName, Mesh] = {}
var neck := Node3D.new()
var face: MeshInstance3D
var hood: MeshInstance3D
var cloak: MeshInstance3D
var breast: MeshInstance3D
var shoulders: Array[MeshInstance3D] = []


# Die Blender-Szene ist ein Baukasten. Nur die Netze werden geteilt, die
# Gelenke und das Trefferlicht gehören jeweils zu einer einzelnen Figur.
static func part_mesh(part: String) -> Mesh:
	if _parts.is_empty():
		for library: PackedScene in [MODELS, BESTIARY, ARMS, GUARDIANS, NIGHT, RIVERFOLK]:
			var models := library.instantiate()
			for node: MeshInstance3D in models.get_children():
				_parts[node.name] = node.mesh
			models.free()
	return _parts[part]


static func attach(parent: Node3D, part: String, material: ShaderMaterial) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = part
	piece.mesh = part_mesh(part)
	piece.material_override = material
	piece.layers = SHADOW_LAYER
	parent.add_child(piece)
	return piece


# Eine kurze Schließphase und ein langsameres Öffnen. Die Dorfrollen
# beginnen mit verschiedenen Zeitversätzen im selben Zyklus.
static func blink(time: float) -> float:
	var t := fmod(time, 7.7)
	var phase := t - (1.45 if t < 3.0 else 5.79)
	return smoothstep(0.0, 0.073, phase) * (1.0 - smoothstep(0.086, 0.21, phase))


static func eyelids(head: MeshInstance3D, closed: float) -> void:
	if head.get_blend_shape_value(0) != closed:
		head.set_blend_shape_value(0, closed)


func _init(chest: MeshInstance3D, kind: String, material: ShaderMaterial) -> void:
	var role: String = SETS[kind]
	neck.name = "Neck"
	neck.position = NECK
	chest.add_child(neck)
	if kind == "hero":
		face = attach(neck, "PilgrimFace", material)
		hood = attach(neck, "PilgrimHood", material)
	else:
		attach(neck, role + "Helm", material)
	breast = attach(chest, role + "Breast", material)
	cloak = attach(chest, role + "Mantle", material)
	cloak.position = Vector3(0, 0.562, 0.136)
	for side in ["Right", "Left"]:
		shoulders.append(attach(chest, role + side, material))


func dress(id: String) -> void:
	face.visible = id not in ["helm", "mask"]
	breast.visible = id not in SUITS


func follow(chest: Node3D, arm: Node3D, other: Node3D, stride: float, drive: float,
		recoil: float, fall: float, time: float, gaze: Vector3) -> void:
	# Gegenrotation hält den Blick beim Ausholen auf dem Gegner.
	neck.rotation = gaze + Vector3(-0.74 * chest.rotation.x + 0.024 * sin(time * 2.7) + recoil * 0.18,
		-0.82 * chest.rotation.y, -0.34 * fall)
	if face:
		eyelids(face, maxf(blink(time), maxf(recoil, fall)))
	var air := 0.06 + 0.05 * sin(time * 2.3) + drive * 0.5 + stride * 0.085
	var trailing := sin(PI * (1.0 - recoil)) * 0.21
	cloak.set_blend_shape_value(0, (air + trailing) * (1.0 - fall))
	# Die Schulterkacheln gleiten über den Ärmeln. Die Längenskalierung
	# des Armsegments und die Drehung der Hand dürfen sie nicht verformen.
	for i in 2:
		var joint := arm if i == 0 else other
		var axis := -joint.basis.z.normalized()
		var turn := Quaternion(Vector3.DOWN, axis)
		shoulders[i].position = joint.position
		shoulders[i].quaternion = Quaternion.IDENTITY.slerp(turn, 0.52 if face else 0.37)
