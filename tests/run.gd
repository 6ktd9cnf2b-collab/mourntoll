extends SceneTree

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for file in DirAccess.get_files_at("res://tests"):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var suite: Script = load("res://tests/" + file)
		if suite == null or not suite.can_instantiate():
			check(false, file + " konnte nicht geladen werden")
			continue
		var before := checks
		await suite.new().run(check)
		check(checks > before, file + " führte keine Prüfung aus")
	if checks == 0:
		check(false, "Keine Tests gefunden")
	print("%d Prüfungen, %d Fehler" % [checks, failures])
	quit(1 if failures else 0)


func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FEHLER  ", description)
