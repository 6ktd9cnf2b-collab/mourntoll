extends MultiMeshInstance3D

const Powder = preload("res://game/powder.gd")
const Channel = preload("res://game/channel.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Fracture = preload("res://art/fracture.gd")
const Shapes = preload("res://art/prop_shapes.gd")
const Room = preload("res://game/room.gd")
const Crypt = preload("res://art/crypt.gd")
const Effects = preload("res://art/battle_effects.gd")
const Village = preload("res://art/village.gd")
const Wrath = preload("res://game/wrath.gd")

signal broken(slot: int, point: Vector2)

const WALL_FIRST := preload("res://game/container_loot.gd").SLOTS

var intact: Dictionary[Vector2, MeshInstance3D] = {}
var flying: Array[Fracture] = []
var _channel: Channel
var _room: Room
var _crypt: Crypt
var _effects: Effects
var _pillars: Array[Rect2] = []
var _cooldown: Dictionary[Vector2, float] = {}


func _init() -> void:
	var patch := PlaneMesh.new()
	patch.size = Vector2.ONE
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://art/contact.gdshader")
	material_override = shade
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.mesh = patch
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.visible_instance_count = 0


func reset() -> void:
	_channel = null
	_room = null
	_crypt = null
	_effects = null
	intact.clear()
	multimesh.visible_instance_count = 0
	flying.clear()
	_pillars.clear()
	_cooldown.clear()
	for child in get_children():
		child.free()


func build(crypt: Crypt, effects: Effects, room: Room, seed_value: int, _entry: Vector2, stairs: Vector2,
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
	var limit := WALL_FIRST if room.hall else 10
	var wild := room.hall != null and not room.hall.expedition.is_empty()
	if wild:
		limit = 6 if room.variant == Dungeon.CACHE else 9
	# Die Wahl der Tür oder eine geladene Heldenposition darf die
	# Nummern nicht verschieben. Auch später geöffnete Wege freihalten.
	var arrivals := PackedVector2Array()
	if stairs.x < 0:
		arrivals.append(Dungeon.START)
	for door in Dungeon.DIRECTIONS:
		arrivals.append(room.arrival(door))
	for i in 100:
		var angle := i * 2.4 + rng.randf_range(-0.2, 0.2)
		var point := Vector2.from_angle(angle) * rng.randf_range(2.0, 8.6 if room.hall else 5.7)
		if not room.walkable(point) or point.distance_to(stairs) < 4.1 or _near(arrivals, point):
			continue
		if channel and (channel.reserved(point) or _near(PackedVector2Array(Powder.POINTS), point)):
			continue
		if crypt.floor_height(point) > 0 or intact.keys().any(func(p): return point.distance_to(p) < 1.65):
			continue
		var kind: String = Shapes.KINDS[intact.size() % Shapes.KINDS.size()]
		if wild:
			kind = _remnant(room.hall.expedition, intact.size())
		# Keine zusätzliche Ziehung aus dem Generator für Standorte und Drehungen.
		var variant := hash([seed_value, point]) % 4 if kind in ["crate", "barrel"] else 0
		var frame := Transform3D(Basis(Vector3.UP, rng.randf_range(0.18, 1.28)), Vector3(point.x, 0, point.y))
		_place(kind, variant, frame, intact.size())
		if intact.size() == limit:
			break
	_barrels(crypt.barrels, WALL_FIRST)
	_contacts()


func _near(arrivals: PackedVector2Array, point: Vector2) -> bool:
	for arrival in arrivals:
		if arrival.distance_to(point) < 1.35:
			return true
	return false


func town(village: Village, effects: Effects) -> void:
	_effects = effects
	_barrels(village.barrels, 0)
	_contacts()


func _barrels(sites: Array[Shapes.Cask], first: int) -> void:
	for i in sites.size():
		var cask := sites[i]
		_place("barrel", cask.variant, cask.frame, first + i)


# Die Standorte bleiben bis zum Raumwechsel fest. Nach einem Treffer
# genügt ein gemeinsamer Durchlauf für alle noch intakten Requisiten.
func _contacts() -> void:
	if multimesh.visible_instance_count == intact.size():
		return
	if multimesh.instance_count < intact.size():
		multimesh.instance_count = intact.size()
	var i := 0
	for point in intact:
		var model := intact[point]
		var size := model.get_aabb().size
		# Der weiche Rand reicht über den Sockel und liegt über den Messingeinlagen.
		var span := Basis.from_scale(Vector3(2.62 * size.x, 1, 2.62 * size.z))
		var patch := Transform3D(span, Vector3.UP * 0.016)
		multimesh.set_instance_transform(i, model.transform * patch)
		i += 1
	multimesh.visible_instance_count = i


func _place(kind: String, variant: int, frame: Transform3D, slot: int) -> void:
	var group := Shapes.create(self, kind, variant)
	group.set_meta("variant", variant)
	group.set_meta("kind", kind)
	if kind in ["crate", "barrel"]:
		group.set_meta("slot", slot)
	group.transform = frame
	intact[Vector2(frame.origin.x, frame.origin.z)] = group


func restore(mask: int) -> void:
	for point in intact.keys():
		var group := intact[point]
		if group.has_meta("slot") and mask & (1 << int(group.get_meta("slot"))):
			group.free()
			intact.erase(point)
	_contacts()


func container_at(camera: Camera3D, cursor: Vector2) -> Vector2:
	var origin := camera.project_ray_origin(cursor)
	var direction := camera.project_ray_normal(cursor)
	var nearest := INF
	var result := Vector2.INF
	for point in intact:
		var model := intact[point]
		if not model.has_meta("slot"):
			continue
		var local := model.global_transform.affine_inverse()
		var hit: Variant = model.get_aabb().intersects_ray(local * origin, local.basis * direction)
		if hit != null:
			var distance := origin.distance_squared_to(model.global_transform * Vector3(hit))
			if distance < nearest:
				nearest = distance
				result = point
	return result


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
	_contacts()


func resonate(wave: Wrath, previous: float) -> void:
	if previous < wave.elapsed:
		var speed := Wrath.RANGE / Wrath.DURATION
		strike(wave.origin, speed * wave.elapsed, speed * previous)


func shatter(point: Vector2, attacker: Vector2) -> void:
	if not intact.has(point) or (_room and not _room.clear(attacker, point)):
		return
	var slot := _break(point, attacker)
	_contacts()
	if slot >= 0:
		broken.emit(slot, point)


func _break(point: Vector2, attacker: Vector2) -> int:
	var group := intact[point]
	intact.erase(point)
	flying.append(Fracture.new(group, attacker.direction_to(point), _room, _crypt, _channel))
	_effects.mark(group.position, Color("352621"))
	_effects.add("dust", group.position, Vector3.ZERO, 0.43)
	return group.get_meta("slot", -1)


func strike(at: Vector2, radius: float, inner := -1.0) -> void:
	var hits: Dictionary[int, Vector2] = {}
	for point: Vector2 in intact.keys():
		var distance := point.distance_to(at)
		if distance > radius or distance < inner or (inner < 0 and _room and not _room.clear(at, point)):
			continue
		var slot := _break(point, at)
		if slot >= 0:
			hits[slot] = point
	_contacts()
	for pillar in _pillars:
		var edge := at.clamp(pillar.position, pillar.end)
		var contact := Vector3(edge.x, _crypt.floor_height(edge) + 0.86, edge.y)
		_scatter(at, contact, radius, inner, "chips", pillar.get_center())
	if _crypt:
		for fire in _crypt.braziers:
			_scatter(at, fire, radius, inner, "embers", Vector2(fire.x, fire.z))
	# Das Ablegen von Beute kann benachbarte Requisiten beseitigen.
	for slot in hits:
		broken.emit(slot, hits[slot])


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
