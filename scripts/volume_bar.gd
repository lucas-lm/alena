class_name VolumeBar
extends HSlider
## A volume on a sheet of paper: its name, how loud it is, and a rail with a knob to drag. The first step is off.

const KNOB := Vector2(20, 28)
const RAIL := 46.0         ## the middle of the rail, from the top
const INK := Color("2b2233")
const PALE := Color("e4d6bd")
const PLUM := Color("7d609a")

@export var words := ""
var picked := false:       ## the one that the keys change
	set(yes):
		picked = yes
		queue_redraw()


func _init() -> void:
	max_value = Sound.STEPS
	focus_mode = FOCUS_NONE
	scrollable = false
	custom_minimum_size = Vector2(0, 68)
	for s: String in ["slider", "grabber_area", "grabber_area_highlight"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	var knob := ImageTexture.create_from_image(Image.create_empty(int(KNOB.x), int(KNOB.y), false, Image.FORMAT_RGBA8))
	for i: String in ["grabber", "grabber_highlight", "grabber_disabled"]:      # drawn below; the slider only needs to know its size
		add_theme_icon_override(i, knob)
	value_changed.connect(func(_to: float) -> void: queue_redraw())


func _draw() -> void:
	if picked:
		draw_rect(Rect2(Vector2.ZERO, size), Color(PALE, 0.55))
	var font := get_theme_font("font", "Button")
	draw_string(font, Vector2(10, 23), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
	draw_string(font, Vector2(0, 23), "%d%%" % roundi(ratio * 100) if value > 0 else "Off", HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 17, INK)
	var way := size.x - KNOB.x
	var at := roundf(KNOB.x / 2 + way * ratio)
	draw_rect(Rect2(8, RAIL - 5, size.x - 16, 10), INK)
	draw_rect(Rect2(10, RAIL - 3, size.x - 20, 6), PALE)
	draw_rect(Rect2(10, RAIL - 3, at - 10, 6), PLUM)
	for i in range(1, Sound.STEPS):
		draw_rect(Rect2(roundf(KNOB.x / 2 + way * i / Sound.STEPS) - 1, RAIL - 3, 2, 6), Color(INK, 0.25))
	var knob := Rect2(at - KNOB.x / 2, RAIL - KNOB.y / 2, KNOB.x, KNOB.y)
	draw_rect(knob.grow_individual(-2, 0, -2, 0), INK)
	draw_rect(knob.grow_individual(0, -2, 0, -2), INK)
	draw_rect(knob.grow(-2), Color("b8603a"))
	draw_rect(knob.grow_individual(-2, -2, -2, -6), Color("fff0b8"))
	draw_rect(knob.grow_individual(-2, -4, -2, -6), Color("ffcf6b"))
