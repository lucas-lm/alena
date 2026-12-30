class_name TrialSheet
extends Control
## PROTOTYPE: a small tab at the side, and a sheet to mix the rift and choose the exit. Each choice shows itself at once.

signal chosen(what: String)

const TAB := Vector2(26, 54)

var _open := false
var _paper := Rect2()
var _rows: Array[Rect2] = []
var _away := 0.0               ## seconds until the sheet comes back, while a choice shows itself


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_PASS
	texture_filter = TEXTURE_FILTER_NEAREST


func _ready() -> void:
	resized.connect(_fit)
	_fit()


## Out of the way for this long.
func step_aside(seconds: float) -> void:
	_away = seconds
	queue_redraw()


func close() -> void:
	_open = false
	_away = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if _away > 0.0:
		_away -= delta
		if _away <= 0.0:
			queue_redraw()


## Closed, only the tab takes touches.
func _has_point(at: Vector2) -> bool:
	return _open and _away <= 0.0 or _tab().has_point(at)


func _tab() -> Rect2:
	return Rect2(Vector2(size.x - TAB.x, roundf(size.y * 0.5 - TAB.y / 2)), TAB)


func _fit() -> void:
	var wide := minf(size.x - 24, 360)
	var row := minf(52.0, (size.y - 80) / (Trial.ROWS.size() + 1))
	var tall := 44 + row * (Trial.ROWS.size() + 1) + 6
	_paper = Rect2(Vector2((size.x - wide) / 2, (size.y - tall) / 2).round(), Vector2(wide, tall))
	_rows.clear()
	for i in Trial.ROWS.size() + 1:
		_rows.append(Rect2(_paper.position + Vector2(10, 44 + row * i), Vector2(wide - 20, row - 6)))
	queue_redraw()


func _draw() -> void:
	if _open and _away > 0.0:
		return
	var font := get_theme_font("font", "Label")
	var head := get_theme_font("font", "Button")
	if not _open:
		IconButton.plate(self, _tab(), 0.8)
		draw_string(head, Vector2(_tab().position.x, _tab().get_center().y + 5), "try", HORIZONTAL_ALIGNMENT_CENTER, TAB.x, 13, IconButton.CREAM)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.08, 0.13, 0.35))
	draw_rect(_paper, Color("fff6e0"))
	draw_string(head, _paper.position + Vector2(0, 30), "The rift and the exit", HORIZONTAL_ALIGNMENT_CENTER, _paper.size.x, 22, IconButton.INK)
	for i in Trial.ROWS.size():
		var r := _rows[i]
		var row: Array = Trial.ROWS[i]
		var at: int = Trial.pick[row[0]]
		draw_rect(r, Color("f1e3c6"))
		var mid := r.get_center().y
		for side: float in [-1.0, 1.0]:
			var tip := Vector2(r.get_center().x + side * (r.size.x / 2 - 15), mid)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(side * 5, 0), tip + Vector2(-side * 4, -8), tip + Vector2(-side * 4, 8)]), Color("422e60"))
		draw_string(font, Vector2(r.position.x + 30, mid - minf(5.0, r.size.y * 0.1)), "%s  %d/%d" % [row[1], at + 1, row[2].size()], HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 60, 12 if r.size.y > 36 else 10, Color("6e5a50"))
		draw_string(head, Vector2(r.position.x + 30, mid + minf(14.0, r.size.y * 0.42)), row[2][at], HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 60, 17 if r.size.y > 36 else 14, IconButton.INK)
	var last := _rows[-1]
	for i in 2:
		var b := _half(last, i)
		draw_rect(b, IconButton.INK)
		draw_string(head, Vector2(b.position.x, b.get_center().y + 6), ["Show again", "Close"][i], HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 17, IconButton.CREAM)


func _half(r: Rect2, i: int) -> Rect2:
	return Rect2(r.position + Vector2(i * (r.size.x / 2 + 3), 0), Vector2(r.size.x / 2 - 3, r.size.y))


var _last := "shape"

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	if not event.pressed:
		return
	if not _open:
		_open = true
	elif _half(_rows[-1], 1).has_point(event.position) or not _paper.has_point(event.position):
		_open = false
	elif _half(_rows[-1], 0).has_point(event.position):
		chosen.emit(_last)
	else:
		for i in Trial.ROWS.size():
			if _rows[i].has_point(event.position):
				_last = Trial.ROWS[i][0]
				Trial.turn(_last, -1 if event.position.x < _rows[i].get_center().x - _rows[i].size.x * 0.2 else 1)
				chosen.emit(_last)
	queue_redraw()
