extends Node3D

const Channel = preload("res://game/channel.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Fracture = preload("res://art/fracture.gd")
const Shapes = preload("res://art/prop_shapes.gd")
const Room = preload("res://game/room.gd")
const Crypt = preload("res://art/crypt.gd")
const Effects = preload("res://art/battle_effects.gd")
const Wrath = preload("res://game/wrath.gd")
var intact: Dictionary[Vector2, Node3D] = {}
var flying: Array = []
var _channel: Channel
var _room: Room
var _crypt: Crypt
var _effects: Effects
var _pillars: Array[Rect2] = []
var _cooldown: Dictionary[Vector2, float] = {}


# Ein MultiMesh pro Gegenstand, auch im Flug. Nach der Landung bleibt
# das letzte Bild bis zum Raumwechsel ohne weitere Aktualisierungen stehen.
class Flight:
	const DURATION := 0.72
	var age := 0.0
	var batch: MultiMesh
	var starts: Array[Transform3D] = []
	var ends: Array[Transform3D] = []

	func _init(group: MultiMeshInstance3D, impulse: Vector2, room: Room, crypt: Crypt) -> void:
		batch = group.multimesh
		var point := Vector2(group.position.x, group.position.z)
		for i in batch.instance_count:
			var start := batch.get_instance_transform(i)
			var angle := 2.4 * i + point.x
			var offset := Vector2.from_angle(angle) * (0.76 + 0.39 * sin(7 * i)) + impulse * 0.46
			if not room.can_step(point, point + offset):
				offset = Vector2.ZERO
			var end := point + offset
			var local := group.transform.affine_inverse() * Vector3(end.x, crypt.floor_height(end), end.y)
			var size := start.basis.get_scale()
			var flat := Vector3(maxf(size.x, size.y) * 0.74, minf(0.091, minf(size.x, size.y)), size.z * 0.66)
			local.y += flat.y * 0.5 + 0.008
			starts.append(start)
			ends.append(Transform3D(Basis(Vector3.UP, angle) * Basis.from_scale(flat), local))

	func advance(delta: float) -> bool:
		age += delta
		var t := minf(1, age / DURATION)
		for i in batch.instance_count:
			var part := starts[i].interpolate_with(ends[i], t)
			part.origin.y += (3.2 + sin(i)) * t * (1.0 - t)
			part.basis = Basis(Vector3.RIGHT, TAU * t) * part.basis
			batch.set_instance_transform(i, part)
		return t >= 1.0


func reset() -> void:
	_channel = null
	_room = null
	_crypt = null
	_effects = null
	intact.clear()
	flying.clear()
	_pillars.clear()
	_cooldown.clear()
	for child in get_children():
		child.free()


func build(crypt: Crypt, effects: Effects, room: Room, seed_value: int, entry: Vector2, stairs: Vector2,
		channel: Channel = null) -> void:
	_channel = channel
	_room = room
	_crypt = crypt
	_effects = effects
	_pillars.assign(room.pillars)
	if room.hall:
		_pillars.append_array(room.hall.piers)
		# Im Nachhall darf keine zerbrechliche Kiste wie sichere Deckung aussehen.
		if room.hall.final_arena:
			return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var limit := 16 if room.hall else 10
	var wild := room.hall != null and not room.hall.expedition.is_empty()
	if wild:
		limit = 6 if room.variant == Dungeon.CACHE else 9
	for i in 100:
		var angle := i * 2.4 + rng.randf_range(-0.2, 0.2)
		var point := Vector2.from_angle(angle) * rng.randf_range(2.0, 8.6 if room.hall else 5.7)
		if not room.walkable(point) or point.distance_to(entry) < 1.35 or point.distance_to(stairs) < 4.1:
			continue
		if channel and channel.reserved(point):
			continue
		if crypt.floor_height(point) > 0 or intact.keys().any(func(p): return point.distance_to(p) < 1.65):
			continue
		var kind: String = Shapes.KINDS[intact.size() % Shapes.KINDS.size()]
		if wild:
			kind = _remnant(room.hall.expedition, intact.size())
		# Keine zusätzliche Ziehung aus dem Generator für Standorte und Drehungen.
		var variant := hash([seed_value, point]) % 4 if kind in ["crate", "barrel"] else 0
		var group := Shapes.create(self, kind, variant, Crypt._ashlar, crypt._masonry)
		group.set_meta("variant", variant)
		group.set_meta("kind", kind)
		group.position = Vector3(point.x, 0, point.y)
		group.rotation.y = rng.randf_range(0.18, 1.28)
		intact[point] = group
		if intact.size() == limit:
			break


func _remnant(region: String, index: int) -> String:
	if region == Dungeon.Expedition.FROST:
		return ["ice", "bones", "ice", "grave"][index % 4]
	return ["stump", "barrel", "bones", "stump", "crate"][index % 5]


func clear_loot(points: PackedVector2Array) -> void:
	for point in intact.keys():
		for bag in points:
			if bag.distance_to(point) < 1.0:
				intact[point].free()
				intact.erase(point)
				break


func resonate(wave: Wrath, previous: float) -> void:
	if previous < wave.elapsed:
		var speed := Wrath.RANGE / Wrath.DURATION
		strike(wave.origin, speed * wave.elapsed, speed * previous)


func strike(at: Vector2, radius: float, inner := -1.0) -> void:
	for point: Vector2 in intact.keys():
		var distance := point.distance_to(at)
		if distance > radius or distance < inner or (inner < 0 and not _room.clear(at, point)):
			continue
		var group := intact[point]
		intact.erase(point)
		if group is MeshInstance3D:
			flying.append(Fracture.new(group, at.direction_to(point), _room, _crypt, _channel))
		else:
			flying.append(Flight.new(group, at.direction_to(point), _room, _crypt))
		_effects.mark(group.position, Color("352621"))
		_effects.add("dust", group.position, Vector3.ZERO, 0.43)
	for pillar in _pillars:
		var edge := at.clamp(pillar.position, pillar.end)
		var contact := Vector3(edge.x, _crypt.floor_height(edge) + 0.86, edge.y)
		_scatter(at, contact, radius, inner, "chips", pillar.get_center())
	for fire in _crypt.braziers:
		_scatter(at, fire, radius, inner, "embers", Vector2(fire.x, fire.z))


func _scatter(at: Vector2, source: Vector3, radius: float, inner: float, kind: String, key: Vector2) -> void:
	var point := Vector2(source.x, source.z)
	var distance := point.distance_to(at)
	if distance > radius or distance < inner or key in _cooldown:
		return
	_cooldown[key] = 0.38
	var push := point.direction_to(at)
	_effects.add(kind, source, Vector3(push.x, 0, push.y), 0.57)


func advance(delta: float) -> void:
	for i in range(flying.size() - 1, -1, -1):
		if flying[i].advance(delta):
			flying.remove_at(i)
	for key in _cooldown.keys():
		_cooldown[key] -= delta
		if _cooldown[key] <= 0:
			_cooldown.erase(key)
