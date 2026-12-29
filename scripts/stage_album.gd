class_name StageAlbum
extends Control
## All stages as photos in an album, in reading order. Each photo is a small piece of that stage's own maze,
## so a new stage gets its photo by itself. Alena stands in the photo of the stage she is at.

signal chosen(n: int)
signal build_pressed
signal closed

const PAGE := Color("f1e3c6")
const PAPER := Color("fffaf0")
const INK := Color("2b2233")
const SOFT := Color("8a7565")
const GOLD := Color("f0a92e")
const LEAF := Color("4f9a4a")
const VIEW := 5                ## a photo shows this many tiles in each direction
const HEAD := 64.0             ## the bar at the top
const GAP := 14.0
const RIM := 5.0               ## the white edge of a photo
const UNDER := 27.0            ## for the name

var _names: Array[String] = []
var _done: Array[bool] = []
var _shots: Array[Dictionary] = []   ## maze, z, at: the piece of the maze in each photo; her: where Alena can stand
var _at := 0
var _across := 3
var _cards: Array[Button] = []       ## one for each stage, and the last one to build a stage
var _photos: Array[Control] = []
var _sceneries: Array[Scenery] = []  ## what is in each photo

var _scroll := ScrollContainer.new()
var _page := Control.new()
var _bar := Control.new()
var _back := IconButton.new()


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 10
	add_child(_scroll)
	_page.mouse_filter = MOUSE_FILTER_PASS
	_scroll.add_child(_page)
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	_back.picture = "back"
	_back.bare = true
	_back.tooltip_text = "Back (Esc)"
	_back.pressed.connect(closed.emit)
	add_child(_back)
	resized.connect(_layout)


func open(stages: Array[StageData], done: Array[bool], at: int) -> void:
	_done = done
	if _names.size() != stages.size():
		_names.clear()
		for data in stages:
			_names.append(data.title)
		_shots = take_photos(stages)
		for i in stages.size() + 1:
			_add_card(i)
	show()
	_layout()
	_pick(at)


func _add_card(i: int) -> void:
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	b.mouse_filter = MOUSE_FILTER_PASS
	for s: String in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.draw.connect(_draw_card.bind(i))
	b.pressed.connect(_choose.bind(i))
	_page.add_child(b)
	_cards.append(b)
	if i == _names.size():
		return
	var photo := Control.new()
	photo.clip_contents = true
	photo.mouse_filter = MOUSE_FILTER_IGNORE
	photo.draw.connect(_draw_photo.bind(photo, i))
	b.add_child(photo)
	_photos.append(photo)
	var shot := _shots[i]
	var scenery := Scenery.new()
	add_child(scenery)
	scenery.paint(shot.maze, shot.z, Rect2i(shot.at, Vector2i(VIEW, VIEW)))
	_sceneries.append(scenery)


## Picks a piece of each maze: from the world that was in the fewest photos so far, where most is to be seen.
static func take_photos(stages: Array[StageData]) -> Array[Dictionary]:
	var used := [0, 0, 0, 0, 0]
	var shots: Array[Dictionary] = []
	for data in stages:
		var maze := Maze.parse(data.map)
		var best := {}
		var most := -INF
		for z in maze.maps.size():
			for y in range(0, maxi(maze.height - VIEW, 0) + 1):
				for x in range(0, maxi(maze.width - VIEW, 0) + 1):
					var kinds := {}
					var open := 0
					var her := Vector2i(-1, -1)
					for j in VIEW:
						for i in VIEW:
							var c := maze.at(Vector3i(x + i, y + j, z))
							open += int(c != "#")
							if c not in "#.S":
								kinds[c] = kinds.get(c, 0) + 1
							elif c != "#" and i in [1, 2, 3] and j in [1, 2, 3] and (her.x < 0 or Vector2i(i, j) == Vector2i(2, 2)):
								her = Vector2i(x + i, y + j)
					var score: float = kinds.size() * 6.0 - absf(open - 14.0) - used[maze.worlds[z]] * 40.0
					for c: String in kinds:
						score += minf(kinds[c], 5)
					for hidden: Vector2i in [Vector2i.ZERO, Vector2i(VIEW - 1, VIEW - 1), Vector2i(VIEW - 1, VIEW)]:
						if maze.at(Vector3i(x + hidden.x, y + hidden.y, z)) == "E":
							score -= 12.0           # the number or the tick would cover the exit
					if her.x >= 0 and score > most:
						most = score
						best = { maze = maze, z = z, at = Vector2i(x, y), her = her }
		used[maze.worlds[best.z]] += 1
		shots.append(best)
	return shots


## Arrow keys. The photos are in rows, and the last one is the builder.
func press(dir: String) -> void:
	var to: int = _at + { "l": -1, "r": 1, "u": -_across, "d": _across }[dir]
	if dir == "d" and to >= _cards.size() and _at / _across < (_cards.size() - 1) / _across:
		to = _cards.size() - 1
	if to >= 0 and to < _cards.size():
		_pick(to)


func accept() -> void:
	_choose(_at)


func _choose(n: int) -> void:
	if n == _names.size():
		build_pressed.emit()
	else:
		chosen.emit(n)


func _pick(n: int) -> void:
	_at = n
	_redraw()
	await get_tree().process_frame          # the scroll container has to know the size of the page first
	_scroll.ensure_control_visible(_cards[_at])


func _redraw() -> void:
	_bar.queue_redraw()
	queue_redraw()
	for b in _cards:
		b.queue_redraw()
	for p in _photos:
		p.queue_redraw()


func _layout() -> void:
	if _cards.is_empty():
		return
	# as many in a row as make the photos biggest, but on a small screen rather scroll than shrink
	var best := 0.0
	var room := size - Vector2(GAP * 2, HEAD + GAP)
	for n in range(3, 7):
		var rows := ceili(float(_cards.size()) / n)
		var wide := (minf(room.x, 1100) + GAP) / n - GAP
		var fits := minf(wide, (room.y + GAP) / rows - GAP - UNDER)
		fits = minf(maxf(fits, minf(wide, 104)), 190)
		if fits > best + 1:
			best = fits
			_across = n
	var card := Vector2(floorf(best), floorf(best) + UNDER)
	var total := ceili(float(_cards.size()) / _across)
	var block := Vector2(_across, total) * (card + Vector2(GAP, GAP)) - Vector2(GAP, GAP)
	_scroll.position = Vector2(0, HEAD)
	_scroll.size = Vector2(size.x, size.y - HEAD)
	_page.custom_minimum_size = Vector2(size.x, maxf(block.y + GAP + 6, size.y - HEAD))
	var from := Vector2((size.x - block.x) / 2, clampf((size.y - HEAD - block.y) * 0.35, 6, 60)).round()
	for i in _cards.size():
		_cards[i].position = from + Vector2(i % _across, i / _across) * (card + Vector2(GAP, GAP))
		_cards[i].size = card
	for p in _photos:
		p.position = Vector2(RIM, RIM)
		p.size = Vector2(card.x, card.x) - Vector2(RIM, RIM) * 2
	_bar.size = Vector2(size.x, HEAD)
	_back.position = Vector2(10, 10)
	_back.size = Vector2(44, 44)
	_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAGE)


func _draw_bar() -> void:
	var font := get_theme_font("font", "Button")
	_bar.draw_string(font, Vector2(0, 32), "Stages", HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, INK)
	_bar.draw_string(get_theme_font("font", "Label"), Vector2(0, 52), "%d of %d finished" % [_done.count(true), _names.size()], HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, SOFT)


func _draw_card(n: int) -> void:
	var b := _cards[n]
	var paper := Rect2(0, 0, b.size.x, b.size.x)
	var here := n == _at
	var name_at := Vector2(-GAP / 2, b.size.x + 19)
	var font := get_theme_font("font", "Label")
	var small := 14 if b.size.x < 130 else 16
	if n == _names.size():      # the empty place at the end is for a stage of your own
		var color := GOLD if here else Color("bda98b")
		var dash := paper.size.x / 13
		for i in range(0, 13, 2):
			for r: Rect2 in [Rect2(i * dash, 0, dash, 3), Rect2(i * dash, paper.size.y - 3, dash, 3), Rect2(0, i * dash, 3, dash), Rect2(paper.size.x - 3, i * dash, 3, dash)]:
				b.draw_rect(r, color)
		var middle := paper.size / 2
		var arm := roundf(paper.size.x * 0.13)
		b.draw_rect(Rect2(middle - Vector2(arm, 3), Vector2(arm * 2, 6)), color)
		b.draw_rect(Rect2(middle - Vector2(3, arm), Vector2(6, arm * 2)), color)
		b.draw_string(font, name_at, "Build your own", HORIZONTAL_ALIGNMENT_CENTER, b.size.x + GAP, small, INK if here else SOFT)
		return
	b.draw_rect(Rect2(paper.position + Vector2(2, 4), paper.size), Color(0.35, 0.22, 0.1, 0.22))
	if here:
		b.draw_rect(paper.grow(3), GOLD)
	b.draw_rect(paper, PAPER)
	b.draw_string(font, name_at, _names[n], HORIZONTAL_ALIGNMENT_CENTER, b.size.x + GAP, small, INK)


func _draw_photo(p: Control, n: int) -> void:
	var shot := _shots[n]
	var maze: Maze = shot.maze
	var at: Vector2i = shot.at
	var t := p.size.x / VIEW
	p.draw_texture_rect(_sceneries[n].get_texture(), Rect2(Vector2.ZERO, p.size), false)
	p.draw_set_transform(-Vector2(at) * t)
	for y in range(at.y, at.y + VIEW + 1):
		for x in range(at.x, at.x + VIEW):
			var c := maze.at(Vector3i(x, y, shot.z))
			if c == "E":
				p.draw_texture_rect_region(Worlds.DOORS, Rect2(Vector2(x + 0.5, y + 1) * t - Vector2(22, 54) * t / 32, Worlds.DOOR * t / 32), Worlds.door_region(maze.worlds[shot.z]))
			elif c not in ".S#":
				p.draw_texture_rect_region(Worlds.THINGS, Rect2(x * t, (y - 0.25) * t, t, t * 1.25), Worlds.thing_region(c, 2 if c == "x" else 0))
		if n == _at and y == shot.her.y:
			var her: Vector2 = Vector2(shot.her) * t
			p.draw_rect(Rect2(her + Vector2(0.19, WorldLayer.FEET / WorldLayer.T - 0.12) * t, Vector2(0.62, 0.13) * t), Color(0, 0, 0, 0.27))
			p.draw_texture_rect_region(Worlds.ALENA, Rect2(her + Vector2(16 - 22, WorldLayer.FEET * 2 - 44) * t / 32, Worlds.HER * t / 32), Worlds.her_region("d", 0))
	p.draw_set_transform(Vector2.ZERO)
	# the number on a slip of paper in the corner, with a tick once the stage is finished
	var font := get_theme_font("font", "Label")
	var wide := font.get_string_size(str(n + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 12
	p.draw_rect(Rect2(0, 0, wide, 22), PAPER)
	p.draw_string(font, Vector2(4, 16), str(n + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
	if _done[n]:
		var corner := Vector2(p.size.x - 26, p.size.y - 24)
		p.draw_rect(Rect2(corner, Vector2(26, 24)), PAPER)
		p.draw_rect(Rect2(corner + Vector2(4, 4), Vector2(22, 20)), LEAF)
		IconButton.draw_picture(p, "tick", corner + Vector2(15, 14), 1.5, PAPER)
