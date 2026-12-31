extends RefCounted

const Models = preload("res://art/models.gd")
const Channel = preload("res://game/channel.gd")
const Room = preload("res://game/room.gd")
const Crypt = preload("res://art/crypt.gd")
static var _clips := {}
var age := 0.0
var _clip: Animation
var _pieces: Array[Shard] = []


class Shard:
	var node: MeshInstance3D
	var position: int
	var rotation: int
	var correction: Vector3


# Ein intaktes Modell braucht nur einen Zeichenaufruf. Erst beim Treffer
# treten die einzelnen Blender-Teile mit ihren eigenen Drehpunkten an seine Stelle.
func _init(group: MeshInstance3D, impulse: Vector2, room: Room, crypt: Crypt, channel: Channel) -> void:
	var library: PackedScene = group.get_meta("library")
	if not _clips.has(library):
		var source := library.instantiate()
		_clips[library] = source.get_node("AnimationPlayer").get_animation("Scene")
		source.free()
	_clip = _clips[library]
	group.mesh = null
	var prefix: String = group.get_meta("model") + "_"
	var point := Vector2(group.position.x, group.position.z)
	for i in _clip.get_track_count():
		if _clip.track_get_type(i) != Animation.TYPE_POSITION_3D:
			continue
		var path := _clip.track_get_path(i)
		if not String(path).begins_with(prefix):
			continue
		var piece := Shard.new()
		piece.node = Models.place(group, library, path.get_name(0), Vector3.ZERO)
		piece.position = i
		piece.rotation = _clip.find_track(path, Animation.TYPE_ROTATION_3D)
		var end := _clip.position_track_interpolate(i, _clip.length)
		var delta := group.basis * end
		var target := point + Vector2(delta.x, delta.z) + impulse * 0.46
		if room:
			if not room.walkable(point):
				# Randfässer stehen in der schmalen Fuge vor der Wand. Die
				# Dauben brauchen hier weniger Abstand als eine Spielfigur.
				var inset := room.bounds.grow(-0.19)
				target = target.clamp(inset.position, inset.end)
				if not room.clear(point, target):
					target = point
			elif not room.can_step(point, target):
				target = point
			if channel and channel.reserved(target):
				target = point
		else:
			# Vor Hauswand und Zaun prallen die Trümmer zum Dorfplatz zurück.
			target = target.clamp(Vector2(-5.65, -5.65), Vector2(5.65, 5.65))
		var floor_y := crypt.floor_height(target) if crypt else 0.0
		var rest := Vector3(target.x, floor_y + delta.y, target.y)
		piece.correction = group.transform.affine_inverse() * rest - end
		_pieces.append(piece)
	advance(0.0)


func advance(delta: float) -> bool:
	age = minf(_clip.length, age + delta)
	var drift := minf(1, age / (_clip.length * 0.83))
	for piece in _pieces:
		var at := _clip.position_track_interpolate(piece.position, age)
		var spin := _clip.rotation_track_interpolate(piece.rotation, age)
		piece.node.transform = Transform3D(Basis(spin), at + piece.correction * drift)
	return age >= _clip.length
