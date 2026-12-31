class_name Board
extends Control
## The world on the whole screen: draws the run, plays the animations, and turns taps and swipes into signals.

signal settled
signal tapped(cell: Vector2i)
signal swiped(dir: String)
signal lifted

const FRAME := 8.0
const SWIPE := 22.0
const ACROSS := 12.0       ## tiles across the screen. Even, so that half tiles at the edges hint at more to find
const DUSK := Color(0.55, 0.5, 0.62)     ## what the old world fades to, while another one opens

var tile := 32.0           ## the size of a tile while playing, in our own units; main.gd picks it
var clear := Rect2(0, 0, 390, 390)   ## the part of the screen that a map may fill; the controls float around it
var corner := Rect2()      ## where the minimaps float. On a big map they may lie over tiles, so the camera keeps her out from under them
var still := false         ## no animations
var guided := false        ## the guided tour puts its own footprints on the ground, so she leaves none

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
var _mist := Color.BLACK
var _sceneries: Array[Scenery] = []   ## one for each map of the stage
var _painted: Array[int] = [] ## what is on each of them
var _around := Vector2i.ZERO  ## how many tiles of wall the screen shows beyond the map, on each side
var _halo := Node2D.new()     ## the light that falls out of the rift
var _light := LivingLight.new()
var _door := DoorLight.new()
var _puffs: Array[Dictionary] = []      ## the dust from her feet, see WorldLayer.puffs
var _at := Vector2.ZERO       ## where the corner of the map is, while a shift makes the worlds larger or smaller
var _grown := Vector2.ONE     ## how much larger the old world (x) and the new one (y) are than usual
var _gaze: Tween              ## a rift that opens or closes without a step: to look, and for Undo
var _shown := [null, 0, 0, false]    ## the maze, the map on the screen, the one she is on and whether it was shown from above, when refresh() was called last
var _won := -1.0              ## seconds since she reached the door
var _turned := -1             ## the frame of the exit that was drawn last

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
		if not _play.busy and not (_gaze and _gaze.is_running()):
			refresh())
	add_child(clock)
	play.went_back.connect(_go_back)
	_halo.material = ShaderMaterial.new()
	(_halo.material as ShaderMaterial).shader = preload("res://scripts/halo.gdshader")
	_halo.visible = false
	_halo.draw.connect(func() -> void: _halo.draw_rect(Rect2(-_at, _window.size), Color.WHITE))
	_window.add_child(_door)
	_window.move_child(_door, _rift.get_index())
	_window.add_child(_halo)
	_window.move_child(_halo, _rift.get_index())
	add_child(_light)
	move_child(_light, _shade.get_index())


## Draw everything as it is, without animation.
func refresh() -> void:
	var maze := _play.maze
	var view := _play.view
	if maze == null or _play.busy:
		return
	if _tween:
		_tween.kill()
	if _gaze:
		_gaze.kill()
	var before := _shown
	_shown = [maze, view, _play.now.pos.z, _play.far]
	_grown = Vector2.ONE
	_halo.visible = false
	_fit(maze)
	_rift.visible = false
	_front.visible = false
	_world.modulate = Color.WHITE
	_feed(_world, maze, view)
	_mist = Worlds.ALL[maze.worlds[view]].back
	_air.visible = _scrolls()
	_air.enter(maze.worlds[view])
	_world.hero = true
	_world.hero_at = _flat(_play.now.pos)
	_world.hero_lift = 0.0
	_world.pose = 0
	_world.hero_alpha = 0.5 if _play.now.dead != "" or view != _play.now.pos.z else 1.0
	if _scrolls():
		_follow(1.0 if still or _filmed != maze else 0.0)
	else:
		_place(Vector2.ZERO)
	_place_lights(view)
	if not _play.now.won or still:
		_won = -1.0
	_world.leaving = _won
	_world.queue_redraw()
	_shade.queue_redraw()
	# looking into another world: it opens and closes like a rift
	if not still and _scrolls() and before[0] == maze and before[2] == _shown[2] and not before[3] and before[1] != view:
		_look_over(before[1], view)


## The light over the world, and the light of its door.
func _place_lights(z: int) -> void:
	var maze := _play.maze
	_light.visible = _scrolls()
	_light.size = size
	_light.enter(maze.worlds[z])
	_door.visible = _scrolls()
	_door.modulate = Color.WHITE
	_door.place(_find_door(maze, z))
	_world.own_light = _door.visible


func _find_door(maze: Maze, z: int) -> Vector2:
	for y in maze.height:
		var x: int = maze.maps[z][y].find("E")
		if x >= 0:
			return Vector2(x, y)
	return Vector2(-1, -1)


## From one map to another, while she stays where she is.
func _look_over(from: int, to: int) -> void:
	var maze := _play.maze
	var home := _play.now.pos.z
	var back := to == home            # the rift with the other world in it closes again
	_feed(_world, maze, home if back else from)
	_feed(_rift, maze, from if back else to)
	_world.hero = false
	_open_wide(to if back else from, from if back else to)
	_front.hero_alpha = 1.0
	_gaze = create_tween()
	var up := (from if back else to) < home
	_gaze.tween_method(_gaze_at.bind(up, true), 1.0 if back else 0.0, 0.0 if back else 1.0, 0.2 if back else 0.26)
	_gaze.tween_callback(refresh)
	_gaze_at(1.0 if back else 0.0, up, true)


func _gaze_at(p: float, up: bool, looks := false) -> void:
	_show_rift(p, 1.0 if up else -1.0)
	if looks:           # she is not in the world that shows
		_front.modulate.a = lerpf(1.0, 0.5, p)


## The rift with her in front of it, ready to open or close.
func _open_wide(old: int, new: int) -> void:
	_door.place(_find_door(_play.maze, old))
	_feed(_front, _play.maze, new)
	_front.show_map = false
	_front.hero = true
	_front.modulate = Color.WHITE
	_front.hero_alpha = 1.0
	_front.hero_at = _flat(_play.now.pos)
	_front.hero_lift = 0.0
	_front.pose = 0
	_rift.visible = true
	_front.visible = true
	_halo.visible = true
	for layer: Node2D in [_world, _rift, _front, _halo]:
		layer.queue_redraw()


## Undo: she glides back, or the rift closes again. It is only a picture: the next press does not wait for it.
func _go_back(from: Rules.State) -> void:
	if still or from.pos == _play.now.pos or from.dead != "":
		return
	if from.pos.z != _play.now.pos.z:
		_feed(_rift, _play.maze, from.pos.z)
		_world.hero = false
		_open_wide(_play.now.pos.z, from.pos.z)
		_gaze = create_tween()
		_gaze.tween_method(_gaze_at.bind(from.pos.z < _play.now.pos.z), 1.0, 0.0, 0.26)
		_gaze.tween_callback(refresh)
		_gaze_at(1.0, from.pos.z < _play.now.pos.z)
		return
	var a := _flat(from.pos)
	var b := _flat(_play.now.pos)
	var glide := func(p: float) -> void:
		_world.hero_at = a.lerp(b, p)
		_world.queue_redraw()
	glide.call(0.0)
	_gaze = create_tween()
	_gaze.tween_method(glide, 0.0, 1.0, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_gaze.tween_callback(refresh)


## Playing: the world fills the screen and moves along with her. Around the map its walls go on to the edges.
func _scrolls() -> bool:
	return _play.maze != null and not _play.far


func _process(delta: float) -> void:
	_clock += delta
	if is_visible_in_tree() and _play.maze and not _play.busy:
		for z in _play.maze.maps.size():      # paint the other worlds ahead of time, one in each frame
			if _paint(_play.maze, z):
				break
	_live(delta)
	if not _scrolls():
		return
	_follow(1.0 if still or _filmed != _play.maze else 1.0 - exp(-delta * 9.0))


## Dust, and the moment in the door.
func _live(delta: float) -> void:
	if not _puffs.is_empty():
		for puff in _puffs:
			puff.age += delta / 0.42
		_puffs = _puffs.filter(func(puff: Dictionary) -> bool: return puff.age < 1.0)
		_world.puffs = _puffs
		_world.queue_redraw()
	if _play.maze and _play.now.won and not _play.busy and not still and _won < 3.0:      # then she is gone, and stays gone
		_won = maxf(_won, 0.0) + delta
		_world.leaving = _won
		_world.queue_redraw()
	_door.won = _won
	if _world.maze and Worlds.exit > 0 and _find_door(_world.maze, _world.z).x >= 0:      # it turns all the time
		var open := move_toward(_world.door_open, float(_door_opens(_world.maze, _world.z)), delta / 0.35)
		if open != _world.door_open or Portals.frame() != _turned:
			_world.door_open = open
			_turned = Portals.frame()
			_world.queue_redraw()


## The new exits open wide for her when she is two steps away.
func _door_opens(maze: Maze, z: int) -> bool:
	if Worlds.exit == 0 or _play.now.pos.z != z:
		return false
	var away := (_find_door(maze, z) - _flat(_play.now.pos)).abs()
	return away.x + away.y <= 2.0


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


## Where the camera may go: from its first corner to its last, in pixels of the map.
## The edges of a big map stop at the edges of the clear part, so she never ends up under a button. A small map stays in its middle.
func _span(maze: Maze) -> Rect2:
	var cells := Vector2(maze.width, maze.height) * WorldLayer.T
	var least := -clear.position / _window.scale
	var most := cells - clear.end / _window.scale
	if maze.big():   # beside the minimaps there is room for the first tile she can walk on
		least.x -= maxf(corner.end.x - clear.position.x - tile, 0) / _window.scale.x
	var middle := (least + most) / 2
	for i in 2:
		if not maze.big() or most[i] < least[i]:
			least[i] = middle[i]
			most[i] = middle[i]
	return Rect2(least, most - least)


func _place(corner: Vector2) -> void:
	_at = -corner
	var middle := (_flat(_play.now.pos) + Vector2(0.5, 0.5)) * WorldLayer.T
	for layer: Node2D in [_world, _rift, _front, _halo, _door]:
		var big := _grown.x if layer == _world or layer == _door else (_grown.y if layer == _rift else 1.0)
		layer.scale = Vector2(big, big)
		layer.position = -corner + middle * (1.0 - big)
	_air.follow(corner, _window.scale.x)
	_light.follow(corner, _window.scale.x)


## Paints the scenery of map z if it is not there yet. True if there was something to paint.
func _paint(maze: Maze, z: int) -> bool:
	while _sceneries.size() <= z:
		_sceneries.append(Scenery.new())
		_painted.append(0)
		add_child(_sceneries[-1])
	var scenery := _sceneries[z]
	var tiles := Rect2i(-_around, Vector2i(maze.width, maze.height) + _around * 2)
	var now := hash([maze.maps[z], maze.worlds[z], Worlds.exit])
	if _painted[z] == now and scenery.part.encloses(tiles):
		return false
	_painted[z] = now
	scenery.paint(maze, z, tiles)
	return true


func _feed(layer: WorldLayer, maze: Maze, z: int) -> void:
	_paint(maze, z)
	if layer.maze != maze or layer.z != z:      # otherwise it goes on opening or closing, see _live()
		layer.door_open = float(_door_opens(maze, z))
	layer.scenery = _sceneries[z]
	layer.maze = maze
	layer.z = z
	layer.state = _play.now
	layer.tick = _tick if not _play.busy else 0
	layer.flow = _tick
	layer.face = _play.face
	layer.flip = _play.flip
	layer.goal = _play.goal
	var none: Array[Rules.State] = []
	layer.past = _play.past if not guided else none
	layer.own_light = _scrolls() and layer == _world
	layer.puffs = []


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
		var room := _beside_corner(cells)
		var zoom := minf(room.size.x / cells.x, room.size.y / cells.y)
		_window.scale = Vector2(zoom, zoom)
		_window.size = cells
		_window.position = (room.get_center() - cells * zoom / 2).round()
	_around = around
	queue_redraw()


## Where a whole map is shown large: beside the minimaps or below them, whichever leaves it larger.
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
	return Rect2(_window.position + _at * _window.scale,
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
	if _gaze:
		_gaze.kill()
	var to := _play.now
	_shown = [_play.maze, to.pos.z, to.pos.z, false]
	_grown = Vector2.ONE
	_halo.visible = false
	_rift.visible = false
	_front.visible = false
	_world.modulate = Color.WHITE
	_fit(_play.maze)
	_feed(_world, _play.maze, from.pos.z)
	_world.hero = kind != "shift"
	_world.pose = 0
	_world.hero_alpha = 1.0
	_world.hero_lift = 0.0
	_place_lights(from.pos.z)
	var time := 0.1
	if kind == "walk":
		var way := to.pos - from.pos
		time = _play.pace + 0.035 * (absi(way.x) + absi(way.y) - 1)   # longer when she slides
		_puffs.append({ at = _flat(from.pos), way = Vector2(way.x, way.y).sign(), age = 0.0, seed = _play.now.steps })
		_world.puffs = _puffs
	elif kind == "shift":
		time = Rift.TIME
		_puffs.clear()
		_air.enter(_play.maze.worlds[to.pos.z])
		_light.enter(_play.maze.worlds[to.pos.z])
		_halo.visible = true
		_halo.queue_redraw()
		_feed(_rift, _play.maze, to.pos.z)
		_feed(_front, _play.maze, to.pos.z)
		_front.show_map = false
		_front.hero_at = _flat(to.pos)
		_front.hero = true
		_front.modulate = Color.WHITE
		_front.hero_alpha = 1.0
		_rift.visible = true
		_front.visible = true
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
			_world.hero_lift = sin(p * PI) * 1.6 if way.length() < 1.5 else 0.0      # a small hop
			_world.on_step = _play.now.won
			if _play.now.won:             # onto the step of the door, which is lower than the middle of the tile
				_world.hero_lift -= Leaving.STEP * smoothstep(0.0, 1.0, p)
		"bump":
			var d: Vector3i = Rules.DIRS[dir]
			_world.hero_at = _flat(from.pos) + _flat(d) * sin(p * PI) * 0.18
			_world.hero_lift = sin(p * PI) * 4.0 if d.z != 0 else 0.0
		"shift":   # she stays put; the other world comes tile by tile, from her outwards
			_world.on_step = false
			_show_rift(p, 1.0 if dir == "U" else -1.0)
			return   # the pictures stay the same; only the opening grows, so nothing has to be drawn again
	_world.queue_redraw()


## The shift, p from 0 to 1. The worlds are a stack: the one above comes down to her, so it is a little larger at first,
## and the old one sinks away below it. Going down it is the other way round. way: 1 for up, -1 for down.
func _show_rift(p: float, way: float) -> void:
	var middle := (_flat(_play.now.pos) + Vector2(0.5, 0.5)) * WorldLayer.T
	var calm := 1.0 - pow(1.0 - p, 2.0)
	_grown = Vector2(1.0 - 0.035 * way * calm, 1.0 + 0.07 * way * (1.0 - calm))
	_place(-_at)
	Rift.open([_rift.material, _halo.material], p, middle, middle + _at, _window.size, _grown.y)
	_shine(1.0 - smoothstep(0.75, 1.0, p))
	_world.modulate = Color.WHITE.lerp(DUSK, smoothstep(0.0, 0.5, p))
	_door.modulate = Color.WHITE.lerp(DUSK, smoothstep(0.0, 0.5, p))
	if _play.maze.big():
		_mist = (Worlds.ALL[_play.maze.worlds[_world.z]].back as Color).lerp(Worlds.ALL[_play.maze.worlds[_rift.z]].back, p)
		_shade.queue_redraw()


func _shine(strong: float) -> void:
	(_halo.material as ShaderMaterial).set_shader_parameter("strong", strong)


# ---- Touch and mouse ----

func cell_at(at: Vector2) -> Vector2i:
	return Vector2i((((at - _window.position) / _window.scale - _at) / WorldLayer.T).floor())


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_from = event.position
			_swipe = ""
		elif _from != Vector2.INF:
			_from = Vector2.INF
			lifted.emit()
			if _swipe == "" and (_play.far or map_rect().has_point(event.position)):
				tapped.emit(cell_at(event.position))
	elif event is InputEventMouseMotion and _from != Vector2.INF:
		var way: Vector2 = event.position - _from     # swipe to walk, keep the finger down to keep walking
		if maxf(absf(way.x), absf(way.y)) < SWIPE:
			return
		_from = event.position
		var dir := ("l" if way.x < 0 else "r") if absf(way.x) > absf(way.y) else ("u" if way.y < 0 else "d")
		if dir != _swipe:
			_swipe = dir
			swiped.emit(dir)
