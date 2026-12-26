class_name MapButton
extends Button
## A small picture of one map, with its world's name and what waits there.

const MARKS := { "*": Color("7cc8ee"), "~": Color("a03cb4"), "+": Color.WHITE, "x": Color("20141c"),
	"E": Color("ffd166"), "k": Color("ff9d1e"), "D": Color("8a4c22") }

var maze: Maze
var z := 0
var state: Rules.State     ## null in the builder
var seen: Variant = null   ## the cells to show, or null for all of them
var here := false
var shown := false
var wide := false          ## picture beside the text instead of above it
var slim := false          ## one low row, for phones
var detail := ""


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func refresh() -> void:
	custom_minimum_size = Vector2(46, 44) if slim else Vector2(0, 66) if wide else Vector2(46, 88)
	tooltip_text = ""
	queue_redraw()


func _draw() -> void:
	var ink := Color("fff6e0")
	if shown:
		draw_rect(Rect2(Vector2.ZERO, size), ink)
		ink = Color("2b2233")
	var side := 56.0 if wide else minf(62, size.x - 8)
	var named := size.x >= 100
	if slim:
		side = 36.0
	var at := Vector2(8.0 if named else (size.x - side) / 2, 4) if slim else Vector2(5, 5) if wide else Vector2((size.x - side) / 2, 5)
	var q := side / maxi(maze.width, maze.height)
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
			draw_rect(r, world.wall if c == "#" else world.floor)
			if MARKS.has(c):
				draw_rect(r if c == "E" else r.grow(-q * 0.17), MARKS[c])
	if state:
		var r := Rect2(at + Vector2(state.pos.x, state.pos.y) * q, Vector2(q, q))
		draw_rect(r.grow(1.5), Color.WHITE)
		draw_rect(r, Color("e0301e"))
		if state.pos.z != z:
			var shut := Rules.solid(maze.maps[z][state.pos.y][state.pos.x], state.key)
			draw_rect(r.grow(-q * 0.2), Color("2b1a2b") if shut else Color.WHITE)
	var font := get_theme_font("font")
	var small := get_theme_font("font", "Label")
	if slim:
		if named:
			draw_string(font, Vector2(52, 28), world.name, HORIZONTAL_ALIGNMENT_LEFT, size.x - 54, 16, ink)
	elif wide:
		var top := 28.0 if detail != "" else 39.0
		draw_string(font, Vector2(72, top), world.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)
		draw_string(small, Vector2(72, 47), detail, HORIZONTAL_ALIGNMENT_LEFT, size.x - 76, 13, ink)
	else:
		draw_string(font, Vector2(0, 82), world.name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14 if size.x >= 56 else 11, ink)
	if here:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-1.5), Color("ffd166"), false, 3.0)
