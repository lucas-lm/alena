class_name VolumeBar
extends Control
## A volume on a sheet of paper: a line with its name and a switch, and below it a rail with a knob to drag.
## The switch keeps the volume for later. Moving the knob turns it on, and moving it all the way down turns it off.

signal changed

const LINE := 44.0         ## how high the line with the switch is
const RAIL := 58.0         ## the middle of the rail, from the top
const KNOB := Vector2(20, 28)
const SWITCH := Vector2(44, 24)
const INK := Color("2b2233")
const PALE := Color("e4d6bd")
const PLUM := Color("7d609a")

@export var words := ""
var volume: int:
	get:
		return int(_slider.value)
var on := true
var picked := false:       ## the one that the keys change
	set(yes):
		picked = yes
		queue_redraw()

var _slider := HSlider.new()     # these two only take the touches: _draw() paints them
var _line := Button.new()


func _init() -> void:
	custom_minimum_size = Vector2(0, RAIL + KNOB.y / 2 + 4)
	_line.focus_mode = FOCUS_NONE
	for s: String in ["normal", "hover", "pressed", "hover_pressed"]:
		_line.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	_line.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_line.offset_bottom = LINE
	_line.pressed.connect(flip)
	add_child(_line)
	_slider.max_value = Sound.STEPS
	_slider.focus_mode = FOCUS_NONE
	_slider.scrollable = false
	for s: String in ["slider", "grabber_area", "grabber_area_highlight"]:
		_slider.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	var knob := ImageTexture.create_from_image(Image.create_empty(int(KNOB.x), int(KNOB.y), false, Image.FORMAT_RGBA8))
	for i: String in ["grabber", "grabber_highlight", "grabber_disabled"]:      # the slider needs to know its size
		_slider.add_theme_icon_override(i, knob)
	_slider.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_slider.offset_top = LINE
	_slider.value_changed.connect(func(to: float) -> void:
		on = to > 0
		_tell())
	add_child(_slider)


## Without telling anyone.
func put(to: int, is_on: bool) -> void:
	_slider.set_value_no_signal(to)
	on = is_on and to > 0
	queue_redraw()


## With the knob all the way down there is no volume to go back to, so it starts in the middle.
func flip() -> void:
	if not on and volume == 0:
		_slider.value = Sound.STEPS / 2
		return
	on = not on
	_tell()


func nudge(way: int) -> void:
	_slider.value += way


func _tell() -> void:
	queue_redraw()
	changed.emit()


func _draw() -> void:
	if picked:
		draw_rect(Rect2(Vector2.ZERO, size), Color(PALE, 0.55))
	var font := get_theme_font("font", "Button")
	var pale := 1.0 if on else 0.4
	draw_string(font, Vector2(10, 28), tr(words), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
	var at := Vector2(size.x - 8 - SWITCH.x, (LINE - SWITCH.y) / 2)
	draw_string(font, Vector2(0, 28), "%d%%" % roundi(_slider.ratio * 100), HORIZONTAL_ALIGNMENT_RIGHT, at.x - 10, 17, Color(INK, pale))
	_box(Rect2(at, SWITCH), INK)
	_box(Rect2(at, SWITCH).grow(-2), PLUM if on else PALE)
	_knob(Rect2(at + Vector2(SWITCH.x - 20 if on else 0.0, 0), Vector2(20, SWITCH.y)), on)

	var way := size.x - KNOB.x
	var x := roundf(KNOB.x / 2 + way * _slider.ratio)
	draw_rect(Rect2(8, RAIL - 5, size.x - 16, 10), INK.lerp(PALE, 1.0 - pale))
	draw_rect(Rect2(10, RAIL - 3, size.x - 20, 6), PALE)
	if on:
		draw_rect(Rect2(10, RAIL - 3, x - 10, 6), PLUM)
	for i in range(1, Sound.STEPS):
		draw_rect(Rect2(roundf(KNOB.x / 2 + way * i / Sound.STEPS) - 1, RAIL - 3, 2, 6), Color(INK, 0.25))
	_knob(Rect2(Vector2(x - KNOB.x / 2, RAIL - KNOB.y / 2), KNOB), on)


func _knob(r: Rect2, lit: bool) -> void:
	_box(r, INK)
	draw_rect(r.grow(-2), Color("b8603a") if lit else Color("a08c78"))
	draw_rect(r.grow_individual(-2, -2, -2, -6), Color("fff0b8") if lit else Color("fff6e0"))
	draw_rect(r.grow_individual(-2, -4, -2, -6), Color("ffcf6b") if lit else Color("d9c8ab"))


## A box without its corners.
func _box(r: Rect2, color: Color) -> void:
	draw_rect(r.grow_individual(-2, 0, -2, 0), color)
	draw_rect(r.grow_individual(0, -2, 0, -2), color)
