class_name Rift
extends RefCounted
## How a rift opens: tile by tile, from her outwards. It is the same everywhere: for a shift, for a look, between two screens and on the
## title screen. rift.gdshaderinc draws it. All of this is in pixels of the map.

const TIME := 0.34             ## seconds, for a shift
# These two are also in rift.gdshaderinc: change them together.
const LATE := 22.0             ## how much later than its neighbour a tile can start to grow
const GROW := 34.0             ## a tile is whole when the rift reaches this much further than its middle


## How large an opening has to be so that it covers a screen of this size, seen from this spot.
static func reach(center: Vector2, room: Vector2) -> float:
	return (center.max(room - center)).length() + LATE + GROW + 20.0         # and a little more than from the middle of a tile to its corner


## How far it reaches, p from 0 to 1: first small, and at 1 it just covers the screen.
static func opening(p: float, most: float) -> float:
	return 2.0 + most * pow(p, 1.5)


## Opens the rift of these materials this far, p from 0 to 1.
## at: its middle, for the shader. seen: the same spot on the screen, which is room large.
## big: how much larger the layer of the first material is drawn at the moment.
static func open(materials: Array[ShaderMaterial], p: float, at: Vector2, seen: Vector2, room: Vector2, big := 1.0) -> void:
	var to := opening(p, reach(seen, room))
	for i in materials.size():
		dress(materials[i], at, to / (big if i == 0 else 1.0))


## How far from its middle every tile is at least half there, when it is open this far.
static func shows(to: float) -> float:
	return to - LATE - GROW / 2.0


static func dress(m: ShaderMaterial, at: Vector2, to: float) -> void:
	m.set_shader_parameter("center", at)
	m.set_shader_parameter("opening", to)
