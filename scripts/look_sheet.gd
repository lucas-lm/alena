class_name LookSheet
extends Control
## PROTOTYPE: a small tab at the side of the screen, and a sheet to turn each new idea on and off while playing.

signal turned

const TAB := Vector2(26, 54)

var low := false:              ## further down, clear of the photos of the album
	set(value):
		low = value
		queue_redraw()
var _open := false
var _paper := Rect2()
var _rows: Array[Rect2] = []


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_PASS
	texture_filter = TEXTURE_FILTER_NEAREST


func _ready() -> void:
	resized.connect(_fit)
	_fit()


## Closed, only the tab takes touches.
func _has_point(at: Vector2) -> bool:
	return _open or _tab().has_point(at)


func _tab() -> Rect2:
	return Rect2(Vector2(size.x - TAB.x, roundf(size.y * (0.8 if low else 0.5) - TAB.y / 2)), TAB)


func _fit() -> void:
	var wide := minf(size.x - 24, 360)
	var row := minf(62.0, (size.y - 110) / (Look.ALL.size() + 1))
	var tall := 48 + row * (Look.ALL.size() + 1) + 10
	_paper = Rect2(((size - Vector2(wide, tall)) / 2).round(), Vector2(wide, tall))
	_rows.clear()
	for i in Look.ALL.size() + 1:
		_rows.append(Rect2(_paper.position + Vector2(10, 48 + row * i), Vector2(wide - 20, row - 6)))
	queue_redraw()


func _all_on() -> bool:
	return Look.ALL.all(func(l: Array) -> bool: return Look.has(l[0]))


func _draw() -> void:
	var font := get_theme_font("font", "Label")
	var head := get_theme_font("font", "Button")
	if not _open:
		IconButton.plate(self, _tab(), 0.8)
		var c := _tab().get_center()
		draw_string(head, Vector2(_tab().position.x, c.y - 4), "new", HORIZONTAL_ALIGNMENT_CENTER, TAB.x, 11, IconButton.CREAM)
		draw_string(head, Vector2(_tab().position.x, c.y + 13), "%d" % Look.ALL.filter(func(l: Array) -> bool: return Look.has(l[0])).size(), HORIZONTAL_ALIGNMENT_CENTER, TAB.x, 18, Color("ffcf6b"))
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.08, 0.13, 0.35))
	draw_rect(_paper, Color("fff6e0"))
	draw_string(head, _paper.position + Vector2(0, 33), "What is new", HORIZONTAL_ALIGNMENT_CENTER, _paper.size.x, 24, IconButton.INK)
	for i in _rows.size():
		var r := _rows[i]
		var last := i == Look.ALL.size()
		var on: bool = _all_on() if last else Look.has(Look.ALL[i][0])
		draw_rect(r, Color("2b2233") if last else Color("f1e3c6"))
		if last:
			draw_string(head, Vector2(r.position.x, r.get_center().y + 7), "Show it as it was" if on else "Turn everything on", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, IconButton.CREAM)
			continue
		var box := Rect2(r.position + Vector2(8, r.size.y / 2 - 11), Vector2(22, 22))
		draw_rect(box, Color("4f9a4a") if on else Color("d8c8a8"))
		if on:
			IconButton.draw_picture(self, "tick", box.get_center() + Vector2(0, 1), 1.5, Color("fffaf0"))
		draw_string(head, r.position + Vector2(40, 18), Look.ALL[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, IconButton.INK)
		draw_multiline_string(font, r.position + Vector2(40, 33), Look.ALL[i][2], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 46, 12, 2, Color("6e5a50"))


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	if not event.pressed:
		return
	if not _open:
		_open = true
	else:
		var hit := -1
		for i in _rows.size():
			if _rows[i].has_point(event.position):
				hit = i
		if hit == Look.ALL.size():
			var to := not _all_on()
			for l in Look.ALL:
				Look.turn(l[0], to)
		elif hit >= 0:
			Look.turn(Look.ALL[hit][0], not Look.has(Look.ALL[hit][0]))
		elif not _paper.has_point(event.position):
			_open = false
		if hit >= 0:
			turned.emit()
	queue_redraw()
