class_name Landscape
extends Node2D
## One of the five worlds seen from the side, for the title screen. Each has a picture in art/title/ with five strips
## below each other: the sky, three rows of things behind each other, and the ground. All are 512 wide and repeat sideways.

const WIDE := 512
const PICTURES: Array[Texture2D] = [
	preload("res://art/title/sky.png"), preload("res://art/title/frost.png"), preload("res://art/title/garden.png"),
	preload("res://art/title/marsh.png"), preload("res://art/title/cave.png")]
## from, tall: the rows of the picture; under: how far its last row is below the horizon; sway: how far it moves to the sides
const STRIPS: Array[Dictionary] = [
	{ from = 0, tall = 330, under = 12, sway = 0.0 },
	{ from = 330, tall = 130, under = 6, sway = 1.5 },
	{ from = 460, tall = 110, under = 8, sway = 3.0 },
	{ from = 570, tall = 90, under = 12, sway = 5.0 },
	{ from = 660, tall = 230, under = 214, sway = 0.0 },
]
const SNOWMAN := Rect2(848, 276, 32, 40)   ## in art/worlds/frost.png
const KITE := Rect2(784, 276, 32, 40)      ## in art/worlds/sky.png

var world := 2
var room := Vector2(195, 332)   ## the size of the screen, in dots of the picture
var horizon := 216.0            ## where the ground begins, in the same dots
var time := 0.0


func _draw() -> void:
	var picture := PICTURES[world]
	var middle := roundf(room.x / 2)
	var fine := get_screen_transform().get_scale().x
	var top: Color = Worlds.ALL[world].back
	for strip in STRIPS:
		var tall: float = strip.tall
		var y: float = horizon + strip.under - tall
		if strip.from == 0 and y > 0:       # a very tall screen: the first row of the sky goes on
			draw_texture_rect_region(picture, Rect2(0, 0, room.x, y), Rect2(0, 0, room.x, 1))
		var x: float = middle - WIDE / 2.0 + roundf(sin(time * 0.25) * strip.sway * fine) / fine
		x -= ceilf(maxf(x, 0.0) / WIDE) * WIDE
		while x < room.x:
			draw_texture_rect_region(picture, Rect2(x, y, WIDE, tall), Rect2(0, strip.from, WIDE, tall))
			x += WIDE
	var below := horizon + 214.0
	if below < room.y:
		draw_rect(Rect2(0, below, room.x, room.y - below), top.darkened(0.7))
	var foot := horizon - 32.0              # where a picture of 40 dots starts, to stand on the ground
	match world:
		0:
			draw_texture_rect_region(Scenery.SHEETS[0], Rect2(middle - 76, horizon - 84 + roundf(sin(time * 1.3) * 3), 32, 40), KITE)
		1:
			draw_texture_rect_region(Scenery.SHEETS[1], Rect2(middle - 68, foot, 32, 40), SNOWMAN)
		2:
			var frame := int(time / 0.45) % 2
			draw_texture_rect_region(Worlds.THINGS, Rect2(middle - 70, foot + 2, 32, 40), Worlds.thing_region("+", frame))
			draw_texture_rect_region(Worlds.door_sheet(), Rect2(Vector2(middle + 32, foot - 12), Worlds.DOOR), Worlds.door_region(2))
