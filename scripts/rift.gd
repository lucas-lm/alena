class_name Rift
extends RefCounted
## How a rift opens. It is the same everywhere: for a shift, for a look, between two screens and on the title screen.
## rift.gdshaderinc draws it. All of this is in pixels of the map.

const LEAST: Array[float] = [0.80, 0.62, 0.66, 0.74, 0.80]     ## petal() in rift.gdshaderinc never gives less than this

enum { EYE, DROP, TEAR, TIDE, TILES, OWN }


## How large an opening has to be so that it covers a screen of this size, seen from this spot.
static func reach(center: Vector2, room: Vector2, shape := EYE, world := 2) -> float:
	var most := 0.0
	for corner: Vector2 in [Vector2.ZERO, Vector2(room.x, 0), Vector2(0, room.y), room]:
		var d := (corner - center).abs()
		match shape:
			TEAR: most = maxf(most, 10.0 + (d.x + sqrt(d.x * d.x + 4.0 * d.y * d.y)) / 2.0)
			TIDE: most = room.y + 5.0
			DROP: most = maxf(most, d.length() + 3.0)
			TILES: most = maxf(most, d.length() + 70.0)
			OWN: most = maxf(most, d.length() / LEAST[world])
			_: most = maxf(most, (d.y + sqrt(d.y * d.y + 4.0 * d.x * d.x)) / 2.0)
	return most + 6.0


## Half its width and half its height, p from 0 to 1: first small, and at 1 it just covers the screen.
static func opening(p: float, most: float, shape := EYE) -> Vector2:
	var wide := Vector2(6.0 + most * pow(p, 1.3), 1.0 + most * pow(p, 2.0))
	match shape:
		EYE: return wide
		TEAR: return Vector2(wide.y, wide.x)
		TIDE: return Vector2.ONE * (most * p - 5.0 * (1.0 - p))
	return Vector2.ONE * (2.0 + most * pow(p, 1.5))


## Opens the rift of these materials this far, p from 0 to 1.
## at: its middle, for the shader. seen: the same spot on the screen, which is room large. up: whether it is a world above.
## big: how much larger the layer of the first material is drawn at the moment.
static func open(materials: Array[ShaderMaterial], p: float, at: Vector2, seen: Vector2, room: Vector2, up: bool, world: int, big := 1.0) -> void:
	var shape: int = Trial.pick.shape
	var sway := 4.0 * (1.0 - p * 0.5) if Trial.pick.move == 4 else 0.0
	var to := opening(Trial.eased(p), reach(seen, room, shape, world) + sway, shape)
	for i in materials.size():
		var by := big if i == 0 else 1.0
		var from := at
		if shape == TIDE:
			from.y += (-seen.y if up else room.y - seen.y) / by
		dress(materials[i], shape, from, to / by, world)
		materials[i].set_shader_parameter("way", 1.0 if up else -1.0)
		materials[i].set_shader_parameter("wave", sway)
		materials[i].set_shader_parameter("turn", pow(1.0 - p, 1.5) * 1.8 if Trial.pick.move == 3 else 0.0)
		materials[i].set_shader_parameter("clock", p * Trial.time())


## A small one that stays open for a while, to look through.
static func lens(materials: Array[ShaderMaterial], p: float, at: Vector2, size: Vector2, world: int) -> void:
	var shape: int = Trial.pick.shape
	var to := size * p
	match shape:
		TIDE: shape = EYE                      # it has no middle
		TEAR: to = Vector2(size.y * 1.1, size.x) * p
		DROP: to = Vector2.ONE * size.y * p
		TILES: to = Vector2.ONE * (size.y + 34.0) * p
		OWN: to = Vector2.ONE * size.x * p
	for m in materials:
		dress(m, shape, at, to.max(Vector2.ONE), world)
		m.set_shader_parameter("wave", 0.0)
		m.set_shader_parameter("turn", 0.0)
		m.set_shader_parameter("clock", 0.0)


static func dress(m: ShaderMaterial, shape: int, at: Vector2, to: Vector2, world: int) -> void:
	const TINTS: Array[Color] = [Color("8fd0ff"), Color("7fe0ee"), Color("8fe06a"), Color("c58cf0"), Color("ff9a5c")]
	m.set_shader_parameter("shape", shape)
	m.set_shader_parameter("edge", Trial.pick.edge)
	m.set_shader_parameter("kind", world)
	m.set_shader_parameter("center", at)
	m.set_shader_parameter("opening", to)
	m.set_shader_parameter("tint", Vector3(TINTS[world].r, TINTS[world].g, TINTS[world].b))
