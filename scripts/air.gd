class_name Air
extends Control
## What drifts through the air of each world: clouds, snow, leaves, spores, dust.
## Only for the eye. Everything here is a small see-through square, so the maze stays easy to read.

## colors: one is picked for each piece; box: its size, way: how fast it goes, both in pixels of the map;
## sway: how far it swings to the sides; tiles: how many tiles of the screen there are for each piece; alpha: how clear it is
const KINDS: Array[Dictionary] = [
	{ colors = ["ffffff", "e8f1fb"], box = Vector2(9, 2), way = Vector2(7, 0), sway = 1.0, tiles = 14.0, alpha = 0.6 },
	{ colors = ["ffffff", "9fb8d8"], box = Vector2(1.5, 1.5), way = Vector2(-5, 15), sway = 3.0, tiles = 4.0, alpha = 0.9 },
	{ colors = ["b8d86a", "e9b44c", "f0a6bd"], box = Vector2(2, 1.5), way = Vector2(6, 9), sway = 7.0, tiles = 11.0, alpha = 0.85 },
	{ colors = ["c8f0a0", "f0b8e0"], box = Vector2(1.5, 1.5), way = Vector2(1, -6), sway = 5.0, tiles = 7.0, alpha = 0.75 },
	{ colors = ["ffae5c", "d8b8a8", "d8b8a8"], box = Vector2(1, 1), way = Vector2(2, -5), sway = 3.0, tiles = 6.0, alpha = 0.75 },
]
var world := -1

var _zoom := 2.0
var _corner := Vector2.ZERO
var _time := 0.0
var _next := -1
var _shown := 0.0           ## the pieces of the old world fade out, then those of the new one fade in


func enter(w: int) -> void:
	_next = w


## The camera moved. The pieces belong to the world, not to the screen.
func follow(corner: Vector2, zoom: float) -> void:
	_corner = corner
	_zoom = zoom


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	if _next != world:
		_shown -= delta / 0.25
		if _shown <= 0.0:
			world = _next
			_shown = 0.0
	else:
		_shown = minf(_shown + delta / 0.6, 1.0)
	queue_redraw()


func _draw() -> void:
	if world < 0:
		return
	var kind := KINDS[world]
	var room := size / _zoom + Vector2(24, 24)          # they leave and come back out of sight
	for i in int(clampf(room.x * room.y / 256.0 / kind.tiles, 8, 90)):
		# steady numbers from 0 to 1 for each piece, so nothing has to be stored
		var a := fposmod(i * 0.6180340, 1.0)
		var b := fposmod(i * 0.7548777 + 0.3, 1.0)
		var c := fposmod(i * 0.5698403 + 0.7, 1.0)
		var at: Vector2 = Vector2(a, b) * room + kind.way * _time * (0.6 + c * 0.8) - _corner
		at.x += sin(_time * (0.7 + b) + a * TAU) * kind.sway
		at = at.posmodv(room) - Vector2(12, 12)
		var color := Color(kind.colors[i % kind.colors.size()])
		color.a = kind.alpha * _shown * (0.6 + 0.4 * sin(_time * (1.0 + a) + c * TAU))
		_dot(at * _zoom, kind.box * (0.8 + 0.4 * c), color)


func _dot(at: Vector2, box: Vector2, color: Color) -> void:
	draw_rect(Rect2(at.round(), (box * _zoom).round().max(Vector2.ONE)), color)
