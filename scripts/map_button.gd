class_name MapButton
extends Button
## A minimap: a small picture of one map that floats over the maze.

const MARKS := { "*": Color("7cc8ee"), "~": Color("a03cb4"), "+": Color.WHITE, "x": Color("20141c"), "E": Color("ffd166") }

var maze: Maze
var z := 0
var state: Rules.State
var seen: Variant = null   ## the cells to show, or null for all of them
var here := false
var shown := false
var detail := ""           ## what waits there


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	for s: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())


func refresh() -> void:
	tooltip_text = Worlds.ALL[maze.worlds[z]].name + (". " + detail if detail != "" else "")
	queue_redraw()


func _draw() -> void:
	IconButton.plate(self, Rect2(Vector2.ZERO, size), 0.92, shown, Color("ffc95c") if here else IconButton.RIM)
	var side := size.y - (10.0 if size.y > 40 else 8.0)
	var at := (size - Vector2(side, side)) / 2
	var q := side / maxi(maze.width, maze.height)
	at += (Vector2(side, side) - Vector2(maze.width, maze.height) * q) / 2
	var world: Dictionary = Worlds.ALL[maze.worlds[z]]
	if seen != null:
		draw_rect(Rect2(at, Vector2(maze.width, maze.height) * q), Color("1a1420"))
	for y in maze.height:
		for x in maze.width:
			if seen != null and not seen.has(Vector2i(x, y)):
				continue
			var c: String = maze.maps[z][y][x]
			var r := Rect2(at + Vector2(x, y) * q, Vector2(q, q))
			draw_rect(r, { "#": world.wall, "w": world.water, "v": world.back.darkened(0.45), "=": world.wood }.get(c, world.floor))
			if MARKS.has(c):
				draw_rect(r if c == "E" else r.grow(-q * 0.17), MARKS[c])
	var her := Rect2(at + Vector2(state.pos.x, state.pos.y) * q, Vector2(q, q))
	draw_rect(her.grow(1.5), Color.WHITE)
	draw_rect(her, Color("e0301e"))
	if state.pos.z != z:
		var shut := Rules.solid(maze.maps[z][state.pos.y][state.pos.x])
		draw_rect(her.grow(-q * 0.2), Color("2b1a2b") if shut else Color.WHITE)
	if not here and not shown:     # a little darker, so that her own world stands out
		draw_rect(Rect2(at, Vector2(maze.width, maze.height) * q), Color(IconButton.INK, 0.28))
