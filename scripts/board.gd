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
const ACROSS := 12.0       ## tiles across the screen. Even, so that half tiles at the edges hint at more to find
const LENS := Vector2(76, 60)   ## on a big map, looking into another world opens a rift this wide and high each way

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
var _clock := 0.0             ## seconds since the start
var _began := 0.0             ## when the animation started, on that clock
var _late := 0.0              ## how far past the end of a step this frame is; the next step starts that much further on
var _camera := Vector2.ZERO   ## the corner of a big map that is on screen, in its pixels
var _filmed: Maze             ## the maze the camera is in
var _lens := 0.0              ## 0 to 1: how far the rift for looking is open
var _looked := []             ## the part she saw last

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
	_world.pose = 0
	_world.hero_alpha = 0.5 if _play.now.dead != "" or view != _play.now.pos.z else 1.0
	if _scrolls():
		_follow(1.0 if still or _filmed != maze else 0.0)
		if view != _play.now.pos.z and maze.big():
			_look_through(maze, view)
		else:
			_lens = 0.0
	else:
		_place(Vector2.ZERO)
		_lens = 0.0
		_world.seen = _play.seen(view) if not building else null
	_world.queue_redraw()


## The board shows ACROSS tiles and moves along with her. Around a small map, its walls go on to the edges of the screen.
func _scrolls() -> bool:
	return not building and _play.maze != null and not _play.far


func _process(delta: float) -> void:
	_clock += delta
	if not _scrolls():
		return
	_follow(1.0 if still or _filmed != _play.maze else 1.0 - exp(-delta * 9.0))
	if _lens > 0.0 and _lens < 1.0:
		_lens = minf(_lens + delta / 0.16, 1.0)
		_open_lens()


## Moves the camera this much of the way (0 to 1) to where it should be.
func _follow(part: float) -> void:
	var maze := _play.maze
	var most := Vector2(maze.width, maze.height) * WorldLayer.T - _window.size
	var least := (most / 2).min(Vector2.ZERO)      # a map smaller than the screen sits in the middle
	most = most.max(least)
	var aim := ((_world.hero_at + Vector2(0.5, 0.5)) * WorldLayer.T - _window.size / 2).clamp(least, most)
	_camera = _camera.lerp(aim, part).clamp(least, most)
	_filmed = maze
	_place((_camera * _window.scale).round() / _window.scale)
	# what is on screen now counts as seen
	var first := Vector2i((_camera / WorldLayer.T).round())
	var last := Vector2i(((_camera + _window.size) / WorldLayer.T).round())
	var now := [maze, _play.now.pos.z, first, last]
	if now == _looked:
		return
	_looked = now
	var cells: Array[Vector2i] = []
	for y in range(first.y, last.y):
		for x in range(first.x, last.x):
			cells.append(Vector2i(x, y))
	_play.see(_play.now.pos.z, cells)


func _place(corner: Vector2) -> void:
	for layer: WorldLayer in [_world, _rift, _front]:
		layer.position = -corner


## Looking into another world on a big map: only a small rift opens, with what is near her.
func _look_through(maze: Maze, view: int) -> void:
	var at := _play.now.pos
	_feed(_world, maze, at.z)
	_world.hero = false
	_world.modulate = Color(0.55, 0.5, 0.62)
	_feed(_rift, maze, view)
	_feed(_front, maze, view)
	_front.show_map = false
	_front.hero = true
	_front.hero_at = _flat(at)
	_front.hero_lift = 0.0
	_front.hero_alpha = 1.0
	_rift.visible = true
	_front.visible = true
	_lens = 1.0 if still else maxf(_lens, 0.01)
	_open_lens()
	_rift.queue_redraw()
	_front.queue_redraw()
	var cells: Array[Vector2i] = []
	for y in range(-4, 5):
		for x in range(-5, 6):
			var off := Vector2(x, y) * WorldLayer.T
			if absf(off.x) < LENS.x and absf(off.y) < LENS.y * (1.0 - pow(off.x / LENS.x, 2)):
				cells.append(Vector2i(at.x + x, at.y + y))
	_play.see(view, cells)


func _open_lens() -> void:
	var material: ShaderMaterial = _rift.material
	material.set_shader_parameter("center", (_flat(_play.now.pos) + Vector2(0.5, 0.5)) * WorldLayer.T)
	material.set_shader_parameter("opening", (LENS * _lens).max(Vector2.ONE))


func _feed(layer: WorldLayer, maze: Maze, z: int) -> void:
	layer.maze = maze
	layer.z = z
	layer.seen = null
	layer.state = _play.now
	layer.building = building
	layer.tick = _tick if not _play.busy else 0
	layer.face = _play.face
	layer.flip = _play.flip
	layer.goal = _play.goal if not building else Vector2i(-1, -1)


func _fit(maze: Maze) -> void:
	var cells := Vector2(maze.width, maze.height) * WorldLayer.T
	var frame := 0.0 if bleed > 0.0 else FRAME
	var around := Vector2i.ZERO
	var zoom := minf((size.x + (bleed - frame) * 2) / cells.x, (size.y - frame * 2) / cells.y)
	if _scrolls():
		var room := size + Vector2((bleed - frame) * 2, -frame * 2)
		zoom = (room.x if bleed > 0.0 else minf(room.x, room.y)) / (ACROSS * WorldLayer.T)
		around = Vector2i(((room / zoom - cells) / WorldLayer.T / 2).ceil()).max(Vector2i.ZERO) + Vector2i.ONE
		cells = room / zoom
	for layer: WorldLayer in [_world, _rift, _front]:
		layer.around = around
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
	_lens = 0.0
	_rift.visible = false
	_front.visible = false
	_world.modulate = Color.WHITE
	_fit(_play.maze)
	_feed(_world, _play.maze, from.pos.z)
	_world.hero = kind != "shift"
	_world.pose = 0
	_world.hero_alpha = 1.0
	var time := 0.1
	if kind == "walk":
		var way := to.pos - from.pos
		time = _play.pace + 0.035 * (absi(way.x) + absi(way.y) - 1)   # longer when she slides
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
	_tween.tween_callback(_finish.bind(time))
	_began = _clock - _late
	if _late > 0.0:
		_tween.custom_step(_late)


func _finish(time: float) -> void:
	_late = clampf(_clock - _began - time, 0.0, 0.05)
	settled.emit()
	_late = 0.0


func _frame(p: float, from: Rules.State, dir: String, kind: String) -> void:
	match kind:
		"walk":
			var way := _flat(_play.now.pos - from.pos)
			_world.hero_at = _flat(from.pos) + way * p
			# a foot forward in the first half of a tile, the other foot on the next tile; no steps while sliding
			var walked := p * way.length()
			_world.pose = 0 if walked > 0.55 else 1 + (from.pos.x + from.pos.y) % 2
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
	return Vector2i((((at - _window.position) / _window.scale - _world.position) / WorldLayer.T).floor())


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
