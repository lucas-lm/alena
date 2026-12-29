class_name Tips
extends Control
## The guided tour: a few big words on a card, an arrow at the control to use, and a trail on the ground where she should go.
## A tip follows from where she is, not from a list of steps, so it is still right after a detour or Undo. It never blocks anything.

const TOURS := ["behind_the_hedge"]     ## the stages with tips, by file name without the number. The others show their hint
const GOLD := Color("ffc95c")
const INK := IconButton.INK
const CALM := 0.45             ## seconds she has to stand still before the next tip comes, so that it does not flicker while she walks
const BIG := 30                ## the size of the words on the first line of a card, and of those below
const SMALL := 17
const CAP := 30.0              ## a key on the card
const ARROW := 4.0             ## screen units for each pixel of the arrow at a control
const NOTHING := { "say": "", "more": "", "keys": "", "use": "", "goal": false }

var on := false                ## this stage has tips
var touch := false             ## speak of fingers, not of keys
var tip := NOTHING             ## what to show now: "say" and "more" are the words, "keys" are drawn as keys, "use" is the control
var card := Rect2()            ## where the words are
var arrow := Rect2()           ## where the arrow at the control is, with room to bob; empty without one

var _play: Play
var _board: Board
var _dpad: DPad
var _shift_pad: ShiftPad
var _stage := ""
var _done := {}                ## what she has done since the stage was opened. A restart does not teach it again
var _next := NOTHING           ## the tip that comes as soon as she stands still
var _shown := NOTHING          ## the tip in the picture, also while it fades
var _trail: Array[Vector2i] = []       ## the way to go on, from the tile where she stands
var _wait := 0.0
var _clock := 0.0
var _wide := false
var _top := 0.0                ## below the buttons at the top
var _glow := Control.new()     ## the light around the control. Only its strength changes, so it is drawn once
var _marks := Control.new()    ## what moves: the arrows and the trail

static var _picture: ImageTexture


func _init() -> void:
	for part: Control in [_glow, _marks]:
		part.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(part)
	_glow.draw.connect(_draw_glow)
	_marks.draw.connect(_draw_marks)
	_marks.texture_filter = TEXTURE_FILTER_NEAREST


func setup(play: Play, board: Board, dpad: DPad, shift_pad: ShiftPad) -> void:
	_play = play
	_board = board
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
	modulate.a = 0.0
	refit(_wide, _top)


## The controls have moved, or changed between fingers and keys.
func refit(wide: bool, top: float) -> void:
	_wide = wide
	_top = top
	_next = _find()
	_show()


## Something has happened: look whether another tip fits better. One that is done goes right away.
func follow() -> void:
	if not _play.past.is_empty():
		var was := _play.past[-1].pos
		_done["walk" if was.z == _play.now.pos.z else "shift"] = true
		if was.z != _play.now.pos.z:
			_done.erase("look")
	var found := _find()
	if found == _next:
		return
	_next = found
	_wait = CALM
	if tip != found:
		tip = NOTHING


func _process(delta: float) -> void:
	_clock += delta
	if _wait > 0.0 and not _play.busy:
		_wait -= delta
		if _wait <= 0.0:
			_show()
	# a note, such as why a shift is blocked, goes before the tip
	modulate.a = move_toward(modulate.a, 1.0 if tip.say != "" and _play.note == "" else 0.0, delta * 6.0)
	if modulate.a > 0.0:
		_glow.modulate.a = 0.75 + 0.25 * sin(_clock * 3.2)
		_marks.queue_redraw()


func _show() -> void:
	_wait = 0.0
	tip = _next
	if tip.say != "":
		_shown = tip
		_place()
		queue_redraw()
		_glow.queue_redraw()


# ---- What to say ----

func _find() -> Dictionary:
	_trail = []
	if on and not _play.now.over():
		match _stage:
			"behind_the_hedge":
				return _behind_the_hedge()
	return NOTHING


func _say(words: String, more: String, use: String, keys := "", goal := false) -> Dictionary:
	return { "say": words, "more": more, "use": use, "keys": "" if touch or _dpad.visible and use == "walk" else keys, "goal": goal }


## Stage 1: walk, shift where the hedge is in the way, walk past it, shift back.
func _behind_the_hedge() -> Dictionary:
	var pos := _play.now.pos
	var home := _play.maze.start.z
	if not _done.has("walk") and pos.z == home and not _done.has("look"):
		return _say("Reach the door!", "Use the arrows, or tap a tile." if touch else "Use the arrow keys or WASD, or click a tile.", "walk", "ludr", true)
	if _near_door(pos):
		_done["passed"] = true
	if _done.has("passed"):
		return NOTHING
	if pos.z != home:
		if _near_door(Vector3i(pos.x, pos.y, home)):
			return _say("Now shift back!", "The door is in the garden.", "shift", "Q")
		_trail = _way(func(p: Vector3i) -> bool: return _near_door(Vector3i(p.x, p.y, home)))
		return _say("Walk past the hedge!", "It is not in this world.", "walk", "ludr", true)
	if _play.blocked(pos + Rules.DIRS["U"]):
		_trail = _way(func(p: Vector3i) -> bool: return not _play.blocked(p + Rules.DIRS["U"]))
		return _say("Blocked here!", "The red cross shows it. Try another spot.", "walk")
	if _done.has("look"):
		return _say("Just a short tap!" if touch else "Just a short click!", "Holding the button only looks.", "shift", "E")
	return _say("Swap the world!", "The hedge is in the way.", "shift", "E")


## Whether she could walk from here to the door without shifting.
func _near_door(from: Vector3i) -> bool:
	return not _play.blocked(from) and not _way(func(p: Vector3i) -> bool: return _play.maze.at(p) == "E", from).is_empty()


## The shortest walk in her world to a tile that fits, with the tile where it starts, or nothing.
func _way(fits: Callable, from := _play.now.pos) -> Array[Vector2i]:
	var before := { from: from }
	var line: Array[Vector3i] = [from]
	for p in line:       # it grows on the way
		if fits.call(p):
			var way: Array[Vector2i] = [Vector2i(p.x, p.y)]
			while p != from:
				p = before[p]
				way.push_front(Vector2i(p.x, p.y))
			return way
		for d: String in ["l", "r", "u", "d"]:
			var n: Vector3i = p + Rules.DIRS[d]
			if not before.has(n) and not _play.blocked(n):
				before[n] = p
				line.append(n)
	return []


# ---- Where it goes ----

## The tiles inside the outer walls. Only for a small maze, which is always in the middle of the clear part.
func inside() -> Rect2:
	var cells := Vector2(_play.maze.width - 2, _play.maze.height - 2) * _board.tile
	return Rect2(_board.clear.get_center() - cells / 2, cells)


func _middle(cell: Vector2i) -> Vector2:
	return inside().position + (Vector2(cell) - Vector2(0.5, 0.5)) * _board.tile


## The card is near the maze: below it on an upright screen, above it on a wide one. The arrow is right above its control.
func _place() -> void:
	arrow = Rect2()
	var tall := Vector2(_arrow_picture().get_size()) * ARROW
	var at := Vector2.INF
	if _shown.use == "shift":
		var s := _shift_pad.spot("U")      # with two worlds there is only one button
		at = _shift_pad.position + Vector2(s.x, s.y - s.z - 14)
	elif _shown.use == "walk" and _dpad.visible and not _done.has("walk"):
		at = _dpad.position + Vector2(_dpad.arrow("u").get_center().x, -8)
	if at != Vector2.INF:
		arrow = Rect2(at.x - tall.x / 2, at.y - tall.y - 8, tall.x, tall.y + 8)
	var room := minf(size_of_screen().x - 20, 420)
	var box := Vector2(maxf(_wide_as(_big(), _shown.say, BIG), minf(_wide_as(_small(), _shown.more, SMALL), room - 32)) + 32, 0)
	box.y = 12 + 36 + _small().get_multiline_string_size(_shown.more, HORIZONTAL_ALIGNMENT_CENTER, box.x - 32, SMALL).y + 12
	if _shown.keys != "":
		box.y += CAP + 10
	var bottom := inside().position.y - 12 - _board.tile * 0.6 if _wide else _shift_pad.position.y - 8 - tall.y - 14
	card = Rect2((Vector2(_board.clear.get_center().x - box.x / 2, maxf(bottom - box.y, _top))).round(), box.round())


func size_of_screen() -> Vector2:
	return (get_parent() as Control).size


func _big() -> Font:
	return get_theme_font("font", "Button")


func _small() -> Font:
	return get_theme_font("font", "Label")


func _wide_as(font: Font, words: String, tall: int) -> float:
	return ceilf(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x) + 1


# ---- Drawing ----

func _draw() -> void:
	if _shown.say == "":
		return
	draw_rect(Rect2(card.position + Vector2(0, 5), card.size).grow(3), Color(INK, 0.4))
	_plate(card, 3, IconButton.CREAM)
	var y := card.position.y + 12
	draw_string(_big(), Vector2(card.position.x, y + 26), _shown.say, HORIZONTAL_ALIGNMENT_CENTER, card.size.x, BIG, IconButton.PLUM)
	y += 36
	draw_multiline_string(_small(), Vector2(card.position.x + 16, y + _small().get_ascent(SMALL)), _shown.more, HORIZONTAL_ALIGNMENT_CENTER, card.size.x - 32, SMALL, -1, INK)
	var keys: String = _shown.keys
	var x := card.get_center().x - (keys.length() * (CAP + 6) - 6) / 2
	for k in keys:
		var cap := Rect2(roundf(x), card.end.y - 12 - CAP, CAP, CAP)
		_plate(cap, 2, Color("b9a58c"))
		draw_rect(cap.grow_individual(0, 0, 0, -4), GOLD)
		if Rules.DIRS.has(k) and k in "lrud":
			_chevron(self, cap.get_center() - Vector2(0, 2), Vector2(Rules.DIRS[k].x, Rules.DIRS[k].y), 7, INK)
		else:
			draw_string(_small(), cap.position + Vector2(0, 20), k, HORIZONTAL_ALIGNMENT_CENTER, CAP, 20, INK)
		x += CAP + 6


## A box with an edge of ink and pixel corners.
func _plate(box: Rect2, edge: int, color: Color) -> void:
	draw_rect(box.grow_individual(edge, 0, edge, 0), INK)
	draw_rect(box.grow_individual(0, edge, 0, edge), INK)
	draw_rect(box, color)


func _draw_glow() -> void:
	if _shown.use == "walk" and _dpad.visible:
		for dir: String in DPad.SPOTS:
			_light(Rect2(_dpad.position + _dpad.arrow(dir).position, _dpad.arrow(dir).size), 8)
	elif _shown.use == "shift":
		var s := _shift_pad.spot("U")
		_light(Rect2(_shift_pad.position + Vector2(s.x - s.z, s.y - s.z), Vector2(s.z, s.z) * 2), int(s.z))


func _light(around: Rect2, corner: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = GOLD
	box.set_corner_radius_all(corner + 4)
	box.corner_detail = 16
	box.shadow_color = Color(GOLD, 0.6)
	box.shadow_size = 12
	_glow.draw_style_box(box, around.grow(4))


func _draw_marks() -> void:
	var picture := _arrow_picture()
	var bob := roundf(4.0 + 4.0 * sin(_clock * 5.0))
	if arrow.size.y > 0:
		_marks.draw_texture_rect(picture, Rect2(arrow.position + Vector2(0, bob), arrow.size - Vector2(0, 8)), false)
		if touch and _shown.use == "shift":
			var at := arrow.position + Vector2(-72, 38 + bob)
			_marks.draw_string_outline(_big(), at, "Tap!", HORIZONTAL_ALIGNMENT_RIGHT, 68, BIG, 10, INK)
			_marks.draw_string(_big(), at, "Tap!", HORIZONTAL_ALIGNMENT_RIGHT, 68, BIG, IconButton.CREAM)
	if _play.view != _play.now.pos.z or tip.say == "":      # what is on the ground belongs to her world
		return
	for i in range(1, _trail.size()):      # a light runs along the trail
		var way := Vector2(_trail[i] - _trail[i - 1])
		var lit := 0.55 + 0.45 * maxf(0.0, cos(_clock * 5.0 - i * 1.1))
		_chevron(_marks, _middle(_trail[i]), way, _board.tile * 0.27, Color(INK, lit), 5.0)
		_chevron(_marks, _middle(_trail[i]), way, _board.tile * 0.27, Color(GOLD, lit))
	if _shown.goal:
		var over := _middle(_trail[-1]) - Vector2(0, _board.tile * 0.45) if not _trail.is_empty() else _middle(_door()) - Vector2(0, _board.tile * 1.0)
		var box := Vector2(picture.get_size()) * roundf(_board.tile / 16.0)
		_marks.draw_texture_rect(picture, Rect2((over - Vector2(box.x / 2, box.y + 8 - bob)).round(), box), false)


func _door() -> Vector2i:
	for y in _play.maze.height:
		for x in _play.maze.width:
			if _play.maze.at(Vector3i(x, y, _play.now.pos.z)) == "E":
				return Vector2i(x, y)
	return Vector2i.ZERO


## A solid arrow head. With an edge it is drawn a little larger, to lie below another one.
func _chevron(on_what: CanvasItem, at: Vector2, way: Vector2, reach: float, color: Color, edge := 0.0) -> void:
	var side := way.orthogonal()
	var points := PackedVector2Array([at + way * reach, at - way * reach * 0.7 + side * reach, at - way * reach * 0.7 - side * reach])
	if edge > 0.0:
		on_what.draw_polyline(points + PackedVector2Array([points[0], points[1]]), color, edge)
		return
	on_what.draw_colored_polygon(points, color)


## A thick arrow that points down, in pixels, with an edge of ink and a shaded side.
static func _arrow_picture() -> ImageTexture:
	if _picture:
		return _picture
	var rows := [5, 5, 5, 5, 5, 13, 11, 9, 7, 5, 3, 1]      # how wide each row is
	var image := Image.create_empty(15, rows.size() + 2, false, Image.FORMAT_RGBA8)
	for pass_number in 2:
		for y in rows.size():
			for x in range(7 - rows[y] / 2, 8 + rows[y] / 2):
				if pass_number == 0:
					for by: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
						image.set_pixelv(Vector2i(x, y + 1) + by, INK)
				else:
					image.set_pixel(x, y + 1, Color("fff0b8") if x == 7 - rows[y] / 2 else (Color("e89a3c") if x >= 7 + rows[y] / 2 - 1 and rows[y] > 1 else GOLD))
	_picture = ImageTexture.create_from_image(image)
	return _picture
