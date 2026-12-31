class_name WarpLight
extends RefCounted
## A prototype: a quiet light on the ground as the way out, in place of the arch. Worlds.EXITS has the three kinds.
## Everything is drawn dot by dot from one clock, so it moves smoothly and still stays on the dots of the art.

const T := WorldLayer.T
const MIDDLE := Vector2(8, 8.5)            ## of the ring, in units from the corner of its tile
const RING := Vector2(7, 3)                ## it stays inside the tile
const PASSING := Vector2(0.28, 0.62)       ## when the light starts to pass over her, and how long it takes
const SHUTS := Vector2(0.95, 0.55)         ## the same for the ring that fades behind her

const SHADE := Color(0.36, 0.20, 0.12)

static var clock := 0.0                    ## seconds. board.gd moves it on
static var _rings := {}                    ## the dots of the rings that were needed so far
static var _fade: ImageTexture             ## light that gets weaker towards the top, in steps


## Before she is there. ready: 0 to 1, how much it has woken up for her.
static func rest(on: WorldLayer, world: int, at: Vector2, ready: float) -> void:
	var awake := smoothstep(0.0, 1.0, ready)
	_stones(on, world, at)
	_ground(on, world, at, awake, 1.0)
	_pillar(on, world, at, awake, 1.0, false)
	_pillar(on, world, at, awake, 1.0, true)


## t: seconds since she reached it. A ring of light goes up over her, and below it she turns into small lights.
static func draw(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	var stays := 1.0 - smoothstep(0.0, 1.0, (t - SHUTS.x) / SHUTS.y)
	var gone := clampf((t - PASSING.x - 0.1) / PASSING.y, 0.0, 1.0)
	var foot := Vector2(8, lerpf(WorldLayer.FEET, 9.5, smoothstep(0.0, 0.25, t)) - 1.5 * smoothstep(0.2, 0.9, t))
	var glow := 1.0 + 0.5 * smoothstep(0.0, 0.3, t) * stays
	_stones(on, world, at)
	_ground(on, world, at, glow, stays)
	_pillar(on, world, at, glow, stays, false)
	var ring := at * T + Vector2(8, foot.y - 1.0 - gone * 20.0)
	var strong := smoothstep(0.0, 0.12, gone) * (1.0 - smoothstep(0.82, 1.0, gone))
	var wide := RING * (1.0 + 0.12 * sin(gone * PI)) * (1.0 - 0.45 * smoothstep(0.75, 1.0, gone))
	_ellipse(on, ring, wide, _color(world), strong * 0.5, -1)
	if t < 1.6:
		_her(on, world, at, foot, t)
	_ellipse(on, ring, wide, _color(world), strong * 0.7, 1)
	_pillar(on, world, at, glow, stays, true)
	_lights(on, world, at, foot, t)


static func _look() -> Dictionary:
	return Worlds.EXITS[Worlds.exit]


static func _color(world: int) -> Color:
	return _look().colors[world]


static func _stones(on: WorldLayer, world: int, at: Vector2) -> void:
	if _look().kind == "stone":
		on.draw_texture_rect_region(Worlds.door_sheet(), Rect2(at * T + Vector2(8, 16) - Vector2(11, 27), Worlds.DOOR / 2), Rect2(Vector2(world * Worlds.DOOR.x, Worlds.DOOR.y), Worlds.DOOR))


## The ring, and what moves inside it. awake: 0 resting, 1 she is near, more while she leaves. there: 1 to 0 when it goes out.
static func _ground(on: WorldLayer, world: int, at: Vector2, awake: float, there: float) -> void:
	if there <= 0.0:
		return
	var spot := at * T + MIDDLE
	var color := _color(world)
	var breath := 0.5 + 0.5 * sin(clock * 1.5)
	var strong := (0.62 + 0.08 * breath + 0.20 * awake) * there
	on.draw_texture_rect(Worlds.LAMP, Rect2(spot - Vector2(12, 5.5), Vector2(24, 11)), false, Color(color, (0.16 + 0.05 * breath + 0.16 * awake) * there))
	var size := lerpf(0.55, 1.0, there)
	if world > 1 and _look().kind != "stone":      # a thin shadow, or it would be lost on the bright ground
		for ring: float in [1.0, 0.62]:
			_ellipse(on, spot + Vector2(0, 0.5), RING * ring * size, SHADE, (0.34 if ring == 1.0 else 0.2) * there)
	match _look().kind as String:
		"quiet":      # two rings, and a soft light that goes around on each
			_ellipse(on, spot, RING * size, color, strong, 0, 0.55, clock * 0.9, 2)
			_ellipse(on, spot, RING * 0.62 * size, color, strong * 0.6, 0, 0.7, -clock * 0.7, 3)
		"world":      # a ring, and ripples that run slowly from it to the middle
			_ellipse(on, spot, RING * size, color, strong * 0.85)
			for i in 3:
				var way := fposmod(clock * 0.16 + i / 3.0, 1.0)
				_ellipse(on, spot, RING * lerpf(1.0, 0.12, way) * size, color, strong * 1.15 * pow(sin(way * PI), 0.8))
		"stone":      # the groove in the stones, and marks that light up one after the other
			_ellipse(on, spot, RING * size, color, strong * 1.05, 0, 0.5, clock * 0.8, 2)
			for i in 8:
				var lit := clampf(awake * 5.0 - (i % 4) * 0.9, 0.0, 1.0) * there
				var mark := spot + Vector2(cos((i + 0.5) * TAU / 8), sin((i + 0.5) * TAU / 8)) * RING * 0.58
				_dot(on, mark, Color(color, 0.16 * there + 0.62 * lit), Vector2(1.0, 0.5))


## The light that stands on the ring. front: the half that is nearer to us.
static func _pillar(on: WorldLayer, world: int, at: Vector2, awake: float, there: float, front: bool) -> void:
	var tall: float = lerpf(_look().low, _look().high, awake) * there
	if tall < 1.0:
		return
	if _fade == null:
		var image := Image.create_empty(1, 12, false, Image.FORMAT_RGBA8)
		for y in 12:
			image.set_pixel(0, y, Color(1, 1, 1, pow((y + 0.5) / 12.0, 1.6)))
		_fade = ImageTexture.create_from_image(image)
	var spot := at * T + MIDDLE
	var color := _color(world)
	for i in 28:
		var x := -6.75 + i * 0.5
		var side := x / 7.0
		var y := roundf(sqrt(1.0 - side * side) * RING.y * (1.0 if front else -1.0) * 2.0) / 2.0
		# slow waves of light, so that no single line flickers
		var wave := 0.5 + 0.5 * sin(x * 1.1 + clock * 1.1) * sin(x * 0.47 - clock * 0.73 + 1.0)
		var h := roundf(tall * (0.72 + 0.28 * wave) * 2.0) / 2.0
		var strong := (0.16 + 0.20 * wave + 0.14 * absf(side)) * (0.55 if front else 1.0) * (0.75 + 0.25 * awake) * there
		on.draw_texture_rect(_fade, Rect2(spot + Vector2(x - 0.25, y - h), Vector2(0.5, h)), false, Color(color, strong))


## Alena. From her feet up she comes apart into squares of light, each a little earlier or later than the ones beside it.
static func _her(on: WorldLayer, world: int, at: Vector2, foot: Vector2, t: float) -> void:
	const BLOCK := 2          # dots
	const LOOSE := 0.30       # seconds from the first to the last square of one row
	const LONG := 0.42        # how long a square takes to go out
	var from := Worlds.her_region(on.face if t < 0.13 else "d", 4 if t > 0.36 else 0)
	var corner := at * T + foot - Vector2(11, 22)
	var turned := on.flip and on.face == "r" and t < 0.13
	on.draw_set_transform(corner + Vector2(22 if turned else 0, 0), 0, Vector2(-1 if turned else 1, 1))
	var light := smoothstep(0.1, 0.5, t) * 0.15
	var tint := WorldLayer.ON_HER[world] * Color(1 + light, 1 + light, 1 + light * 1.3)
	var bright := _color(world).lerp(Color.WHITE, 0.5) * 3.2
	var rows := int(Worlds.HER.y) / BLOCK
	var whole := 0            # the rows from the top that nothing happens to yet
	while whole < rows and t < _starts(whole, rows) - LONG * 0.8:
		whole += 1
	on.draw_texture_rect_region(Worlds.ALENA, Rect2(0, 0, 22, whole * BLOCK / 2.0), Rect2(from.position, Vector2(from.size.x, whole * BLOCK)), tint)
	for y in range(whole, rows):
		for x in int(Worlds.HER.x) / BLOCK:
			var n := hash(Vector2i(x, y))
			var life := (t - _starts(y, rows) - LOOSE * (n % 100) / 100.0) / LONG
			if life >= 1.0:
				continue
			var near := smoothstep(-0.8, 0.05, life)          # first it turns into light
			var color := tint.lerp(bright, near * near)
			var spot := Vector2(x, y) * BLOCK / 2.0
			if life > 0.0:    # it lets go, drifts up and gets smaller
				color.a = 1.0 - life * life
				spot += Vector2(sin(life * 3.0 + n % 7) * life * 1.5, -life * (3.0 + (n >> 8) % 7))
				spot = (spot * 2.0).round() / 2.0
			else:
				color.a = 1.0
			var dots := BLOCK if life < 0.45 else 1
			on.draw_texture_rect_region(Worlds.ALENA, Rect2(spot, Vector2.ONE * dots / 2.0), Rect2(from.position + Vector2(x, y) * BLOCK, Vector2.ONE * dots), color)
	on.draw_set_transform(Vector2.ZERO)


## When a row of her begins to come apart. The lowest is first.
static func _starts(row: int, rows: int) -> float:
	return PASSING.x - 0.05 + PASSING.y * 0.85 * (1.0 - float(row + 1) / rows)


## The small lights she turns into. Each starts where the ring passes, rises and goes out.
static func _lights(on: WorldLayer, world: int, at: Vector2, foot: Vector2, t: float) -> void:
	for i in 22:
		var a := fposmod(i * 0.618034, 1.0)
		var b := fposmod(i * 0.7548777 + 0.3, 1.0)
		var when := (i + 0.5) / 22.0
		var life := (t - PASSING.x - PASSING.y * when) / (0.5 + 0.45 * b)
		if life <= 0.0 or life >= 1.0:
			continue
		var high := smoothstep(0.0, 1.0, when) * 22.0
		var spot := at * T + foot + Vector2((a - 0.5) * (9.0 + 5.0 * sin(when * PI)) + sin(life * 4.0 + i) * 1.2, -high - (1.0 - pow(1.0 - life, 2.0)) * (6.0 + 9.0 * b))
		var strong := smoothstep(0.0, 0.12, life) * (1.0 - smoothstep(0.45, 1.0, life))
		_dot(on, spot, Color(_color(world).lerp(Color.WHITE, 0.55 if i % 3 else 0.0), strong), Vector2.ONE * (1.0 if b > 0.55 and life < 0.6 else 0.5))


## half: -1 the far half, 1 the near half, 0 all of it. swing: how much of it gets darker and brighter as the light goes around.
static func _ellipse(on: WorldLayer, middle: Vector2, radius: Vector2, color: Color, strong: float, half := 0, swing := 0.0, turn := 0.0, arms := 2) -> void:
	if strong <= 0.01:
		return
	var key := Vector2i((radius * 4.0).round())
	if not _rings.has(key):
		var dots := {}
		for i in 160:
			var angle := i * TAU / 160
			var dot := Vector2i((Vector2(cos(angle), sin(angle)) * Vector2(key) / 2.0).round())
			if not dots.has(dot):
				dots[dot] = angle
		_rings[key] = dots
	middle = (middle * 2.0).round() / 2.0
	var ring: Dictionary = _rings[key]
	for dot: Vector2i in ring:
		if half != 0 and (dot.y >= 0) != (half > 0):
			continue
		var shine := 1.0 - swing * (0.5 + 0.5 * sin(ring[dot] * arms - turn * arms))
		on.draw_rect(Rect2(middle + Vector2(dot) / 2.0 - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), Color(color, minf(strong * shine, 1.0)))


static func _dot(on: WorldLayer, spot: Vector2, color: Color, size: Vector2) -> void:
	on.draw_rect(Rect2((spot * 2.0).round() / 2.0 - Vector2(0.25, 0.25), size), color)
