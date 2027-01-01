extends SceneTree

# Godot --headless --script tools/fissures.gd
# Die Abstände zur Bruchmitte liefern im Shader tiefe Fugen und helle Lippen.
const SIZE := 1536
var _rng := RandomNumberGenerator.new()
var _map := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_L8)


func _initialize() -> void:
	_rng.seed = 1873
	for i in 18:
		var origin := Vector2(_rng.randf(), _rng.randf()) * SIZE
		var radius := _rng.randf_range(3.1, 8.5)
		var angle := _rng.randf() * TAU
		for side: int in [0, 1]:
			_branch(origin, angle + side * PI, _rng.randi_range(10, 26), radius)
	quit(_map.save_png("res://art/fissures.png"))


func _branch(at: Vector2, angle: float, count: int, radius: float) -> void:
	for i in count:
		var width := radius * (1.0 - 0.81 * i / count)
		var direction := angle + _rng.randf_range(-0.88, 0.88)
		var end := at + Vector2.from_angle(direction) * _rng.randf_range(7.0, 29.0)
		var kink := at.lerp(end, 0.5) + Vector2.from_angle(direction + PI / 2) * _rng.randf_range(-4, 4)
		_score(at, kink, width)
		_score(kink, end, width * _rng.randf_range(0.65, 1.24))
		if width > 2.5 and _rng.randf() < 0.24:
			_branch(end, angle + _rng.randf_range(0.68, 1.31) * (-1 if i % 2 else 1),
				_rng.randi_range(3, 10), width * 0.58)
		at = end
		angle += _rng.randf_range(-0.23, 0.23)


func _score(a: Vector2, b: Vector2, radius: float) -> void:
	var low := (a.min(b) - Vector2.ONE * radius).floor()
	var high := (a.max(b) + Vector2.ONE * radius).ceil()
	for y in range(int(low.y), int(high.y)):
		for x in range(int(low.x), int(high.x)):
			var p := Vector2(x, y)
			var near := Geometry2D.get_closest_point_to_segment(p, a, b)
			var height := 1.0 - p.distance_to(near) / radius
			# Über den Rand weiterzeichnen, damit der Bruch nahtlos anschließt.
			var pixel := Vector2i(posmod(x, SIZE), posmod(y, SIZE))
			if height > _map.get_pixelv(pixel).r:
				_map.set_pixelv(pixel, Color(height, height, height))
