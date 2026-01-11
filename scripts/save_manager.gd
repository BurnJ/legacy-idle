extends Node
class_name SaveManager

const SAVE_PATH = "user://savegame.json"

func save_to_file(data: Dictionary) -> void:
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		file.close()
	else:
		push_error("Failed to save game: " + str(FileAccess.get_open_error()))

func load_from_file() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}

	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file:
		var content = file.get_as_text()
		file.close()

		var json = JSON.new()
		var error = json.parse(content)
		if error == OK:
			return json.data
		else:
			push_error("Failed to parse save file: " + json.get_error_message())
			return {}
	else:
		push_error("Failed to load game: " + str(FileAccess.get_open_error()))
		return {}
