class_name Builder
extends VBoxContainer
## The in-game stage builder. It edits a Maze and checks after every stroke whether it can be solved.

signal changed(rebuilt: bool)    ## rebuilt: the number of maps or their size is different
signal play_pressed

static var file := "user://my_stage.txt"

var maze: Maze
var view := 0
var brush := "#"

var _history: PackedStringArray = []
var _stroke := false

@onready var _check: Label = %Check
@onready var _text: TextEdit = %StageText


func _ready() -> void:
	for tile in ".#wv=*~+xSE":   # k and D (key, door) are left out for now
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 66)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("tile", tile)
		b.draw.connect(func() -> void:
			Worlds.draw_icon(b, tile, Vector2(b.size.x / 2 - 14, 5), 1.75)
			b.draw_string(b.get_theme_font("font"), Vector2(0, 59), Worlds.TILES[tile][0], HORIZONTAL_ALIGNMENT_CENTER,
				b.size.x, 14, Color("2b2233") if b.button_pressed else Color("fff6e0")))
		b.pressed.connect(func() -> void:
			brush = tile
			_show_brush())
		%Paint.add_child(b)
	_show_brush()
	%AddMap.pressed.connect(_add_map)
	%DropMap.pressed.connect(_drop_map)
	%Bigger.pressed.connect(_resize.bind(1))
	%Smaller.pressed.connect(_resize.bind(-1))
	%PlayIt.pressed.connect(func() -> void: play_pressed.emit())
	%BuildUndo.pressed.connect(_undo)
	%Clear.pressed.connect(_clear)
	%Copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(maze.to_text())
		_check.text = "Copied. Paste it into the map of a StageData resource to add it to the game.")
	%LoadText.pressed.connect(func() -> void: _load(_text.text, true))


func open(fallback: String) -> void:
	var saved := FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else ""
	maze = Maze.parse(saved if saved != "" else fallback)
	if maze.error != "":
		maze = Maze.parse(fallback)
	view = maze.start.z
	_done(true)


func _show_brush() -> void:
	for b: Button in %Paint.get_children():
		b.set_pressed_no_signal(b.get_meta("tile") == brush)
		b.queue_redraw()


func paint(cell: Vector2i) -> void:
	var p := Vector3i(cell.x, cell.y, view)
	if not maze.has(p) or maze.at(p) in [brush, "S", "E"]:
		return
	if not _stroke:
		_stroke = true
		_remember()
	if brush in "SE":           # there is only one of each, so it moves
		for map: Array in maze.maps:
			for row: Array in map:
				if row.has(brush):
					row[row.find(brush)] = "."
		if brush == "S":
			maze.start = p
	maze.put(p, brush)
	changed.emit(false)


func end_stroke() -> void:
	if _stroke:
		_stroke = false
		_done(false)


func _remember() -> void:
	_history.append(maze.to_text())


func _done(rebuilt: bool) -> void:
	var text := maze.to_text()
	_text.text = text
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f:
		f.store_string(text)
	var way := Rules.solve(maze)
	if way == "":
		_check.text = "No way out yet. Open a path to the exit."
	else:
		_check.text = "Solvable. The shortest way takes %d steps, %d of them shifts." % [way.length(), way.count("U") + way.count("D")]
	%AddMap.disabled = maze.maps.size() > 4
	%DropMap.disabled = maze.maps.size() < 2
	%Bigger.disabled = maxi(maze.width, maze.height) > 11
	%Smaller.disabled = mini(maze.width, maze.height) < 5
	%BuildUndo.disabled = _history.is_empty()
	changed.emit(rebuilt)


func _load(text: String, keep: bool) -> void:
	var m := Maze.parse(text)
	if m.error != "":
		_check.text = m.error
		return
	if keep:
		_remember()
	maze = m
	view = clampi(view, 0, maze.maps.size() - 1)
	_done(true)


func _undo() -> void:
	if not _history.is_empty():
		var last := _history[-1]
		_history.resize(_history.size() - 1)
		_load(last, false)


func _blank(x: int, y: int) -> String:
	return "#" if x == 0 or y == 0 or x == maze.width - 1 or y == maze.height - 1 else "."


func _clear() -> void:
	_remember()
	for map: Array in maze.maps:
		for y in maze.height:
			for x in maze.width:
				if not map[y][x] in "SE":
					map[y][x] = _blank(x, y)
	_done(false)


func _add_map() -> void:
	_remember()
	for w: int in [2, 1, 3, 4, 0]:
		if w in maze.worlds:
			continue
		var z := 0
		while z < maze.worlds.size() and maze.worlds[z] < w:
			z += 1
		maze.worlds.insert(z, w)
		maze.maps.insert(z, range(maze.height).map(func(y: int) -> Array:
			return range(maze.width).map(func(x: int) -> String: return _blank(x, y))))
		if z <= maze.start.z:
			maze.start.z += 1
		view = z
		break
	_done(true)


func _drop_map() -> void:
	for row: Array in maze.maps[view]:
		if row.has("S") or row.has("E"):
			_check.text = "This map holds the start or the exit. Move them to another map first."
			return
	_remember()
	maze.maps.remove_at(view)
	maze.worlds.remove_at(view)
	if view < maze.start.z:
		maze.start.z -= 1
	view = maze.start.z
	_done(true)


## Adds or removes the row and column just inside the far walls.
func _resize(by: int) -> void:
	var x := maze.width - 2
	var y := maze.height - 2
	if by < 0:
		for map: Array in maze.maps:
			for j in maze.height:
				for i in maze.width:
					if (i == x or j == y) and map[j][i] in "SE":
						_check.text = "The start or the exit is on the edge that would go. Move it first."
						return
	_remember()
	for map: Array in maze.maps:
		if by < 0:
			map.remove_at(y)
			for row: Array in map:
				row.remove_at(x)
		else:
			for j in maze.height:
				map[j].insert(x + 1, _blank(1, j))
			map.insert(y + 1, range(maze.width + 1).map(func(i: int) -> String:
				return "#" if i == 0 or i == maze.width else "."))
	maze.width += by
	maze.height += by
	_done(true)
