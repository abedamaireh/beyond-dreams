extends Node
## Story flags, road points and the current objective. Everything that must survive a scene change lives here.

signal objective_changed(text: String)

var flags: Dictionary = {}
var road_points := 0
var objective := ""


func set_objective(text: String) -> void:
	objective = text
	objective_changed.emit(text)


func reset() -> void:
	flags.clear()
	road_points = 0
	set_objective("")
