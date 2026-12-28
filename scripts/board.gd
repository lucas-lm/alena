class_name Board
extends Control
## The world on the whole screen: draws the run, plays the animations, and turns taps and swipes into signals.

signal settled
signal tapped(cell: Vector2i)
signal swiped(dir: String)
signal lifted
signal painted(cell: Vector2i)

const FRAME := 8.0
const SWIPE := 22.0
const ACROSS := 12.0       ## tiles across the screen. Even, so that half tiles at the edges hint at more to find
const REACH := 1.35        ## how far past the screen the rift opens, so that it covers the corners before the shift ends
const LENS := Vector2(76, 60)   ## on a big map, looking into another world opens a rift this wide and high each way

var edited: Maze = null    ## the builder's maze while building
var edited_view := 0
var building: bool:
	get: return edited != null
var tile := 32.0           ## the size of a tile while playing, in our own units; main.gd picks it
var clear := Rect2(0, 0, 390, 390)   ## the part of the screen that a map may fill; the controls float around it
var corner := Rect2()      ## where the small maps float. On a big map they may lie over tiles, so the camera keeps her out from under them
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
var _mist := Color.BLACK
var _looked := []             ## the part she saw last
var _sceneries: Array[Scenery] = []   ## one for each map of the stage
var _painted: Array[int] = [] ## what is on each of them
var _around := Vector2i.ZERO  ## how many tiles of wall the screen shows beyond the map, on each side

@onready var _window: Control = $Window
@onready var _world: WorldLayer = $Window/World
@onready var _rift: WorldLayer = $Window/Rift
@onready var _front: WorldLayer = $Window/Front
@onready var _shade: Control = $Shade
@onready var _air: Air = $Air


func setup(play: Play) -> void:
	_play = play
	play.animate.connect(_animate)
	settled.connect(play.settle)
	_shade.draw.connect(_draw_shade)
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
	_mist = Worlds.ALL[maze.worlds[view if building else _play.now.pos.z]].back
	_air.visible = _scrolls()
	_air.enter(maze.worlds[view if building or not maze.big() else _play.now.pos.z])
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
	_shade.queue_redraw()


## Playing: the world fills the screen and moves along with her. Around the map its walls go on to the edges.
func _scrolls() -> bool:
	return not building and _play.maze != null and not _play.far


func _process(delta: float) -> void:
	_clock += delta
	if is_visible_in_tree() and not building and _play.maze and not _play.busy:
		for z in _play.maze.maps.size():      # paint the other worlds ahead of time, one in each frame
			if _paint(_play.maze, z):
				break
	if not _scrolls():
		return
	_follow(1.0 if still or _filmed != _play.maze else 1.0 - exp(-delta * 9.0))
	if _lens > 0.0 and _lens < 1.0:
		_lens = minf(_lens + delta / 0.16, 1.0)
		_open_lens()


## Moves the camera this much of the way (0 to 1) to where it should be.
func _follow(part: float) -> void:
	var maze := _play.maze
	var span := _span(maze)
	var least := span.position
	var most := span.end
	var middle := clear.get_center() / _window.scale
	var aim := ((_world.hero_at + Vector2(0.5, 0.5)) * WorldLayer.T - middle).clamp(least, most)
	_camera = _camera.lerp(aim, part).clamp(least, most)
	_filmed = maze
	_place((_camera * _window.scale).round() / _window.scale)
	# what is on screen now counts as seen
	var left := clear.position.x / _window.scale.x
	var right := clear.end.x / _window.scale.x
	var first := Vector2i(((_camera + Vector2(left, 0)) / WorldLayer.T).round())
	var last := Vector2i(((_camera + Vector2(right, _window.size.y)) / WorldLayer.T).round())
	var now := [maze, _play.now.pos.z, first, last]
	if now == _looked:
		return
	_looked = now
	var cells: Array[Vector2i] = []
	for y in range(first.y, last.y):
		for x in range(first.x, last.x):
			cells.append(Vector2i(x, y))
	_play.see(_play.now.pos.z, cells)


## Where the camera may go: from its first corner to its last, in pixels of the map.
## The edges of a big map stop at the edges of the clear part, so she never ends up under a button. A small map stays in its middle.
func _span(maze: Maze) -> Rect2:
	var cells := Vector2(maze.width, maze.height) * WorldLayer.T
	var least := -clear.position / _window.scale
	var most := cells - clear.end / _window.scale
	if maze.big():   # beside the small maps there is room for the first tile she can walk on
		least.x -= maxf(corner.end.x - clear.position.x - tile, 0) / _window.scale.x
	var middle := (least + most) / 2
	for i in 2:
		if not maze.big() or most[i] < least[i]:
			least[i] = middle[i]
			most[i] = middle[i]
	return Rect2(least, most - least)


func _place(corner: Vector2) -> void:
	for layer: WorldLayer in [_world, _rift, _front]:
		layer.position = -corner
	_air.follow(corner, _window.scale.x)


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


## Paints the scenery of map z if it is not there yet. True if there was something to paint.
func _paint(maze: Maze, z: int) -> bool:
	while _sceneries.size() <= z:
		_sceneries.append(Scenery.new())
		_painted.append(0)
		add_child(_sceneries[-1])
	var scenery := _sceneries[z]
	var tiles := Rect2i(-_around, Vector2i(maze.width, maze.height) + _around * 2)
	var now := hash([maze.maps[z], maze.worlds[z]])
	if _painted[z] == now and scenery.part.encloses(tiles):
		return false
	_painted[z] = now
	scenery.paint(maze, z, tiles)
	return true


func _feed(layer: WorldLayer, maze: Maze, z: int) -> void:
	_paint(maze, z)
	layer.scenery = _sceneries[z]
	layer.maze = maze
	layer.z = z
	layer.seen = null
	layer.state = _play.now
	layer.building = building
	layer.tick = _tick if not _play.busy else 0
	layer.flow = _tick
	layer.face = _play.face
	layer.flip = _play.flip
	layer.goal = _play.goal if not building else Vector2i(-1, -1)


func _fit(maze: Maze) -> void:
	var cells := Vector2(maze.width, maze.height) * WorldLayer.T
	var around := Vector2i.ZERO
	if _scrolls():
		_window.scale = Vector2.ONE * tile / WorldLayer.T
		_window.size = size / _window.scale
		_window.position = Vector2.ZERO
		var span := _span(maze)
		around = Vector2i(((-span.position).max(span.end + _window.size - cells) / WorldLayer.T).ceil()).max(Vector2i.ZERO) + Vector2i.ONE
	else:   # the whole map in a frame
		var room := Rect2(Vector2.ZERO, size).grow(-FRAME) if building else _beside_corner(cells)
		var zoom := minf(room.size.x / cells.x, room.size.y / cells.y)
		_window.scale = Vector2(zoom, zoom)
		_window.size = cells
		_window.position = (room.get_center() - cells * zoom / 2).round()
	_around = around
	queue_redraw()


## Where a whole map is shown large: beside the small maps or below them, whichever leaves it larger.
func _beside_corner(cells: Vector2) -> Rect2:
	var room := clear.grow(-FRAME)
	if not room.grow(FRAME).intersects(corner):
		return room
	var beside := room
	beside.position.x = corner.end.x + FRAME
	beside.end.x = room.end.x - 4
	var below := room
	below.position.y = corner.end.y + FRAME
	below.end.y = room.end.y
	var zoom := func(r: Rect2) -> float: return minf(r.size.x / cells.x, r.size.y / cells.y)
	return below if zoom.call(below) > zoom.call(beside) else beside


## The part of this control that shows the world.
func map_rect() -> Rect2:
	return Rect2(_window.position, _window.size * _window.scale)


## Where the maze itself is, without the walls that go on around it.
func maze_rect() -> Rect2:
	return Rect2(_window.position + _world.position * _window.scale,
		Vector2(_world.maze.width, _world.maze.height) * WorldLayer.T * _window.scale)


func _draw() -> void:
	if _scrolls():
		return
	var r := map_rect().grow(FRAME)
	draw_rect(Rect2(r.position + Vector2(0, 5), r.size), Color(0, 0, 0, 0.27))
	draw_rect(r, Color("1a1420"))


## On a wide screen, mist hides what is further than ACROSS tiles on a big map.
func _draw_shade() -> void:
	if not _scrolls() or not _play.maze.big() or clear.size.x > size.x - 1.0:
		return
	var inner := Rect2(clear.position.x, -tile * 2, clear.size.x, size.y + tile * 4)
	var tint := _mist.darkened(0.35)
	var outer := inner.grow(tile * 1.5)
	var none := Color(tint, 0.0)
	var a := [inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)]
	var b := [outer.position, Vector2(outer.end.x, outer.position.y), outer.end, Vector2(outer.position.x, outer.end.y)]
	for i in 4:
		var j := (i + 1) % 4
		_shade.draw_polygon(PackedVector2Array([a[i], a[j], b[j], b[i]]), PackedColorArray([none, none, tint, tint]))
	for r: Rect2 in [Rect2(0, 0, size.x, outer.position.y), Rect2(0, outer.end.y, size.x, size.y - outer.end.y),
			Rect2(0, outer.position.y, outer.position.x, outer.size.y), Rect2(outer.end.x, outer.position.y, size.x - outer.end.x, outer.size.y)]:
		if r.size.x > 0 and r.size.y > 0:
			_shade.draw_rect(r, tint)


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
		_air.enter(_play.maze.worlds[to.pos.z])
		_feed(_rift, _play.maze, to.pos.z)
		_feed(_front, _play.maze, to.pos.z)
		_front.show_map = false
		_front.hero_at = _flat(to.pos)
		_rift.visible = true
		_front.visible = true
		(_rift.material as ShaderMaterial).set_shader_parameter("center", (_flat(to.pos) + Vector2(0.5, 0.5)) * WorldLayer.T)
	for layer: WorldLayer in [_world, _rift, _front]:
		layer.queue_redraw()
	_frame(0.0, from, dir, kind)   # or the first picture could still show the last rift, wide open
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
			var reach := _window.size.length() * REACH
			(_rift.material as ShaderMaterial).set_shader_parameter("opening",
				Vector2(6.0 + reach * pow(p, 1.3), 1.0 + reach * pow(p, 2.4)))
			_world.modulate = Color.WHITE.lerp(Color(0.55, 0.5, 0.62), smoothstep(0.0, 0.5, p))
			_mist = (Worlds.ALL[_play.maze.worlds[from.pos.z]].back as Color).lerp(Worlds.ALL[_play.maze.worlds[_play.now.pos.z]].back, p)
			if _play.maze.big():
				_shade.queue_redraw()
			return   # the pictures stay the same; only the opening grows, so nothing has to be drawn again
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
			if not building and _swipe == "" and (_play.far or map_rect().has_point(event.position)):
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
