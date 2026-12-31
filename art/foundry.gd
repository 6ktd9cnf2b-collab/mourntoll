extends RefCounted

const CAST_IRON := Color("292933")
const STEEL := Color("626573")
const WORN := Color("c2af8d")
const BRONZE := Color("be7438")
const LINING := Color("873923")
const WHITE_HEAT := Color("ff9942")


static func cover(f, base: Vector3) -> void:
	# Aufgebrochene Gussform. Der helle Formstoff fasst den dunklen
	# Glockenabdruck ein. Die beiden Hälften halten Stahlbügel zusammen.
	f._box(base + Vector3.UP * 0.14, Vector3(1.5, 0.28, 1.5), CAST_IRON)
	f._box(base + Vector3.UP * 0.95, Vector3(1.36, 1.4, 1.28), BRONZE)
	for height: float in [0.35, 1.57]:
		f._box(base + Vector3.UP * height, Vector3(1.47, 0.12, 1.38), STEEL)
	for side: int in [-1, 1]:
		f._box(base + Vector3(side * 0.59, 0.95, 0), Vector3(0.13, 1.55, 1.48), CAST_IRON)
		for height: float in [0.4, 0.97, 1.52]:
			f._stone(base + Vector3(side * 0.59, height, 0.74), Vector3.ONE * 0.086,
				WORN, Basis(Vector3.BACK, PI / 4))
		f._box(base + Vector3(side * 0.66, 0.97, 0), Vector3(0.18, 1.46, 0.17), CAST_IRON)
		f._box(base + Vector3(0, 1.66, side * 0.43), Vector3(1.39, 0.09, 0.14), WORN)
	for i in 12:
		var width := 0.08 if i > 9 else 0.22 + 0.24 * pow(1.0 - i * 0.1, 3)
		var center := base + Vector3(0, 0.455 + i * 0.093, 0.645)
		f._box(center, Vector3(width * 2, 0.095, 0.04), CAST_IRON)
		for side: int in [-1, 1]:
			f._box(center + Vector3(side * (0.53 + width) * 0.5, 0, 0), Vector3(0.53 - width, 0.095, 0.134), WORN)


static func pour(f, base: Vector3) -> void:
	# Die Kippachse verläuft quer zum Ausguss. Von der Kamera aus liegen
	# das Handrad rechts und der fallende Strahl links vor dem Gestell.
	var pivot := base + Vector3(-0.04, 2.14, -0.12)
	_frame(f, base)
	_wheel(f, pivot + Vector3.RIGHT * 0.695)
	_ladle(f, pivot)
	var lip := pivot + Vector3(0, -0.045, 0.44)
	var pool := base + Vector3(-0.26, 0.66, 0.54)
	_mould(f, base)
	_stream(f, lip, pool)


static func _frame(f, base: Vector3) -> void:
	f._box(base + Vector3(0, 0.4, 0), Vector3(1.46, 0.16, 1.46), CAST_IRON)
	f._box(base + Vector3(0, 3.21, -0.49), Vector3(1.46, 0.24, 0.29), STEEL)
	for y: float in [3.09, 3.33]:
		f._box(base + Vector3(0, y, -0.49), Vector3(1.48, 0.06, 0.34), CAST_IRON)
	for side: int in [-1, 1]:
		var post := base + Vector3(side * 0.545, 0, -0.48)
		f._box(post + Vector3.UP * 1.78, Vector3(0.21, 2.7, 0.25), CAST_IRON)
		f._box(post + Vector3(0, 3.27, 0.17), Vector3(0.26, 0.22, 0.65), STEEL)
		f._box(post + Vector3.UP * 3.38, Vector3(0.3, 0.1, 0.31), BRONZE)
		for height: float in [0.59, 2.13, 3.0]:
			var collar := post + Vector3.UP * height
			f._box(collar, Vector3(0.31, 0.18, 0.34), STEEL)
			for offset: float in [-0.08, 0.08]:
				f._box(collar + Vector3(offset, 0, 0.18), Vector3.ONE * 0.063, WORN, PI / 4)
		var lift := post + Vector3.BACK * 0.36
		f._box(lift + Vector3.UP * 0.95, Vector3(0.244, 0.98, 0.244), STEEL, PI / 4)
		f._box(lift + Vector3.UP * 1.77, Vector3(0.116, 0.73, 0.116), WORN, PI / 4)
		for height: float in [0.56, 1.27, 1.42]:
			f._box(lift + Vector3.UP * height, Vector3(0.27, 0.075, 0.27), BRONZE, PI / 4)
		f._box(lift + Vector3.UP * 2.14, Vector3(0.15, 0.23, 0.27), STEEL)
		f._box(lift + Vector3.UP * 2.14, Vector3(0.38, 0.14, 0.14), BRONZE, 0)
		_chain(f, lift + Vector3(0, 2.24, 0.08))


static func _chain(f, anchor: Vector3) -> void:
	for i in 7:
		var link := anchor + Vector3.UP * (0.078 + 0.138 * i)
		var frame := Basis(Vector3.UP, i * PI / 2)
		for side: int in [-1, 1]:
			f._stone(link + frame.x * side * 0.048, Vector3(0.033, 0.18, 0.033), STEEL, frame)
			f._stone(link + frame.y * side * 0.087, Vector3(0.119, 0.032, 0.036), WORN, frame)


static func _wheel(f, center: Vector3) -> void:
	# Der Radkranz sitzt auf der rechten Stirnseite der Welle.
	for i in 18:
		var frame := Basis(Vector3.RIGHT, TAU * i / 18)
		var rim := center + frame.y * 0.465
		f._stone(rim, Vector3(0.09, 0.082, 0.18), BRONZE, frame)
		if i % 3 == 0:
			f._stone(center + frame.y * 0.24, Vector3(0.06, 0.46, 0.058), WORN, frame)
			f._stone(rim + frame.x * 0.053, Vector3.ONE * 0.059, STEEL, frame)
	f._box(center, Vector3(0.144, 0.225, 0.225), CAST_IRON)
	f._stone(center + Vector3.RIGHT * 0.074, Vector3(0.039, 0.143, 0.143),
		WORN, Basis(Vector3.RIGHT, PI / 4))


static func _ladle(f, pivot: Vector3) -> void:
	var tilt := Basis(Vector3.RIGHT, 0.87)
	f._stone(pivot - tilt.y * 0.4, Vector3(0.61, 0.08, 0.61), CAST_IRON, tilt)
	for i in 12:
		var frame := tilt * Basis(Vector3.UP, TAU * i / 12)
		var stave := pivot + frame.z * 0.387
		f._stone(stave, Vector3(0.216, 0.81, 0.093), CAST_IRON, frame)
		f._stone(stave - frame.z * 0.049, Vector3(0.19, 0.8, 0.024), LINING, frame)
		for y: float in [-0.29, 0.19]:
			var band := stave + frame.y * y + frame.z * 0.057
			f._stone(band, Vector3(0.25, 0.093, 0.058), STEEL, frame)
			f._stone(band + frame.z * 0.035, Vector3.ONE * 0.046, BRONZE, frame)
		if i != 0:
			f._stone(stave + frame.y * 0.408, Vector3(0.252, 0.092, 0.162), WORN, frame)
	# Die Oberfläche der Schmelze bleibt beim Kippen waagerecht.
	for i in range(-4, 5):
		var span := 0.524 * sqrt(1.0 - (i / 4.65) ** 2)
		var start := maxf(-0.415, -0.05 - span)
		var end := span - 0.05
		var point := pivot + Vector3(i * 0.074, -0.069, (start + end) * 0.5)
		f._box(point, Vector3(0.075, 0.055, end - start), f.EMBER)
	for side: int in [-1, 1]:
		var lip := pivot + Vector3(0.14 * side, -0.042, 0.486)
		f._stone(lip, Vector3(0.057, 0.117, 0.241), BRONZE, Basis(Vector3.RIGHT, 0.24))


static func _mould(f, base: Vector3) -> void:
	var pan := base + Vector3(-0.09, 0.55, 0.423)
	f._box(pan, Vector3(1.24, 0.18, 0.614), CAST_IRON)
	f._box(pan + Vector3.UP * 0.097, Vector3(1.069, 0.036, 0.463), f.EMBER)
	for side: int in [-1, 1]:
		f._box(pan + Vector3(side * 0.58, 0.096, 0), Vector3(0.09, 0.145, 0.615), STEEL)
		f._box(pan + Vector3(0, 0.096, side * 0.27), Vector3(1.087, 0.14, 0.09), LINING)
	for i in range(-2, 3):
		f._box(pan + Vector3(i * 0.24, 0.031, 0.269), Vector3(0.069, 0.256, 0.111), BRONZE)


static func _stream(f, lip: Vector3, pool: Vector3) -> void:
	# Fallparabel mit schmaler werdendem Querschnitt bis zum Aufprall.
	var start := lip
	for i in range(1, 10):
		var t := i / 9.0
		var end := lip.lerp(pool, t)
		end.y = lerpf(lip.y, pool.y, t * t)
		var frame := Basis(Quaternion(Vector3.DOWN, start.direction_to(end)))
		var width := lerpf(0.197, 0.128, t)
		var length := start.distance_to(end) + 0.036
		var center := start.lerp(end, 0.5)
		f._stone(center, Vector3(width, length, width), f.EMBER, frame)
		f._stone(center + frame.x * width * 0.48, Vector3(0.022, length, width * 0.51), WHITE_HEAT, frame)
		start = end
	f._box(pool, Vector3(0.27, 0.105, 0.235), WHITE_HEAT, 0.2)
	for i in 7:
		var step := Vector3.RIGHT.rotated(Vector3.UP, i * 0.45)
		var drop := pool + step * (0.135 + 0.05 * (i % 3))
		f._stone(drop + Vector3.UP * (0.085 + 0.11 * (i % 3)), Vector3(0.041, 0.088, 0.041),
			f.EMBER, Basis(Quaternion(Vector3.UP, (step + Vector3.UP).normalized())))
