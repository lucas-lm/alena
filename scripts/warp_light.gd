class_name WarpLight
extends RefCounted
## A prototype: old stones with a golden light as the way out, in place of the arch. Gold is the colour of the way out in every world.
## Above the stones floats what calls her: a crystal, a beam or fireflies. Worlds.EXITS has the three kinds.
## Everything is drawn dot by dot from one clock, so it moves smoothly and still stays on the dots of the art.

const T := WorldLayer.T
const MIDDLE := Vector2(8, 8.5)            ## of the ring, in units from the corner of its tile
const RING := Vector2(7, 3)                ## it stays inside the tile
const PASSING := Vector2(0.28, 0.62)       ## when the light starts to pass over her, and how long it takes
const SHUTS := Vector2(0.95, 0.55)         ## the same for the ring that fades behind her

const GOLD: Array[Color] = [Color("f0a840"), Color("ffb43c"), Color("fff0a8"), Color("ffd678"), Color("ffd07a")]   ## in each world
const FACETS: Array[Color] = [Color("fffbe0"), Color("ffd764"), Color("f5a93c")]
const RIM := Color("8a4a1c")               ## around what floats, or it would be lost on bright ground
const CALLS := 4.5                         ## seconds from one ripple that goes out from the stones to the next
const FLIES := 9
const HELD := Vector2(8, 3.5)             ## where she holds the crystal, from the corner of the tile

static var clock := 0.0                    ## seconds. board.gd moves it on
static var _rings := {}                    ## the dots of the rings that were needed so far
static var _fade: ImageTexture             ## light that gets weaker towards the top, in steps


## Before she is there. ready: 0 to 1, how much it has woken up for her.
static func rest(on: WorldLayer, world: int, at: Vector2, ready: float) -> void:
	var awake := smoothstep(0.0, 1.0, ready)
	_stones(on, world, at)
	_call(on, world, at)
	_ground(on, world, at, awake, 1.0)
	var spot := at * T + MIDDLE
	match _look().kind as String:
		"crystal":
			_ellipse(on, spot, Vector2(2.0, 0.75), RIM, 0.35)
			var close := 0.0       # it comes down into her hands
			if on.hero and on.state.pos.z == on.z:
				close = 1.0 - smoothstep(0.1, 1.0, on.hero_at.distance_to(at))
			_crystal(on, _floats(at, awake).lerp(at * T + HELD, close), 1.0 - 0.2 * close, 1.0, 1.0 + awake)
		"beam": _beam(on, spot, lerpf(3.5, 5.0, awake), lerpf(40.0, 46.0, awake), lerpf(0.95, 1.1, awake))
		"flies":
			for i in FLIES:
				_fly(on, at, i, awake, -1.0)


## t: seconds since she reached it. A ring of light goes up over her, and she comes apart into small lights.
static func draw(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	var stays := 1.0 - smoothstep(0.0, 1.0, (t - SHUTS.x) / SHUTS.y)
	var gone := clampf((t - PASSING.x - 0.1) / PASSING.y, 0.0, 1.0)
	var foot := Vector2(8, lerpf(WorldLayer.FEET, 9.5, smoothstep(0.0, 0.25, t)) - 1.5 * smoothstep(0.2, 0.9, t))
	var glow := 1.0 + 0.5 * smoothstep(0.0, 0.3, t) * stays
	var kind: String = _look().kind
	_stones(on, world, at)
	_ground(on, world, at, glow, stays)
	var wide_beam := lerpf(5.0, 9.0, smoothstep(0.0, 0.4, t)) * (1.0 - smoothstep(0.75, 1.3, t))      # around her, and then a thread
	if kind == "beam":
		_beam(on, at * T + MIDDLE, wide_beam, 48.0, 0.8 * stays)
	var ring := at * T + Vector2(8, foot.y - 1.0 - gone * 20.0)
	var strong := smoothstep(0.0, 0.12, gone) * (1.0 - smoothstep(0.82, 1.0, gone))
	var wide := RING * (1.0 + 0.12 * sin(gone * PI)) * (1.0 - 0.45 * smoothstep(0.75, 1.0, gone))
	_ellipse(on, ring, wide, _color(world), strong * 0.5, -1)
	if t < 1.6:
		_her(on, world, at, foot, t)
	_ellipse(on, ring, wide, _color(world), strong * 0.7, 1)
	if kind == "beam":
		_beam(on, at * T + MIDDLE, wide_beam, 48.0, 0.3 * stays)
	# she holds the crystal. When she is light, it takes her lights in, and rises with them
	var up := pow(maxf(t - 0.62, 0.0), 1.7) * 34.0
	var held := at * T + HELD + Vector2(0, foot.y - WorldLayer.FEET - up)
	_lights(on, world, at, foot, t, held if kind == "crystal" else Vector2.INF)
	if kind == "crystal":
		var end := smoothstep(1.05, 1.5, t)
		if end < 1.0 and (t > 0.13 or on.face == "d"):
			_crystal(on, held, 0.8 - end * 0.5, 1.0 - end, 1.0 + 7.0 * smoothstep(0.1, 0.9, t))
	elif kind == "flies":
		for i in FLIES:
			_fly(on, at, i, 1.0, t)


## Every few seconds a soft ripple goes out over the ground, to be seen from far away.
static func _call(on: WorldLayer, world: int, at: Vector2) -> void:
	for i in 2:
		var way := (fposmod(clock, CALLS) - i * 0.28) / 1.7
		if way > 0.0 and way < 1.0:
			var far := 1.0 + 1.5 * (1.0 - pow(1.0 - way, 2.0))
			_ellipse(on, at * T + MIDDLE, RING * far, _color(world), pow(1.0 - way, 1.4) * (0.75 - i * 0.3))


## 0 to 1: brighter for a moment when it calls.
static func beat() -> float:
	var t := fposmod(clock, CALLS)
	return smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.25, 1.6, t))


static func _floats(at: Vector2, awake: float) -> Vector2:
	return at * T + MIDDLE + Vector2(0, -11.5 - awake * 1.5 + sin(clock * 1.7) * 1.1)


## A golden crystal that turns. shine: how bright the light around it is.
static func _crystal(on: WorldLayer, middle: Vector2, size: float, there: float, shine: float) -> void:
	var glow := Vector2(20, 20) * (1.0 + 0.12 * shine + 0.25 * beat())
	on.draw_texture_rect(Worlds.LAMP, Rect2(middle - glow / 2, glow), false, Color(1, 0.80, 0.36, minf(0.20 + 0.06 * shine + 0.25 * beat(), 0.7) * there))
	middle = (middle * 2.0).round() / 2.0
	var turn := clock * 1.1
	var side := int(turn)
	var top := maxi(roundi(6 * size), 1)
	var low := maxi(roundi(10 * size), 1)
	for pass_ in 2:
		for y in range(-top - (1 - pass_), low + 2 - pass_):
			var half := roundi(5.4 * size * minf(1.0 - absf(y) / ((low if y > 0 else top * 1.12) + 0.6), 1.0)) + (1 - pass_)
			var line := middle + Vector2(-half - 0.5, y - 0.5) / 2.0
			if half < 0:
				continue
			if pass_ == 0:
				on.draw_rect(Rect2(line, Vector2(half * 2 + 1, 1) / 2.0), Color(RIM, there))
				continue
			var edge := roundi((half * 2 + 1) * fposmod(turn, 1.0))
			var dark := 0.90 if y > 1 else 1.0
			var near := FACETS[(side + 2) % 3] * Color(dark, dark, dark, there)
			var next := FACETS[(side + 1) % 3] * Color(dark, dark, dark, there)
			on.draw_rect(Rect2(line, Vector2(edge, 1) / 2.0), near)
			on.draw_rect(Rect2(line + Vector2(edge / 2.0, 0), Vector2(half * 2 + 1 - edge, 1) / 2.0), next)
	var glint := pow(maxf(sin(clock * 1.9), 0.0), 12.0) * there + beat() * there
	if glint > 0.05:      # a small cross of light on its shoulder
		for d in [Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
			_dot(on, middle + Vector2(-1.5, -2.0) + d / 2.0, Color(1, 1, 1, minf(glint, 1.0) * (1.0 - d.length() * 0.3)), Vector2(0.5, 0.5))


## A thin beam that can be seen over the walls. Brightest at its middle and at its foot.
static func _beam(on: WorldLayer, spot: Vector2, half: float, tall: float, strong: float) -> void:
	if strong <= 0.01 or half < 0.25:
		return
	if _fade == null:
		var image := Image.create_empty(1, 44, false, Image.FORMAT_RGBA8)
		for y in 44:
			image.set_pixel(0, y, Color(1, 1, 1, pow((y + 0.5) / 44.0, 1.3)))
		_fade = ImageTexture.create_from_image(image)
	strong *= 1.0 + 0.25 * beat()
	var many := roundi(half * 2.0)
	for i in range(-many, many + 1):
		var side := float(i) / (many + 0.5)
		var wave := 0.5 + 0.5 * sin(i * 1.3 + clock * 1.2) * sin(i * 0.5 - clock * 0.8 + 1.0)
		var low := roundf(sqrt(1.0 - side * side) * RING.y * half / RING.x * 2.0) / 2.0
		var color := Color("ffb638").lerp(Color("fffbe6"), pow(1.0 - absf(side), 1.2))
		var h := roundf(tall * (0.80 + 0.20 * wave) * (1.0 - 0.35 * absf(side)) * 2.0) / 2.0
		on.draw_texture_rect(_fade, Rect2(spot + Vector2(i * 0.5 - 0.25, low - h), Vector2(0.5, h)), false,
			Color(color, minf((0.30 + 0.70 * pow(1.0 - absf(side), 1.5)) * (0.8 + 0.2 * wave) * strong, 1.0)))
	for i in 7:           # sparks that climb in it
		var way := fposmod(clock * (0.16 + 0.02 * (i % 3)) + i * 0.618034, 1.0)
		var x := sin(i * 2.4 + clock * 0.8) * (half + 1.5)
		_dot(on, spot + Vector2(x, -way * tall * 0.85), Color(1, 0.95, 0.72, sin(way * PI) * minf(strong * 1.2, 1.0)), Vector2.ONE * (1.0 if i % 3 == 0 else 0.5))


## One firefly. Some of them go to meet her when she is not far, and come back. t: seconds since she reached the stones, or -1.
static func _fly(on: WorldLayer, at: Vector2, i: int, awake: float, t: float) -> void:
	var there := 1.0 - smoothstep(1.0, 1.55, t)
	if there <= 0.0:
		return
	var home := at * T + MIDDLE
	var to_her := Vector2.ZERO
	if t < 0.0 and i % 3 == 0 and on.state.pos.z == on.z:
		var way := (on.hero_at - at) * T
		to_her = way.limit_length(30.0) * (1.0 - smoothstep(5.0, 7.0, way.length() / T)) * (1.0 - awake)
	var blink := 0.75 + 0.25 * sin(clock * 2.3 + i * 1.7)
	for k in range(5, -1, -1):          # its trail first
		var now := clock - k * 0.07
		var b := fposmod(i * 0.7548777 + 0.3, 1.0)
		var angle := i * 2.39996 + now * (0.75 + 0.5 * b) * (1.0 if i % 2 else -1.0) + maxf(t, 0.0) * 2.5
		var far := (5.5 + 2.5 * sin(now * 0.9 + i)) * (1.0 - 0.15 * awake)
		var high := 3.0 + 11.0 * b + 2.0 * sin(now * 1.3 + i * 2.1)
		if t >= 0.0:                    # around her, and up with her
			far = lerpf(far, 8.5, smoothstep(0.0, 0.3, t)) * (1.0 - 0.6 * smoothstep(0.8, 1.4, t))
			high += 26.0 * pow(maxf(t - 0.25, 0.0), 1.6)
		var spot := home + Vector2(cos(angle) * far, sin(angle) * far * 0.45 - high)
		spot += to_her * (0.5 - 0.5 * cos(now * 0.8 + i * 1.1))
		if k > 0:
			_dot(on, spot, Color(1, 0.74, 0.28, 0.7 * (1.0 - k / 6.0) * blink * there), Vector2(0.5, 0.5))
			continue
		var glow := Vector2(12, 12) * (1.0 + 0.4 * beat())
		on.draw_texture_rect(Worlds.LAMP, Rect2(spot - glow / 2, glow), false, Color(1, 0.72, 0.24, 0.55 * blink * there))
		_dot(on, spot - Vector2(0.5, 0), Color(1, 0.66, 0.16, 0.9 * there), Vector2(2.0, 1.0))
		_dot(on, spot - Vector2(0, 0.5), Color(1, 0.66, 0.16, 0.9 * there), Vector2(1.0, 2.0))
		_dot(on, spot + Vector2(0, 1.5), Color(RIM, 0.45 * there), Vector2(1.0, 0.5))
		_dot(on, spot, Color(1, 0.98, 0.82, there * (0.6 + 0.4 * blink)), Vector2(1.0, 1.0))


static func _look() -> Dictionary:
	return Worlds.EXITS[Worlds.exit]


static func _color(world: int) -> Color:
	return GOLD[world]


static func _stones(on: WorldLayer, world: int, at: Vector2) -> void:
	on.draw_texture_rect_region(Worlds.door_sheet(), Rect2(at * T + Vector2(8, 16) - Vector2(11, 27), Worlds.DOOR / 2), Rect2(Vector2(world * Worlds.DOOR.x, Worlds.DOOR.y), Worlds.DOOR))


## The groove in the stones, and marks that light up one after the other.
## awake: 0 resting, 1 she is near, more while she leaves. there: 1 to 0 when it goes out.
static func _ground(on: WorldLayer, world: int, at: Vector2, awake: float, there: float) -> void:
	if there <= 0.0:
		return
	var spot := at * T + MIDDLE
	var color := _color(world)
	var strong := (0.80 + 0.20 * awake + 0.2 * beat()) * there
	on.draw_texture_rect(Worlds.LAMP, Rect2(spot - Vector2(12, 5.5), Vector2(24, 11)), false, Color(color, (0.26 + 0.14 * beat() + 0.16 * awake) * there))
	_ellipse(on, spot, RING * lerpf(0.55, 1.0, there), color, strong, 0, 0.35, clock * 0.8, 2)
	for i in 8:
		var lit := clampf(awake * 5.0 - (i % 4) * 0.9, 0.0, 1.0) * there
		_dot(on, spot + Vector2(cos((i + 0.5) * TAU / 8), sin((i + 0.5) * TAU / 8)) * RING * 0.58, Color(color, 0.25 * there + 0.65 * lit), Vector2(1.0, 0.5))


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


## The small lights she turns into. Each starts where the ring passes, rises and goes out, or flies to the goal.
static func _lights(on: WorldLayer, world: int, at: Vector2, foot: Vector2, t: float, goal: Vector2) -> void:
	for i in 22:
		var a := fposmod(i * 0.618034, 1.0)
		var b := fposmod(i * 0.7548777 + 0.3, 1.0)
		var when := (i + 0.5) / 22.0
		var life := (t - PASSING.x - PASSING.y * when) / (0.5 + 0.45 * b)
		if life <= 0.0 or life >= 1.0:
			continue
		var high := smoothstep(0.0, 1.0, when) * 22.0
		var spot := at * T + foot + Vector2((a - 0.5) * (9.0 + 5.0 * sin(when * PI)) + sin(life * 4.0 + i) * 1.2, -high - (1.0 - pow(1.0 - life, 2.0)) * (6.0 + 9.0 * b))
		if goal.is_finite():
			spot = spot.lerp(goal, life * life)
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
