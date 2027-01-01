extends TextureRect

# Nur die explizite Spielpause hält auch die 3D-Umgebung an. Das HUD
# und seine Dialoge bleiben im normalen Fenster und reagieren weiter.
var _source: Camera3D
var _pause: Control
var _mixer: Control
var _frame: SubViewport
var _scenery: Array[Node]
var _modes: Array[ProcessMode] = []


func _init(camera: Camera3D, pause: Control, mixer: Control, scenery: Array[Node]) -> void:
	name = "PauseBackground"
	_source = camera
	_pause = pause
	_mixer = mixer
	_scenery = scenery
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	z_index = -1
	hide()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	# Beim Wechsel ins Tonmenü schließt der erste Dialog vor dem Öffnen
	# des zweiten. Erst nach beiden Signalen über das Freigeben entscheiden.
	_pause.visibility_changed.connect(_sync, CONNECT_DEFERRED)
	_mixer.visibility_changed.connect(_sync, CONNECT_DEFERRED)
	get_viewport().size_changed.connect(_sync, CONNECT_DEFERRED)


func _sync() -> void:
	if not is_inside_tree():
		return
	var stage := get_viewport()
	if not _pause.is_visible_in_tree() and not (_frame and _mixer.is_visible_in_tree()):
		if _frame:
			_resume()
			hide()
			texture = null
			_frame.queue_free()
			_frame = null
		return
	# Bei Canvas-Skalierung ist das logische HUD kleiner als das Renderziel.
	var pixels := (stage as Window).size if stage is Window else (stage as SubViewport).size
	if pixels.x < 2 or pixels.y < 2:
		return
	if not _frame:
		if stage.disable_3d or stage.get_camera_3d() != _source:
			return
		_frame = SubViewport.new()
		_frame.msaa_3d = stage.msaa_3d
		_frame.positional_shadow_atlas_size = stage.positional_shadow_atlas_size
		_frame.size = pixels
		add_child(_frame)
		_frame.add_child(Camera3D.new())
		texture = _frame.get_texture()
		# Glocke und Dorfbewohner setzen ihre Bewegung am selben Punkt fort.
		for node in _scenery:
			_modes.append(node.process_mode)
			node.process_mode = PROCESS_MODE_DISABLED
		stage.disable_3d = true
		show()
	elif _frame.size == pixels:
		return
	else:
		_frame.size = pixels
	var camera := _frame.get_camera_3d()
	camera.set_orthogonal(_source.size, _source.near, _source.far)
	camera.projection = _source.projection
	camera.fov = _source.fov
	camera.cull_mask = _source.cull_mask
	camera.global_transform = _source.get_camera_transform()
	_frame.render_target_update_mode = SubViewport.UPDATE_ONCE


func _resume() -> void:
	get_viewport().disable_3d = false
	for i in _modes.size():
		if is_instance_valid(_scenery[i]):
			_scenery[i].process_mode = _modes[i]
	_modes.clear()


func _exit_tree() -> void:
	if _frame:
		_resume()
