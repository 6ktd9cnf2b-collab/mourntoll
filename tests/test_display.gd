extends RefCounted


func run(check: Callable) -> void:
	var mode := "display/window/size/mode"
	var mac := PackedStringArray(["macos", "template"])
	var editor := PackedStringArray(["macos", "editor", "editor_runtime"])
	var other := PackedStringArray(["linux", "template"])
	var setting := ProjectSettings.get_setting_with_override_and_custom_features
	check.call(setting.call("application/run/max_fps", mac) == 60
		and setting.call("physics/common/physics_ticks_per_second", mac) == 60,
		"Die Ausgabe ist auf 60 Bilder pro Sekunde begrenzt, die Simulation bleibt bei 60 Hz")
	check.call(setting.call("rendering/anti_aliasing/quality/msaa_3d", mac) == Viewport.MSAA_4X
		and setting.call("rendering/scaling_3d/scale", mac) == 1.0,
		"Die 3D-Ansicht behält vierfache Kantenglättung und volle Auflösung")
	check.call(setting.call(mode, mac) == Window.MODE_FULLSCREEN, "macOS startet im nativen Vollbild")
	check.call(setting.call(mode, editor) == Window.MODE_WINDOWED, "Der Editor behält den Fensterstart")
	check.call(setting.call(mode, other) == Window.MODE_WINDOWED, "Andere Exporte behalten den Fensterstart")
	check.call(setting.call("display/window/dpi/allow_hidpi", mac)
		and setting.call("display/window/stretch/mode", mac) == "canvas_items"
		and setting.call("display/window/stretch/aspect", mac) == "expand",
		"Retina rendert in Displayauflösung und skaliert das HUD ohne Beschnitt")
