class_name Leaving
extends RefCounted
## How she goes through the door at the end of a stage. world_layer.gd draws it instead of her, over the picture of the door.
## The frame of the door is drawn once more in front of her, so she really is in the opening.

const T := WorldLayer.T
const HOLE := Rect2i(10, 13, 24, 37)          ## the opening in a picture of doors.png. It is the same in all of them
const TIMES: Array[float] = [0.85, 1.35, 1.35, 1.1, 1.3]     ## seconds until she is gone and the panel may come, for Trial.pick.exit
const STEP := 3.5                             ## how much lower than usual she stands on the step of the door
const JOY := 0.6                              ## how long she jumps for joy
const SHUT := Vector2(0.75, 1.15)             ## when the door closes, in seconds

static var _frames: ImageTexture              ## doors.png without the light in the opening
static var _tops: Array[int] = []             ## how high the opening is, for each of its columns
static var _dots: Array[Array] = []           ## for the sparks: spot and colour of each bit of her


static func time() -> float:
	return TIMES[Trial.pick.exit]


## How far the door is closed, 0 to 1.
static func shut(t: float) -> float:
	return smoothstep(SHUT.x, SHUT.y, t) if Trial.pick.exit == 1 else 0.0


## t: seconds since she reached the door.
static func draw(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	_prepare()
	var low := STEP * (1.0 if on.on_step else smoothstep(0.0, 0.15, t))
	var way := t
	match Trial.pick.exit:
		2:
			if t < JOY:
				var hop := absf(sin(t / JOY * TAU))
				_her(on, world, at, "d", 0 if hop < 0.3 else 1, 1.0, low - hop * 5.0, Color.WHITE)
				return
			way = t - JOY
		3:
			_sparks(on, world, at + Vector2(0, low / T), t)
			return
	var p := clampf((way - 0.08) / 0.68, 0.0, 1.0)
	if p < 1.0:                                # she walks away from us: smaller with each step, darker, and then into the light
		var small := lerpf(1.0, 0.5, p)
		var dark := Color.WHITE.lerp(Color(0.80, 0.52, 0.42), smoothstep(0.1, 0.6, p))
		dark.a = 1.0 - smoothstep(0.72, 1.0, p)
		_her(on, world, at, "u", 0 if p == 0.0 else [1, 0, 2, 0][int(way / 0.085) % 4], small, low - p * 1.5, dark)
	var closed := shut(t)
	if closed > 0.0:
		_leaf(on, world, at, closed)
	if small_enough(p):
		on.draw_texture_rect_region(_frames, Rect2(_corner(at), Worlds.DOOR / 2), Worlds.door_region(world))


## Small enough to fit in the opening.
static func small_enough(p: float) -> bool:
	return p > 0.26


static func _corner(at: Vector2) -> Vector2:
	return at * T + Vector2(8 - 11, 16 - 27)


static func _her(on: WorldLayer, world: int, at: Vector2, face: String, row: int, size: float, down: float, tint: Color) -> void:
	var foot := at * T + Vector2(8, WorldLayer.FEET + down)
	var box := (Worlds.HER / 2 * size * 4.0).round() / 4.0
	on.draw_texture_rect_region(Worlds.ALENA, Rect2(foot - Vector2(box.x / 2, box.y), box), Worlds.her_region(face, row), WorldLayer.ON_HER[world] * tint)


## A leaf of wood swings into the opening from its left side.
static func _leaf(on: WorldLayer, world: int, at: Vector2, closed: float) -> void:
	var wood: Color = Worlds.ALL[world].wood
	var wide := int(roundf(HOLE.size.x * closed))
	var corner := _corner(at)
	for i in wide:
		var column := int(i / closed) if closed > 0.0 else 0           # its planks get narrower while it is open
		column = mini(column, HOLE.size.x - 1)
		var lower := int(roundf((1.0 - closed) * 4.0 * i / wide))       # the far side is a little smaller
		var top: int = maxi(_tops[i], _tops[column]) + lower
		var color := wood.darkened(0.45) if column % 6 == 5 else (wood.lightened(0.12) if column % 6 == 0 else wood)
		if i == wide - 1:
			color = wood.darkened(0.6) if closed >= 1.0 else Color("ffe493")
		color = color.darkened(0.25 * (1.0 - closed))
		on.draw_rect(Rect2(corner + Vector2(HOLE.position.x + i, top) / 2, Vector2(0.5, (HOLE.end.y - lower - top) / 2.0)), color)
	for y: int in [24, 41]:                                             # two bands of iron, and a knob
		on.draw_rect(Rect2(corner + Vector2(HOLE.position.x, y) / 2, Vector2(wide * 0.4, 1)), wood.darkened(0.62))
	if wide > 8:
		on.draw_rect(Rect2(corner + Vector2(HOLE.position.x + wide - 5, 34) / 2, Vector2(1, 1)), Color("ffcf6b"))


## She becomes light, from her feet up, and the light goes into the door.
static func _sparks(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	var from := at * T + Vector2(8, WorldLayer.FEET) - Vector2(11, 22)
	var home := at * T + Vector2(8, 5)
	for i in _dots.size():
		var dot: Array = _dots[i]
		var spot: Vector2 = dot[0]
		var luck := hash(i * 7 + 3) % 1000 / 1000.0
		var other := hash(i * 13 + 5) % 1000 / 1000.0
		var p := clampf((t - 0.05 - (22.0 - spot.y) / 22.0 * 0.4 - luck * 0.22) / (0.34 + other * 0.14), 0.0, 1.0)
		if p >= 1.0:
			continue
		var start := from + spot
		var side := Vector2((other - 0.5) * 30.0, -4.0 - luck * 12.0)
		var here := start.lerp(home, p * p) + side * sin(p * PI) * 0.8
		var color: Color = dot[1] * WorldLayer.ON_HER[world]
		color = color.lerp(Color(1, 0.88, 0.55), smoothstep(0.0, 0.25, p))
		var big := 1.0 if p < 0.6 else 0.5
		on.draw_rect(Rect2((here * 2.0).round() / 2.0, Vector2(big, big)), color)


static func _prepare() -> void:
	if _frames:
		return
	var doors := Worlds.DOORS.get_image()
	doors.convert(Image.FORMAT_RGBA8)
	for x in HOLE.size.x:                      # each column is light from the first dot below the dark line of the frame
		var top := 0
		while not _light(doors.get_pixel(HOLE.position.x + x, HOLE.position.y + top)) and top < 20:
			top += 1
		_tops.append(HOLE.position.y + top)
	for w in Worlds.ALL.size():
		for x in HOLE.size.x:
			for y in range(_tops[x], HOLE.end.y):
				var here := Vector2i(int(w * Worlds.DOOR.x) + HOLE.position.x + x, y)
				if _light(doors.get_pixelv(here)) and (y > 32 or doors.get_pixelv(here).b < 0.9):
					doors.set_pixelv(here, Color.TRANSPARENT)
	_frames = ImageTexture.create_from_image(doors)
	var her := Worlds.ALENA.get_image()
	her.convert(Image.FORMAT_RGBA8)
	var part := Worlds.her_region("d", 0)
	for y in range(0, 44, 2):
		for x in range(0, 44, 2):
			var c := her.get_pixel(int(part.position.x) + x, int(part.position.y) + y)
			if c.a > 0.5:
				_dots.append([Vector2(x, y) / 2.0, c])


static func _light(c: Color) -> bool:
	return c.a > 0.5 and c.r > 0.88 and c.g > 0.5 and c.r > c.b - 0.01 and (c.b < 0.86 or c.g > 0.95)
