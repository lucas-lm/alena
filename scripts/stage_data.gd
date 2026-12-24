@tool
class_name StageData
extends Resource
## One stage. Edit it in the inspector, then press "Check stage" to see whether it can be solved.

@export var title := "New stage"
@export_multiline var hint := ""
@export_multiline var map := "@ garden\n#####\n#S.E#\n#####"
@export var shortest := 0   ## steps in the shortest solution; "Check stage" fills it in
@export_tool_button("Check stage", "Search") var check := _check


func _check() -> void:
	var maze := Maze.parse(map)
	if maze.error != "":
		push_warning("%s: %s" % [title, maze.error])
		return
	shortest = Rules.solve(maze).length()
	if shortest == 0:
		push_warning("%s: there is no way out." % title)
	else:
		print("%s: solvable in %d steps." % [title, shortest])
	notify_property_list_changed()
	emit_changed()
