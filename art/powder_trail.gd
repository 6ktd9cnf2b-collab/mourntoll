extends Node3D

const Powder = preload("res://game/powder.gd")
const Shapes = preload("res://art/prop_shapes.gd")
const MARK = preload("res://art/powder_trail.gdshader")

var barrels: Dictionary[int, MeshInstance3D] = {}
var marks: Array[MeshInstance3D] = []


func _init() -> void:
	for i in Powder.POINTS.size():
		var p: Vector2 = Powder.POINTS[i]
		var at := Vector3(p.x, 0, p.y)
		var cask := i in Powder.CASKS
		if cask:
			var model := Shapes.create(self, "barrel", 2)
			model.position = at
			barrels[i] = model
			var sign := Label3D.new()
			sign.font = preload("res://art/fonts/Mourntoll-Glockenguss.ttf")
			sign.text = "◆ ! ◆"
			sign.position.y = 1.45
			sign.pixel_size = 0.008
			sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sign.font_size = 56
			sign.outline_size = 15
			sign.modulate = Color("ffdfa0")
			model.add_child(sign)
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * Powder.RADIUS * 2 if cask else Powder.SIZE
		var material := ShaderMaterial.new()
		material.shader = MARK
		material.set_shader_parameter("cask", cask)
		plane.material = material
		var mark := MeshInstance3D.new()
		mark.mesh = plane
		mark.position = at + Vector3.UP * 0.035
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mark)
		marks.append(mark)


func sync(fire: Powder, bright: bool) -> void:
	visible = fire != null
	if not visible:
		return
	for i in marks.size():
		if i in barrels:
			barrels[i].visible = not fire.spent(i)
		marks[i].visible = not fire.spent(i) and (i not in barrels or fire.burning(i))
		var material := marks[i].mesh.surface_get_material(0) as ShaderMaterial
		material.set_shader_parameter("phase", fire.progress(i) if fire.burning(i) else -1.0)
		material.set_shader_parameter("bright", bright)


func pick(camera: Camera3D, cursor: Vector2) -> Vector2:
	if is_visible_in_tree():
		for i in barrels:
			var barrel := barrels[i]
			if not barrel.visible:
				continue
			var local := barrel.global_transform.affine_inverse()
			if barrel.get_aabb().intersects_ray(local * camera.project_ray_origin(cursor),
					local.basis * camera.project_ray_normal(cursor)) != null:
				return Powder.POINTS[i]
	return Vector2.INF
