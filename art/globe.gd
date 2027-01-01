extends ColorRect

const GLASS = preload("res://art/globe.gdshader")
const ORBS = preload("res://art/nebelsilber/orbs.png")
const Tracery = preload("res://art/tracery.gd")

var _glass := ShaderMaterial.new()
var _last := Vector2i(-1, -1)


func _init(id: String) -> void:
	name = id
	mouse_filter = MOUSE_FILTER_IGNORE
	_glass.shader = GLASS
	_glass.set_shader_parameter("orbs", ORBS)
	_glass.set_shader_parameter("mana", id == "Mana")
	material = _glass
	var twigs := TextureRect.new()
	twigs.mouse_filter = MOUSE_FILTER_IGNORE
	twigs.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var trim := AtlasTexture.new()
	trim.atlas = Tracery.SILVER
	trim.region = Rect2(360, 312, 804, 666)
	twigs.texture = trim
	twigs.flip_h = id == "Mana"
	add_child(twigs)
	twigs.anchor_left = -0.42
	twigs.anchor_right = 1.42
	twigs.anchor_top = -0.24
	twigs.anchor_bottom = 1.28


func fill(title: String, current: int, maximum: int) -> void:
	if _last == Vector2i(current, maximum):
		return
	_last = Vector2i(current, maximum)
	_glass.set_shader_parameter("level", clampf(float(current) / maxi(1, maximum), 0.0, 1.0))
	accessibility_name = "%s · %d von %d" % [title, current, maximum]
