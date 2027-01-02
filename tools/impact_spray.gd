extends Node3D

# Oberflächen und Flugbahnen für die Nahaufnahme. Kein Zugriff auf den Kampfzustand.
const Figure = preload("res://art/figure.gd")
const CHIPS = preload("res://art/particles.glb")
const GRAVITY := 9.81
const STONE := 0.016

var _rng := RandomNumberGenerator.new()
var _origin: Vector3
var _bone: bool
var _lifetime: float
var _mesh: Mesh
var _stain := StandardMaterial3D.new()
var _drops: Array[Drop] = []


class Drop extends MeshInstance3D:
	var velocity: Vector3
	var width: float
	var landing: float
	var breakup: float


func _init() -> void:
	_stain.albedo_color = Color("960711")
	_stain.metallic_specular = 0.18
	_stain.roughness = 0.31


func contact(actor: Figure) -> Vector3:
	# Jeweils die kameranahe Schulter. Die Bahnen bleiben beim Rückschritt im Raum.
	match actor.kind:
		"hound": return Vector3(0.19, 0.78, -0.41)
		"hero": return Vector3(0.19, 1.53, -0.13)
		_: return Vector3(-0.13, 0.69, -0.12) * actor.height


func burst(actor: Figure, heavy: bool) -> void:
	for drop in _drops:
		drop.free()
	_drops.clear()
	_rng.seed = 1873 if heavy else 408
	_bone = actor.anatomy != null
	_lifetime = 2.85 if heavy else 1.28
	var h := actor.height
	_origin = contact(actor)
	var speed := (1.0 if heavy else 0.72) * sqrt(h / 1.9)
	if _bone:
		_mesh = Figure.Models.mesh(CHIPS, &"Chip")
		for i in (38 if heavy else 16):
			var direction := Vector3(_rng.randf_range(-2.2, 0.24), _rng.randf_range(-0.7, 3.6),
				_rng.randf_range(-1.9, 3.8))
			_emit(direction * speed, h * _rng.randf_range(0.003, 0.014))
	else:
		var bead := SphereMesh.new()
		bead.radial_segments = 12
		bead.rings = 6
		bead.height = 1.0
		_mesh = bead
		_fan(h, signf(_origin.x), speed, heavy)
	show()


func _fan(h: float, side: float, speed: float, heavy: bool) -> void:
	# Benachbarte Tropfen teilen erst einen Faden. Durch unterschiedliche
	# Geschwindigkeiten reißt er auf und feinere Tröpfchen lösen sich ab.
	for i in (19 if heavy else 9):
		var angle := _rng.randf_range(-0.52, 0.83) + (0.25 if heavy else -0.22)
		var axis := Vector3(side * _rng.randf_range(0.44, 0.96), sin(angle), cos(angle))
		if i % 4 == 0:
			axis.z *= -0.62
		var jet := axis * _rng.randf_range(2.35, 5.85) * speed
		var width := h * _rng.randf_range(0.0045, 0.014) * (1.0 if heavy else 0.76)
		var count := _rng.randi_range(10, 21)
		for j in count:
			var u := (j + _rng.randf()) / count
			var flow := jet * (0.22 + 0.78 * u)
			var spread := Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn())
			_emit(flow + spread * 0.046, width * _rng.randf_range(0.44, 1.12))
			_emit(flow + spread * 0.59, width * _rng.randf_range(0.13, 0.47))


func _emit(velocity: Vector3, width: float) -> void:
	var drop := Drop.new()
	drop.mesh = _mesh
	drop.velocity = velocity
	drop.width = width
	drop.landing = (velocity.y + sqrt(velocity.y ** 2 + 2.0 * GRAVITY * (_origin.y - STONE))) / GRAVITY
	drop.breakup = _rng.randf_range(0.085, 0.245)
	var mat := StandardMaterial3D.new()
	if _bone:
		mat.albedo_color = Color("ffeec0").lerp(Color("ac8563"), _rng.randf())
		mat.roughness = 0.78
	else:
		# Dicke Tropfen schlucken mehr Licht. Glanz kommt von den Lichtquellen der Krypta.
		var density := clampf(width * 25 + _rng.randf_range(-0.22, 0.32), 0.0, 1.0)
		mat.albedo_color = Color("df0613").lerp(Color("520005"), density)
		mat.metallic_specular = 0.23
		mat.roughness = 0.24
	drop.material_override = mat
	drop.layers = Figure.SHADOW_LAYER
	drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drop)
	_drops.append(drop)


func animate(age: float) -> void:
	if age >= _lifetime:
		hide()
		return
	var fade := 1.0 - smoothstep(_lifetime - 0.24, _lifetime, age)
	for drop in _drops:
		var t := minf(drop.landing, age)
		var v := drop.velocity
		var r := drop.width * fade
		drop.position = _origin + v * t + Vector3.DOWN * (0.5 * GRAVITY * t * t)
		if _bone:
			var bounce := clampf(age - drop.landing, 0.0, 0.22)
			drop.position.y += r + 0.5 * GRAVITY * bounce * (0.22 - bounce)
			drop.position += v.slide(Vector3.UP) * bounce * 0.5
			drop.basis = Basis.from_euler(v * 7.0 * (t + bounce))
			drop.scale = Vector3(0.86, 2.45, 0.85) * r
		elif age < drop.landing:
			var thread := 1.0 - smoothstep(0.035, drop.breakup, age)
			var length := 1.1 + v.length() * (0.14 + 1.53 * thread)
			drop.basis = Basis.looking_at(v + Vector3.DOWN * GRAVITY * t)
			drop.scale = Vector3(1, 1, length) * r
		else:
			var spread := 1.0 + 0.96 * smoothstep(0.0, 0.046, age - t)
			drop.material_override = _stain
			drop.layers = 1
			drop.basis = Basis.looking_at(v.slide(Vector3.UP))
			drop.scale = Vector3(spread, 0.16, spread * (1.0 + 0.29 * v.length())) * r
