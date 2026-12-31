class_name Moments
extends RefCounted
## A prototype: exits that are not doors, and what happens when she reaches them. Worlds.EXITS has the list.
## Each sheet has a column for each world and these rows: 0 resting, 1 half ready, 2 ready for her, 3 and 4 what goes in front
## of her (or behind), 5 small, for icons.

const T := WorldLayer.T
const CELL := Vector2(72, 104)             ## in dots. Its foot is the lower edge of the tile, in the middle
const NOTE := ["..##", "..#.", "..#.", "###.", "###."]
const ZED := ["####", "..#.", ".#..", "####"]
const HEART := [".#.#.", "#####", "#####", ".###.", "..#.."]


static func picture(on: CanvasItem, world: int, row: int, at: Vector2, off := Vector2.ZERO, tint := Color.WHITE) -> void:
	on.draw_texture_rect_region(Worlds.door_sheet(), Rect2(at * T + Vector2(8, 16) - Vector2(CELL.x / 4, CELL.y / 2) + off, CELL / 2),
		Rect2(Vector2(world, row) * CELL, CELL), tint)


## Before she is there. ready: 0, 1 or 2, how far it has opened for her.
static func rest(on: WorldLayer, world: int, at: Vector2, ready: int) -> void:
	var kind: String = Worlds.EXITS[Worlds.exit].kind
	if kind == "cat":                      # it breathes, and wakes for a moment when she comes
		picture(on, world, 2 if ready == 2 else on.flow / 3 % 2, at)
		if ready < 2:
			_sleep(on, at, on.flow * 0.45)
		return
	picture(on, world, ready, at)
	if ready == 2:
		picture(on, world, 3, at)


## t: seconds since she reached it.
static func draw(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	match Worlds.EXITS[Worlds.exit].kind as String:
		"photo": _photo(on, world, at, t)
		"balloon": _balloon(on, world, at, t)
		"flower": _flower(on, world, at, t)
		"cat": _cat(on, world, at, t)
		"box": _box(on, world, at, t)


## She steps into the gap, there is a flash, and the photo is ready for the album.
static func _photo(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	var p := smoothstep(0.0, 0.3, t)
	var hop := sin(clampf((t - 0.72) / 0.35, 0.0, 1.0) * PI) * -2.5       # it is ready: a small jump
	picture(on, world, 0 if t < 0.42 else 4, at, Vector2(0, hop))
	_her(on, world, at, "u" if t < 0.12 else "d", 4 if t > 0.52 and t < 0.66 else 0, lerpf(1.0, 0.75, p), Vector2(0, lerpf(13.5, 9.0, p) + hop))
	picture(on, world, 3, at, Vector2(0, hop))
	var flash := smoothstep(0.34, 0.42, t) * (1.0 - smoothstep(0.42, 0.85, t))
	if flash > 0.0:
		on.draw_rect(Rect2(at * T + Vector2(-0.5, -9 + hop), Vector2(17, 19)), Color(1, 0.99, 0.94, flash))
	if t > 0.7:
		_rise(on, at + Vector2(0.5, -0.6), HEART, Color("f4708e"), t - 0.7, 3, 1.1)


## She climbs in, and it takes her up and away.
static func _balloon(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	var p := smoothstep(0.0, 0.28, t)
	var up := pow(maxf(t - 0.35, 0.0), 2.0) * 95.0
	if up > 420.0:
		return
	var off := Vector2(sin(maxf(t - 0.35, 0.0) * 2.6) * 5.0, -up)
	picture(on, world, 2, at, off)
	var hop := sin(p * PI) * -7.0
	_her(on, world, at, "u" if t < 0.16 else "d", 4 if t > 0.5 and t < 0.62 else 0, lerpf(1.0, 0.8, p), Vector2(0, lerpf(13.5, 12.5, p) + hop) + off)
	picture(on, world, 3, at, off)


## The petals fold around her.
static func _flower(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	var p := smoothstep(0.0, 0.25, t)
	var sway := Vector2(sin(maxf(t - 0.75, 0.0) * 3.0) * 0.6, 0)
	if t > 0.78:
		picture(on, world, 0, at, sway)
		return
	var folds := t > 0.55
	picture(on, world, 1 if folds else 2, at)
	_her(on, world, at, "u" if t < 0.14 else "d", 4 if t > 0.38 else 0, lerpf(1.0, 0.75, p), Vector2(0, lerpf(13.5, 11.0, p) - sin(p * PI) * 4.0))
	picture(on, world, 4 if folds else 3, at)


## She lies down behind the cat, and both of them sleep. She wakes up at the start of the next stage.
static func _cat(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	var p := smoothstep(0.0, 0.3, t)
	var slow := smoothstep(0.45, 0.9, t)
	_her(on, world, at, "r" if t < 0.18 else "d", 4 if t > 0.5 else 0, lerpf(1.0, 0.9, p), Vector2(lerpf(0.0, 3.0, p), lerpf(13.5, 5.0, p) - sin(p * PI) * 5.0 + slow * 3.0))
	picture(on, world, 2 if t < 0.5 else on.flow / 3 % 2, at)
	if t > 0.4:
		_rise(on, at + Vector2(0.15, -0.1), HEART, Color("f4708e"), t - 0.4, 2, 1.2)
	if t > 0.8:
		_sleep(on, at + Vector2(0.55, -0.55), t - 0.8)


## She turns like the dancer of a music box, slower and slower.
static func _box(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	var p := smoothstep(0.0, 0.25, t)
	var turned := 12.0 * (1.0 - pow(1.0 - clampf((t - 0.2) / 1.9, 0.0, 1.0), 2.0))
	var side := int(turned + 0.5) % 4
	picture(on, world, 2, at)
	_her(on, world, at, "u" if t < 0.2 else ("dlur"[side]), 0 if side != 0 or t < 1.9 else 4, lerpf(1.0, 0.75, p), Vector2(0, lerpf(13.5, 6.5, p) - sin(p * PI) * 6.0))
	picture(on, world, 3, at)
	if t > 0.25:
		_rise(on, at + Vector2(0.5, -0.9), NOTE, Color("fff0b8"), t - 0.25, 5, 1.3)


## Her picture with her feet at foot, in units from the corner of the tile.
static func _her(on: WorldLayer, world: int, at: Vector2, face: String, row: int, size: float, foot: Vector2) -> void:
	var box := (Worlds.HER / 2 * size * 4.0).round() / 4.0
	var corner := at * T + Vector2(8, 0) + foot - Vector2(box.x / 2, box.y)
	if face == "l":
		on.draw_set_transform(Vector2(corner.x + box.x, corner.y), 0, Vector2(-1, 1))
		corner = Vector2.ZERO
	on.draw_texture_rect_region(Worlds.ALENA, Rect2(corner, box), Worlds.her_region("r" if face == "l" else face, row), WorldLayer.ON_HER[world])
	on.draw_set_transform(Vector2.ZERO)


## A few small signs that come up one after the other and fade.
static func _rise(on: WorldLayer, at: Vector2, sign_: Array, color: Color, t: float, many: int, long: float) -> void:
	for i in many:
		var life := (t - i * 0.22) / long
		if life <= 0.0 or life >= 1.0:
			continue
		var side := (fposmod(i * 0.618034 + 0.2, 1.0) - 0.5) * 24.0
		var spot := at * T + Vector2(side + sin(life * 5.0 + i) * 1.5, -life * 16.0)
		_sign(on, spot, sign_, Color(color, minf(life * 6.0, 1.0) * (1.0 - smoothstep(0.55, 1.0, life))))


static func _sleep(on: WorldLayer, at: Vector2, t: float) -> void:
	for i in 2:
		var life := fposmod(t / 2.7 + i * 0.5, 1.0)
		if t < i * 1.35:
			continue
		_sign(on, at * T + Vector2(1.0 + life * 5.0, -3.0 - life * 10.0), ZED, Color(1, 1, 1, sin(life * PI) * 0.9))


static func _sign(on: WorldLayer, spot: Vector2, sign_: Array, color: Color) -> void:
	spot = (spot * 2.0).round() / 2.0
	for shade: int in [1, 0]:          # with a dark edge below, to show on snow too
		for y in sign_.size():
			for x in (sign_[y] as String).length():
				if sign_[y][x] == "#":
					on.draw_rect(Rect2(spot + Vector2(x, y + shade) * 0.5, Vector2(0.5, 0.5)), Color(0.2, 0.1, 0.26, color.a * 0.7) if shade else color)
