extends Node
## CheckpointManager (autoload): guarda y restaura el progreso en user://checkpoints.json
## (en Windows: %APPDATA%\Godot\app_userdata\Industrial Factory Simulator\).

const PATH := "user://checkpoints.json"

var data: Dictionary = {}


func _ready() -> void:
	if FileAccess.file_exists(PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			data = parsed


func save_checkpoint(mission_id: String, payload: Dictionary) -> void:
	payload["saved_at"] = Time.get_datetime_string_from_system(false, true)
	data[mission_id] = payload
	_write()


func get_checkpoint(mission_id: String) -> Dictionary:
	return data.get(mission_id, {})


func clear(mission_id: String) -> void:
	data.erase(mission_id)
	_write()


func _write() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "  "))
