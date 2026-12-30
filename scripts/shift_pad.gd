class_name ShiftPad
extends Control
## Round buttons, one for each neighbouring world. Tap to shift. Hold to only look into that world:
## letting go closes the view again. Sliding away cancels both.

signal fired(dir: String)
signal peeked(z: int)          ## show this map; -1 means back to where Alena is

const PEEK_AFTER := 0.3        ## seconds. A shorter press shifts, a longer one only looks
const CANCEL := 1.5            ## how far to slide away, in button sizes
const KEYS := { "U": "E", "D": "Q" }     ## shift_up and shift_down in the input map

var keys := false:             ## show the key on each button, for computers
	set(value):
		keys = value
		queue_redraw()

var _play: Play
var _finger := -2              ## -2 nobody, -1 the mouse, otherwise a touch number
var _dir := ""
var _held := 0.0
var _peeking := false
var _looked := false           ## this press has shown the other world, so it does not shift any more
var _away := false
var _world := -1               ## PROTOTYPE: her world when it was drawn last
var _pop := 1.0                ## 0 to 1: the windows grow into place after a shift


func _init() -> void:
	custom_minimum_size = Vector2(176, 122)


func setup(play: Play) -> void:
	_play = play
	play.changed.connect(_on_changed)


func _on_changed() -> void:
	if _play.now.pos.z != _world:
		_pop = 0.0 if Look.shift and _world >= 0 else 1.0
		_world = _play.now.pos.z
	visible = _play.maze.maps.size() > 1
	queue_redraw()


func _z(dir: String) -> int:
	return _play.now.pos.z + Rules.DIRS[dir].z


func _there(dir: String) -> bool:
	return _z(dir) >= 0 and _z(dir) < _play.maze.maps.size()


## Centre and radius. Two worlds share one big button; with more, "up" is always the upper right one.
func spot(dir: String) -> Vector3:
	var right := size.x
	if _play.maze.maps.size() == 2:
		return Vector3(right - 74, size.y / 2, 54)
	return Vector3(right - 46, size.y / 2 - 17, 43) if dir == "U" else Vector3(right - 132, size.y / 2 + 13, 43)


func _process(delta: float) -> void:
	if _pop < 1.0:
		_pop = minf(_pop + delta / 0.3, 1.0)
		queue_redraw()
	if _dir == "" or _away:
		return
	_held += delta
	if _held >= PEEK_AFTER and not _peeking and not _play.busy:
		_peeking = true
		_looked = true
		peeked.emit(_z(_dir))


func _draw() -> void:
	if _play == null or _play.now == null:
		return
	for dir: String in ["U", "D"]:
		var s := spot(dir)
		var at := Vector2(s.x, s.y)
		if not _there(dir):
			if _play.maze.maps.size() > 2:
				_draw_end(at, s.z, dir)
			continue
		var p := Vector3i(_play.now.pos.x, _play.now.pos.y, _z(dir))
		if _pop < 1.0:       # softly past its size and back
			var big := 1.0 - 0.16 * pow(1.0 - _pop, 2) * cos(_pop * 5.0)
			draw_set_transform(at * (1.0 - big), 0, Vector2(big, big))
		var shut := _play.blocked(p) or _play.now.over()
		var w: int = _play.maze.worlds[p.z]
		var down := dir == _dir and not _away
		var color := Color.WHITE if not shut else Color(0.52, 0.47, 0.60)
		if not down:
			draw_circle(at + Vector2(0, 4), s.z + 1, Color(0.1, 0.06, 0.17, 0.4), true, -1, true)
		else:
			at.y += 3
		# a round window into that world, as it looks on the title screen
		var big := s.z > 50
		var wide := s.z * 2 + 4
		draw_texture_rect_region(Worlds.WINDOWS, Rect2((at - Vector2(wide, wide) / 2).round(), Vector2(wide, wide)),
			Rect2(w * 112, 0 if big else 112, wide, wide), color)
		if down:
			draw_arc(at, s.z - 1.5, 0, TAU, 56, Color("ffc95c"), 4.0, true)
		# what waits there, unless it is plain ground
		var zoom := s.z / 43.0 * 1.6
		var tile := _play.maze.at(p)
		if tile not in ".S":
			Worlds.draw_icon(self, tile, (at + Vector2(-8, -14) * zoom).round(), zoom, w)
		if shut and not _play.now.over():
			draw_line(at + Vector2(-13, -15) * zoom / 1.7, at + Vector2(13, 11) * zoom / 1.7, Color("e0301e"), 5.0, true)
			draw_line(at + Vector2(13, -15) * zoom / 1.7, at + Vector2(-13, 11) * zoom / 1.7, Color("e0301e"), 5.0, true)
		_draw_name(at + Vector2(0, s.z - 13), Worlds.ALL[w].name, 17 if big else 15, color)
		_draw_arrow(at + Vector2(0, -s.z + 2 if dir == "U" else s.z + 4), dir, color)
		if keys:
			_draw_key(at + Vector2(0.74 if dir == "U" else -0.74, -0.74) * s.z, KEYS[dir], color)
		draw_set_transform(Vector2.ZERO)


## On a slip of paper, so that it can be read over every landscape.
func _draw_name(at: Vector2, text: String, tall: int, color: Color) -> void:
	var font := get_theme_font("font", "Button")
	var wide := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x) + 14
	var slip := Rect2((at - Vector2(wide, tall + 3) / 2).round(), Vector2(wide, tall + 3))
	draw_rect(slip.grow_individual(1, 0, 1, 0), IconButton.INK)
	draw_rect(slip.grow_individual(0, 1, 0, 1), IconButton.INK)
	draw_rect(slip, IconButton.RIM * color)
	draw_string(font, Vector2(slip.position.x, slip.get_center().y + tall * 0.32), text, HORIZONTAL_ALIGNMENT_CENTER, wide, tall, Color("3a2450"))


## At the upper or lower rim: whether this button brings the world above or the one below.
func _draw_arrow(at: Vector2, dir: String, color: Color) -> void:
	var y := -3.0 if dir == "U" else 3.0
	draw_circle(at, 9.5, IconButton.INK, true, -1, true)
	draw_circle(at, 8.0, IconButton.RIM * color, true, -1, true)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-5, -y), at + Vector2(5, -y), at + Vector2(0, y)]), Color("3a2450"))


## The key that does the same, as a key cap on the outer side of the button. In the plain font: the E of the other one looks odd alone.
func _draw_key(at: Vector2, letter: String, color: Color) -> void:
	var cap := Rect2((at - Vector2(11, 12)).round(), Vector2(22, 24))
	draw_rect(cap.grow_individual(0, -2, 0, -2), IconButton.INK)
	draw_rect(cap.grow_individual(-2, 0, -2, 0), IconButton.INK)
	draw_rect(cap.grow_individual(-2, -2, -2, -2), Color("b9a58c") * color)
	draw_rect(cap.grow_individual(-2, -2, -2, -5), IconButton.RIM * color)
	draw_string(get_theme_font("font", "Label"), cap.position + Vector2(0, 17), letter, HORIZONTAL_ALIGNMENT_CENTER, 22, 16, Color("3a2450"))


## An empty place: she is in the top or the bottom world, and nothing comes after it.
func _draw_end(at: Vector2, radius: float, dir: String) -> void:
	var ink := Color(1, 0.965, 0.878, 0.7)
	draw_circle(at, radius, Color(IconButton.INK, 0.4), true, -1, true)
	for i in 12:
		draw_arc(at, radius - 1.5, TAU * i / 12, TAU * (i + 0.5) / 12, 6, ink, 2.0, true)
	draw_string(get_theme_font("font", "Button"), at + Vector2(-radius, 5), "Top" if dir == "U" else "Bottom",
		HORIZONTAL_ALIGNMENT_CENTER, radius * 2, 15, ink)


func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_grab(event.index, event.position)
		else:
			_let_go(event.index)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_grab(-1, event.position)
		else:
			_let_go(-1)
	elif event is InputEventMouseMotion:
		_drag(-1, event.position)


func _grab(finger: int, at: Vector2) -> void:
	if _finger != -2 or _play.now.over():
		return
	for dir: String in ["U", "D"]:
		var s := spot(dir)
		if _there(dir) and at.distance_to(Vector2(s.x, s.y)) <= s.z + 4:
			_finger = finger
			_dir = dir
			_held = 0.0
			_peeking = false
			_looked = false
			_away = false
			queue_redraw()
			return


func _drag(finger: int, at: Vector2) -> void:
	if finger != _finger:
		return
	var s := spot(_dir)
	var away := at.distance_to(Vector2(s.x, s.y)) > s.z * CANCEL
	if away != _away:
		_away = away
		if _peeking:
			_peeking = false
			peeked.emit(-1)
		queue_redraw()


func _let_go(finger: int) -> void:
	if finger != _finger:
		return
	var dir := _dir
	var go := not _away and not _looked
	if _peeking:
		peeked.emit(-1)
	_finger = -2
	_dir = ""
	_peeking = false
	queue_redraw()
	if go:
		fired.emit(dir)
