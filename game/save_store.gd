extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Journey = preload("res://game/journey.gd")
const LIMIT := 65536

var path: String
var message := ""
var locked := false


func _init(file_path := "user://journey.json") -> void:
	path = file_path


func read() -> Journey:
	message = ""
	locked = false
	var primary := _inspect(path)
	if locked:
		return null
	var backup := _inspect(path + ".bak")
	if primary or locked:
		return primary
	if backup:
		message = "Die letzte Datei fehlt oder ist beschädigt. Die Sicherung ist verfügbar."
	elif not locked and (FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")):
		message = "Der Spielstand ist beschädigt. Fortsetzen ist nicht möglich."
	return backup


func write(data: Dictionary) -> bool:
	if locked:
		return false
	message = ""
	# Auch nach dem Start kann eine andere Version die Datei ersetzt haben.
	var primary := _inspect(path)
	if not locked:
		_inspect(path + ".bak")
	if locked:
		return false
	var temp := path + ".tmp"
	var text := JSON.stringify(data, "", true, true)
	if text.length() > LIMIT or not _write_temp(temp, text):
		return _failed()
	# Nur eine vollständig geschriebene und spielbare Datei darf die alte ablösen.
	if FileAccess.get_file_as_string(temp) != text or not _inspect(temp):
		return _failed()
	if primary and DirAccess.rename_absolute(path, path + ".bak") != OK:
		return _failed()
	if DirAccess.rename_absolute(temp, path) != OK:
		return _failed()
	return true


func _inspect(file_path: String) -> Journey:
	if not FileAccess.file_exists(file_path):
		return null
	var file := FileAccess.open(file_path, FileAccess.READ)
	if not file or file.get_length() > LIMIT:
		locked = true
		message = "Datei zu groß oder nicht lesbar. Sie bleibt geschützt."
		return null
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return null
	var version: Variant = json.data.get("version")
	var level: Variant = json.data.get("level")
	var generator: Variant = level.get("generator") if level is Dictionary else null
	var future: bool = (version is float or version is int) and version > Checkpoint.VERSION
	if future or ((generator is float or generator is int) and generator > Checkpoint.Dungeon.VERSION):
		locked = true
		message = "Neuere Spielversion benötigt. Der Spielstand bleibt geschützt."
		return null
	return Checkpoint.decode(json.data)


func _write_temp(temp: String, text: String) -> bool:
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	var success := file.store_string(text)
	file.flush()
	success = success and file.get_error() == OK
	file.close()
	return success


func _failed() -> bool:
	message = "Speichern fehlgeschlagen. Der letzte gültige Stand bleibt erhalten."
	return false
