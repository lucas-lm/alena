class_name Tips
extends Control
## The guided tour: one short tip at a time, with a soft glow around the control it is about. main.gd shows the words.
## A tip follows from where she is, not from a list of steps, so it is still right after a detour or Undo. It never blocks anything.

signal changed

const TOURS := ["behind_the_hedge"]     ## the stages with tips, by file name without the number. The others show their hint
const GLOW := Color("ffd98a")
const CALM := 0.45             ## seconds she has to stand still before the next tip comes, so that it does not flicker while she walks

var on := false                ## this stage has tips
var words := ""                ## the tip to show now, or ""
var touch := false             ## speak of fingers, not of keys

var _play: Play
var _dpad: DPad
var _shift_pad: ShiftPad
var _stage := ""
var _done := {}                ## what she has done since the stage was opened. A restart does not teach it again
var _spot := ""                ## the control that glows: "walk", "shift" or ""
var _next := ["", ""]          ## the tip and the control that come as soon as she stands still
var _wait := 0.0
var _clock := 0.0


func setup(play: Play, dpad: DPad, shift_pad: ShiftPad) -> void:
	_play = play
	_dpad = dpad
	_shift_pad = shift_pad
	play.changed.connect(follow)
	shift_pad.peeked.connect(func(z: int) -> void:
		if z >= 0 and not _done.has("shift"):
			_done["look"] = true)


## The first tip of a stage is there at once.
func open(stage: String) -> void:
	_stage = stage
	on = stage in TOURS
	_done.clear()
	refit()


## The controls have moved, or changed between fingers and keys.
func refit() -> void:
	_next = _tip()
	_show()


## Something has happened: look whether another tip fits better.
func follow() -> void:
	if not _play.past.is_empty():
		var was := _play.past[-1].pos
		_done["walk" if was.z == _play.now.pos.z else "shift"] = true
		if was.z != _play.now.pos.z:
			_done.erase("look")
	var tip := _tip()
	if tip == _next:
		return
	_next = tip
	_wait = CALM
	if words != tip[0] and words != "":     # the old one is done, so it goes right away
		words = ""
		_spot = ""
		queue_redraw()
		changed.emit()


func _process(delta: float) -> void:
	_clock += delta
	modulate.a = 0.75 + 0.25 * sin(_clock * 3.2)
	if _wait > 0.0 and not _play.busy:
		_wait -= delta
		if _wait <= 0.0:
			_show()


func _show() -> void:
	_wait = 0.0
	words = _next[0]
	_spot = _next[1]
	queue_redraw()
	changed.emit()


func _draw() -> void:
	if _spot == "walk" and _dpad.visible:
		for dir: String in DPad.SPOTS:
			_glow(Rect2(_dpad.position + _dpad.arrow(dir).position, _dpad.arrow(dir).size), 8)
	elif _spot == "shift":
		var s := _shift_pad.spot("U")      # with two worlds there is only one button
		_glow(Rect2(_shift_pad.position + Vector2(s.x - s.z, s.y - s.z), Vector2(s.z, s.z) * 2), int(s.z))


func _glow(around: Rect2, corner: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = GLOW
	box.set_corner_radius_all(corner + 4)
	box.corner_detail = 16
	box.shadow_color = Color(GLOW, 0.6)
	box.shadow_size = 12
	draw_style_box(box, around.grow(4))


## What to say now, and which control glows.
func _tip() -> Array:
	if not on or _play.now.over():
		return ["", ""]
	match _stage:
		"behind_the_hedge":
			return _behind_the_hedge()
	return ["", ""]


## Stage 1: walk, shift where the hedge is in the way, walk past it, shift back.
func _behind_the_hedge() -> Array:
	var pos := _play.now.pos
	var home := _play.maze.start.z
	var below := Vector3i(pos.x, pos.y, home)
	if not _done.has("walk") and pos.z == home and not _done.has("look"):
		return ["Reach the glowing door. Walk with the arrows, or tap a tile." if touch
			else "Reach the glowing door. Walk with the arrow keys or WASD, or click a tile.", "walk"]
	if _near_door(pos):
		_done["passed"] = true
	if _done.has("passed"):
		return ["", ""]
	if pos.z != home:
		if _near_door(below):
			return ["You are past the hedge! " + ("Tap the round button to shift back." if touch else "Press Q to shift back."), "shift"]
		return ["There is no hedge here. Walk to the other side.", "walk"]
	if _play.blocked(pos + Rules.DIRS["U"]):
		return ["The red line means that this spot is blocked in the other world. Try another one.", "walk"]
	if _done.has("look"):
		return ["Holding the button only looks. " + ("A short tap shifts." if touch else "A short click shifts."), "shift"]
	return ["The hedge is in the way. " + ("Tap the round button" if touch else "Press E") + " to swap the world around you.", "shift"]


## Whether she could walk from here to the door without shifting.
func _near_door(from: Vector3i) -> bool:
	if _play.blocked(from):
		return false
	var line: Array[Vector3i] = [from]
	var i := 0
	while i < line.size():
		if _play.maze.at(line[i]) == "E":
			return true
		for d: String in ["l", "r", "u", "d"]:
			var n: Vector3i = line[i] + Rules.DIRS[d]
			if n not in line and not _play.blocked(n):
				line.append(n)
		i += 1
	return false
