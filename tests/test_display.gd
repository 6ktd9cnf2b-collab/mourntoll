extends RefCounted


func run(check: Callable) -> void:
	var mode := "display/window/size/mode"
	var mac := PackedStringArray(["macos", "template"])
	var editor := PackedStringArray(["macos", "editor", "editor_runtime"])
	var other := PackedStringArray(["linux", "template"])
	var setting := ProjectSettings.get_setting_with_override_and_custom_features
	check.call(setting.call(mode, mac) == Window.MODE_FULLSCREEN, "macOS startet im nativen Vollbild")
	check.call(setting.call(mode, editor) == Window.MODE_WINDOWED, "Der Editor behält den Fensterstart")
	check.call(setting.call(mode, other) == Window.MODE_WINDOWED, "Andere Exporte behalten den Fensterstart")
	check.call(setting.call("display/window/dpi/allow_hidpi", mac)
		and setting.call("display/window/stretch/mode", mac) == "canvas_items"
		and setting.call("display/window/stretch/aspect", mac) == "expand",
		"Retina rendert in Displayauflösung und skaliert das HUD ohne Beschnitt")
