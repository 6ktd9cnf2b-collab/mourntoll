extends RefCounted

const LIBRARY = preload("res://art/menagerie.glb")
const SKIN = preload("res://art/menagerie.gdshader")
const QUADRUPEDS := ["dark_wolf", "giant_rat", "slag_boar", "ash_drake"]
const CRAWLERS := ["thorn_widow", "ore_beetle", "salt_scorpion", "deep_kraken", "root_elder"]
# Drehpunkte der in Blender markierten Waffen, Kiefer und Schwingen.
const PIVOTS := {
	"black_knight": Vector3(0.4, 1.02, -0.3),
	"bridge_troll": Vector3(-0.88, 1.31, -0.47),
	"dark_wolf": Vector3(0, 0.74, -0.51),
	"giant_rat": Vector3(0, 0.41, -0.45),
	"salt_scorpion": Vector3(0, 0.42, 0.55),
	"shaft_bat": Vector3(0, 0.85, 0),
	"chain_penitent": Vector3(0.41, 0.98, -0.29),
	"plague_reeve": Vector3(0, 1.12, -0.34),
	"coin_eater": Vector3(0, 0.47, 0.16),
	"frost_serpent": Vector3(0, 1.22, -0.12),
	"slag_boar": Vector3(0, 0.82, -0.45),
	"ash_drake": Vector3(0, 0.89, 0.36),
}

var _stride := 0.0
var _angle := 0.21
var _flying := false
var _hops := false
var _bracing := false


func _init(f) -> void:
	f._material.shader = SKIN
	f._chest = f._part(f._hips, f.kind, Vector3.ZERO, LIBRARY)
	var bounds: AABB = f._chest.mesh.get_aabb()
	f.height = bounds.end.y
	f.pick_width = clampf(maxf(bounds.size.x, bounds.size.z) * 0.49 / f.height, 0.35, 0.97)
	f._chest.set_instance_shader_parameter("battle_worn", true)
	f._material.set_shader_parameter("weathered", true)
	f._material.set_shader_parameter("backlight", 0.12)
	f._material.set_shader_parameter("height", f.height)
	f._material.set_shader_parameter("pivot", PIVOTS.get(f.kind, Vector3.UP * f.height * 0.48))
	var gait := 0
	if f.kind in QUADRUPEDS:
		gait = 1
	elif f.kind in CRAWLERS:
		gait = 2
	elif f.kind == "frost_serpent":
		gait = 3
	elif f.kind in ["shaft_bat", "shard_witch", "coin_eater", "bog_toad", "wick_mother"]:
		gait = 4
	f._material.set_shader_parameter("gait", gait)
	var joint := 0
	match f.kind:
		"ash_drake", "shaft_bat":
			joint = 1
		"chain_penitent", "shard_witch", "deep_kraken":
			joint = 2
			_angle = 0.76 if f.kind == "chain_penitent" else 0.28
		"bog_toad":
			joint = 3
			_angle = 1.0
		"black_knight", "salt_scorpion", "bridge_troll", "plague_reeve":
			_angle = 0.65
		"coin_eater":
			_angle = 1.05
		"bell_golem":
			_angle = -0.37
		"wick_mother", "root_elder":
			_angle = 0.07
	f._material.set_shader_parameter("joint", joint)
	_flying = f.kind in ["shaft_bat", "shard_witch"]
	_hops = f.kind in ["coin_eater", "bog_toad"]


func pose(f, delta: float, walking: bool, distance: float, lift: float, impact: float) -> void:
	if f._time == 0.0:
		_stride = 0.0
	if walking:
		_stride += (distance if distance >= 0.0 else delta * 3.0) * (4.1 if _hops else 5.2)
	var step := sin(_stride) if walking else 0.0
	var drive := cos(_stride) if walking else 0.0
	var breath := sin(f._time * 2.6)
	var flap := sin(f._time * (11.0 if _flying else 3.0)) * 0.24 + lift * 0.19 - impact * 0.22
	var swing := _angle * (lift * 0.46 - impact) + breath * 0.018
	f._material.set_shader_parameter("motion", Vector4(step, swing, flap, drive))
	var bob := absf(step) * (0.25 if _hops else 0.035)
	if _flying:
		bob += 0.11 + sin(f._time * 5.5) * 0.085 + lift * 0.51 - impact * 0.07
	var fall: float = smoothstep(0.0, 1.0, f._fall)
	var offset := Vector3(step * 0.039, bob + lift * 0.073, 0.09 * lift - 0.32 * impact)
	f._hips.position = (offset + f._response.shift) * (1.0 - fall)
	f._hips.rotation = Vector3(0.013 * breath + 0.15 * lift - 0.22 * impact, 0.07 * step, step * 0.03)
	if f._response.active or _bracing:
		_bracing = f._response.active
		var turn: Vector3 = f._response.turn
		# Bei den einteiligen Modellen halten wir die unteren Gelenke im Shader fest.
		var anchor: Vector3 = Vector3.ZERO if _flying else f._response.shift
		f._material.set_shader_parameter("brace", Vector4(anchor.x, anchor.y, anchor.z, turn.y))
		f._hips.rotation += turn * (0.32 if _flying else 0.2)
	f._hips.rotation.z += fall * 1.35
	f._hips.scale = Vector3.ONE * (1.0 - fall * 0.78)
