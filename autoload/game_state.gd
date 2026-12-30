extends Node
## Story flags, road points and the current objective. Everything that must survive a scene change lives here.

signal objective_changed(text: String)

var flags: Dictionary = {}
var retries := 0  # losses in the current area: each makes the next try a little gentler
var road_points := 0
var objective := ""


func set_objective(text: String) -> void:
	objective = text
	objective_changed.emit(text)


func reset() -> void:
	retries = 0
	flags.clear()
	road_points = 0
	set_objective("")


# --- the save file: which set you were in and what you had done when you entered it --------------------

var save_path := "user://save.json"  # the tests write somewhere else


func save(index: int) -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"index": index, "flags": flags, "road_points": road_points, "objective": objective}))


## The saved game, or {} if there is none (or it can't be read).
func saved() -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {}
	var json := JSON.new()  # parse_string() would print an error for a damaged file
	json.parse(FileAccess.get_file_as_string(save_path))
	var data: Variant = json.data
	if not (data is Dictionary and data.get("flags") is Dictionary and data.get("index") is float):
		return {}
	data["index"] = int(data["index"])
	data["road_points"] = int(data.get("road_points", 0))
	return data


func forget() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
