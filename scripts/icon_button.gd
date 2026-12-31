class_name IconButton
extends Button
## A button that floats over the world, with a small pixel picture or with words.

const INK := Color("1a1420")
const CREAM := Color("fff6e0")
const PLUM := Color("422e60")
const SHADE := Color("2e1f49")
const RIM := Color("fff3d6")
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
	"about": [
		"...........",
		"....###....",
		"....###....",
		"...........",
		"...####....",
		"....###....",
		"....###....",
		"....###....",
		"....###....",
		"...#####...",
		"..........."],
	"language": [
		"...#####...",
		".##.#.#.##.",
		".#..#.#..#.",
		"#..#...#..#",
		"#..#...#..#",
		"###########",
		"#..#...#..#",
		"#..#...#..#",
		".#..#.#..#.",
		".##.#.#.##.",
		"...#####..."],
	"sound": [
		"...........",
		"...#....#..",
		"..##.....#.",
		"####..#...#",
		"####...#..#",
		"####...#..#",
		"####...#..#",
		"####..#...#",
		"..##.....#.",
		"...#....#..",
		"..........."],
	"quiet": [
		"...........",
		"...#.......",
		"..##.......",
		"####..#...#",
		"####...#.#.",
		"####....#..",
		"####...#.#.",
		"####..#...#",
		"..##.......",
		"...#.......",
		"..........."],
}

@export var picture := "menu":
	set(value):
		picture = value
		queue_redraw()
@export var bare := false           ## without a plate, for on paper
@export var words := "":            ## shown in place of the picture, translated
	set(value):
		words = value
		_fit()
@export var small := "":            ## a second, smaller line
	set(value):
		small = value
		_fit()
@export var strong := false         ## the button to press first
@export var raised := false         ## stands up from the page, and goes down when pressed


func _init() -> void:
	focus_mode = FOCUS_NONE
	for s: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())


func _fit() -> void:
	if words != "" and is_inside_tree():
		custom_minimum_size = Vector2(get_theme_font("font", "Button").get_string_size(tr(words), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 26, 44)
	queue_redraw()


func _enter_tree() -> void:
	_fit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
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
		plate(self, Rect2(Vector2.ZERO, size), 0.86 if not disabled else 0.5, down)
		draw_picture(self, picture, size / 2, 2.0, ink)
		return
	if raised:
		_draw_raised(down)
		return
	var lit := down != strong
	ink = INK if lit else CREAM
	plate(self, Rect2(Vector2.ZERO, size), 0.92, lit, Color("ffd166") if strong else RIM)
	var tall := 24 if strong else 17
	var y := size.y / 2 + tall * 0.33 - (9.0 if small != "" else 0.0)
	draw_string(get_theme_font("font", "Button"), Vector2(0, y), tr(words), HORIZONTAL_ALIGNMENT_CENTER, size.x, tall, ink)
	if small != "":
		draw_string(get_theme_font("font", "Label"), Vector2(0, y + 19), small, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, ink)


func _draw_raised(down: bool) -> void:
	const D := 2.0        # the size of a dot
	const LIP := 6.0
	var face := Color("ffcf6b") if strong else Color("4a3560")
	var light := Color("fff0b8") if strong else Color("7d609a")
	var lip := Color("b8603a") if strong else Color("2c1d3e")
	if is_hovered() and not down:
		face = face.lightened(0.12)
	var sink := LIP - D if down else 0.0
	var top := Rect2(0, sink, size.x, size.y - LIP)
	_rounded(Rect2(0, sink, size.x, size.y - sink), INK)
	_rounded(Rect2(D, D + sink, size.x - D * 2, size.y - sink - D * 2), lip)
	_rounded(top.grow(-D), light)
	_rounded(Rect2(D, D * 2 + sink, size.x - D * 2, top.size.y - D * 3), face)
	var ink := Color("4a2330") if strong else CREAM
	var tall := 26 if strong else 19
	var y := top.get_center().y + tall * 0.33 - (8.0 if small != "" else 0.0)
	draw_string(get_theme_font("font", "Button"), Vector2(0, y), tr(words), HORIZONTAL_ALIGNMENT_CENTER, size.x, tall, ink)
	if small != "":
		draw_string(get_theme_font("font", "Label"), Vector2(0, y + 18), small, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, ink)


## A box whose corners are cut in steps of a dot.
func _rounded(r: Rect2, color: Color) -> void:
	draw_rect(r.grow_individual(-6, 0, -6, 0), color)
	draw_rect(r.grow_individual(-2, -2, -2, -2), color)
	draw_rect(r.grow_individual(0, -6, 0, -6), color)


## A picture from ICONS around this middle. Every dot is a square of this size.
static func draw_picture(on: CanvasItem, what: String, middle: Vector2, dot: float, ink: Color) -> void:
	var at := (middle - Vector2(11, 11) * dot / 2).round()
	var rows: Array = ICONS[what]
	for y in rows.size():
		for x in 11:
			if rows[y][x] == "#":
				on.draw_rect(Rect2(at + Vector2(x, y) * dot, Vector2(dot, dot)), ink)


## The plate under everything that floats over the maze: a plum tile with an ivory rim, light above and shade below.
static func plate(on: CanvasItem, r: Rect2, alpha := 0.86, lit := false, rim := RIM) -> void:
	const N := 2.0
	rim.a *= alpha
	_box(on, Rect2(r.position + Vector2(0, 2), r.size), Color(INK, alpha * 0.45))
	_box(on, r, rim)
	var inner := r.grow(-N)
	_box(on, inner, Color(CREAM if lit else SHADE, 1.0 if lit else alpha))
	if lit:
		return
	_box(on, inner.grow_individual(0, 0, 0, -4), Color(PLUM, alpha))
	on.draw_rect(Rect2(inner.position + Vector2(5, 1), Vector2(inner.size.x - 10, 1)), Color(1, 0.9, 1, 0.22 * alpha))


## A box with its corners cut in two steps. The parts do not overlap, so it can be see-through.
static func _box(on: CanvasItem, r: Rect2, color: Color) -> void:
	on.draw_rect(Rect2(r.position + Vector2(4, 0), Vector2(r.size.x - 8, 2)), color)
	on.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 2)), color)
	on.draw_rect(Rect2(r.position + Vector2(0, 4), Vector2(r.size.x, r.size.y - 8)), color)
	on.draw_rect(Rect2(r.position + Vector2(2, r.size.y - 4), Vector2(r.size.x - 4, 2)), color)
	on.draw_rect(Rect2(r.position + Vector2(4, r.size.y - 2), Vector2(r.size.x - 8, 2)), color)
