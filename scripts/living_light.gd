class_name LivingLight
extends ColorRect
## What moves in the light of a world. The hour stays the same, only clouds, northern lights, haze and glow drift.

const NONE := Color(0, 0, 0, 0)
const KINDS: Array[Dictionary] = [
	{ shade = Color(0.16, 0.30, 0.62, 0.13), bright = Color(1, 0.95, 0.8, 0.10), second = NONE, wind = Vector2(13, 3), stretch = Vector2(1.5, 0.9), breath = 0.0, edge = 0.05 },
	{ shade = Color(0.10, 0.22, 0.52, 0.08), bright = Color(0.25, 0.95, 0.72, 0.13), second = Color(0.62, 0.42, 1, 0.09), wind = Vector2(5, 1), stretch = Vector2(0.7, 2.6), breath = 0.7, edge = 0.22 },
	{ shade = Color(0.05, 0.13, 0.24, 0.27), bright = Color(1, 0.86, 0.5, 0.10), second = NONE, wind = Vector2(11, 5), stretch = Vector2(1.2, 0.9), breath = 0.0, edge = 0.20 },
	{ shade = Color(0.07, 0.03, 0.2, 0.20), bright = Color(0.62, 0.5, 0.95, 0.12), second = Color(0.3, 0.8, 0.6, 0.07), wind = Vector2(7, 1), stretch = Vector2(1.9, 0.6), breath = 0.4, edge = 0.38 },
	{ shade = Color(0.06, 0.01, 0.06, 0.20), bright = Color(1, 0.42, 0.14, 0.13), second = NONE, wind = Vector2(2, -7), stretch = Vector2(0.9, 1.2), breath = 1.0, edge = 0.42 },
]

var _edge := 0.0
var _next := 0
var _time := 0.0
var _world := -1
var _shown := 0.0           ## like in Air: the light of the old world fades out, then that of the new one fades in


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = preload("res://scripts/living_light.gdshader")
	(material as ShaderMaterial).set_shader_parameter("noise", Scenery.NOISE)


func enter(world: int) -> void:
	_next = world


func follow(corner: Vector2, zoom: float) -> void:
	var mat: ShaderMaterial = material
	mat.set_shader_parameter("corner", (corner * 2.0).round())
	mat.set_shader_parameter("room", size / zoom * 2.0)


## A strong light in the ground, in units of the map, keeps the shadows of the clouds away. strong: 0 to 1.
func part(middle: Vector2, strong: float) -> void:
	(material as ShaderMaterial).set_shader_parameter("source", Vector3(middle.x * 2.0, middle.y * 2.0, strong))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_shown = 0.0
		_world = -1
		return
	_time += delta
	if _world != _next:
		_shown -= delta / 0.15
		if _shown <= 0.0:
			_world = _next
			_shown = 0.0
	else:
		_shown = minf(_shown + delta / 0.5, 1.0)
	_edge = lerpf(_edge, KINDS[_next].edge, 1.0 - exp(-delta * 7.0))
	if _world < 0:
		return
	var mat: ShaderMaterial = material
	mat.set_shader_parameter("time", _time)
	mat.set_shader_parameter("edge", _edge)
	var kind := KINDS[_world]
	for key: String in ["wind", "stretch", "breath"]:
		mat.set_shader_parameter(key, kind[key])
	for key: String in ["shade", "bright", "second"]:
		mat.set_shader_parameter(key, Color(kind[key], kind[key].a * _shown))
