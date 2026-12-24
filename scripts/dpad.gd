class_name DPad
extends Control
## Four arrows that work as one pad: press for a step, hold to keep walking, slide a thumb across to turn.

signal pressed(dir: String)
signal released

const CELL := 56.0
const GAP := 4.0
const SPOTS := { "u": Vector2(1, 0), "l": Vector2(0, 1), "d": Vector2(1, 1), "r": Vector2(2, 1) }

var _on := ""
var _finger := -2              ## -2 nobody, -1 the mouse, otherwise a touch number


func _init() -> void:
	custom_minimum_size = Vector2(CELL * 3 + GAP * 2, CELL * 2 + GAP)


func arrow(dir: String) -> Rect2:
	return Rect2(SPOTS[dir] * (CELL + GAP), Vector2(CELL, CELL))


func _draw() -> void:
	for dir: String in SPOTS:
		var r := arrow(dir)
		var down := dir == _on
		draw_rect(r, Color("fff6e0") if down else Color(0, 0, 0, 0.32))
		var v: Vector3i = Rules.DIRS[dir]
		var way := Vector2(v.x, v.y) * 9.0
		var mid := r.get_center()
		draw_colored_polygon(PackedVector2Array([mid + way, mid - way * 0.7 + way.orthogonal(), mid - way * 0.7 - way.orthogonal()]),
			Color("2b2233") if down else Color("fff6e0"))


func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return                   # Godot also sends the first finger as a mouse; count each finger once
	if event is InputEventScreenTouch:
		_button(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_slide(event.index, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_button(-1, event.position, event.pressed)
	elif event is InputEventMouseMotion:
		_slide(-1, event.position)


func _button(finger: int, at: Vector2, down: bool) -> void:
	if down and _finger == -2:
		_finger = finger
		_slide(finger, at)
	elif not down and finger == _finger:
		_finger = -2
		_on = ""
		released.emit()
		queue_redraw()


func _slide(finger: int, at: Vector2) -> void:
	if finger != _finger:
		return
	for dir: String in SPOTS:
		if dir != _on and arrow(dir).has_point(at):
			_on = dir
			pressed.emit(dir)
			queue_redraw()
