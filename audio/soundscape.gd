extends Node

signal bell

const Effects = preload("res://audio/effects.gd")

var muted := false:
	set(value):
		if muted == value:
			return
		muted = value
		if muted:
			_silence()
		elif _active:
			_players[&"room"].play()

var _players: Dictionary[StringName, AudioStreamPlayer3D] = {}
var _listener := AudioListener3D.new()
var _active := false
var _source := Vector2.ZERO
var _ring_in := 0.0
var _depth := 0


func _ready() -> void:
	_listener.name = "Listener"
	_listener.rotation.y = PI / 4
	add_child(_listener)
	for cue: StringName in Effects.PROFILE:
		var player := AudioStreamPlayer3D.new()
		player.name = cue
		player.stream = Effects.clip(cue)
		player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		player.max_polyphony = 1
		add_child(player)
		_players[cue] = player


func enter_room(bell_position: Vector2, depth := 0) -> void:
	stop()
	_depth = depth
	_source = bell_position
	_ring_in = 0.7
	_active = true
	_listener.make_current()
	if not muted:
		_players[&"room"].play()


func stop() -> void:
	_active = false
	_silence()
	if _listener.is_current():
		_listener.clear_current()


func defeat(position: Vector2) -> void:
	_silence()
	play(&"hit", position)
	_active = false


func _silence() -> void:
	for player in _players.values():
		player.stop()


func listen(hero_position: Vector2) -> void:
	_listener.position = Vector3(hero_position.x, 1.6, hero_position.y)
	_players[&"room"].position = _listener.position
	for player in _players.values():
		if player.playing:
			_set_volume(player)


func play(cue: StringName, source: Vector2) -> void:
	if muted or not _active:
		return
	var player := _players[cue]
	player.position = Vector3(source.x, 0, source.y)
	_set_volume(player)
	player.play()


func _set_volume(player: AudioStreamPlayer3D) -> void:
	var distance := player.position.distance_to(_listener.position)
	var attenuation := 0.12
	if player == _players[&"bell"]:
		attenuation /= 1.0 + _depth * 0.65
	player.volume_linear = 1.0 / (1.0 + distance * attenuation)


func _process(delta: float) -> void:
	if not _active or not _source.is_finite():
		return
	_ring_in -= delta
	if _ring_in <= 0.0:
		_ring_in = 10.0 - 2.0 * _depth
		strike(_source)


func strike(source: Vector2) -> void:
	play(&"bell", source)
	bell.emit()
