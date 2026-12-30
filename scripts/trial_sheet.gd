class_name TrialSheet
extends Control
## PROTOTYPE: a small tab at the side, and a sheet to choose the music and her clothes. Each choice is heard and seen at once.

signal chosen(what: String)
signal opened
signal closed

const TAB := Vector2(26, 54)
const ROW := 74.0
const SHOW := 112.0            ## how high the picture of her is

var silent := false            ## the music is off, so a choice would not be heard
var here := 2                  ## the world she is in
var _open := false
var _closing := false
var _paper := Rect2()
var _rows: Array[Rect2] = []
var _time := 0.0


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_PASS
	texture_filter = TEXTURE_FILTER_NEAREST


func _ready() -> void:
	resized.connect(_fit)
	_fit()


func open() -> void:
	opened.emit()
	_open = true
	Trial.pick.world = here
	queue_redraw()


func close() -> void:
	if _open:
		_open = false
		_closing = false
		closed.emit()
	queue_redraw()


func _process(delta: float) -> void:
	if _open and visible:
		_time += delta
		queue_redraw()


## Closed, only the tab takes touches.
func _has_point(at: Vector2) -> bool:
	return _open or _tab().has_point(at)


func _tab() -> Rect2:
	return Rect2(Vector2(size.x - TAB.x, roundf(size.y * 0.5 - TAB.y / 2)), TAB)


## Upright, the picture is above the choices, and on a low screen it is beside them.
func _fit() -> void:
	var low := size.y < 500
	var wide := minf(size.x - 24, 560 if low else 366)
	var tall := 10 + ROW * 2 + 52 + 48 + (0.0 if low else SHOW + 8)
	_paper = Rect2(Vector2((size.x - wide) / 2, (size.y - tall) / 2).round(), Vector2(wide, tall))
	var at := _paper.position + Vector2(10 + (190 if low else 0), 10 + (0.0 if low else SHOW + 8))
	var row := _paper.end.x - 10 - at.x
	_rows.clear()
	for high: float in [ROW, ROW, 52.0, 44.0]:
		_rows.append(Rect2(at, Vector2(row, high - 6)))
		at.y += high
	queue_redraw()


func _picture() -> Rect2:
	if size.y < 500:
		return Rect2(_paper.position + Vector2(10, 10), Vector2(180, _paper.size.y - 20))
	return Rect2(_paper.position + Vector2(10, 10), Vector2(_paper.size.x - 20, SHOW))


func _draw() -> void:
	var font := get_theme_font("font", "Label")
	var head := get_theme_font("font", "Button")
	if not _open:
		IconButton.plate(self, _tab(), 0.8)
		draw_string(head, Vector2(_tab().position.x, _tab().get_center().y + 5), "try", HORIZONTAL_ALIGNMENT_CENTER, TAB.x, 13, IconButton.CREAM)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.08, 0.13, 0.35))
	draw_rect(_paper, Color("fff6e0"))
	_draw_her()
	for i in Trial.ROWS.size():
		var r := _rows[i]
		var row: Array = Trial.ROWS[i]
		var at: int = Trial.pick[row[0]]
		draw_rect(r, Color("f1e3c6"))
		var mid := r.get_center().y
		for side: float in [-1.0, 1.0]:
			var tip := Vector2(r.get_center().x + side * (r.size.x / 2 - 15), mid)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(side * 5, 0), tip + Vector2(-side * 4, -8), tip + Vector2(-side * 4, 8)]), Color("422e60"))
		var line := Vector2(r.position.x + 28, r.position.y + 16)
		var room := r.size.x - 56
		draw_string(font, line, "%s  %d/%d" % [row[1], at + 1, row[2].size()], HORIZONTAL_ALIGNMENT_CENTER, room, 12, Color("6e5a50"))
		draw_string(head, line + Vector2(0, 19), row[2][at], HORIZONTAL_ALIGNMENT_CENTER, room, 17, IconButton.INK)
		if row[3][at] != "":
			var words: String = "The music is off. Turn it on under Audio" if silent and i == 0 else row[3][at]
			draw_multiline_string(font, line + Vector2(0, 33), words, HORIZONTAL_ALIGNMENT_CENTER, room, 12, 2, Color("6e5a50"))
	draw_rect(_rows[-1], IconButton.INK)
	draw_string(head, Vector2(_rows[-1].position.x, _rows[-1].get_center().y + 6), "Close", HORIZONTAL_ALIGNMENT_CENTER, _rows[-1].size.x, 17, IconButton.CREAM)


## From the front, walking to the side, and from behind, on the ground of the world.
func _draw_her() -> void:
	var box := _picture()
	var world: int = Trial.pick.world
	draw_texture_rect_region(Scenery.SHEETS[world], box, Rect2(Vector2.ZERO, box.size / 2))
	var step := int(_time / 0.2)
	var beat := int(_time / 0.45)
	var still := 4 if beat % 9 == 8 else 3 * (beat / 2 % 2)
	var poses: Array = [["d", still], ["r", [1, 0, 2, 0][step % 4]], ["u", still]] if box.size.x > 280 else [["d", still], ["r", [1, 0, 2, 0][step % 4]]]
	for i in poses.size():
		var at := Vector2(box.position.x + box.size.x * (i + 0.5) / poses.size() - 44, box.get_center().y - 44).round()
		for k in 3:
			draw_rect(Rect2(at + Vector2(28 - k * 4, 80 + k * 2), Vector2(32 + k * 8, 10 - k * 4)), Color(0.1, 0.05, 0.15, 0.2))
		draw_texture_rect_region(Worlds.ALENA, Rect2(at, Worlds.HER * 2), Worlds.her_region(poses[i][0], poses[i][1]), WorldLayer.ON_HER[world])


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	if not event.pressed:
		if _closing:         # only when the finger lifts, or the button below would get the same tap
			close()
		return
	if not _open:
		open()
	elif _rows[-1].has_point(event.position) or not _paper.has_point(event.position):
		_closing = true
	else:
		for i in Trial.ROWS.size():
			if _rows[i].has_point(event.position):
				var what: String = Trial.ROWS[i][0]
				Trial.turn(what, -1 if event.position.x < _rows[i].get_center().x - _rows[i].size.x * 0.2 else 1)
				chosen.emit(what)
	queue_redraw()
