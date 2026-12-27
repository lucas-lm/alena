class_name IconButton
extends Button
## A button that floats over the world, with a small pixel picture or with words.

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
	"back": [
		"...........",
		"....##.....",
		"...##......",
		"..##.......",
		".##########",
		"###########",
		".##########",
		"..##.......",
		"...##......",
		"....##.....",
		"..........."],
	"tick": [
		"...........",
		".........##",
		"........###",
		".......###.",
		"......###..",
		"##...###...",
		"###.###....",
		".#####.....",
		"..###......",
		"...#.......",
		"..........."],
	"sound": [
		"...........",
		"....#...#..",
		"...##....#.",
		"#####..#.#.",
		"#####...#.#",
		"#####...#.#",
		"#####...#.#",
		"#####..#.#.",
		"...##....#.",
		"....#...#..",
		"..........."],
	"quiet": [
		"...........",
		"....#......",
		"...##......",
		"#####......",
		"#####.#...#",
		"#####..#.#.",
		"#####...#..",
		"#####..#.#.",
		"...##.#...#",
		"....#......",
		"..........."],
}

@export var picture := "menu":
	set(value):
		picture = value
		queue_redraw()
@export var bare := false           ## without a plate, for on paper
@export var words := "":            ## shown in place of the picture
	set(value):
		words = value
		_fit()
@export var small := "":            ## a second, smaller line
	set(value):
		small = value
		_fit()
@export var strong := false         ## the button to press first


func _init() -> void:
	focus_mode = FOCUS_NONE
	for s: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())


func _fit() -> void:
	if words != "" and is_inside_tree():
		custom_minimum_size = Vector2(get_theme_font("font", "Button").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 26, 44)
	queue_redraw()


func _enter_tree() -> void:
	_fit()


func _draw() -> void:
	var down := is_pressed()
	var ink := INK if down else CREAM
	if disabled:
		ink.a = 0.35
	if bare:
		draw_picture(self, picture, size / 2, 2.0, Color(INK, 0.5 if down else 1.0))
		return
	if words == "":
		plate(self, Rect2(Vector2.ZERO, size), 0.62 if not disabled else 0.4, down)
		draw_picture(self, picture, size / 2, 2.0, ink)
		return
	var lit := down != strong
	ink = INK if lit else CREAM
	plate(self, Rect2(Vector2.ZERO, size), 0.72, lit, Color("ffd166") if strong else Color(1, 0.965, 0.878, 0.28))
	var tall := 24 if strong else 17
	var y := size.y / 2 + tall * 0.33 - (9.0 if small != "" else 0.0)
	draw_string(get_theme_font("font", "Button"), Vector2(0, y), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, tall, ink)
	if small != "":
		draw_string(get_theme_font("font", "Label"), Vector2(0, y + 19), small, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, ink)


## A picture from ICONS around this middle. Every dot is a square of this size.
static func draw_picture(on: CanvasItem, what: String, middle: Vector2, dot: float, ink: Color) -> void:
	var at := (middle - Vector2(11, 11) * dot / 2).round()
	var rows: Array = ICONS[what]
	for y in rows.size():
		for x in 11:
			if rows[y][x] == "#":
				on.draw_rect(Rect2(at + Vector2(x, y) * dot, Vector2(dot, dot)), ink)


## The see-through plate under everything that floats over the maze: a dark tile with its corners nibbled off.
static func plate(on: CanvasItem, r: Rect2, alpha := 0.6, lit := false, rim := Color(1, 0.965, 0.878, 0.28)) -> void:
	const N := 3.0
	var fill := CREAM if lit else Color(INK, alpha)
	on.draw_rect(Rect2(r.position + Vector2(N, 0), Vector2(r.size.x - N * 2, N)), rim)
	on.draw_rect(Rect2(r.position + Vector2(N, r.size.y - N), Vector2(r.size.x - N * 2, N)), rim)
	on.draw_rect(Rect2(r.position + Vector2(0, N), Vector2(N, r.size.y - N * 2)), rim)
	on.draw_rect(Rect2(r.position + Vector2(r.size.x - N, N), Vector2(N, r.size.y - N * 2)), rim)
	on.draw_rect(r.grow(-N), fill)
