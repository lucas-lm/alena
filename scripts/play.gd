class_name Play
extends Node
## One run through a stage: walking, shifting, undo, tap-to-walk. The board draws it; main.gd shows the texts.

signal changed                                             ## anything to show has changed
signal animate(from: Rules.State, dir: String, kind: String)   ## kind: "walk", "shift" or "bump"; the board calls settle() after
signal ended
signal spotted                                             ## she has seen a new part of a big map

## Seconds per tile. Higher is slower.
@export_range(0.05, 0.5, 0.005) var step_time := 0.14
## Seconds a direction must be held before she takes a second step. Keep it longer than step_time.
## Her first step takes this long too, so she walks on without a pause.
@export_range(0.1, 1.0, 0.01) var hold_delay := 0.19

var maze: Maze
var now: Rules.State
var past: Array[Rules.State] = []
var view := 0              ## the map on screen; differs from now.pos.z while looking around
var goal := Vector2i(-1, -1)
var note := ""
var face := "d"
var flip := false
var far := false           ## big maps only: looking at a whole map from above
var busy := false          ## an animation is running
var pace := 0.14           ## seconds per tile for the step she is taking

var _seen: Array[Dictionary] = []   ## big maps only: the cells she has seen, for each map
var _held := ""
var _wait := 0.0           ## time until the held direction walks again
var _queue := ""
var _route := ""


func open(m: Maze) -> void:
	maze = m
	_seen.clear()
	if maze.big():
		for z in maze.maps.size():
			_seen.append({})
	past.clear()
	_begin()


## Undo takes a restart back, so that one slip does not lose a long run. A finished run is over: replaying it starts afresh.
func restart() -> void:
	if now.won:
		past.clear()
	elif now.steps > 0 and now.dead == "":   # after dying, Undo goes to the step before that
		past.append(now)
	_begin("" if past.is_empty() else "Back at the start. Undo takes that back.")


func _begin(words := "") -> void:
	calm()
	now = Rules.begin(maze)
	face = "d"
	_reset_view(words)


func undo() -> void:
	calm()
	if not past.is_empty():
		now = past.pop_back()
	_reset_view()


func _reset_view(words := "") -> void:
	busy = false
	far = false
	note = words
	view = now.pos.z
	changed.emit()


## Forget held keys, queued presses and routes.
func calm() -> void:
	_held = ""
	_queue = ""
	_route = ""
	goal = Vector2i(-1, -1)


func look(z: int) -> void:
	if busy:
		return
	calm()
	if maze.big():
		far = not (far and view == z)
		view = z if far else now.pos.z
		note = "What you have seen so far. Tap to go back." if far else ""
	else:
		view = now.pos.z if view == z else z
	changed.emit()


## The cells of map z that she has seen, or null when nothing is hidden.
func seen(z: int) -> Variant:
	return _seen[z] if z < _seen.size() else null


## Remember these cells of map z. Undo and restart do not forget them.
func see(z: int, cells: Array[Vector2i]) -> void:
	if z >= _seen.size():
		return
	var before := _seen[z].size()
	for c in cells:
		if maze.has(Vector3i(c.x, c.y, z)):
			_seen[z][c] = true
	if _seen[z].size() > before:
		spotted.emit()


## A finger or key goes down. Quick presses queue up; holding keeps walking, but only over safe tiles.
func press(dir: String) -> void:
	_held = dir if dir in "lrud" else ""
	_wait = hold_delay
	_route = ""
	goal = Vector2i(-1, -1)
	if busy:
		_queue = dir
	else:
		move(dir)


## Look into another map for a moment. -1 goes back.
func peek(z: int) -> void:
	if busy:
		return
	far = false
	note = ""
	view = z if z >= 0 else now.pos.z
	changed.emit()


func release(dir := "") -> void:
	if dir == "" or dir == _held:
		_held = ""


func _process(delta: float) -> void:
	if _held != "":
		_wait -= delta
	if maze != null and not busy:
		_go_on()


## Take the next step, if there is one to take.
func _go_on() -> void:
	if now.over():
		calm()
	elif _queue != "":
		var d := _queue
		_queue = ""
		move(d)
	elif _route != "":
		var d := _route[0]
		_route = _route.substr(1)
		move(d)
	else:
		if goal.x >= 0:
			goal = Vector2i(-1, -1)
			changed.emit()
		if _held != "" and _wait <= 0.001 and _safe(maze.at(now.pos + Rules.DIRS[_held])):
			move(_held)


func move(dir: String) -> void:
	if busy or now.over():
		return
	var shifting := dir in "UD"
	if not shifting:
		face = "r" if dir == "l" else dir
		flip = dir == "l"
	var from := now
	var next := Rules.step(maze, now, dir)
	view = now.pos.z
	far = false
	note = ""
	pace = maxf(step_time, _wait) if dir == _held else step_time
	busy = true
	if next == null:
		_route = ""
		if shifting:
			note = describe(now.pos.z + Rules.DIRS[dir].z)
		animate.emit(from, dir, "bump")
	else:
		past.append(now)
		now = next
		animate.emit(from, dir, "shift" if shifting else "walk")
	if busy:   # settle() may already have run when animations are off
		changed.emit()


func settle() -> void:
	busy = false
	view = now.pos.z
	if now.over():
		ended.emit()
	changed.emit()
	if not busy:
		_go_on()   # right away, not a frame later, or walking would stutter


## Space: shift if there is only one way to go.
func shift_any() -> void:
	if now.over() or busy:
		return
	var all: Array[String] = []
	var free: Array[String] = []
	for d: String in ["U", "D"]:
		var p: Vector3i = now.pos + Rules.DIRS[d]
		if maze.has(p):
			all.append(d)
			if not blocked(p):
				free.append(d)
	if free.size() == 1:
		press(free[0])
	elif all.size() == 1:
		press(all[0])
	elif all.size() == 2:
		note = "Both worlds are blocked here." if free.is_empty() else "Two worlds are open. Pick one."
		changed.emit()


## Tap a tile: walk there over safe floor, never through a hazard.
func walk_to(cell: Vector2i) -> void:
	if now.over() or busy:
		return
	var here := Vector2i(now.pos.x, now.pos.y)
	if view != now.pos.z or far:
		look(view)
		return
	if cell == here:   # tapping her does nothing: shifting by accident was annoying
		return
	var target := maze.at(Vector3i(cell.x, cell.y, now.pos.z))
	var paths := { here: "" }
	var line: Array[Vector2i] = [here]
	var i := 0
	while i < line.size() and not paths.has(cell):
		for d: String in ["l", "r", "u", "d"]:
			var v: Vector3i = Rules.DIRS[d]
			var n := line[i] + Vector2i(v.x, v.y)
			var c := maze.at(Vector3i(n.x, n.y, now.pos.z))
			if paths.has(n) or Rules.solid(c, now.key) or (n != cell and (c == "E" or not _safe(c))):
				continue
			paths[n] = paths[line[i]] + d
			line.append(n)
		i += 1
	if not paths.has(cell):
		note = "That way is blocked here." if Rules.solid(target, now.key) else "No safe path there in this world."
		changed.emit()
		return
	var path: String = paths[cell]
	if path.length() > 1 and not _safe(target):
		path = path.left(-1)   # stop beside a hazard; the last step is yours
	calm()
	goal = cell
	_route = path.substr(1)
	move(path[0])


func blocked(p: Vector3i) -> bool:
	return Rules.solid(maze.at(p), now.key)


func _safe(tile: String) -> bool:
	return tile in ".S+kE" or (tile == "D" and now.key)


## What waits on map z at the spot where Alena stands.
func describe(z: int) -> String:
	var p := Vector3i(now.pos.x, now.pos.y, z)
	if not maze.has(p):
		return "No world there"
	var c := maze.at(p)
	if c == "#":
		return "Blocked by %s" % Worlds.ALL[maze.worlds[z]].block
	if c == "D" and not now.key:
		return "Locked door"
	if c == "x":
		return "Spikes, %s" % ("up" if Rules.spikes_up(now.steps) else "down")
	if c in ".S" or (now.key and c in "kD"):
		return "Clear"
	return Worlds.TILES[c][0]
