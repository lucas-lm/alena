class_name Tips
extends Control
## The guided tour: a few big words on a card, a curved arrow to the control to use, and footprints where she should go.
## A tip follows from where she is, not from a list of steps, so it is still right after a detour or Undo. It never blocks anything.

const TOURS := ["behind_the_hedge", "one_by_one"]     ## the stages with tips, by file name without the number. The others show their hint
const CREAM := IconButton.CREAM
const PLUM := IconButton.PLUM
const TAN := Color("cdb08c")
const GOLD := Color("ffc95c")  ## as around the minimap of the world where she is
const BERRY := Color("b52f66") ## between her scarf and the blossom of the trees
const PINK := Color("ff8fae")
const VIOLET := Color("6733a8")
const START := 1.2             ## seconds to look around in a new stage before the first tip comes
const LEAD := 0.6              ## seconds to read that one before its arrows come
const CALM := 0.45             ## seconds she has to stand still before the next tip comes, so that it does not flicker while she walks
const BIG := 28                ## the size of the words on the first line of a card, and of those below
const SMALL := 17
const CAP := 30.0              ## a key on the card
const PIXEL := 1.0             ## screen units for each pixel of an arrow
const SHOE: Array[String] = [".##.", "####", "####", "####", ".##.", "....", ".##.", ".##."]
const HAND: Array[String] = [      ## C is cream and P the plum line around it. It points at the middle of its second row, HAND_TIP
	"...PP........",
	"..PCCP.......",
	"..PCCP.......",
	"..PCCP.......",
	"..PCCPPP.....",
	"..PCCPCCPP...",
	"..PCCPCCPCPP.",
	"PPPCCCCCPCPCP",
	"PCPCCCCCCCCCP",
	"PCCCCCCCCCCCP",
	".PCCCCCCCCCCP",
	"..PCCCCCCCCP.",
	"..PCCCCCCCCP.",
	"...PCCCCCCP..",
	"...PPPPPPPP.."]
const HAND_TIP := Vector2(4, 1.5)
const HAND_PIXEL := 2.0
const ROUND := 2.5             ## seconds from one slide of the hand to the next
const BEAT := 1.5              ## seconds from one short shake of an arrow to the next
const POP := 0.45              ## seconds in which a new card pops up and wobbles. After that it stands still, to be read
const NOTHING := { "say": "", "more": "", "keys": "", "use": "", "goal": "" }

var on := false                ## this stage has tips
var touch := false             ## speak of fingers, not of keys
var tip := NOTHING             ## what to show now: "say" and "more" are the words in English, "keys" are drawn as keys
                               ## "use" is the control: "walk", "swipe" for a finger on the maze, or "U" or "D" for a shift button. "goal" is a second thing to show: an arrow at the "exit"
                               ## or at the minimaps, "maps", or a crossed out one that would "skip" a world
var card := Rect2()            ## where the words are
var arrow := Rect2()           ## where the arrow to the control is; empty without one
var tip_of_arrow := Vector2.ZERO

var _play: Play
var _board: Board
var _dpad: DPad
var _shift_pad: ShiftPad
var _maps: Control
var _stage := ""
var _done := {}                ## what she has done since the stage was opened. A restart does not teach it again
var _next := NOTHING           ## the tip that comes as soon as she stands still
var _shown := NOTHING          ## the tip in the picture, also while it fades
var _trail: Array[Vector2i] = []       ## the way to go on, from the tile where she stands
var _wait := 0.0
var _lead := 0.0               ## how long the arrows still stay away
var _clock := 0.0
var _age := POP                ## how long the card has been there
var _sliding := 0.0            ## how long the hand has been there
var _wide := false
var _top := 0.0                ## below the buttons at the top
var _glow := Control.new()     ## the light around the control. Only its strength changes, so it is drawn once
var _marks := Control.new()    ## what moves: the arrows and the footprints
var _pointer: ImageTexture     ## the arrow to the control
var _push := Vector2.ZERO      ## where it drifts
var _second: ImageTexture      ## the one to the goal, and where it is
var _second_at := Rect2()
var _second_push := Vector2.ZERO
var _second_tip := Vector2.ZERO
var _cross := Vector2.ZERO     ## where a skipped world is crossed out


func _init() -> void:
	for part: Control in [_glow, _marks]:
		part.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(part)
	_glow.draw.connect(_draw_glow)
	_marks.draw.connect(_draw_marks)
	_marks.texture_filter = TEXTURE_FILTER_NEAREST


func setup(play: Play, board: Board, dpad: DPad, shift_pad: ShiftPad, maps: Control) -> void:
	_play = play
	_board = board
	_dpad = dpad
	_shift_pad = shift_pad
	_maps = maps
	play.changed.connect(follow)
	shift_pad.peeked.connect(func(z: int) -> void:
		if z >= 0 and not _done.has("shift"):
			_done["look"] = true)


## The first tip of a stage comes after a moment. Whoever walks on before that does not get to see it.
func open(stage: String) -> void:
	_stage = stage
	on = stage in TOURS
	_done.clear()
	if stage != TOURS[0]:      # only the first stage teaches how to walk
		_done["walk"] = true
	modulate.a = 0.0
	tip = NOTHING
	_next = _find()
	_wait = START
	_lead = LEAD


## The controls have moved, or changed between fingers and keys.
func refit(wide: bool, top: float) -> void:
	_wide = wide
	_top = top
	_next = _find()
	if _wait <= 0.0:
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
	_lead = 0.0
	if tip != found:
		tip = NOTHING


func _process(delta: float) -> void:
	_clock += delta
	if _wait > 0.0 and not _play.busy:
		_wait -= minf(delta, 0.1)      # painting a new stage can take a while, and that does not count
		if _wait <= 0.0:
			_show()
	# a note, such as why a shift is blocked, goes before the tip
	modulate.a = move_toward(modulate.a, 1.0 if tip.say != "" and _play.note == "" else 0.0, delta * 6.0)
	if _age < POP:
		_age = minf(_age + minf(delta, 0.1), POP)
		queue_redraw()
	if modulate.a > 0.0:
		if tip.say != "":
			_lead -= minf(delta, 0.1)
			_sliding = 0.0 if _lead > 0.0 else _sliding + delta
		_marks.modulate.a = 0.0 if _lead > 0.0 else move_toward(_marks.modulate.a, 1.0, delta * 5.0)
		_glow.modulate.a = (0.7 + 0.3 * sin(_clock * 4.2)) * _marks.modulate.a
		_marks.queue_redraw()


func _show() -> void:
	_wait = 0.0
	if tip != _next:
		_age = 0.0
	tip = _next
	_sliding = 0.0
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
			"one_by_one":
				return _one_by_one()
	return NOTHING


func _say(words: String, more: String, use: String, keys := "", goal := "") -> Dictionary:
	return { "say": words, "more": more, "use": use, "keys": "" if touch or _dpad.visible and use == "walk" else keys, "goal": goal }


## Stage 1: walk, shift where the hedge is in the way, walk past it, shift back.
func _behind_the_hedge() -> Dictionary:
	var pos := _play.now.pos
	var home := _play.maze.start.z
	if not _done.has("walk") and pos.z == home and not _done.has("look"):
		if touch:      # nothing on the screen tells that a finger on the maze works like a joystick, so a hand shows it
			return _say("Reach the exit", "Slide a finger to walk, or use the arrows.", "swipe", "", "exit")
		return _say("Reach the exit", "Use the arrow keys or WASD, or click a tile.", "walk", "ludr", "exit")
	if _near_door(pos):
		_done["passed"] = true
	if _done.has("passed"):
		return NOTHING
	if pos.z != home:
		if _near_door(Vector3i(pos.x, pos.y, home)):
			return _say("Now shift back", "Tap once more. The exit is in the garden." if touch else "The exit is in the garden.", "D", "Q")
		_trail = _way(func(p: Vector3i) -> bool: return _near_door(Vector3i(p.x, p.y, home)))
		return _say("Walk past the hedge", "It is not in this world.", "walk", "ludr")
	if _play.blocked(pos + Rules.DIRS["U"]):
		_trail = _way(func(p: Vector3i) -> bool: return not _play.blocked(p + Rules.DIRS["U"]))
		return _say("Blocked here", "The red cross shows it. Try another spot.", "walk")
	if _done.has("look"):
		return _only_looked("U")
	return _say("Swap the world", "Tap to get past the hedge." if touch else "The hedge is in the way.", "U", "E")


## Stage 2: the worlds are a stack, and she cannot skip one. Said once each, without showing the way: the owner found more too much.
func _one_by_one() -> Dictionary:
	var deep := _play.now.pos.z
	if deep == _play.maze.maps.size() - 1:
		_done["passed"] = true
	if _done.has("passed"):
		return NOTHING
	if deep > 0:
		return _say("No skipping worlds", "She goes one up or one down at a time.", "", "", "skip")
	if _done.has("shift"):
		return NOTHING
	if _done.has("look"):
		return _only_looked("D")
	return _say("A stack of worlds", "No way out here. Tap to go one down." if touch else "No way out here. Go one down.", "D", "Q", "maps")


func _only_looked(dir: String) -> Dictionary:
	return _say("Just a short tap" if touch else "Just a short click", "Holding the button only looks.", dir, ShiftPad.KEYS[dir])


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


## The card is near the maze: below it on an upright screen, above it on a wide one.
## The arrow comes from the card and ends beside its control. It ends above it on a wide screen, where the card is further away,
## and where there are two shift buttons side by side. Then the card leaves more room below.
func _place() -> void:
	arrow = Rect2()
	_pointer = null
	var button := Rect2()
	var two := _play.maze.maps.size() > 2
	var gap := 46.0 if not two else 88.0       # between the card and the controls
	var shift: bool = _shown.use in ["U", "D"]
	if shift:
		var s := _shift_pad.spot(_shown.use)
		button = Rect2(_shift_pad.position + Vector2(s.x - s.z, s.y - s.z), Vector2(s.z, s.z) * 2)
	elif _shown.use == "walk" and _dpad.visible and not _done.has("walk"):
		button = Rect2(_dpad.position + _dpad.arrow("u").position, _dpad.arrow("u").size)
	if button.has_area():
		var side := -1.0 if shift else 1.0       # it comes from the middle of the screen
		var from := Vector2.ZERO
		var bend := Vector2.ZERO
		if _wide:
			tip_of_arrow = Vector2(button.get_center().x, button.position.y - 18)
			from = tip_of_arrow + Vector2(side * 66, -56)
			bend = Vector2(tip_of_arrow.x, from.y)
		elif two and shift:
			tip_of_arrow = Vector2(button.get_center().x, button.position.y - 16)
			from = Vector2(tip_of_arrow.x - 58, _shift_pad.position.y - gap + 16)
			bend = Vector2(tip_of_arrow.x, from.y)
		else:
			tip_of_arrow = Vector2(button.position.x if side < 0 else button.end.x, button.get_center().y - 6) + Vector2(side * 14, 0)
			from = Vector2(tip_of_arrow.x + side * 50, _shift_pad.position.y - gap + 14)
			bend = Vector2(from.x, tip_of_arrow.y)
		var drawn := _draw_arrow(from, bend, tip_of_arrow)
		_pointer = drawn[0]
		arrow = drawn[1]
		_push = (tip_of_arrow - bend).normalized()
	var room := minf(size_of_screen().x - 20, 420)
	var box := Vector2(maxf(_wide_as(_big(), tr(_shown.say), BIG), minf(_wide_as(_small(), tr(_shown.more), SMALL), room - 32)) + 32, 0)
	box.y = 12 + 36 + _small().get_multiline_string_size(tr(_shown.more), HORIZONTAL_ALIGNMENT_CENTER, box.x - 32, SMALL).y + 12
	if _shown.keys != "":
		box.y += CAP + 10
	var bottom := inside().position.y - 12 - _board.tile * 0.6 if _wide else _shift_pad.position.y - gap
	card = Rect2((Vector2(_board.clear.get_center().x - box.x / 2, maxf(bottom - box.y, _top))).round(), box.round())
	_second = null
	if _shown.goal == "exit":
		var at := _middle(_door()) + Vector2(0.1, -1.0 if Worlds.exit == 0 else -1.7) * _board.tile
		var drawn := _draw_arrow(at + Vector2(1.15, -0.75) * _board.tile, at + Vector2(0.1, -0.8) * _board.tile, at)
		_second_push = Vector2.DOWN
		if drawn[1].intersects(card.grow(4)):      # the card is right above, so the arrow comes from the side
			at = _middle(_door()) + Vector2(0.75, -0.2) * _board.tile
			drawn = _draw_arrow(at + Vector2(1.2, -0.6) * _board.tile, at + Vector2(0.9, 0.05) * _board.tile, at)
			_second_push = Vector2.LEFT
		_second_tip = at
		_second = drawn[0]
		_second_at = drawn[1]
	elif _shown.goal == "maps":      # the minimaps, which stand like the worlds
		var at := Vector2(_maps.position.x + _maps.size.x + 10, _maps.position.y + _maps.size.y / 2)
		var drawn := _draw_arrow(at + Vector2(54, -38), at + Vector2(48, 0), at)
		_second = drawn[0]
		_second_at = drawn[1]
		_second_push = Vector2.LEFT
		_second_tip = at
	elif _shown.goal == "skip":      # from the top world past the others to the bottom one
		var x := _maps.position.x + _maps.size.x + 10
		var chip := (_maps.get_child(0) as Control).size.y / 2
		var from := Vector2(x, _maps.position.y + chip)
		var to := Vector2(x, _maps.position.y + _maps.size.y - chip)
		var bend := Vector2(x + 76, (from.y + to.y) / 2)
		var drawn := _draw_arrow(from, bend, to)
		_second = drawn[0]
		_second_at = drawn[1]
		_second_push = Vector2.ZERO
		_cross = Vector2(x + 38, bend.y)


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
	# the pop is in the drawing: with the scale of this control above 1, Godot did not show the card at all
	var rest := pow(1.0 - _age / POP, 2)
	var middle := card.get_center()
	var pop := Transform2D(0.035 * rest * sin(_age * 26.0), Vector2.ONE * (1.0 - 0.12 * rest * cos(_age * 16.0)), 0.0, middle)
	draw_set_transform_matrix(pop * Transform2D(0.0, -middle))
	var paper := StyleBoxFlat.new()
	paper.bg_color = CREAM
	paper.border_color = GOLD
	paper.set_border_width_all(3)
	paper.set_corner_radius_all(12)
	paper.shadow_color = Color(PLUM, 0.35)
	paper.shadow_size = 8
	paper.shadow_offset = Vector2(0, 3)
	draw_style_box(paper, card)
	var y := card.position.y + 12
	draw_string(_big(), Vector2(card.position.x, y + 26), tr(_shown.say), HORIZONTAL_ALIGNMENT_CENTER, card.size.x, BIG, BERRY)
	y += 36
	draw_multiline_string(_small(), Vector2(card.position.x + 16, y + _small().get_ascent(SMALL)), tr(_shown.more), HORIZONTAL_ALIGNMENT_CENTER, card.size.x - 32, SMALL, -1, PLUM)
	var keys: String = _shown.keys
	var x := card.get_center().x - (keys.length() * (CAP + 6) - 6) / 2
	for k in keys:
		var cap := Rect2(roundf(x), card.end.y - 12 - CAP, CAP, CAP)
		var box := StyleBoxFlat.new()
		box.bg_color = Color("f3e4c6")
		box.border_color = TAN
		box.set_border_width_all(2)
		box.border_width_bottom = 5
		box.set_corner_radius_all(6)
		draw_style_box(box, cap)
		if Rules.DIRS.has(k) and k in "lrud":
			_draw_key(cap.get_center() - Vector2(0, 2), Vector2(Rules.DIRS[k].x, Rules.DIRS[k].y) * 6)
		else:
			draw_string(_small(), cap.position + Vector2(0, 20), k, HORIZONTAL_ALIGNMENT_CENTER, CAP, 18, PLUM)
		x += CAP + 6


func _draw_key(at: Vector2, way: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([at + way, at - way * 0.7 + way.orthogonal(), at - way * 0.7 - way.orthogonal()]), PLUM)


func _draw_glow() -> void:
	if _shown.use == "walk" and _dpad.visible:
		for dir: String in DPad.SPOTS:
			_light(Rect2(_dpad.position + _dpad.arrow(dir).position, _dpad.arrow(dir).size), 8)
	elif _shown.use in ["U", "D"]:
		var s := _shift_pad.spot(_shown.use)
		_light(Rect2(_shift_pad.position + Vector2(s.x - s.z, s.y - s.z), Vector2(s.z, s.z) * 2), int(s.z))


func _light(around: Rect2, corner: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("ffd980")
	box.set_corner_radius_all(corner + 2)
	box.corner_detail = 16
	box.shadow_color = Color(GOLD, 0.6)
	box.shadow_size = 11
	_glow.draw_style_box(box, around.grow(2))


func _draw_marks() -> void:
	var nudge := sin(_clock * 4.2) * 3.5       # a push towards the control
	var beat := fmod(_clock, BEAT) / 0.5       # and a short shake now and then
	var shake := sin(_clock * 30.0) * sin(minf(beat, 1.0) * PI)
	if _pointer:
		_draw_shaken(_pointer, arrow, tip_of_arrow, _push * nudge, shake)
	if _play.view != _play.now.pos.z or tip.say == "":      # what is on the ground belongs to her world
		return
	if _second:
		_draw_shaken(_second, _second_at, _second_tip, _second_push * nudge, 0.0 if _shown.goal == "skip" else shake)
	if _shown.use == "swipe":
		_draw_hand()
	if _shown.goal == "skip":      # here only the cross shakes, as if to say no
		var at := _cross + Vector2(shake * 3.0, 0)
		for line: Array in [[PLUM, 9.0, 10.5], [Color("e0301e"), 5.0, 9.0]]:      # the same cross as on a blocked shift button
			for way: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
				_marks.draw_line(at - way * line[2], at + way * line[2], line[0], line[1], true)
	for i in range(1, _trail.size()):      # footprints, darker one after the other, as if somebody walked there
		var way := Vector2(_trail[i] - _trail[i - 1])
		var dark := 0.35 + 0.4 * pow(0.5 + 0.5 * cos(_clock * 4.2 - i * 0.9), 2)
		for foot in 2:
			var at := _middle(_trail[i]) + (way * (0.22 if foot == 0 else -0.22) + way.orthogonal() * (0.13 if foot == 0 else -0.13)) * _board.tile
			_draw_foot(at, way, Color(VIOLET, dark))


## Where the hand slides: along the row below her, so that it does not cover her.
func slide() -> Array[Vector2]:
	var start := _play.maze.start
	return [_middle(Vector2i(start.x - 1, start.y + 1)), _middle(Vector2i(start.x + 1, start.y + 1))]


## A hand comes, slides to the side, leaves a soft trail and goes. Then there is a pause.
func _draw_hand() -> void:
	var t := fmod(_sliding, ROUND)
	var there := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(1.5, 1.85, t))
	if there <= 0.0:
		return
	var way := slide()
	var at := way[0].lerp(way[1], smoothstep(0.3, 1.1, t))
	var side := (way[1] - way[0]).normalized().orthogonal()
	for line: Array in [[Color(PLUM, 0.45 * there), 7.0], [Color(PINK, 0.95 * there), 4.5]]:      # the plum one is its edge, to see it on light ground
		var none := Color(line[0], 0.0)
		_marks.draw_polygon([way[0] - side, at - side * line[1], at + side * line[1], way[0] + side], [none, line[0], line[0], none])
	var corner := (at - HAND_TIP * HAND_PIXEL).round()
	for y in HAND.size():
		for x in HAND[y].length():
			if HAND[y][x] != ".":
				_marks.draw_rect(Rect2(corner + Vector2(x, y) * HAND_PIXEL, Vector2.ONE * HAND_PIXEL), Color(CREAM if HAND[y][x] == "C" else PLUM, there))


## An arrow turns a little around its tip when it shakes, so it still points at the same place.
func _draw_shaken(picture: Texture2D, at: Rect2, around: Vector2, push: Vector2, shake: float) -> void:
	_marks.draw_set_transform(around + push, shake * 0.09)
	_marks.draw_texture_rect(picture, Rect2(at.position - around, at.size), false)
	_marks.draw_set_transform(Vector2.ZERO)


## The print of a small shoe, in pixels. The tip of the shoe is the first row.
func _draw_foot(at: Vector2, way: Vector2, color: Color) -> void:
	var p := _board.tile / 32.0 * 1.4
	for row in SHOE.size():
		var from := SHOE[row].find("#")
		if from < 0:
			continue
		var wide := SHOE[row].count("#")
		var middle := at + (way * (SHOE.size() / 2.0 - row - 0.5) + way.orthogonal() * (from + wide / 2.0 - 2.0)) * p
		var box := (way.abs() + way.orthogonal().abs() * wide) * p
		_marks.draw_rect(Rect2(middle - box / 2, box), color)


func _door() -> Vector2i:
	for y in _play.maze.height:
		for x in _play.maze.width:
			if _play.maze.at(Vector3i(x, y, _play.now.pos.z)) == "E":
				return Vector2i(x, y)
	return Vector2i.ZERO


## A curved arrow, as if drawn with a brush: thin and cream where it starts, thicker and golden at the head. Returns the picture and where it goes.
func _draw_arrow(from: Vector2, bend: Vector2, to: Vector2) -> Array:
	var dots: Array[Vector3] = []      # x, y and radius, in its own pixels
	var colors: Array[Color] = []
	for i in 91:
		var t := i / 90.0
		var at := from.lerp(bend, t).lerp(bend.lerp(to, t), t)
		dots.append(Vector3(at.x, at.y, lerpf(1.5, 2.7, t)))
		colors.append(CREAM.lerp(GOLD, smoothstep(0.1, 0.8, t)))
	var back := (bend - to).normalized()
	for side: float in [-1.0, 1.0]:
		for i in 13:
			var t := i / 12.0
			var at := to + back.rotated(side * lerpf(0.95, 0.72, t)) * t * 16.0
			dots.append(Vector3(at.x, at.y, lerpf(2.7, 1.7, t)))
			colors.append(GOLD)
	var box := Rect2(from, Vector2.ZERO)
	for dot in dots:
		box = box.expand(Vector2(dot.x, dot.y))
	box = Rect2((box.position / PIXEL).floor() * PIXEL, (box.size / PIXEL).ceil() * PIXEL).grow(6)
	var image := Image.create_empty(int(box.size.x / PIXEL), int(box.size.y / PIXEL), false, Image.FORMAT_RGBA8)
	for edge: float in [1.8, 0.0]:
		for i in dots.size():
			var dot := dots[i]
			var at := (Vector2(dot.x, dot.y) - box.position) / PIXEL
			var reach := (dot.z + edge) / PIXEL
			for y in range(floori(at.y - reach), ceili(at.y + reach) + 1):
				for x in range(floori(at.x - reach), ceili(at.x + reach) + 1):
					if Vector2(x + 0.5, y + 0.5).distance_to(at) <= reach and Rect2i(Vector2i.ZERO, image.get_size()).has_point(Vector2i(x, y)):
						image.set_pixel(x, y, PLUM if edge > 0.0 else colors[i])
	return [ImageTexture.create_from_image(image), box]
