class_name Leaving
extends RefCounted
## How she goes through the door at the end of a stage. world_layer.gd draws it instead of her, over the picture of the door.
## The frame of the door is drawn once more in front of her, so she really is in the opening.

const T := WorldLayer.T
const HOLE := Rect2i(10, 13, 24, 37)          ## the opening in a picture of doors.png. It is the same in all of them
const TIME := 0.85                            ## seconds until she is gone and the panel may come
const STEP := 3.5                             ## how much lower than usual she stands on the step of the door

static var _frames: ImageTexture              ## doors.png without the light in the opening
static var _tops: Array[int] = []             ## how high the opening is, for each of its columns


## t: seconds since she reached the door.
static func draw(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	_prepare()
	var low := STEP * (1.0 if on.on_step else smoothstep(0.0, 0.15, t))
	var p := clampf((t - 0.08) / 0.68, 0.0, 1.0)
	if p < 1.0:                                # she walks away from us: smaller with each step, darker, and then into the light
		var small := lerpf(1.0, 0.5, p)
		var dark := Color.WHITE.lerp(Color(0.52, 0.54, 0.86) if Worlds.EXITS[Worlds.exit].get("night", false) else Color(0.80, 0.52, 0.42), smoothstep(0.1, 0.6, p))
		dark.a = 1.0 - smoothstep(0.72, 1.0, p)
		_her(on, world, at, "u", 0 if p == 0.0 else [1, 0, 2, 0][int(t / 0.085) % 4], small, low - p * 1.5, dark)
	if p > 0.26:                               # small enough to fit in the opening
		var frames: Texture2D = _frames if Worlds.exit == 0 else Worlds.door_sheet()
		on.draw_texture_rect_region(frames, Rect2(_corner(at), Worlds.DOOR / 2), Worlds.door_region(world, Worlds.FRONT))


static func _corner(at: Vector2) -> Vector2:
	return at * T + Vector2(8 - 11, 16 - 27)


static func _her(on: WorldLayer, world: int, at: Vector2, face: String, row: int, size: float, down: float, tint: Color) -> void:
	var foot := at * T + Vector2(8, WorldLayer.FEET + down)
	var box := (Worlds.HER / 2 * size * 4.0).round() / 4.0
	on.draw_texture_rect_region(Worlds.ALENA, Rect2(foot - Vector2(box.x / 2, box.y), box), Worlds.her_region(face, row), WorldLayer.ON_HER[world] * tint)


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


static func _light(c: Color) -> bool:
	return c.a > 0.5 and c.r > 0.88 and c.g > 0.5 and c.r > c.b - 0.01 and (c.b < 0.86 or c.g > 0.95)
