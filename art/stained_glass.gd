extends MeshInstance3D

# Die Fensterrose und die beiden Spitzbögen liegen in der Fassadenebene.
# Die dunkle Rückseite scheint als Bleirute zwischen den Scheiben durch.
const OFFSET := 1.64
const LEAD := Color("111528")
const BRASS := Color("bc8947")
const HONEY := Color("ffcb68")
const JADE := Color("45b7ba")
const BLUE := Color("447ee7")
const LILAC := Color("845ebf")
const WINE := Color("97344a")

var _frame := Transform2D.IDENTITY
var _surface := SurfaceTool.new()


func _init() -> void:
	name = "StainedGlass"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.vertex_color_use_as_albedo = true
	glass.albedo_color = Color(1.21, 1.21, 1.21)
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface.set_material(glass)
	_frame = Transform2D(Vector2.RIGHT * 0.84, Vector2.DOWN * 0.84, Vector2(0, 3.67))
	_rose()
	_frame = Transform2D.IDENTITY
	for side: int in [-1, 1]:
		_lancet(OFFSET * side)
	mesh = _surface.commit()
	_surface.clear()


func _pane(points: PackedVector2Array, tint: Color, depth := 0.012) -> void:
	# Die einzelnen Gläser sind konvex.
	_surface.set_color(tint.srgb_to_linear())
	for i in range(2, points.size()):
		for j in [0, i - 1, i]:
			var p := _frame * points[j]
			_surface.add_vertex(Vector3(p.x, p.y, depth))


func _rose() -> void:
	# Kranz aus abwechselnd blauen und weinroten Gläsern.
	for i in 48:
		var step := TAU / 48.0
		var a := Vector2.from_angle(step * i)
		var b := Vector2.from_angle(step * (i + 1))
		_pane([Vector2.ZERO, a, b], LEAD, 0)
		_pane([a * 0.93, a, b, b * 0.93],
			BRASS if i % 4 else HONEY)
		var left := a.lerp(b, 0.12)
		var right := a.lerp(b, 0.88)
		_pane([left * 0.78, left * 0.90, right * 0.90,
			right * 0.78], BLUE if i % 4 >= 2 else WINE)
		_pane([Vector2.ZERO, a * 0.166, b * 0.166], HONEY)
	# Die Kelche teilen sich in zwei unterschiedlich helle Blütenblätter.
	for i in 12:
		var axis := Vector2.from_angle(i * TAU / 12)
		var offset := axis.orthogonal()
		var base := axis * 0.196
		var tip := axis * 0.729
		var color := JADE if i % 2 else LILAC
		for side: int in [-1, 1]:
			var edge := axis * 0.49 + offset * 0.114 * side
			_pane([base, edge, tip], color.darkened(0.23) if side < 0 else color)
		var gap := axis.rotated(PI / 12)
		var center := gap * 0.656
		var wing := gap.orthogonal() * 0.077
		_pane([center - gap * 0.12, center + wing, center + gap * 0.094, center - wing],
			HONEY if i % 2 else BLUE)


func _lancet(x: float) -> void:
	var p := Vector2(x, 1.15)
	_pane([p + Vector2(-0.334, 0), p + Vector2(0.334, 0), p + Vector2(0.334, 1.21),
		p + Vector2(0, 1.66), p + Vector2(-0.334, 1.21)], LEAD, 0.0)
	for side: int in [-1, 1]:
		var sill := p + Vector2(side * 0.163, 0.06)
		for j in 5:
			var c := sill + Vector2.DOWN * (0.11 + j * 0.22)
			var a := Vector2(0.125, 0)
			var b := Vector2(0, 0.094)
			_pane([c + a, c + b, c - a, c - b], BLUE if j % 2 else LILAC)
			for k: int in [-1, 1]:
				var edge := c + Vector2(0, k * 0.098)
				_pane([edge, edge + a, c + a], JADE if j % 2 else WINE)
				_pane([edge, edge - a, c - a], HONEY if j == 2 else BLUE)
		var top := p + Vector2(0, 1.194)
		_pane([top + Vector2(0.012 * side, 0), top + Vector2(0.265 * side, 0),
			top + Vector2(0.012 * side, 0.36)], HONEY)
