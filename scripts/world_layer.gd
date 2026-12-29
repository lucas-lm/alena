class_name WorldLayer
extends Node2D
## Shows one map at 16 units per tile: its scenery, the tiles that do something, and Alena if she is on it.
## The art has 32 pixels per tile, two for each unit.

const T := 16
const LANTERN := [0.0, 0.0, 0.0, 0.16, 0.24]    ## in the dark worlds she carries a little light: how strong it is
const GLINTS: Array[Color] = [Color("ffffff"), Color("e8fbff"), Color("d8f7ea"), Color("7cf0d0"), Color("fff0a0")]   ## on the river of each world
const ON_HER: Array[Color] = [Color.WHITE, Color(0.94, 0.97, 1), Color(1, 0.98, 0.94), Color(0.93, 0.87, 1), Color(0.97, 0.90, 0.94)]  ## the light of each world

const FEET := 10.0               ## how far down its tile she stands. The wall in front rises over the last 5 units, so lower she would stand on it

var maze: Maze
var z := 0
var state: Rules.State
var building := false
var tick := 0
var flow := 0                   ## like tick, but it also counts on while she walks: the river does not wait for her
var show_map := true
var hero := false
var hero_at := Vector2.ZERO     ## in tiles
var hero_lift := 0.0            ## in pixels
var hero_alpha := 1.0
var scenery: Scenery             ## the picture of the map
var pose := 0                   ## 0 standing, 1 and 2 walking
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
	if scenery:
		var picture := scenery.get_texture()
		if seen == null:
			draw_texture_rect(picture, Rect2(scenery.part.position * T, scenery.part.size * T), false)
		else:
			draw_rect(Rect2(0, 0, maze.width * T, maze.height * T), Color("1a1420"))
			for cell: Vector2i in seen:
				draw_texture_rect_region(picture, Rect2(cell * T, Vector2(T, T)), Rect2((cell - scenery.part.position) * Scenery.T, Vector2(Scenery.T, Scenery.T)))
	if not building and scenery:
		_draw_fog()
	if not building and LANTERN[w] > 0.0 and state.pos.z == z:
		_draw_lamp(hero_at + Vector2(0.5, 0.45), 1.0, Color(1, 0.84, 0.62, LANTERN[w]))
	for y in maze.height:
		for x in maze.width:
			if _shown(x, y) and maze.maps[z][y][x] not in "#.=v":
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


func _draw_lamp(at: Vector2, big: float, color: Color) -> void:
	var box := Vector2(72, 58) * big
	draw_texture_rect(Worlds.LAMP, Rect2(at * T - box / 2, box), false, color)


func _draw_tile(w: int, x: int, y: int) -> void:
	var c := maze.at(Vector3i(x, y, z))
	var frame := tick % 2
	if c == "w":
		_draw_flow(w, x, y)
		return
	if c == "E":      # stands with its foot on the lower edge of the tile, and its light breathes a little
		draw_texture_rect_region(Worlds.DOORS, Rect2(Vector2(x * T + 8, y * T + 16) - Vector2(11, 27), Worlds.DOOR / 2), Worlds.door_region(w))
		_draw_lamp(Vector2(x + 0.5, y + 0.6), 0.7, Color(1, 0.8, 0.4, 0.10 + 0.05 * sin(tick * 0.9)))
		return
	if not building and state.key:
		if c == "k":
			return
		if c == "D":
			c = "d"
	if c == "x":
		frame = 0 if building or state.pos == Vector3i(x, y, z) else state.steps % 3
	# tiles stand 8 dots tall over the row behind, and a wall in front hides the lower part of what lies on the ground
	var hidden := 0 if c in "SkDd" or maze.at(Vector3i(x, y + 1, z)) != "#" else Scenery.UP
	var from := Worlds.thing_region(c, frame)
	from.size.y -= hidden
	draw_texture_rect_region(Worlds.THINGS, Rect2(Vector2(x * T, y * T - (7 if c == "S" else 4)), from.size / 2), from)


## A small ripple that drifts down the river, and stays clear of its banks.
func _draw_flow(w: int, x: int, y: int) -> void:
	var n := hash(Vector4i(x, y, z, 7))
	if Scenery.LOOKS[w].get("swamp", false):
		_draw_bubble(x, y, n)
		return
	var at := Vector2(3 + n % 7, ((n >> 4) + flow) % 32 / 2.0)
	if n % 3 == 0 or at.y < 6 and maze.at(Vector3i(x, y - 1, z)) != "w" and y > 0 or at.y > 12 and maze.at(Vector3i(x, y + 1, z)) != "w":
		return
	for i in 2:     # two short lines, one a little lower
		draw_rect(Rect2(Vector2(x * T, y * T) + at + Vector2(i * 2, i * 0.5), Vector2(2 + n % 2, 0.5)), Color(GLINTS[w], 0.55 - i * 0.2))


## A swamp does not flow: now and then a bubble comes up and leaves a ring.
func _draw_bubble(x: int, y: int, n: int) -> void:
	var age := (flow + (n >> 9)) % 23
	if n % 4 != 0 or age > 3 or maze.at(Vector3i(x, y - 1, z)) != "w":
		return
	var at := Vector2(x * T + 4 + n % 8, y * T + 5 + (n >> 4) % 7)
	var color := Color(0.72, 0.88, 0.66, [0.5, 0.85, 0.5, 0.25][age])
	if age < 2:
		draw_rect(Rect2(at - Vector2(0.5, 0.5) * (age + 1), Vector2(1, 1) * (age + 1)), color)
		return
	var ring := Vector2(age, age * 0.5)
	for side: float in [-1.0, 1.0]:
		draw_rect(Rect2(at + Vector2(-ring.x / 2, side * ring.y - 0.25), Vector2(ring.x, 0.5)), color)
		draw_rect(Rect2(at + Vector2(side * ring.x - 0.25, -ring.y / 2), Vector2(0.5, ring.y)), color)


## Low fog over the swamp. It drifts to and fro by dots, and stays away from everything she can walk on.
func _draw_fog() -> void:
	for cell: Vector2i in scenery.fog:
		if not _shown(cell.x, cell.y):
			continue
		var n := hash(cell)
		var way := Vector2(sin(flow * 0.11 + n % 7) * 7.0, sin(flow * 0.07 + n % 5) * 1.5)
		var at := (((Vector2(cell) + Vector2(0.5, 0.5)) * T + way - Vector2(48, 16)) * 2.0).round() / 2.0
		draw_texture_rect_region(Worlds.FOG, Rect2(at, Vector2(96, 32)), Rect2(0, n % 3 * 64, 192, 64), Color(0.80, 0.86, 0.90, 0.42))


func _draw_hero() -> void:
	# she moves by pixels of the screen, which are finer than those of the art
	var fine := get_screen_transform().get_scale()
	var here := (hero_at * T * fine).round() / fine
	for i in 3:
		draw_rect(Rect2(here + Vector2(3.5 - i, FEET - 2 + i * 0.5), Vector2(9 + i * 2, 3 - i)), Color(0.1, 0.06, 0.17, 0.2 * hero_alpha))
	var row := pose
	if pose == 0:     # her hair moves, and now and then she blinks
		row = 4 if tick % 9 == 8 else 3 * (tick / 2 % 2)
	var at := here + Vector2(8, FEET - hero_lift) - Vector2(11, 22)
	var tint := Color(0.6, 0.92, 0.45) if state.poison > 0 else (ON_HER[maze.worlds[z]] if maze else Color.WHITE)
	tint.a = hero_alpha
	if flip and face == "r":
		draw_set_transform(Vector2(at.x + 22, at.y), 0, Vector2(-1, 1))
		at = Vector2.ZERO
	draw_texture_rect_region(Worlds.ALENA, Rect2(at, Worlds.HER / 2), Worlds.her_region(face, row), tint)
	draw_set_transform(Vector2.ZERO)
