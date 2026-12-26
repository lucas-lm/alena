class_name Worlds
extends RefCounted
## How the five worlds and the tiles look and what they are called.

const ALL: Array[Dictionary] = [
	{ name = "Sky",    back = Color("2c5c8c"), floor = Color("f3d8a4"), wall = Color("5a94c8"), block = "a cloud" },
	{ name = "Frost",  back = Color("27646e"), floor = Color("dfeef2"), wall = Color("1f5f60"), block = "a snowy pine" },
	{ name = "Garden", back = Color("28503a"), floor = Color("dcbc88"), wall = Color("2f6e3a"), block = "a hedge" },
	{ name = "Marsh",  back = Color("54395f"), floor = Color("a69a6c"), wall = Color("5c2f5e"), block = "a mushroom" },
	{ name = "Cave",   back = Color("6b352c"), floor = Color("a8705a"), wall = Color("3a2230"), block = "rock" },
]
const TILES := {
	".": ["Floor", "Safe to walk on."],
	"#": ["Wall", "Blocks walking and shifting. Every world has its own kind."],
	"S": ["Start", "Where Alena wakes up."],
	"E": ["Exit", "Reach it to finish the stage."],
	"*": ["Ice", "You slide until something stops you. A slide counts as one step."],
	"~": ["Poison", "You have 6 moves to find a herb or the exit."],
	"+": ["Herb", "Cures poison. It grows back, so use it as often as you like."],
	"x": ["Spikes", "Down for two steps, up for one. White tips mean they rise next. They stay down while you stand on them."],
	"k": ["Key", "Opens every door in the stage."],
	"D": ["Door", "A wall until you have the key."],
}
const ROWS := "SE*~+kDdx"     ## rows of art/things.png; "d" is an open door
const HOME := { "*": 1, "~": 3, "x": 4 }   ## the world a tile's icon is shown in
const ART := preload("res://art/worlds.png")
const THINGS := preload("res://art/things.png")
const ALENA := preload("res://art/alena.png")


static func floor_region(world: int, x: int, y: int) -> Rect2:
	return Rect2(posmod(x * 7 + y * 13 + world * 5, 5) * 32, world * 40 + 8, 32, 32)


static func wall_region(world: int, x := 0, y := 0) -> Rect2:
	return Rect2(160 + posmod(x * 5 + y * 3 + x * y, 3) * 32, world * 40, 32, 40)


static func thing_region(tile: String, frame: int) -> Rect2:
	return Rect2(frame * 32, ROWS.find(tile) * 40, 32, 40)


## Draws one tile, for buttons and the guide.
static func draw_icon(on: CanvasItem, tile: String, at: Vector2, zoom: float, world := -1) -> void:
	var w: int = world if world >= 0 else HOME.get(tile, 2)
	on.draw_texture_rect_region(ART, Rect2(at + Vector2(0, 4) * zoom, Vector2(16, 16) * zoom), floor_region(w, 0, 0))
	if tile == "#":
		on.draw_texture_rect_region(ART, Rect2(at, Vector2(16, 20) * zoom), wall_region(w))
	elif tile != ".":
		on.draw_texture_rect_region(THINGS, Rect2(at, Vector2(16, 20) * zoom), thing_region(tile, 2 if tile == "x" else 0))
