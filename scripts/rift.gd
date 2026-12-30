class_name Rift
extends RefCounted
## How a rift opens. It is the same everywhere: for a shift, for a look, between two screens and on the title screen.


## How large an opening has to be so that the eye covers a screen of this size, seen from this spot.
static func reach(center: Vector2, room: Vector2) -> float:
	var most := 0.0
	for corner: Vector2 in [Vector2.ZERO, Vector2(room.x, 0), Vector2(0, room.y), room]:
		var d := (corner - center).abs()
		most = maxf(most, (d.y + sqrt(d.y * d.y + 4.0 * d.x * d.x)) / 2.0)
	return most + 6.0


## Half its width and half its height, p from 0 to 1: first a slit, then an eye, and at 1 it just covers the screen.
static func opening(p: float, most: float) -> Vector2:
	return Vector2(6.0 + most * pow(p, 1.3), 1.0 + most * pow(p, 2.0))
