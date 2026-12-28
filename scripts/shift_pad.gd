class_name ShiftPad
extends Control
## Round buttons, one for each neighbouring world. Tap to shift. Hold to look into that world first:
## let go to shift there, or slide away to stay.

signal fired(dir: String)
signal peeked(z: int)          ## show this map; -1 means back to where Alena is

const PEEK_AFTER := 0.2
const CANCEL := 1.5            ## how far to slide away, in button sizes

var _play: Play
var _finger := -2              ## -2 nobody, -1 the mouse, otherwise a touch number
var _dir := ""
var _held := 0.0
var _peeking := false
var _away := false


func _init() -> void:
	custom_minimum_size = Vector2(176, 122)


func setup(play: Play) -> void:
	_play = play
	play.changed.connect(_on_changed)


func _on_changed() -> void:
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
	if _dir == "" or _away:
		return
	_held += delta
	if _held >= PEEK_AFTER and not _peeking and not _play.busy:
		_peeking = true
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
		var shut := _play.blocked(p) or _play.now.over()
		var w: int = _play.maze.worlds[p.z]
		var world: Dictionary = Worlds.ALL[w]
		var down := dir == _dir and not _away
		var ink := Color("fff6e0") if not shut else Color(1, 0.965, 0.878, 0.55)
		if not down:
			draw_circle(at + Vector2(0, 5), s.z, Color(0, 0, 0, 0.35), true, -1, true)
		else:
			at.y += 3
		draw_circle(at, s.z, world.back if not shut else (world.back as Color).darkened(0.3), true, -1, true)
		draw_arc(at, s.z - 1.5, 0, TAU, 56, Color("ffd166") if down else ink, 4.0 if not shut else 2.0, true)
		# what waits there, on that world's own ground
		var zoom := s.z / 43.0 * 1.9
		var tile := _play.maze.at(p)
		if _play.now.key and tile in "kD":
			tile = "."
		draw_set_transform(Vector2.ZERO)
		Worlds.draw_icon(self, tile, (at + Vector2(-8, -17) * zoom).round(), zoom, w)
		if shut and not _play.now.over():
			draw_line(at + Vector2(-13, -15) * zoom / 1.9, at + Vector2(13, 11) * zoom / 1.9, Color("e0301e"), 5.0, true)
			draw_line(at + Vector2(13, -15) * zoom / 1.9, at + Vector2(-13, 11) * zoom / 1.9, Color("e0301e"), 5.0, true)
		_draw_arrow(at + Vector2(0, -s.z + 8 if dir == "U" else s.z - 8), dir, ink)
		draw_string(get_theme_font("font", "Button"), at + Vector2(-s.z, s.z * 0.68), world.name,
			HORIZONTAL_ALIGNMENT_CENTER, s.z * 2, 15 if s.z < 50 else 17, ink)


## At the upper or lower rim: whether this button brings the world above or the one below.
func _draw_arrow(at: Vector2, dir: String, ink: Color) -> void:
	var y := -3.5 if dir == "U" else 3.5
	draw_colored_polygon(PackedVector2Array([at + Vector2(-7, -y), at + Vector2(7, -y), at + Vector2(0, y)]), ink)


## An empty place: she is in the top or the bottom world, and nothing comes after it.
func _draw_end(at: Vector2, radius: float, dir: String) -> void:
	var ink := Color(1, 0.965, 0.878, 0.7)
	draw_circle(at, radius, Color(0.06, 0.05, 0.12, 0.45), true, -1, true)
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
	var go := not _away
	if _peeking:
		peeked.emit(-1)
	_finger = -2
	_dir = ""
	_peeking = false
	queue_redraw()
	if go:
		fired.emit(dir)
