class_name Passage
extends TextureRect
## Goes from one screen to the next through a rift. It takes a picture of the old screen and opens a rift in it.
## The new screen is there at once below it, so nothing has to wait.

const GRAIN := 3.0             ## our own units in one pixel of the map, so the rift is as coarse as in a stage

var world := 2                 ## the one on the new screen

var _part := 1.0
var _wait := 0                 ## frames until it starts to open
var _shot := SubViewport.new()
var _old := TextureRect.new()
var _center := Callable()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	expand_mode = EXPAND_IGNORE_SIZE
	stretch_mode = STRETCH_SCALE
	set_anchors_preset(PRESET_FULL_RECT)
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = preload("res://scripts/passage.gdshader")
	hide()


func _ready() -> void:
	_shot.disable_3d = true
	_shot.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_shot)
	_old.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_old.texture = get_tree().root.get_texture()
	_shot.add_child(_old)
	texture = _shot.get_texture()


## center tells where she is on the new screen. It is asked for again in every frame, because a new screen may still find its place.
func open(center: Callable) -> void:
	if visible and _wait > 0:       # the picture is still the right one
		_center = center
		return
	_center = center
	_shot.size = get_tree().root.size
	_old.size = _shot.size
	_shot.render_target_update_mode = SubViewport.UPDATE_ONCE     # drawn before the window, so it still finds the old picture there
	_part = 0.0
	_wait = 2
	_show()
	show()


func stop() -> void:
	_part = 1.0
	_wait = 0
	hide()


func _process(delta: float) -> void:
	if not visible:
		return
	if _wait > 0:                   # the first frames of a new screen take longer
		_wait -= 1
	else:
		_part += minf(delta, 0.034) / minf(0.21 + Trial.time(), 0.7)
	if _part >= 1.0:
		hide()
	else:
		_show()


func _show() -> void:
	var mat: ShaderMaterial = material
	var at: Vector2 = _center.call()
	var p := smoothstep(0.0, 1.0, _part) * 0.5 + _part * 0.5
	mat.set_shader_parameter("grain", GRAIN)
	Rift.open([mat], p, at / GRAIN, at / GRAIN, size / GRAIN, true, world)
	if _wait > 0:
		mat.set_shader_parameter("opening", Vector2.ONE * -99.0)      # still closed
		mat.set_shader_parameter("shape", Rift.DROP)
	mat.set_shader_parameter("dark", smoothstep(0.0, 0.5, p))
