class_name IconButton
extends Button
## A square button over the maze with a small pixel picture instead of a word.

const INK := Color("1a1420")
const CREAM := Color("fff6e0")
const ICONS := {
	"menu": [
		"...........",
		".#########.",
		".#########.",
		"...........",
		"...........",
		".#########.",
		".#########.",
		"...........",
		"...........",
		".#########.",
		".#########."],
	"undo": [
		"...........",
		"...#.......",
		"..##.......",
		".########..",
		"##########.",
		".###....###",
		"..##.....##",
		"...#.....##",
		"........###",
		"..########.",
		"..#######.."],
	"restart": [
		"...#####..#",
		"..########.",
		".##....####",
		"##....#####",
		"##.........",
		"##.........",
		"##.......##",
		"##.......##",
		".##.....##.",
		"..#######..",
		"...#####..."],
}

@export var picture := "menu"


func _init() -> void:
	focus_mode = FOCUS_NONE
	for s: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())


func _draw() -> void:
	var down := is_pressed()
	var ink := INK if down else CREAM
	if disabled:
		ink.a = 0.35
	plate(self, Rect2(Vector2.ZERO, size), 0.62 if not disabled else 0.4, down)
	var dot := 2.0
	var at := ((size - Vector2(11, 11) * dot) / 2).round()
	var rows: Array = ICONS[picture]
	for y in rows.size():
		for x in 11:
			if rows[y][x] == "#":
				draw_rect(Rect2(at + Vector2(x, y) * dot, Vector2(dot, dot)), ink)


## The see-through plate under everything that floats over the maze: a dark tile with its corners nibbled off.
static func plate(on: CanvasItem, r: Rect2, alpha := 0.6, lit := false, rim := Color(1, 0.965, 0.878, 0.28)) -> void:
	const N := 3.0
	var fill := CREAM if lit else Color(INK, alpha)
	on.draw_rect(Rect2(r.position + Vector2(N, 0), Vector2(r.size.x - N * 2, N)), rim)
	on.draw_rect(Rect2(r.position + Vector2(N, r.size.y - N), Vector2(r.size.x - N * 2, N)), rim)
	on.draw_rect(Rect2(r.position + Vector2(0, N), Vector2(N, r.size.y - N * 2)), rim)
	on.draw_rect(Rect2(r.position + Vector2(r.size.x - N, N), Vector2(N, r.size.y - N * 2)), rim)
	on.draw_rect(r.grow(-N), fill)
