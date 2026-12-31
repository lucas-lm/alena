class_name Scenery
extends SubViewport
## One map as a picture: the ground, the walls, and everything that stands among them. Painted once from the cells of the
## map by scenery.gdshader, with 32 dots per tile, and after that only shown. So a new stage gets its look by itself.
## What moves or changes (Alena, the door, ice, spikes) is drawn on top by WorldLayer.

const T := 32
const UP := 10                 ## how high the walls are; UP in scenery.gdshader
const WIDER := 4                ## in dots: the paths reach this much beyond their tiles, so that there is air around her; see EDGE in scenery.gdshader
const BRINK := 0.5 - float(WIDER) / T    ## how open the edge of a path is
const FAR := 8                 ## in tiles: what is further from the paths than this looks the same
const LAMPS := 12              ## the door and the landmarks; LAMPS in scenery.gdshader
const BOX := 64                ## a thing in art/worlds/; it stands at FOOT
const FOOT := Vector2(32, 60)
const MARK := 192              ## the landmark
const PIECE := 100             ## things from here on are pieces of a bridge
const WATER := Vector2(768, 320)    ## where the water is in the picture of a world: 256 by 256, and it repeats
const BRIDGE := Vector2(192, 384)   ## and the pieces of the bridge, in boxes; see bridge() in tools/art.py
const APART := 9               ## at least this many tiles between two landmarks
const WARM := Color(1, 0.75, 0.35)

## The light of each world is the hour of its landscape on the title screen.
## sun, shade and deep: the colour of the light, of a shadow, and of what is far from the paths. The rest is explained in the shader, but
## swamp: things grow in the water. ridge: a bridge here is no wood but the ground itself, a low ridge of rock.
const LOOKS: Array[Dictionary] = [
	{ abyss = Color("3f7cc0"), mist = Color("b9dbf6"),
		sun = Vector3(1.03, 1.0, 0.95), shade = Vector3(0.70, 0.70, 0.94), deep = Vector3(0.80, 0.88, 1.0), tint = 0.10,
		beams = Color(1, 0.96, 0.84, 0.12), edge = Vector2(2, 3) },
	{ abyss = Color("0f1c3c"), mist = Color("5f86b4"),
		sun = Vector3(0.86, 0.93, 1.0), shade = Vector3(0.62, 0.72, 0.88), deep = Vector3(0.56, 0.72, 0.82), tint = 0.10,
		aurora = 0.14, edge = Vector2(2, 3), rim = Color("f4faff"), rim_width = 3.0 },
	{ abyss = Color("0e272e"), mist = Color("4a8580"),
		sun = Vector3(1.03, 0.96, 0.82), shade = Vector3(0.56, 0.61, 0.84), deep = Vector3(0.60, 0.72, 0.80), tint = 0.10,
		beams = Color(1, 0.84, 0.51, 0.16), edge = Vector2(1.2, 4.4) },
	{ abyss = Color("120c2c"), mist = Color("4a3a86"),
		sun = Vector3(0.92, 0.80, 1.0), shade = Vector3(0.47, 0.40, 0.72), deep = Vector3(0.46, 0.38, 0.68), tint = 0.30, edge = Vector2(1, 4),
		glare = Color(0.52, 0.86, 0.48, 0.10), rise = 5.0, foam = Color(0.30, 0.45, 0.28, 0.75), swamp = true },
	{ abyss = Color("150a14"), mist = Color("6a2a26"),
		sun = Vector3(0.92, 0.80, 0.85), shade = Vector3(0.62, 0.56, 0.68), deep = Vector3(0.55, 0.42, 0.56), tint = 0.30,
		edge = Vector2(2.5, 3.5), rim = Color("a27c72"), rim_width = 1.6, glare = Color(1, 0.45, 0.14, 0.55),
		rise = 12.0, foam = Color(1, 0.82, 0.42, 0.6), ember = 0.6, ridge = true },
]
const SHEETS: Array[Texture2D] = [
	preload("res://art/worlds/sky.png"), preload("res://art/worlds/frost.png"), preload("res://art/worlds/garden.png"),
	preload("res://art/worlds/marsh.png"), preload("res://art/worlds/cave.png")]
const NOISE := preload("res://art/noise.png")

var maze: Maze
var z := 0
var part := Rect2i()           ## the tiles in the picture. It goes on past the map, where everything is wall

var fog: Array[Vector2i] = []  ## the tiles in the middle of a bank of fog, which WorldLayer draws because it moves

var _ground := Node2D.new()
var _things := Node2D.new()
var _glows := Node2D.new()           ## the light of mushrooms and crystals, which are too many for the shader
var _open: PackedByteArray = []      ## the cells of the map and FAR more on each side: 255 where no wall is
var _away: PackedFloat32Array = []   ## how far each is from the nearest path, in tiles
var _wide := 0
var _tall := 0
var _rows: Dictionary = {}           ## what to draw, by how far down it stands, so that things in front cover those behind
var _marks: Array[Vector2] = []
var _lamps: Array = []               ## each: where, how far it reaches in dots, colour, how strong
var _small_lamps: Array = []


func _init() -> void:
	disable_3d = true
	transparent_bg = false
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	for layer: Node2D in [_ground, _things]:
		var material := ShaderMaterial.new()
		material.shader = preload("res://scripts/scenery.gdshader")
		layer.material = material
		add_child(layer)
	_ground.draw.connect(func() -> void: _ground.draw_rect(Rect2(part.position * T, part.size * T), Color.WHITE))
	_things.draw.connect(_draw_things)
	var bright := CanvasItemMaterial.new()
	bright.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glows.material = bright
	_glows.draw.connect(_draw_glows)
	add_child(_glows)


## Paints map z, and around it as many tiles as part has beyond the map.
func paint(m: Maze, map: int, tiles: Rect2i) -> void:
	maze = m
	z = map
	part = tiles
	size = part.size * T
	_read_cells()
	_marks.clear()
	_lamps.clear()
	_small_lamps.clear()
	_rows.clear()
	fog.clear()
	_place_landmarks()
	_place_things()
	if LOOKS[maze.worlds[z]].get("swamp", false):
		_place_swamp()
	if not _ridge():
		_place_bridges()
	_light_door()
	var image := Image.create_empty(_wide, _tall, false, Image.FORMAT_RGBA8)
	for i in _open.size():
		var tile := _tile(i % _wide - FAR, i / _wide - FAR)
		image.set_pixel(i % _wide, i / _wide, Color(_open[i] / 255.0, minf(_away[i] / FAR, 1.0), float(tile in "wv" or tile == "=" and not _ridge()),
			(2.0 * float(tile == "=" and not _ridge()) + float((tile != "=" or not _ridge()) and _gap(i % _wide - FAR, i / _wide - FAR) == "v")) / 3.0))
	var cells := ImageTexture.create_from_image(image)
	var look := LOOKS[maze.worlds[z]]
	var spots := PackedVector4Array()
	var colors := PackedColorArray()
	for lamp: Array in _lamps.slice(0, LAMPS):
		spots.append(Vector4(lamp[0].x, lamp[0].y, lamp[1], lamp[3]))
		colors.append(lamp[2])
	for layer: Node2D in [_ground, _things]:
		layer.position = -part.position * T
		var material: ShaderMaterial = layer.material
		for key: String in ["sun", "shade", "deep", "tint", "beams", "aurora", "edge", "rim", "rim_width", "glare", "abyss", "mist", "rise", "foam", "ember"]:
			material.set_shader_parameter(key, look.get(key))
		material.set_shader_parameter("ground", layer == _ground)
		material.set_shader_parameter("cells", cells)
		material.set_shader_parameter("noise", NOISE)
		material.set_shader_parameter("sheet", SHEETS[maze.worlds[z]])
		material.set_shader_parameter("size", Vector2(_wide, _tall))
		material.set_shader_parameter("margin", Vector2(FAR, FAR))
		material.set_shader_parameter("lamps", spots.size())
		if not spots.is_empty():
			material.set_shader_parameter("lamp_spots", spots)
			material.set_shader_parameter("lamp_colors", colors)
		layer.queue_redraw()
	_glows.position = _ground.position
	_glows.queue_redraw()
	render_target_update_mode = SubViewport.UPDATE_ONCE


# ---- The cells ----

func _read_cells() -> void:
	_wide = maze.width + FAR * 2
	_tall = maze.height + FAR * 2
	_open.resize(_wide * _tall)
	_open.fill(0)
	_away.resize(_wide * _tall)
	_away.fill(FAR * 2.0)
	for i in _wide * _tall:
		if _is_open(i % _wide - FAR, i / _wide - FAR):
			_open[i] = 255
			_away[i] = 0.0
	# there and back once: every cell takes the shortest way over its neighbours
	for i in _wide * _tall:
		_step_away(i, [-1, -_wide], [-_wide - 1, -_wide + 1])
	for i in range(_wide * _tall - 1, -1, -1):
		_step_away(i, [1, _wide], [_wide + 1, _wide - 1])


func _step_away(i: int, straight: Array, across: Array) -> void:
	for n: int in straight:
		if i + n >= 0 and i + n < _away.size():
			_away[i] = minf(_away[i], _away[i + n] + 1.0)
	for n: int in across:
		if i + n >= 0 and i + n < _away.size():
			_away[i] = minf(_away[i], _away[i + n] + 1.4)


## Around the map everything is wall, but a river or a cliff that reaches its edge goes on.
func _tile(x: int, y: int) -> String:
	var at := Vector2i(clampi(x, 0, maze.width - 1), clampi(y, 0, maze.height - 1))
	var tile: String = maze.maps[z][at.y][at.x]
	return tile if tile in "wv" or at == Vector2i(x, y) else "#"


## Whether no wall is there: one can walk here, or it is water or a cliff.
func _is_open(x: int, y: int) -> bool:
	return _tile(x, y) != "#"


## How far a spot on top of the walls is from the edge, in dots. Below 0 on a path. The top is UP dots higher than the ground.
func _depth(at: Vector2) -> float:
	var g := at / T + Vector2(FAR - 0.5, FAR - 0.5 + float(UP) / T)
	var x := clampi(floori(g.x), 0, _wide - 2)
	var y := clampi(floori(g.y), 0, _tall - 2)
	var f := g - Vector2(x, y)
	var i := y * _wide + x
	var open := lerpf(lerpf(_open[i], _open[i + 1], f.x), lerpf(_open[i + _wide], _open[i + _wide + 1], f.x), f.y) / 255.0
	if open > 0.0:
		return (BRINK - open) * T
	return BRINK * T + lerpf(lerpf(_away[i], _away[i + 1], f.x), lerpf(_away[i + _wide], _away[i + _wide + 1], f.x), f.y) * T - T


## How many dots are free behind a thing that stands here and is this wide on each side, before it would hide a path.
func _room(at: Vector2, wide := 7.0) -> float:
	var y := floori(at.y / T)
	for up in 3:
		for side: float in [-wide, 0.0, wide]:
			if _is_open(floori((at.x + side) / T), y - up):
				return at.y - ((y - up + 1) * T - UP + WIDER)
	return 99.0


# ---- What stands on the walls ----

## under: drawn as if it stood this many dots further back
func _add(box: int, at: Vector2, flip := false, under := 0) -> void:
	var row := roundi(at.y) - under
	if not _rows.has(row):
		_rows[row] = []
	_rows[row].append([box, at.round(), flip])


func _draw_things() -> void:
	if maze == null:
		return
	var sheet := SHEETS[maze.worlds[z]]
	var rows := _rows.keys()
	rows.sort()
	for row: int in rows:
		for thing: Array in _rows[row]:
			var at: Vector2 = thing[1]
			if thing[0] < 0:
				_things.draw_texture_rect_region(sheet, Rect2(at - Vector2(MARK, MARK) / 2, Vector2(MARK, MARK)), Rect2(0, 384, MARK, MARK))
				continue
			if thing[0] >= PIECE:
				_draw_bridge(sheet, Vector2i(at / T), thing[0] - PIECE)
				continue
			var from := Rect2(thing[0] % 16 * BOX, 256 + thing[0] / 16 * BOX, BOX, BOX)
			_things.draw_texture_rect_region(sheet, Rect2(at - FOOT, Vector2(BOX, BOX) * Vector2(-1 if thing[2] else 1, 1)), from)


## What is below this tile: "w" water, "v" a cliff, or "" for neither. Below a bridge it is the nearest of them.
func _gap(x: int, y: int) -> String:
	var tile := _tile(x, y)
	if tile != "=":
		return tile if tile in "wv" else ""
	for far in range(1, 5):
		for d: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
			var next := _tile(x + d.x * far, y + d.y * far)
			if next in "wv":
				return next
	return "w"


## Whether a bridge in this world is a ridge of rock. The shader paints it, as ground.
func _ridge() -> bool:
	return LOOKS[maze.worlds[z]].get("ridge", false)


## Leaves, tussocks and dead wood in the water, clear of its banks and of the bridges. What is high needs water behind it too.
func _place_swamp() -> void:
	var free := func(at: Vector2, wide: float, up: float, down: float) -> bool:
		for x: float in [-wide, 0.0, wide]:
			for y: float in [-up, -up / 2.0, 0.0, down]:
				if _tile(floori((at.x + x) / T), floori((at.y + y) / T)) != "w":
					return false
		return true
	var from := Vector2(part.position) * T
	var high: Array[Vector2] = []
	for layer: Array in [[62.0, 11, true], [31.0, 12, false]]:     # first the high things, then leaves around them
		var step: float = layer[0]
		for j in ceili(part.size.y * T / step) + 1:
			for i in ceili(part.size.x * T / step) + 1:
				var n := hash(Vector4i(i, j, layer[1], z))
				var at := from.snappedf(step) + (Vector2(i, j) + Vector2((n & 255) / 255.0, (n >> 8 & 255) / 255.0) * 0.8) * step
				var pick := n >> 16 & 0xff
				if layer[2]:
					if pick % 4 < 3 and free.call(at, 15.0, 48.0, 14.0):
						high.append(at)
						_add([22, 24, 23, 26, 25, 22, 23][pick % 7], at)
				elif pick % 5 < 3 and free.call(at, 13.0, 22.0, 14.0) and high.all(func(h: Vector2) -> bool: return h.distance_to(at) > 26.0):
					_add(19 + pick % 3, at)
	for y in range(0, maze.height, 2):
		for x in maze.width:
			var clear := hash(Vector3i(x, y, z)) % 3 > 0
			for i in 15:
				clear = clear and _tile(x + i % 5 - 2, y + i / 5 - 1) == "w"
			if clear:
				fog.append(Vector2i(x, y))


## Bridges lie over water or a cliff. Which piece it is comes from the tiles around it, so a gap in the bridge gets broken ends.
func _place_bridges() -> void:
	for y in maze.height:
		for x in maze.width:
			if _tile(x, y) != "=":
				continue
			var ways := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].map(func(d: Vector2i) -> bool:
				return _tile(x + d.x, y + d.y) not in "#wv")
			var down: bool = (ways[2] or ways[3]) and not (ways[0] or ways[1])
			var back: bool = ways[2] if down else ways[0]
			var on: bool = ways[3] if down else ways[1]
			_add(PIECE + int(not on) + 2 * int(not back) + (4 if down else 0), Vector2(x, y) * T)


func _draw_bridge(sheet: Texture2D, cell: Vector2i, piece: int) -> void:
	var from := Rect2(BRIDGE + Vector2(piece * BOX, 0), Vector2(BOX, BOX))
	if _tile(cell.x, cell.y + 1) != "w":     # no posts where there is no water below it
		from.size.y -= 14
	_things.draw_texture_rect_region(sheet, Rect2(Vector2(cell * T) - Vector2(16, 16), from.size), from)
	# where it reaches the bank, the first planks lie on the ground
	var along := Vector2i.RIGHT if piece < 4 else Vector2i.DOWN
	var whole := BRIDGE + Vector2(0 if piece < 4 else 4 * BOX, 0) + Vector2(16, 16)
	for side: int in [-1, 1]:
		var next := cell + along * side
		if _tile(next.x, next.y) in "#wv=":
			continue
		var on := Vector2(8, 32) if piece < 4 else Vector2(32, 8)
		var start := Vector2(along) * (T - 8 if side < 0 else 0)
		_things.draw_texture_rect_region(sheet, Rect2(Vector2(next * T) + start, on), Rect2(whole + start, on))


func _draw_glows() -> void:
	for lamp: Array in _small_lamps:
		var box: Vector2 = Vector2(2.0, 1.6) * lamp[1]
		_glows.draw_texture_rect(Worlds.LAMP, Rect2((lamp[0] - box / 2).round(), box.round()), false, Color(lamp[2], lamp[3]))


## A pond, a cabin, a giant mushroom, a lava pool or a balloon, to remember a place by. Each needs 3 by 3 tiles of wall.
## A map that has no such place gets it just outside. Big maps get several.
func _place_landmarks() -> void:
	var spots: Array = []
	for y in range(-1, maze.height + 1):
		for x in range(-1, maze.width - 1):
			var free := true
			var deep := 9.0
			for j in range(-1, 3):          # one more above, because they are high
				for i in 3:
					free = free and not _is_open(x + i, y + j)
			if not free:
				continue
			for c: Vector2i in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2), Vector2i(1, 1)]:
				deep = minf(deep, _away[(y + c.y + FAR) * _wide + x + c.x + FAR])
			# in the maze is better than around it, and under the minimaps or the buttons it would be wasted
			var inside := x > 0 and y > 0 and x + 3 < maze.width and y + 3 < maze.height
			spots.append([(1.5 if inside else 0.0) + (1.0 if x > 0 else 0.0) - (2.0 if y < 0 else 0.0) + minf(deep, 2.0) * 2.0 + (hash(Vector3i(x, y, z)) % 100) / 100.0,
				Vector2(x + 1.5, y + 1.5)])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var many := ceili(maze.width / 14.0) * ceili(maze.height / 14.0)
	for s: Array in spots:
		if _marks.size() == many:
			break
		if _marks.all(func(m: Vector2) -> bool: return m.distance_to(s[1]) >= APART):
			_marks.append(s[1])
			var at: Vector2 = s[1] * T - Vector2(0, UP / 2.0)
			_add(-1, at)
			match maze.worlds[z]:
				1: _lamps.append([at + Vector2(6, -26), 34.0, WARM, 0.9])
				3: _lamps.append([at + Vector2(0, -6), 60.0, Color(1, 0.47, 0.59), 0.35])
				4: _lamps.append([at, 92.0, Color(1, 0.43, 0.16), 0.85])


func _taken(at: Vector2, room: float) -> bool:
	for m in _marks:
		var off := (at - m * T) / Vector2(1.0, 0.9)
		if off.length() < room:
			return true
	return false


## Even, but not in rows: one spot in each square of this many dots. each is called with the spot, its depth and a steady random number.
func _scatter(step: float, seed_: int, each: Callable) -> void:
	var from := Vector2(part.position) * T
	var count := Vector2i((Vector2(part.size) * T / step).ceil())
	for j in count.y + 2:
		for i in count.x + 1:
			var n := hash(Vector4i(i + floori(from.x / step), j + floori(from.y / step), seed_, z))
			var at := (Vector2(i, j) + Vector2((n & 255) / 255.0, (n >> 8 & 255) / 255.0) * 0.75 + (Vector2(0.5, 0) if j % 2 else Vector2.ZERO)) * step \
				+ (from / step).floor() * step
			var depth := _depth(at)
			if depth > 2.0:
				each.call(at, depth, n >> 16 & 0xffff)


func _place_things() -> void:
	match maze.worlds[z]:
		0: _place_sky()
		1: _place_frost()
		2: _place_garden()
		3: _place_marsh()
		4: _place_cave()


func _place_garden() -> void:
	_scatter(7.5, 1, func(at: Vector2, depth: float, n: int) -> void:      # bushes along the paths
		if depth > 5.0 and depth < 15.0:
			_add(n % 10 if depth > 7.0 else n % 4, at + Vector2(0, 8)))
	_scatter(46.0, 2, func(at: Vector2, depth: float, n: int) -> void:
		if depth > 6.0 and not _taken(at, 58.0):
			_add(15 + n % 4, at + Vector2(0, 6)))
	_scatter(74.0, 3, func(at: Vector2, depth: float, n: int) -> void:
		var tree: int = [0, 1, 2, 0, 3, 1, 4][n % 7]
		var r: float = [13.0, 16.0, 19.0, 17.0, 20.0][tree]
		if depth > r and _room(at, r) > r * 1.7 and n % 9 < 5 and not _taken(at, 72.0):
			_add(10 + tree, at))


func _place_frost() -> void:
	_scatter(16.5, 1, func(at: Vector2, depth: float, n: int) -> void:
		if depth < 6.0 or n % 7 == 0 or _taken(at, 56.0):
			return
		# box k is 13 + 4k dots high, and a third of that wide on each side
		var high := minf(minf((18.0 if depth < 14.0 else 27.0) + n % 19, _room(at, 11.0) + 1.0), depth * 2.6 + 3.0)
		if high < 15.0:
			return
		_add(clampi(floori((high - 13.0) / 4.0), 0, 9), at + Vector2(0, 3), n % 2 == 0))
	_scatter(170.0, 2, func(at: Vector2, depth: float, n: int) -> void:
		if depth > 16.0 and n % 3 == 0 and _room(at) > 34.0 and not _taken(at, 90.0):
			_add(13, at))
	for y in range(part.position.y, part.end.y):     # icicles hang from the walls behind the paths
		for x in range(part.position.x, part.end.x):
			if _is_open(x, y) and not _is_open(x, y - 1):
				_add(10 + posmod(x * 5 + y, 3), Vector2(x * T + 16, y * T + 2))


func _place_marsh() -> void:
	_scatter(8.5, 1, func(at: Vector2, depth: float, n: int) -> void:
		if depth > 5.0 and depth < 14.0:
			_add(n % 6 if depth > 7.0 else n % 3, at + Vector2(0, 8)))
	var near := func(at: Vector2, depth: float, n: int) -> void:
		if depth < 7.0 or _taken(at, 62.0):
			return
		var room := _room(at)
		var kind := n % 100
		if kind < 24:
			_add(16 if room > 16.0 else 15, at)
			_small_lamps.append([at - Vector2(0, 5), 30.0, Color(0.31, 0.94, 0.78), 0.26])
		elif kind < 33 and room > 20.0:
			_add(17 + n % 2, at)
		else:                 # a cap of radius r is about 1.8 r high
			var r := minf(minf(5.0 + depth * 0.5, 6.0 + (n >> 7) % 13), (room + 5.0) / 1.8)
			var best := 6
			for i in 9:
				if [5.0, 6.0, 7.0, 8.5, 9.5, 11.0, 12.5, 15.0, 18.0][i] <= r:
					best = 6 + i
			_add(maxi(best - (n >> 4) % 2, 6), at)
	_scatter(23.0, 2, near)


func _place_cave() -> void:
	_scatter(46.0, 1, func(at: Vector2, depth: float, n: int) -> void:
		if depth < 8.0 or n % 10 < 3 or _taken(at, 66.0):
			return
		var size_ := mini([0, 1, 1, 2, 2, 3, 4][(n >> 5) % 7], 4 if _room(at) > 26.0 else 1)
		var teal := (n >> 9) % 5 < 2
		_add(size_ + (5 if teal else 0), at)
		_small_lamps.append([at - Vector2(0, 5 + size_ * 3), 24.0 + size_ * 6, Color(0.27, 0.86, 0.86) if teal else Color(0.67, 0.43, 1.0), 0.28]))
	_scatter(34.0, 2, func(at: Vector2, depth: float, n: int) -> void:
		if depth > 8.0 and n % 3 == 0 and _room(at) > 12.0 and not _taken(at, 66.0):
			_add(10 + n % 3, at))


func _place_sky() -> void:
	# clouds along the paths, and here and there in the open sky
	var cloudy := func(at: Vector2, depth: float) -> bool:
		var n := NOISE_IMAGE.get_pixel(posmod(int(at.x), 512) / 2, posmod(int(at.y), 512) / 2)
		return depth < 26.0 + n.b * 22.0 - 6.0 or n.b > 0.77
	_scatter(9.0, 1, func(at: Vector2, depth: float, n: int) -> void:
		if depth > 4.0 and cloudy.call(at, depth) and not _taken(at, 34.0):
			_add(10 if depth < 12.0 else 11, at + Vector2(0, 7), false, 22)
			var rosy := NOISE_IMAGE.get_pixel(posmod(int(at.x) + 90, 256), posmod(int(at.y) + 40, 256)).b > 0.56
			var most := 2 if depth < 7.0 else (3 if depth < 13.0 else 5)
			_add((5 if rosy else 0) + n % most, at + Vector2(0, 12)))
	_scatter(210.0, 2, func(at: Vector2, depth: float, _n: int) -> void:
		if depth > 60.0 and not _taken(at, 110.0):
			_add(12, at))


static var NOISE_IMAGE: Image = NOISE.get_image()


## The door shines on the ground in front of it.
func _light_door() -> void:
	for y in maze.height:
		var x: int = maze.maps[z][y].find("E")
		if x >= 0:
			_lamps.push_front([Vector2(x * T + 16, y * T + 30), 74.0 if Worlds.exit == 0 else 46.0, WARM if Worlds.exit == 0 else Worlds.EXITS[Worlds.exit].colors[maze.worlds[z]],
				(0.85 if LOOKS[maze.worlds[z]].tint < 0.2 else 1.1) * Worlds.EXITS[Worlds.exit].calm])
