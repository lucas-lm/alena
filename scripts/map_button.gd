class_name MapButton
extends Button
## A small picture of one map. In the builder it also has the name of its world, if there is room.

const MARKS := { "*": Color("7cc8ee"), "~": Color("a03cb4"), "+": Color.WHITE, "x": Color("20141c"),
	"E": Color("ffd166"), "k": Color("ff9d1e"), "D": Color("8a4c22") }

var maze: Maze
var z := 0
var state: Rules.State     ## null in the builder
var seen: Variant = null   ## the cells to show, or null for all of them
var here := false
var shown := false
var named := false         ## for the builder; while playing it is a square that floats over the maze
var detail := ""           ## what waits there


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	for s: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())


func refresh() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL if named else Control.SIZE_FILL
	tooltip_text = Worlds.ALL[maze.worlds[z]].name + (". " + detail if detail != "" else "")
	queue_redraw()


func _draw() -> void:
	IconButton.plate(self, Rect2(Vector2.ZERO, size), 0.92, shown, Color("ffc95c") if here else IconButton.RIM)
	var side := size.y - (10.0 if size.y > 40 else 8.0)
	var words := named and size.x >= 100
	var at := Vector2(5.0 if words else (size.x - side) / 2, (size.y - side) / 2)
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
			if state and state.key and c in "kD":
				c = "."
			var r := Rect2(at + Vector2(x, y) * q, Vector2(q, q))
			draw_rect(r, { "#": world.wall, "w": world.water, "v": world.back.darkened(0.45), "=": world.wood }.get(c, world.floor))
			if MARKS.has(c):
				draw_rect(r if c == "E" else r.grow(-q * 0.17), MARKS[c])
	if state:
		var r := Rect2(at + Vector2(state.pos.x, state.pos.y) * q, Vector2(q, q))
		draw_rect(r.grow(1.5), Color.WHITE)
		draw_rect(r, Color("e0301e"))
		if state.pos.z != z:
			var shut := Rules.solid(maze.maps[z][state.pos.y][state.pos.x], state.key)
			draw_rect(r.grow(-q * 0.2), Color("2b1a2b") if shut else Color.WHITE)
	if not here and not shown and not named:     # a little darker, so that her own world stands out
		draw_rect(Rect2(at, Vector2(maze.width, maze.height) * q), Color(IconButton.INK, 0.28))
	if words:
		draw_string(get_theme_font("font"), Vector2(side + 13, size.y / 2 + 6), world.name, HORIZONTAL_ALIGNMENT_LEFT, size.x - side - 16, 16,
			Color("2b2233") if shown else Color("fff6e0"))
