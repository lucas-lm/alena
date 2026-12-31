class_name Portals
extends RefCounted
## A prototype: other ways out than the arch, and how she goes through them. Worlds.EXITS has the list.
## Each sheet has 12 frames across, and rows for 8 sizes, from nearly shut to open for her. Below them come the same 8 sizes once more:
## the view, the edge or the stones, one for each world, or for the warp light what is in front of her. The last row is small, for icons.

const T := WorldLayer.T
const CELL := Vector2(72, 104)             ## in dots. Its foot is the lower edge of the tile, in the middle
const FRAMES := 12
const SPEED := 12.0                        ## pictures in a second
const RESTING := 3
const OPEN := 7
const SHUTS := 0.78                        ## seconds after she reached it


static func frame() -> int:
	return int(Time.get_ticks_msec() / 1000.0 * SPEED) % FRAMES


## Before she is there. ready: 0 to 1, how far it has opened for her.
static func rest(on: WorldLayer, world: int, at: Vector2, ready: float) -> void:
	var size := RESTING + roundi(ready * (OPEN - RESTING))
	_behind(on, world, at, size, size)
	_before(on, world, at, size, size)


## t: seconds since she reached it.
static func draw(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	var size := OPEN - int(maxf(t - SHUTS, 0.0) / 0.04)
	var there := size >= 0
	if there:
		_behind(on, world, at, size, OPEN)
	match Worlds.EXITS[Worlds.exit].kind as String:
		"ring", "crack": _walk(on, world, at, t, 0.36, 5.5, Color(1, 0.93, 0.86))
		"gate": _walk(on, world, at, t, 0.42, 9.0, Color(0.72, 0.45, 1.0))
		"warp": _beam(on, world, at, t)
		"hole": _fall(on, world, at, t)
	if there or _kind() == "gate":
		_before(on, world, at, size, OPEN)


## She walks on into it, away from us, until she is small. foot: where she is then, in units from the top of the tile.
static func _walk(on: WorldLayer, world: int, at: Vector2, t: float, small: float, foot: float, tint: Color) -> void:
	var p := clampf(t / 0.78, 0.0, 1.0)
	if p >= 1.0:
		return
	var color := Color.WHITE.lerp(tint, smoothstep(0.1, 0.7, p))
	color.a = 1.0 - smoothstep(0.8, 1.0, p)
	var q := 1.0 - pow(1.0 - p, 1.6)
	_her(on, world, at, "u", [1, 0, 2, 0][int(t / 0.085) % 4], Vector2.ONE * lerpf(1.0, small, q), Vector2(0, lerpf(WorldLayer.FEET, foot, q)), color)


## She turns to light and goes up with it.
static func _beam(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	var p := smoothstep(0.0, 0.2, t)
	var light := smoothstep(0.15, 0.42, t)
	var gone := pow(clampf((t - 0.42) / 0.36, 0.0, 1.0), 2.0)
	if gone >= 1.0:
		return
	var color := Color(1.0 + light * 1.2, 1.0 + light * 1.6, 1.0 + light * 2.2, 1.0 - smoothstep(0.6, 1.0, gone))
	_her(on, world, at, "u" if t < 0.12 else "d", 0 if t < 0.3 else 4, Vector2(lerpf(1.0, 0.12, gone), lerpf(1.0, 2.0, gone)),
		Vector2(0, lerpf(WorldLayer.FEET, 9.0, p) - light * 2.0 - gone * 22.0), color)


## A small hop, and she falls, smaller and smaller.
static func _fall(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	var p := clampf(t / 0.24, 0.0, 1.0)
	var down := clampf((t - 0.2) / 0.56, 0.0, 1.0)
	if down >= 1.0:
		return
	var size := lerpf(1.0, 0.06, 1.0 - pow(1.0 - down, 1.7))
	var foot := lerpf(lerpf(WorldLayer.FEET, 9.0, p) - sin(p * PI) * 6.0, 9.0, down) + (size - 1.0) * -2.0 * down
	var color := Color.WHITE.lerp(Color(1, 0.86, 0.95), down)
	color.a = 1.0 - smoothstep(0.85, 1.0, down)
	_her(on, world, at, "u" if t < 0.1 else "d", 1 if p < 1.0 else 2, Vector2.ONE * size, Vector2(0, foot), color, down * down * TAU * 0.75)


static func _kind() -> String:
	return Worlds.EXITS[Worlds.exit].kind


## size: how far it is open. stones: the same for the stones of the gate, which stay.
static func _behind(on: WorldLayer, world: int, at: Vector2, size: int, _stones: int) -> void:
	match _kind():
		"ring", "crack": _picture(on, at, world, 8 + size)
		"hole":
			_picture(on, at, frame(), size)
			_picture(on, at, world, 8 + size)
		_: _picture(on, at, frame(), size)


static func _before(on: WorldLayer, world: int, at: Vector2, size: int, stones: int) -> void:
	match _kind():
		"ring", "crack": _picture(on, at, frame(), size)
		"warp": _picture(on, at, frame(), 8 + size)
		"gate": _picture(on, at, world, 8 + stones)


static func _picture(on: WorldLayer, at: Vector2, column: int, row: int) -> void:
	on.draw_texture_rect_region(Worlds.door_sheet(), Rect2(at * T + Vector2(8 - CELL.x / 4, 16 - CELL.y / 2), CELL / 2), Rect2(Vector2(column, row) * CELL, CELL))


## Her picture with her feet at foot, in units from the corner of the tile. turn: around her middle.
static func _her(on: WorldLayer, world: int, at: Vector2, face: String, row: int, size: Vector2, foot: Vector2, tint: Color, turn := 0.0) -> void:
	var box := Worlds.HER / 2 * size
	on.draw_set_transform(at * T + Vector2(8, -box.y / 2) + foot, turn)
	on.draw_texture_rect_region(Worlds.ALENA, Rect2(-box / 2, box), Worlds.her_region(face, row), WorldLayer.ON_HER[world] * tint)
	on.draw_set_transform(Vector2.ZERO)
