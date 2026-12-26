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
const WALLS := preload("res://art/walls.png")
const THINGS := preload("res://art/things.png")
const ALENA := preload("res://art/alena.png")


static func floor_region(world: int, x: int, y: int) -> Rect2:
	return Rect2(posmod(x * 7 + y * 13 + world * 5, 5) * 32, world * 40 + 8, 32, 32)


static func wall_region(world: int, x := 0, y := 0) -> Rect2:
	return Rect2(160 + posmod(x * 5 + y * 3 + x * y, 3) * 32, world * 40, 32, 40)


const TOPS := { 2: 0, 0: 128, 4: 256 }   ## worlds whose walls grow together, and where their tops start in walls.png
const EXTRAS := 4                         ## other things that stand among the walls, one row per world in walls.png
const RARE := 7                           ## one wall in this many has one


## Which extra stands on this wall, or -1. Always the same one at the same place.
static func extra(world: int, x: int, y: int) -> int:
	var n := hash(Vector3i(x, y, world + 40))
	return n / RARE % EXTRAS if n % RARE == 0 else -1


## Draws one wall in a square of size t. Hedge, cloud and rock grow together: only a wall with open ground
## in front of it shows its front, and only one with open ground behind it shows its upper edge.
static func draw_wall(on: CanvasItem, world: int, x: int, y: int, t: float, open_behind: bool, open_in_front: bool) -> void:
	var u := t / 32.0
	var spot := Rect2(x * t, y * t - 8 * u, t, 40 * u)
	var odd := extra(world, x, y)
	var grown := TOPS.has(world)
	if not grown and odd < 0:
		on.draw_texture_rect_region(ART, spot, wall_region(world, x, y))
	if grown:
		var old := wall_region(world, x, y)
		var top := Rect2(TOPS[world] + posmod(x, 4) * 32, posmod(y, 4) * 32, 32, 32)
		if open_behind:   # the upper edge is uneven, so it comes from the old picture
			on.draw_texture_rect_region(ART, Rect2(spot.position, Vector2(t, 10 * u)), Rect2(old.position, Vector2(32, 10)))
			on.draw_texture_rect_region(WALLS, Rect2(spot.position + Vector2(0, 10 * u), Vector2(t, 22 * u)), Rect2(top.position + Vector2(0, 10), Vector2(32, 22)))
		else:
			on.draw_texture_rect_region(WALLS, Rect2(spot.position, Vector2(t, t)), top)
		if open_in_front:
			on.draw_texture_rect_region(ART, Rect2(spot.position + Vector2(0, 26 * u), Vector2(t, 14 * u)), Rect2(old.position + Vector2(0, 26), Vector2(32, 14)))
	if odd >= 0:
		on.draw_texture_rect_region(WALLS, spot, Rect2(odd * 32, 128 + world * 40, 32, 40))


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
