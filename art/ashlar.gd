extends RefCounted

const MASONRY = preload("res://art/masonry.gdshader")
const SURFACES = preload("res://art/surfaces.png")

static var _grain: ImageTexture


static func grain() -> ImageTexture:
	if not _grain:
		var noise := FastNoiseLite.new()
		noise.seed = 1873
		noise.frequency = 0.052
		noise.fractal_gain = 0.65
		var image := noise.get_seamless_image(512, 512)
		image.generate_mipmaps()
		_grain = ImageTexture.create_from_image(image)
	return _grain


static func material(shader := MASONRY) -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = shader
	surface.set_shader_parameter("grain", grain())
	surface.set_shader_parameter("surfaces", SURFACES)
	return surface


static func build() -> ArrayMesh:
	return preload("res://art/models.gd").mesh(preload("res://art/halls.glb"), "Ashlar")
