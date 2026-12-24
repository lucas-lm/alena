class_name Board
extends Control
## The framed map: draws the run, plays the animations, and turns taps and swipes into signals.

signal settled
signal tapped(cell: Vector2i)
signal swiped(dir: String)
signal lifted
signal painted(cell: Vector2i)

const FRAME := 8.0
const SWIPE := 22.0

var edited: Maze = null    ## the builder's maze while building
var edited_view := 0
var building: bool:
	get: return edited != null
var bleed := 0.0           ## how far the maze reaches past this control on each side; above 0 there is no frame
var still := false         ## no animations

var _play: Play
var _tween: Tween
var _from := Vector2.INF
var _swipe := ""
var _tick := 0

@onready var _window: Control = $Window
@onready var _world: WorldLayer = $Window/World
@onready var _rift: WorldLayer = $Window/Rift
@onready var _front: WorldLayer = $Window/Front


func setup(play: Play) -> void:
	_play = play
	play.animate.connect(_animate)
	settled.connect(play.settle)
	resized.connect(refresh)
	var clock := Timer.new()
	clock.wait_time = 0.45
	clock.autostart = true
	clock.timeout.connect(func() -> void:
		_tick += 1
		if not _play.busy:
			refresh())
	add_child(clock)


## Draw everything as it is, without animation.
func refresh() -> void:
	var maze := edited if building else _play.maze
	var view := edited_view if building else _play.view
	if maze == null or (_play.busy and not building):
		return
	if _tween:
		_tween.kill()
	_fit(maze)
	_rift.visible = false
	_front.visible = false
	_world.modulate = Color.WHITE
	_feed(_world, maze, view)
	_world.hero = not building
	_world.hero_at = _flat(_play.now.pos)
	_world.hero_lift = 0.0
	_world.hero_alpha = 0.5 if _play.now.dead != "" or view != _play.now.pos.z else 1.0
	_world.queue_redraw()


func _feed(layer: WorldLayer, maze: Maze, z: int) -> void:
	layer.maze = maze
	layer.z = z
	layer.state = _play.now
	layer.building = building
	layer.tick = _tick if not _play.busy else 0
	layer.face = _play.face
	layer.flip = _play.flip
	layer.goal = _play.goal if not building else Vector2i(-1, -1)


func _fit(maze: Maze) -> void:
	var cells := Vector2(maze.width, maze.height) * WorldLayer.T
	var frame := 0.0 if bleed > 0.0 else FRAME
	var zoom := minf((size.x + (bleed - frame) * 2) / cells.x, (size.y - frame * 2) / cells.y)
	_window.size = cells
	_window.scale = Vector2(zoom, zoom)
	_window.position = ((size - cells * zoom) / 2).round()
	queue_redraw()


## Where the map is, in this control's coordinates.
func map_rect() -> Rect2:
	return Rect2(_window.position, _window.size * _window.scale)


func _draw() -> void:
	if bleed > 0.0:
		return
	var r := map_rect().grow(FRAME)
	draw_rect(Rect2(r.position + Vector2(0, 5), r.size), Color(0, 0, 0, 0.27))
	draw_rect(r, Color("1a1420"))


func _flat(p: Vector3i) -> Vector2:
	return Vector2(p.x, p.y)


# ---- Animation ----

func _animate(from: Rules.State, dir: String, kind: String) -> void:
	if still:
		settled.emit()
		return
	if _tween:
		_tween.kill()
	var to := _play.now
	_feed(_world, _play.maze, from.pos.z)
	_world.hero = kind != "shift"
	_world.hero_alpha = 1.0
	var time := 0.1
	if kind == "walk":
		var way := to.pos - from.pos
		time = _play.step_time + 0.035 * (absi(way.x) + absi(way.y) - 1)   # longer when she slides
	elif kind == "shift":
		time = 0.34
		_feed(_rift, _play.maze, to.pos.z)
		_feed(_front, _play.maze, to.pos.z)
		_front.show_map = false
		_front.hero_at = _flat(to.pos)
		_rift.visible = true
		_front.visible = true
		(_rift.material as ShaderMaterial).set_shader_parameter("center", (_flat(to.pos) + Vector2(0.5, 0.5)) * WorldLayer.T)
	_tween = create_tween()
	_tween.tween_method(_frame.bind(from, dir, kind), 0.0, 1.0, time)
	_tween.tween_callback(settled.emit)


func _frame(p: float, from: Rules.State, dir: String, kind: String) -> void:
	match kind:
		"walk":
			_world.hero_at = _flat(from.pos).lerp(_flat(_play.now.pos), p)
		"bump":
			var d: Vector3i = Rules.DIRS[dir]
			_world.hero_at = _flat(from.pos) + _flat(d) * sin(p * PI) * 0.18
			_world.hero_lift = sin(p * PI) * 4.0 if d.z != 0 else 0.0
		"shift":   # she stays put; an eye opens around her and the other world pours in
			var reach := _window.size.length()
			(_rift.material as ShaderMaterial).set_shader_parameter("opening",
				Vector2(6.0 + reach * pow(p, 1.3), 1.0 + reach * pow(p, 2.4)))
			_world.modulate = Color.WHITE.lerp(Color(0.55, 0.5, 0.62), 1.0 - p)
			_rift.queue_redraw()
			_front.queue_redraw()
	_world.queue_redraw()


# ---- Touch and mouse ----

func cell_at(at: Vector2) -> Vector2i:
	return Vector2i(((at - _window.position) / _window.scale / WorldLayer.T).floor())


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_from = event.position
			_swipe = ""
			if building:
				painted.emit(cell_at(event.position))
		elif _from != Vector2.INF:
			_from = Vector2.INF
			lifted.emit()
			if not building and _swipe == "" and map_rect().has_point(event.position):
				tapped.emit(cell_at(event.position))
	elif event is InputEventMouseMotion and _from != Vector2.INF:
		if building:
			painted.emit(cell_at(event.position))
			return
		var way: Vector2 = event.position - _from     # swipe to walk, keep the finger down to keep walking
		if maxf(absf(way.x), absf(way.y)) < SWIPE:
			return
		_from = event.position
		var dir := ("l" if way.x < 0 else "r") if absf(way.x) > absf(way.y) else ("u" if way.y < 0 else "d")
		if dir != _swipe:
			_swipe = dir
			swiped.emit(dir)
