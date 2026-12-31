extends RefCounted

# UV enthält Rauheit und Metallanteil. Die Textur folgt stattdessen den
# lokalen Modellkoordinaten, auch an den beweglichen Gelenken.
const RAIMENT = preload("res://art/raiment.gdshader")

static var _weave: ImageTexture


# Alle Figuren teilen die Körnung. Für Treffer braucht jeder Kämpfer
# ein eigenes Material, damit sein Aufleuchten lokal bleibt.
static func raiment(shader := RAIMENT) -> ShaderMaterial:
	if not _weave:
		var noise := FastNoiseLite.new()
		noise.seed = 1873
		noise.frequency = 0.15
		var grain := noise.get_seamless_image(256, 256)
		grain.generate_mipmaps()
		_weave = ImageTexture.create_from_image(grain)
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("weave", _weave)
	return material
