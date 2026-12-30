class_name Look
extends RefCounted
## PROTOTYPE: the new animations and visuals, in groups that can be turned on and off to compare them with the game as it was.
## Once the owner has decided, what stays loses its switch, and this file and look_sheet.gd go.

static var steps := true       ## a little hop, dust, footprints in the snow, and Undo glides back
static var shift := true       ## the rift glows, the worlds move like a stack, and looking opens and closes a rift
static var screens := true     ## a rift leads from one screen to the next
static var door := true        ## the light of the door is alive, and she walks into it
static var light := true       ## cloud shadows, northern lights and embers move over the world
static var paper := true       ## the album, and sheets and panels that arrive softly

const ALL: Array[Array] = [
	["steps", "Walking", "A small hop, dust, footprints in the snow. Undo glides back."],
	["shift", "Shift and look", "The rift glows and the worlds move like a stack. Looking opens and closes a rift."],
	["screens", "Between screens", "A rift opens into the next stage, the album and the title."],
	["door", "The door", "Its light is alive, and she walks into it."],
	["light", "Living light", "Cloud shadows, northern lights, mist and embers."],
	["paper", "Album and sheets", "A nicer album. Sheets and panels arrive softly."],
]


static func has(key: String) -> bool:
	return { "steps": steps, "shift": shift, "screens": screens, "door": door, "light": light, "paper": paper }[key]


static func turn(key: String, on: bool) -> void:
	match key:
		"steps": steps = on
		"shift": shift = on
		"screens": screens = on
		"door": door = on
		"light": light = on
		"paper": paper = on


## How large an opening has to be so that the eye covers a screen of this size, seen from this spot.
static func reach(center: Vector2, room: Vector2) -> float:
	var most := 0.0
	for corner: Vector2 in [Vector2.ZERO, Vector2(room.x, 0), Vector2(0, room.y), room]:
		var d := (corner - center).abs()
		most = maxf(most, (d.y + sqrt(d.y * d.y + 4.0 * d.x * d.x)) / 2.0)
	return most + 6.0


## The size of the rift, p from 0 to 1: first a slit, then an eye, and at 1 it just covers the screen.
static func opening(p: float, most: float) -> Vector2:
	return Vector2(6.0 + most * pow(p, 1.3), 1.0 + most * pow(p, 2.0))
