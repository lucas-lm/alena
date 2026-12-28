class_name Air
extends Control
## What drifts through the air of each world: clouds, snow, leaves, spores, dust. And what lives there:
## birds, butterflies, fireflies and embers. Only for the eye, and small, so the maze stays easy to read.

## colors: one is picked for each piece; box: its size, way: how fast it goes, both in pixels of the map;
## sway: how far it swings to the sides; tiles: how many tiles of the screen there are for each piece; alpha: how clear it is
const KINDS: Array[Dictionary] = [
	{ colors = ["ffffff", "e8f1fb"], box = Vector2(9, 2), way = Vector2(7, 0), sway = 1.0, tiles = 14.0, alpha = 0.6 },
	{ colors = ["ffffff", "9fb8d8"], box = Vector2(1.5, 1.5), way = Vector2(-5, 15), sway = 3.0, tiles = 4.0, alpha = 0.9 },
	{ colors = ["b8d86a", "e9b44c", "f0a6bd"], box = Vector2(2, 1.5), way = Vector2(6, 9), sway = 7.0, tiles = 11.0, alpha = 0.85 },
	{ colors = ["c8f0a0", "f0b8e0"], box = Vector2(1.5, 1.5), way = Vector2(1, -6), sway = 5.0, tiles = 7.0, alpha = 0.75 },
	{ colors = ["ffae5c", "d8b8a8", "d8b8a8"], box = Vector2(1, 1), way = Vector2(2, -5), sway = 3.0, tiles = 6.0, alpha = 0.75 },
]
const WINGS: Array[Color] = [Color("fffaeb"), Color("ffc45c"), Color("beaaff"), Color("ffa0b4")]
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
	for i in {0: 3, 2: 4, 3: 14, 4: 12}.get(world, 0):
		# they fly in slow loops, each around a place of its own
		var a := fposmod(i * 0.6180340 + 0.21, 1.0)
		var b := fposmod(i * 0.7548777 + 0.47, 1.0)
		var at := Vector2(a, b) * room + Vector2(_time * (9.0 if world == 0 else 1.5), 0) - _corner
		at += Vector2(sin(_time * 0.45 + i * 2.0), sin(_time * 0.8 + i) * 0.6) * (23.0 if world != 4 else 8.0)
		if world == 4:
			at.y -= fposmod(_time * 0.22 + a, 1.0) * 60.0
		at = (at.posmodv(room) - Vector2(12, 12)) * 2.0
		match world:
			0: _bird(at.round() / 2.0, int(_time * 5.0 + i) % 2)
			2: _butterfly(at.round() / 2.0, int(_time * 7.0 + i) % 2, WINGS[i % 4])
			3: _spark(at.round() / 2.0, Color("d8ff8c"), maxf(sin(_time * 1.3 + i * 1.7), 0.0))
			4: _spark(at.round() / 2.0, Color("ffb45a"), 1.0 - fposmod(_time * 0.22 + a, 1.0))


func _bird(at: Vector2, up: int) -> void:
	for side: float in [-1.0, 1.0]:
		for k in 3:
			_dot((at + Vector2(side * (k + 0.5), -k * 0.5 if up else k * 0.25)) * _zoom, Vector2(1, 0.5), Color(0.27, 0.35, 0.59, _shown))


func _butterfly(at: Vector2, open: int, color: Color) -> void:
	color.a = _shown
	for side: float in [-1.0, 1.0]:
		_dot((at + Vector2(side * 0.75 - 0.25 if open else side * 0.5, -1.0)) * _zoom, Vector2(1.5 if open else 0.5, 1.0), color)
		_dot((at + Vector2(side * 0.5, 0.0)) * _zoom, Vector2(1.0 if open else 0.5, 1.0), color)
	_dot(at * _zoom, Vector2(0.5, 1.5), Color(0.24, 0.16, 0.24, _shown))


func _spark(at: Vector2, color: Color, strong: float) -> void:
	var box := Vector2(9, 9) * _zoom
	draw_texture_rect(Worlds.LAMP, Rect2(at * _zoom - box / 2, box), false, Color(color, 0.3 * strong * _shown))
	_dot(at * _zoom, Vector2(1, 1), Color(color.lightened(0.5), strong * _shown))


func _dot(at: Vector2, box: Vector2, color: Color) -> void:
	draw_rect(Rect2(at.round(), (box * _zoom).round().max(Vector2.ONE)), color)
