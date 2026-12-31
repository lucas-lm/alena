class_name Worlds
extends RefCounted
## How the five worlds and the tiles look and what they are called.

const ALL: Array[Dictionary] = [
	{ name = "Sky",    back = Color("2c5c8c"), floor = Color("ffe9b8"), wall = Color("6f9fd8"), block = "a cloud",
		river = "the open sky", water = Color("3d7fc4"), wood = Color("c89468") },
	{ name = "Frost",  back = Color("27646e"), floor = Color("eaf4fb"), wall = Color("2f6f7c"), block = "a snowy pine",
		river = "icy water", water = Color("4d88ba"), wood = Color("7b6e84") },
	{ name = "Garden", back = Color("28503a"), floor = Color("e9c794"), wall = Color("2d7349"), block = "a hedge",
		river = "the river", water = Color("3f9dae"), wood = Color("96633f") },
	{ name = "Marsh",  back = Color("54395f"), floor = Color("b9bd77"), wall = Color("463070"), block = "a mushroom",
		river = "the swamp", water = Color("35584a"), wood = Color("93696c") },
	{ name = "Cave",   back = Color("6b352c"), floor = Color("cd906c"), wall = Color("33202d"), block = "rock",
		river = "lava", water = Color("f0641f"), wood = Color("e0a888") },
]
const TILES := {
	".": ["Floor", "Safe to walk on."],
	"#": ["Wall", "Blocks walking and shifting. Every world has its own kind."],
	"S": ["Start", "Where Alena wakes up."],
	"E": ["Exit", "Reach it to finish the stage."],
	"*": ["Ice", "You slide until something stops you. A slide counts as one step."],
	"~": ["Poison", "You have 6 steps to find a herb or the exit."],
	"+": ["Herb", "Cures poison. It grows back, so use it as often as you like."],
	"x": ["Spikes", "Down for two steps, up for one. White tips mean they rise next. They stay down while you stand on them."],
	"w": ["Water", "A river, a swamp or lava. It blocks walking and shifting. Look for a bridge."],
	"v": ["Cliff", "Too deep to climb down. It blocks walking and shifting. Look for a bridge."],
	"=": ["Bridge", "Safe to walk on. Where it is broken, the world above or below may have the next piece. Over lava it is a ridge of rock."],
}
const ROWS := "S*~+x"         ## rows of art/things.png. The exit is in art/doors.png, one for each world
const HOME := { "*": 1, "~": 3, "x": 4 }   ## the world a tile's icon is shown in
const THINGS := preload("res://art/things.png")
const DOORS := preload("res://art/doors.png")
const DOOR := Vector2(44, 54)
## The exits to choose from, a prototype: "-- --exits" shows a button for them, and "-- --exit=2" starts with one.
## All but the arch are drawn by portals.gd. time: seconds until she is gone and the panel may come.
const EXITS: Array[Dictionary] = [
	{ name = "Arch", sheet = DOORS, time = 0.85, light = Color(1, 0.76, 0.36) },
	{ name = "Ring of sparks", kind = "ring", sheet = preload("res://art/exit_ring.png"), time = 1.1, light = Color(1, 0.55, 0.18) },
	{ name = "Warp light", kind = "warp", sheet = preload("res://art/exit_warp.png"), time = 1.1, light = Color(0.36, 0.62, 1) },
	{ name = "Hole", kind = "hole", sheet = preload("res://art/exit_hole.png"), time = 1.1, light = Color(1, 0.74, 0.62) },
	{ name = "Rune gate", kind = "gate", sheet = preload("res://art/exit_gate.png"), time = 1.1, light = Color(0.78, 0.40, 1) },
	{ name = "Crack in the air", kind = "crack", sheet = preload("res://art/exit_crack.png"), time = 1.1, light = Color(0.55, 0.92, 1) },
]
static var exit := 0            ## in EXITS
const WINDOWS := preload("res://art/windows.png")
const FOG := preload("res://art/fog.png")      ## three banks of fog, one below the other
const LAMP := preload("res://art/lamp.png")
static var ALENA: Texture2D = preload("res://art/alena.png")       ## with "-- --cloak" she wears a dark cloak: see main.gd
const HER := Vector2(44, 44)                ## one picture in alena.png
const ON_WALL: Array[int] = [4, 5, 10, 9, 3] ## what stands on the icon of a wall: a box of the picture in art/worlds/


static func thing_region(tile: String, frame: int) -> Rect2:
	return Rect2(frame * 32, ROWS.find(tile) * 40, 32, 40)


static func door_sheet() -> Texture2D:
	return EXITS[exit].sheet


## The whole exit in a picture of the size of the arch, for icons, the album and the title screen.
static func door_region(world: int) -> Rect2:
	if exit == 0:
		return Rect2(Vector2(world * DOOR.x, 0), DOOR)
	return Rect2(Vector2(world, 16) * Portals.CELL + Vector2(14, 50), DOOR)


## One of the pictures in alena.png. face: "d", "u" or "r"; row: 0 standing, 1 and 2 walking, 3 her hair moves, 4 she blinks.
static func her_region(face: String, row: int) -> Rect2:
	return Rect2(Vector2("dur".find(face), row) * HER, HER)


## Draws one tile, for buttons and the guide: 16 wide and 20 high, times zoom.
static func draw_icon(on: CanvasItem, tile: String, at: Vector2, zoom: float, world := -1) -> void:
	var w: int = world if world >= 0 else HOME.get(tile, 2)
	var sheet := Scenery.SHEETS[w]
	on.draw_texture_rect_region(sheet, Rect2(at + Vector2(0, 4) * zoom, Vector2(16, 16) * zoom), Rect2(64, 64, 32, 32))
	if tile == "#":
		on.draw_texture_rect_region(sheet, Rect2(at + Vector2(0, 1) * zoom, Vector2(16, 14) * zoom), Rect2(576, 64, 32, 28))
		on.draw_texture_rect_region(sheet, Rect2(at + Vector2(0, 15) * zoom, Vector2(16, 5) * zoom), Rect2(832, 64, 32, 10))
		on.draw_texture_rect_region(sheet, Rect2(at + Vector2(0, -5) * zoom, Vector2(16, 20) * zoom), Rect2(ON_WALL[w] * 64 + 16, 256 + 22, 32, 40))
	elif tile == "v":      # the edge, and the rock below it going down into the dark
		on.draw_rect(Rect2(at + Vector2(0, 8) * zoom, Vector2(16, 12) * zoom), Scenery.LOOKS[w].abyss)
		for i in 3:
			on.draw_texture_rect_region(sheet, Rect2(at + Vector2(0, 8 + i * 3) * zoom, Vector2(16, 3) * zoom), Rect2(832, 64 + i * 6, 32, 6), Color(1, 1, 1, 1.0 - i * 0.3))
	elif tile in "w=":
		on.draw_texture_rect_region(sheet, Rect2(at + Vector2(0, 4) * zoom, Vector2(16, 16) * zoom), Rect2(Scenery.WATER, Vector2(32, 32)))
		if tile == "=" and Scenery.LOOKS[w].get("ridge", false):
			on.draw_texture_rect_region(sheet, Rect2(at + Vector2(0, 6) * zoom, Vector2(16, 6) * zoom), Rect2(64, 64, 32, 12))
			on.draw_texture_rect_region(sheet, Rect2(at + Vector2(0, 12) * zoom, Vector2(16, 5) * zoom), Rect2(832, 64, 32, 10))
		elif tile == "=":
			on.draw_texture_rect_region(sheet, Rect2(at + Vector2(0, 2) * zoom, Vector2(16, 18) * zoom), Rect2(Scenery.BRIDGE + Vector2(16, 12), Vector2(32, 36)))
	elif tile == "E":
		on.draw_texture_rect_region(door_sheet(), Rect2(at + Vector2(0.4, 0.4) * zoom, DOOR * 0.345 * zoom), door_region(w))
	elif tile != ".":
		on.draw_texture_rect_region(THINGS, Rect2(at, Vector2(16, 20) * zoom), thing_region(tile, 2 if tile == "x" else 0))
