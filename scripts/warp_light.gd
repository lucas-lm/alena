class_name WarpLight
extends RefCounted
## A prototype: old stones with a light as the way out, in place of the arch. Worlds.EXITS has the two kinds:
## a golden beam, and the Bifrost. Both well up out of a pool of light that fills the stones.
## Everything is drawn dot by dot from one clock, so it moves smoothly and still stays on the dots of the art.

const T := WorldLayer.T
const MIDDLE := Vector2(8, 8.5)            ## of the ring, in units from the corner of its tile
const RING := Vector2(7, 3)                ## it stays inside the tile
const PASSING := Vector2(0.28, 0.62)       ## when the light starts to pass over her, and how long it takes
const SHUTS := Vector2(0.95, 0.55)         ## the same for the light that fades behind her
const GOLD: Array[Color] = [Color("f0a840"), Color("ffb43c"), Color("fff0a8"), Color("ffd678"), Color("ffd07a")]   ## in each world
const RAINBOW: Array[Color] = [Color("ff5f7e"), Color("ff9d45"), Color("ffdc55"), Color("74e08a"), Color("55c4ff"), Color("8f80ff"), Color("e07cf0")]
const CALLS := 4.5                         ## seconds from one ripple that goes out from the stones to the next
const POOL := Vector2(14.6, 6.6)           ## the pool of light, in dots from its middle
const SHADE: Array[Color] = [Color("4a3f8c"), Color("2456a8"), Color("4c220c"), Color("120c22"), Color("2c0a14")]   ## the ground around it, in each world
const HOT: Array[Color] = [Color("d9701c"), Color("f59a22"), Color("ffc23e"), Color("ffe684"), Color("fffce8")]   ## from its rim to its middle

static var clock := 0.0                    ## seconds. board.gd moves it on
static var _rings := {}                    ## the dots of the rings that were needed so far
static var _pool: Array[Vector4] = []      ## its dots: place, how far out (0 to 1), and angle
static var _knot := {}                     ## the dots of the knot in the stones, each with its angle
static var _fade: ImageTexture             ## light that gets weaker towards the top, in steps


## Before she is there. ready: 0 to 1, how much it has woken up for her.
static func rest(on: WorldLayer, world: int, at: Vector2, ready: float) -> void:
	var awake := smoothstep(0.0, 1.0, ready)
	var spot := at * T + MIDDLE
	_stones(on, world, at)
	_call(on, world, at)
	_shade(on, world, spot, 1.0)
	_drawn_in(on, spot, 1.0)
	match _kind():
		"beam":
			_aura(on, spot, awake, 1.0, false)
			_source(on, spot, awake, 1.0)
			_ground(on, world, at, awake, 1.0)
			_flare(on, spot, lerpf(15.0, 19.0, awake), 1.0)
			_beam(on, spot, lerpf(3.5, 5.0, awake), lerpf(40.0, 46.0, awake), lerpf(0.95, 1.1, awake))
			_aura(on, spot, awake, 1.0, true)
		"bifrost":
			_northern_lights(on, spot, awake, 1.0, false)
			_source(on, spot, awake, 1.0)
			_ground(on, world, at, awake, 1.0)
			_flare(on, spot, lerpf(15.0, 20.0, awake), 1.0)
			_northern_lights(on, spot, awake, 1.0, true)


## t: seconds since she reached it.
static func draw(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	_stones(on, world, at)
	match _kind():
		"beam": _leave_by_beam(on, world, at, t)
		"bifrost": _leave_by_bifrost(on, world, at, t)


## 0 to 1: brighter for a moment when it calls.
static func beat() -> float:
	var t := fposmod(clock, CALLS)
	return smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.25, 1.6, t))


## The colour of the light around it, for door_light.gd.
static func glow() -> Color:
	return Color(1, 0.74, 0.32) if _kind() == "beam" else _hue(clock * 0.06).lerp(Color.WHITE, 0.35)


static func _kind() -> String:
	return Worlds.EXITS[Worlds.exit].kind


## A colour of the rainbow. It begins again after 1.
static func _hue(way: float) -> Color:
	var place := fposmod(way, 1.0) * RAINBOW.size()
	return RAINBOW[int(place) % RAINBOW.size()].lerp(RAINBOW[(int(place) + 1) % RAINBOW.size()], fposmod(place, 1.0))


# --- the source in the ground

## The ground around it is a little darker, so that the light looks dense, also on sand and snow.
static func _shade(on: WorldLayer, world: int, spot: Vector2, there: float) -> void:
	_soft(on, spot + Vector2(0, 0.5), Vector2(46, 23), Color(SHADE[world], (0.40 if world == 1 else 0.62) * there))


## The pool: solid light that turns slowly in the stones, white in the middle. there: it runs back into its middle.
static func _source(on: WorldLayer, spot: Vector2, awake: float, there: float) -> void:
	if there <= 0.0:
		return
	if _pool.is_empty():
		for y in range(-int(POOL.y), int(POOL.y) + 1):
			for x in range(-int(POOL.x), int(POOL.x) + 1):
				var place := Vector2(x, y) / POOL
				if place.length() <= 1.0:
					_pool.append(Vector4(x, y, place.length(), place.angle()))
	var rainbow := _kind() == "bifrost"
	var hot := 0.06 + 0.10 * awake + 0.14 * beat()
	var start := Vector2.ZERO        # dots of one colour beside each other are drawn as one
	var long := 0
	var last := Color.WHITE
	for dot in _pool:
		if dot.z > there:
			continue
		var swirl := sin(dot.w * 3.0 + dot.z * 7.0 - clock * 2.0) * 0.6 + sin(dot.w * 2.0 - dot.z * 5.0 + clock * 1.1) * 0.4
		var heat := (1.0 - dot.z / there) * 1.05 + swirl * 0.24 + hot + (0.05 if int(dot.x + dot.y) % 2 else 0.0)
		var level := clampi(int(heat * 5.0), 0, 4)
		var color := HOT[level]
		if rainbow:
			color = _hue(floorf(fposmod(dot.w / TAU + dot.z * 0.55 - clock * 0.10, 1.0) * 14.0) / 14.0)
			color = color.darkened(0.16) if level == 0 else color.lerp(Color.WHITE, [0.0, 0.0, 0.22, 0.58, 0.95][level])
		if long > 0 and color == last and start + Vector2(long, 0) == Vector2(dot.x, dot.y):
			long += 1
			continue
		if long > 0:
			on.draw_rect(Rect2(spot + start / 2.0 - Vector2(0.25, 0.25), Vector2(long / 2.0, 0.5)), last)
		start = Vector2(dot.x, dot.y)
		long = 1
		last = color
	if long > 0:
		on.draw_rect(Rect2(spot + start / 2.0 - Vector2(0.25, 0.25), Vector2(long / 2.0, 0.5)), last)


## Solid light that stands on the edge of the pool, in rounded tongues that rise and sink slowly. In units.
static func _tongues(on: WorldLayer, spot: Vector2, low: float, high: float, there: float, front: bool) -> void:
	var rainbow := _kind() == "bifrost"
	for i in range(-14, 15):
		var side := i / 14.5
		var round_there := sqrt(1.0 - side * side)
		var y := roundf(round_there * 3.2 * (1.0 if front else -1.0) * 2.0) / 2.0
		var x := i * 0.5 + (40.0 if front else 0.0)
		var wave := 0.5 + 0.28 * sin(x * 1.15 + clock * 1.5) + 0.22 * sin(x * 0.55 - clock * 1.1)
		var h := lerpf(low, high, sqrt(clampf(wave, 0.0, 1.0))) * lerpf(0.5, 1.0, round_there) * (1.0 + 0.25 * beat()) * there
		var foot := spot + Vector2(i * 0.5 - 0.25, y + 0.25)
		for k in 3:           # its tip, its body and its foot, each a clear step lighter
			var now := roundf(h * [1.0, 0.72, 0.38][k] * 2.0) / 2.0
			if now <= 0.0:
				continue
			var color := HOT[k + 1]
			if rainbow:
				color = _hue(roundf((side * 0.42 + clock * 0.05 + (0.5 if front else 0.0)) * 14.0) / 14.0).lerp(Color.WHITE, [0.0, 0.28, 0.62][k])
			on.draw_rect(Rect2(foot - Vector2(0, now), Vector2(0.5, now)), Color(color, [0.65, 0.85, 1.0][k] * minf(there * 2.0, 1.0)))


## The light stands thick and low over the pool, highest in the middle: it wells up before it becomes thin.
static func _flare(on: WorldLayer, spot: Vector2, tall: float, there: float) -> void:
	if there <= 0.01:
		return
	var rainbow := _kind() == "bifrost"
	for i in range(-8, 9):
		var side := i / 8.5
		var low := roundf(sqrt(1.0 - side * side) * 2.2 * 2.0) / 2.0
		var wave := 0.5 + 0.3 * sin(i * 0.8 + clock * 1.6) + 0.2 * sin(i * 1.7 - clock * 1.1)
		var h := roundf((3.0 + tall * pow(1.0 - absf(side), 1.6)) * (0.75 + 0.4 * wave) * there * 2.0) / 2.0
		var color := _hue(side * 0.45 - clock * 0.05).lerp(Color.WHITE, 0.15 + 0.6 * pow(1.0 - absf(side), 2.0)) if rainbow else HOT[2].lerp(HOT[4], pow(1.0 - absf(side), 1.2))
		_ray(on, spot + Vector2(i * 0.5, low), h, Color(color, 0.95 * there))


## Sparks run over the ground into the pool, from all sides.
static func _drawn_in(on: WorldLayer, spot: Vector2, there: float) -> void:
	for i in 14:
		var way := fposmod(clock * (0.30 + 0.05 * (i % 3)) + i * 0.618034, 1.0)
		var color := _hue(i / 14.0) if _kind() == "bifrost" else HOT[1 + i % 3]
		for k in 4:                  # with a short tail
			var then := maxf(way - k * 0.035, 0.0)
			var place := Vector2.from_angle(i * 2.4 + then * 1.3) * RING * lerpf(2.3, 0.95, then * then)
			_dot(on, spot + place, Color(color, sin(way * PI) * (1.0 - k * 0.24) * there), Vector2.ONE * (1.0 if k == 0 and i % 2 == 0 else 0.5))


# --- the golden beam

## The aura wells up around her, the beam opens, and she goes up in it as small lights.
static func _leave_by_beam(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	var stays := 1.0 - smoothstep(0.0, 1.0, (t - SHUTS.x) / SHUTS.y)
	var spot := at * T + MIDDLE
	var foot := _foot(t)
	var swell := 1.0 + 0.9 * smoothstep(0.0, 0.45, t)
	var wide := lerpf(5.0, 9.0, smoothstep(0.0, 0.4, t)) * (1.0 - smoothstep(0.75, 1.3, t))      # around her, and then a thread
	_shade(on, world, spot, stays)
	_drawn_in(on, spot, 1.0 - smoothstep(0.2, 0.7, t))
	_aura(on, spot, swell, stays, false)
	_source(on, spot, swell, stays)
	_ground(on, world, at, 1.0, stays)
	_flare(on, spot, 19.0 + 14.0 * smoothstep(0.0, 0.5, t), stays)
	_beam(on, spot, wide, 48.0, 0.8 * stays)
	if t < 1.6:
		_her(on, world, at, foot, t, false)
	_beam(on, spot, wide, 48.0, 0.3 * stays)
	_lights(on, world, at, foot, t, false)
	_aura(on, spot, swell, stays, true)


## The light around the foot of the beam. front: what stands before her.
static func _aura(on: WorldLayer, spot: Vector2, awake: float, there: float, front: bool) -> void:
	if there <= 0.0:
		return
	var more := 1.0 + 0.35 * beat()
	if front:
		_tongues(on, spot, 0.5, 2.0 + awake, there, true)
		return
	var breath := 1.0 + 0.05 * sin(clock * 1.5) + 0.08 * beat()
	_soft(on, spot, Vector2(48, 25) * breath, Color(1, 0.56, 0.12, (0.62 + 0.12 * awake) * there * more))
	_soft(on, spot - Vector2(0, 4), Vector2(30, 24) * breath, Color(1, 0.74, 0.28, (0.50 + 0.12 * awake) * there * more))
	for i in 3:               # rings that well out of it, slowly, one after the other
		var way := fposmod(clock * 0.22 + i / 3.0, 1.0)
		_ellipse(on, spot, RING * lerpf(1.0, 1.6, way), Color(1, 0.80, 0.36), sin(way * PI) * 0.6 * there * more)
	_curtain(on, spot, Vector2(7.5, 3.2), 8.0, 17.0 + 5.0 * awake, 0.7 * there * more, false, 0.0, Color(1, 0.70, 0.24))
	_tongues(on, spot, 2.5, 6.5 + 2.0 * awake, there, false)


## A thin beam that can be seen over the walls. Brightest at its middle and at its foot.
static func _beam(on: WorldLayer, spot: Vector2, half: float, tall: float, strong: float) -> void:
	if strong <= 0.01 or half < 0.25:
		return
	strong *= 1.0 + 0.25 * beat()
	var many := roundi(half * 2.0)
	for i in range(-many, many + 1):
		var side := float(i) / (many + 0.5)
		var wave := 0.5 + 0.5 * sin(i * 1.3 + clock * 1.2) * sin(i * 0.5 - clock * 0.8 + 1.0)
		var low := roundf(sqrt(1.0 - side * side) * RING.y * half / RING.x * 2.0) / 2.0
		var color := Color("ffb638").lerp(Color("fffbe6"), pow(1.0 - absf(side), 1.2))
		var h := roundf(tall * (0.80 + 0.20 * wave) * (1.0 - 0.35 * absf(side)) * 2.0) / 2.0
		_ray(on, spot + Vector2(i * 0.5, low), h, Color(color, minf((0.30 + 0.70 * pow(1.0 - absf(side), 1.5)) * (0.8 + 0.2 * wave) * strong, 1.0)))
	for i in 9:           # sparks that climb in it
		var way := fposmod(clock * (0.16 + 0.02 * (i % 3)) + i * 0.618034, 1.0)
		var x := sin(i * 2.4 + clock * 0.8) * lerpf(half + 4.0, half, way)
		_dot(on, spot + Vector2(x, -way * tall * 0.85), Color(1, 0.95, 0.72, sin(way * PI) * minf(strong * 1.2, 1.0)), Vector2.ONE * (1.0 if i % 3 == 0 else 0.5))


# --- the Bifrost

## The light of the rainbow comes down from the sky, and takes her up with it. The knot in the stones goes on glowing for a while.
static func _leave_by_bifrost(on: WorldLayer, world: int, at: Vector2, t: float) -> void:
	var spot := at * T + MIDDLE
	var foot := _foot(t)
	var stays := 1.0 - smoothstep(0.25, 0.7, t)
	var down := smoothstep(0.12, 0.34, t)
	var wide := lerpf(5.5, 9.0, smoothstep(0.25, 0.5, t)) * (1.0 - smoothstep(0.85, 1.3, t))
	var hit := clampf((t - 0.32) / 0.75, 0.0, 1.0)
	_soft(on, spot, Vector2(48, 25), Color(1, 0.97, 1, 0.55 * down * (1.0 - smoothstep(0.4, 1.4, t))))
	var filled := 1.0 - smoothstep(0.0, 1.0, (t - 1.05) / 0.5)
	_shade(on, world, spot, filled)
	_drawn_in(on, spot, 1.0 - smoothstep(0.2, 0.7, t))
	_source(on, spot, 1.0 + 1.5 * down, filled)
	if filled < 1.0:          # and when the pool has run back, its mark is left in the stones
		_mark(on, spot, (1.0 - filled) * (1.0 + 0.6 * down - 1.35 * smoothstep(1.5, 2.8, t)))
	_ground(on, world, at, 1.0, 1.0 - smoothstep(1.2, 2.6, t))
	for i in 3:               # where it touches the ground, rings run out
		var way := clampf(hit * 1.25 - i * 0.12, 0.0, 1.0)
		if way > 0.0 and way < 1.0:
			_ellipse(on, spot, RING * (1.0 + 1.9 * (1.0 - pow(1.0 - way, 2.0))), Color.WHITE, pow(1.0 - way, 1.3) * (0.95 - i * 0.2), 0, 0.0, 0.0, 2, true)
	_northern_lights(on, spot, 1.0, stays, false)
	_flare(on, spot, 20.0 + 14.0 * down, filled)
	_sky(on, spot, wide, down, 0.92)
	if t < 1.5:
		_her(on, world, at, foot, t, true)
	_sky(on, spot, wide, down, 0.30)
	_lights(on, world, at, foot, t, true)
	_northern_lights(on, spot, 1.0, stays, true)


## Ribbons of coloured light that stand on the ring and wave slowly, like northern lights.
static func _northern_lights(on: WorldLayer, spot: Vector2, awake: float, there: float, front: bool) -> void:
	if there <= 0.0:
		return
	var more := 1.0 + 0.3 * beat()
	if not front:
		_soft(on, spot, Vector2(42, 21), Color(_hue(clock * 0.06).lerp(Color.WHITE, 0.2), (0.60 + 0.15 * awake) * there))
	if front:
		_tongues(on, spot, 0.5, 2.0 + awake, there, true)
	else:
		_curtain(on, spot, Vector2(8.0, 3.4), 9.0 + 3.0 * awake, 21.0 + 9.0 * awake, there * more, false, 0.0, Color(0, 0, 0, 0))
		_curtain(on, spot - Vector2(0, 1), Vector2(5.0, 2.0), 12.0 + 4.0 * awake, 28.0 + 9.0 * awake, 0.7 * there * more, false, 3.0, Color(0, 0, 0, 0))
		_tongues(on, spot, 2.5, 6.5 + 2.0 * awake, there, false)
	for i in 8:
		if (i % 2 == 0) == front:
			var way := fposmod(clock * (0.13 + 0.02 * (i % 3)) + i * 0.618034, 1.0)
			_dot(on, spot + Vector2(sin(i * 2.4 + clock * 0.6) * 8.0, -way * 26.0), Color(_hue(i / 8.0).lerp(Color.WHITE, 0.5), sin(way * PI) * there), Vector2.ONE * (1.0 if i % 3 == 0 else 0.5))


## The rainbow that stands between the sky and the stones. down: how far it has come, 0 to 1.
static func _sky(on: WorldLayer, spot: Vector2, half: float, down: float, strong: float) -> void:
	const TALL := 84.0
	if down <= 0.0 or half < 0.25:
		return
	var many := roundi(half * 2.0)
	for i in range(-many, many + 1):
		var side := float(i) / (many + 0.5)
		var low := roundf(sqrt(1.0 - side * side) * RING.y * half / RING.x * 2.0) / 2.0
		var color := _hue((side * 0.5 + 0.5) * 0.93).lerp(Color.WHITE, pow(1.0 - absf(side), 2.0) * 0.85)
		var shine := 0.86 + 0.14 * sin(i * 1.9 + clock * 5.0)
		var h := roundf(TALL * down * 2.0) / 2.0
		on.draw_texture_rect_region(_light(), Rect2(spot + Vector2(i * 0.5 - 0.25, low - TALL), Vector2(0.5, h)), Rect2(0, 0, 1, 44.0 * down), Color(color, strong * shine))
	for i in 12:              # streaks that rush up in it
		var way := fposmod(clock * (1.5 + 0.3 * (i % 4)) + i * 0.618034, 1.0)
		var x := (fposmod(i * 0.7548777, 1.0) - 0.5) * half * 1.9
		if 1.0 - way < down:
			_ray(on, spot + Vector2(roundf(x * 2.0) / 2.0, -way * TALL * 0.8), 5.0 + i % 4, Color(1, 1, 1, 0.8 * sin(way * PI) * strong))


## The knot in the stones: two squares woven into each other, in the colours of the rainbow.
static func _mark(on: WorldLayer, spot: Vector2, strong: float) -> void:
	if _knot.is_empty():
		for turn in 2:
			for i in 4:
				var a := Vector2.from_angle((i + turn * 0.5) * TAU / 4)
				var b := Vector2.from_angle((i + 1 + turn * 0.5) * TAU / 4)
				for k in 24:
					var place := a.lerp(b, k / 24.0)
					var dot := Vector2i((place * RING * 1.72).round())
					if (turn == 0) == (k > 5 and k < 9) or not _knot.has(dot):
						_knot[dot] = place.angle() / TAU
	for dot: Vector2i in _knot:
		on.draw_rect(Rect2(spot + Vector2(dot) / 2.0 - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), Color(_hue(_knot[dot] + clock * 0.08).lerp(Color.WHITE, 0.25 * strong), clampf(strong, 0.0, 1.0)))


# --- what they share

static func _stones(on: WorldLayer, world: int, at: Vector2) -> void:
	on.draw_texture_rect_region(Worlds.door_sheet(), Rect2(at * T + Vector2(8, 16) - Vector2(11, 27), Worlds.DOOR / 2), Rect2(Vector2(world * Worlds.DOOR.x, Worlds.DOOR.y), Worlds.DOOR))


static func _foot(t: float) -> Vector2:
	return Vector2(8, lerpf(WorldLayer.FEET, 9.5, smoothstep(0.0, 0.25, t)) - 1.5 * smoothstep(0.2, 0.9, t))


## Every few seconds a soft ripple goes out over the ground, to be seen from far away.
static func _call(on: WorldLayer, world: int, at: Vector2) -> void:
	for i in 2:
		var way := (fposmod(clock, CALLS) - i * 0.28) / 1.7
		if way > 0.0 and way < 1.0:
			var far := 1.0 + 1.5 * (1.0 - pow(1.0 - way, 2.0))
			_ellipse(on, at * T + MIDDLE, RING * far, GOLD[world], pow(1.0 - way, 1.4) * (0.75 - i * 0.3), 0, 0.0, 0.0, 2, _kind() != "beam")


## The groove in the stones, and for the beam the marks that light up one after the other.
## awake: 0 resting, 1 she is near. there: 1 to 0 when it goes out.
static func _ground(on: WorldLayer, world: int, at: Vector2, awake: float, there: float) -> void:
	if there <= 0.0:
		return
	var spot := at * T + MIDDLE
	var color := GOLD[world]
	var strong := (0.80 + 0.20 * awake + 0.2 * beat()) * there
	if _kind() != "bifrost":
		_soft(on, spot, Vector2(24, 11), Color(color, (0.26 + 0.14 * beat() + 0.16 * awake) * there))
	_ellipse(on, spot, RING * lerpf(0.55, 1.0, minf(there * 3.0, 1.0)), color, strong, 0, 0.3, clock * 0.8, 2, _kind() != "beam")
	if _kind() == "beam":
		for i in 8:
			var lit := clampf(awake * 5.0 - (i % 4) * 0.9, 0.0, 1.0) * there
			_dot(on, spot + Vector2(cos((i + 0.5) * TAU / 8), sin((i + 0.5) * TAU / 8)) * RING * 0.58, Color(color, 0.25 * there + 0.65 * lit), Vector2(1.0, 0.5))


## Light that stands on one half of a ring and waves slowly. A colour without alpha stands for the rainbow.
static func _curtain(on: WorldLayer, spot: Vector2, radius: Vector2, low: float, high: float, strong: float, front: bool, other: float, color: Color) -> void:
	var many := int(radius.x * 2.0)
	for i in range(-many, many + 1):
		var side := float(i) / (many + 0.5)
		var y := roundf(sqrt(1.0 - side * side) * radius.y * (1.0 if front else -1.0) * 2.0) / 2.0
		var x := i * 0.5 + (40.0 if front else 0.0) + other * 9.0
		var wave := 0.5 + 0.25 * sin(x * 0.9 + clock * 1.3) + 0.25 * sin(x * 0.43 - clock * 0.9 + other)
		var h := roundf(lerpf(low, high, wave * wave) * 2.0) / 2.0
		var now := color if color.a > 0.0 else _hue(side * 0.42 + clock * 0.05 + other * 0.1 + (0.5 if front else 0.0))
		_ray(on, spot + Vector2(i * 0.5, y), h, Color(now, minf(strong * (0.35 + 0.65 * wave), 1.0)))


static func _light() -> ImageTexture:
	if _fade == null:
		var image := Image.create_empty(1, 44, false, Image.FORMAT_RGBA8)
		for y in 44:
			image.set_pixel(0, y, Color(1, 1, 1, pow((y + 0.5) / 44.0, 1.3)))
		_fade = ImageTexture.create_from_image(image)
	return _fade


## One line of light, one dot wide, that gets weaker towards the top.
static func _ray(on: WorldLayer, foot: Vector2, tall: float, color: Color) -> void:
	on.draw_texture_rect(_light(), Rect2(foot - Vector2(0.25, tall), Vector2(0.5, tall)), false, color)


static func _soft(on: WorldLayer, middle: Vector2, box: Vector2, color: Color) -> void:
	on.draw_texture_rect(Worlds.LAMP, Rect2(middle - box / 2, box), false, color)


## Alena. From her feet up she comes apart into squares of light, each a little earlier or later than the ones beside it.
## sky: in the colours of the rainbow, and fast up into the sky.
static func _her(on: WorldLayer, world: int, at: Vector2, foot: Vector2, t: float, sky: bool) -> void:
	const BLOCK := 2          # dots
	const LOOSE := 0.30       # seconds from the first to the last square of one row
	const LONG := 0.42        # how long a square takes to go out
	var from := Worlds.her_region(on.face if t < 0.13 else "d", 4 if t > 0.36 else 0)
	var corner := at * T + foot - Vector2(11, 22)
	var turned := on.flip and on.face == "r" and t < 0.13
	on.draw_set_transform(corner + Vector2(22 if turned else 0, 0), 0, Vector2(-1 if turned else 1, 1))
	var light := smoothstep(0.1, 0.5, t) * 0.15
	var tint := WorldLayer.ON_HER[world] * Color(1 + light, 1 + light, 1 + light * 1.3)
	var bright := GOLD[world].lerp(Color.WHITE, 0.5) * 3.2
	var rows := int(Worlds.HER.y) / BLOCK
	var columns := int(Worlds.HER.x) / BLOCK
	var whole := 0            # the rows from the top that nothing happens to yet
	while whole < rows and t < _starts(whole, rows) - LONG * 0.8:
		whole += 1
	on.draw_texture_rect_region(Worlds.ALENA, Rect2(0, 0, 22, whole * BLOCK / 2.0), Rect2(from.position, Vector2(from.size.x, whole * BLOCK)), tint)
	for x in columns:
		if sky:
			bright = _hue(float(x) / columns * 0.93).lerp(Color.WHITE, 0.35) * 2.6
		for y in range(whole, rows):
			var n := hash(Vector2i(x, y))
			var life := (t - _starts(y, rows) - LOOSE * (n % 100) / 100.0) / LONG
			if life >= 1.0:
				continue
			var near := smoothstep(-0.8, 0.05, life)          # first it turns into light
			var color := tint.lerp(bright, near * near)
			var spot := Vector2(x, y) * BLOCK / 2.0
			if life > 0.0:    # it lets go, drifts up and gets smaller
				color.a = 1.0 - life * life
				spot += Vector2(sin(life * 3.0 + n % 7) * life * 1.5, -life * (3.0 + (n >> 8) % 7) - (life * life * 42.0 if sky else 0.0))
				spot = (spot * 2.0).round() / 2.0
			else:
				color.a = 1.0
			var dots := BLOCK if life < 0.45 else 1
			on.draw_texture_rect_region(Worlds.ALENA, Rect2(spot, Vector2.ONE * dots / 2.0), Rect2(from.position + Vector2(x, y) * BLOCK, Vector2.ONE * dots), color)
	on.draw_set_transform(Vector2.ZERO)


## When a row of her begins to come apart. The lowest is first.
static func _starts(row: int, rows: int) -> float:
	return PASSING.x - 0.05 + PASSING.y * 0.85 * (1.0 - float(row + 1) / rows)


## The small lights she turns into. Each starts at its height on her, rises and goes out.
static func _lights(on: WorldLayer, world: int, at: Vector2, foot: Vector2, t: float, sky: bool) -> void:
	for i in 22:
		var a := fposmod(i * 0.618034, 1.0)
		var b := fposmod(i * 0.7548777 + 0.3, 1.0)
		var when := (i + 0.5) / 22.0
		var life := (t - PASSING.x - PASSING.y * when) / (0.5 + 0.45 * b)
		if life <= 0.0 or life >= 1.0:
			continue
		var high := smoothstep(0.0, 1.0, when) * 22.0
		var spot := at * T + foot + Vector2((a - 0.5) * (9.0 + 5.0 * sin(when * PI)) + sin(life * 4.0 + i) * 1.2, -high - (1.0 - pow(1.0 - life, 2.0)) * (6.0 + 9.0 * b) - (life * life * 40.0 if sky else 0.0))
		var strong := smoothstep(0.0, 0.12, life) * (1.0 - smoothstep(0.45, 1.0, life))
		var color := _hue(a) if sky else GOLD[world]
		_dot(on, spot, Color(color.lerp(Color.WHITE, 0.55 if i % 3 else 0.0), strong), Vector2.ONE * (1.0 if b > 0.55 and life < 0.6 else 0.5))


## half: -1 the far half, 1 the near half, 0 all of it. swing: how much of it gets darker and brighter as the light goes around.
static func _ellipse(on: WorldLayer, middle: Vector2, radius: Vector2, color: Color, strong: float, half := 0, swing := 0.0, turn := 0.0, arms := 2, rainbow := false) -> void:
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
		var now := _hue(ring[dot] / TAU + clock * 0.08) if rainbow else color
		on.draw_rect(Rect2(middle + Vector2(dot) / 2.0 - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), Color(now, minf(strong * shine, 1.0)))


static func _dot(on: WorldLayer, spot: Vector2, color: Color, size: Vector2) -> void:
	on.draw_rect(Rect2((spot * 2.0).round() / 2.0 - Vector2(0.25, 0.25), size), color)
