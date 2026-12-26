class_name WorldLayer
extends Node2D
## Draws one map at 16 units per tile, and Alena if she is on it. The art has 32 pixels per tile, two for each unit.

const T := 16

var maze: Maze
var z := 0
var state: Rules.State
var building := false
var tick := 0
var show_map := true
var hero := false
var hero_at := Vector2.ZERO     ## in tiles
var hero_lift := 0.0            ## in pixels
var hero_alpha := 1.0
var around := Vector2i.ZERO     ## how many tiles of wall to draw beyond the map, on each side
var pose := 0                   ## 0 standing, 1 and 2 walking: the row in alena.png
var face := "d"
var flip := false
var goal := Vector2i(-1, -1)
var seen: Variant = null        ## the cells to show, or null for all of them


func _draw() -> void:
	if maze == null:
		return
	if not show_map:
		_draw_hero()
		return
	var w: int = maze.worlds[z]
	if seen != null:
		draw_rect(Rect2(0, 0, maze.width * T, maze.height * T), Color("1a1420"))
	var xs := range(-around.x, maze.width + around.x)
	var ys := range(-around.y, maze.height + around.y)
	for y: int in ys:
		for x: int in xs:
			if _shown(x, y):
				draw_texture_rect_region(Worlds.ART, Rect2(x * T, y * T, T, T), Worlds.floor_region(w, x, y))
	for y: int in ys:
		for x: int in xs:
			if _shown(x, y):
				_draw_tile(w, x, y)
		if hero and roundi(hero_at.y) == y:
			_draw_hero()
	if goal.x >= 0:
		draw_rect(Rect2(goal * T + Vector2i(2, 2), Vector2(T - 4, T - 4)), Color("fff6e0"), false, 1.0)
	if building:
		for x in range(1, maze.width):
			draw_rect(Rect2(x * T, 0, 1, maze.height * T), Color(0, 0, 0, 0.2))
		for y in range(1, maze.height):
			draw_rect(Rect2(0, y * T, maze.width * T, 1), Color(0, 0, 0, 0.2))


func _shown(x: int, y: int) -> bool:
	return seen == null or seen.has(Vector2i(x, y))


func _draw_tile(w: int, x: int, y: int) -> void:
	var c := maze.at(Vector3i(x, y, z))
	var spot := Rect2(x * T, y * T - 4, T, 20)      # tiles stand 4 pixels tall over the row behind
	if c == "#":
		Worlds.draw_wall(self, w, x, y, T, maze.at(Vector3i(x, y - 1, z)) != "#", maze.at(Vector3i(x, y + 1, z)) != "#")
		return
	var frame := tick % 2
	if not building and state.key:
		if c == "k":
			return
		if c == "D":
			c = "d"
	if c == "x":
		frame = 0 if building or state.pos == Vector3i(x, y, z) else state.steps % 3
	if c != ".":
		draw_texture_rect_region(Worlds.THINGS, spot, Worlds.thing_region(c, frame))


func _draw_hero() -> void:
	# she moves by pixels of the screen, which are finer than those of the art
	var fine := get_screen_transform().get_scale()
	var here := (hero_at * T * fine).round() / fine
	draw_rect(Rect2(here + Vector2(3, 13), Vector2(10, 2)), Color(0, 0, 0, 0.27 * hero_alpha))
	var at := here + Vector2(-1, -4 - hero_lift - tick % 2 * 0.5)
	var frame := Rect2("dur".find(face) * 36, pose * 36, 36, 36)
	var tint := Color(0.6, 0.92, 0.45) if state.poison > 0 else Color.WHITE
	tint.a = hero_alpha
	if flip and face == "r":
		draw_set_transform(Vector2(at.x + 18, at.y), 0, Vector2(-1, 1))
		at = Vector2.ZERO
	draw_texture_rect_region(Worlds.ALENA, Rect2(at, Vector2(18, 18)), frame, tint)
	draw_set_transform(Vector2.ZERO)
