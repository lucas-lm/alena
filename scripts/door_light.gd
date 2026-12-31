class_name DoorLight
extends Node2D
## The light of the door. It breathes smoothly, small motes rise from it, and it grows when she comes home.

const T := WorldLayer.T

var at := Vector2(-1, -1)      ## the tile of the door, or -1 when it is not in this world
var won := -1.0                ## seconds since she reached it, or -1
var world := 0                 ## the world it is in
var _time := 0.0
var _there := 0.0


func _init() -> void:
	var bright := CanvasItemMaterial.new()
	bright.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = bright


## door: the tile, or -1.
func place(door: Vector2) -> void:
	if door != at:
		at = door
		_there = 0.0
		queue_redraw()      # or the light would stay where there is no door any more


func _process(delta: float) -> void:
	if not is_visible_in_tree() or at.x < 0:
		return
	_time += delta * (1.4 if won >= 0.0 and won < Worlds.EXITS[Worlds.exit].time else 1.0)
	_there = minf(_there + delta / 0.3, 1.0)
	queue_redraw()


func _draw() -> void:
	if at.x < 0:
		return
	if Worlds.exit > 0:
		_draw_warp()
		return
	var foot := (at + Vector2(0.5, 0.9)) * T
	var home := clampf(won / Worlds.EXITS[Worlds.exit].time, 0.0, 1.0)
	var swell := sin(home * PI) * 0.9 + home * 0.1
	var breath := 0.5 + 0.5 * sin(_time * 1.7)
	var warm := Color(1, 0.76, 0.36)
	_glow(foot - Vector2(0, 5), Vector2(58, 50) * (1.0 + breath * 0.08 + swell * 0.8), Color(warm, (0.13 + 0.07 * breath + swell * 0.20) * _there))
	_glow(foot - Vector2(0, 9), Vector2(20, 30) * (1.0 + swell * 0.5), Color(1, 0.9, 0.62, (0.12 + 0.10 * breath + swell * 0.30) * _there))
	var many := 7 + int(swell * 14.0)
	for i in many:
		var a := fposmod(i * 0.618034, 1.0)
		var b := fposmod(i * 0.7548777 + 0.3, 1.0)
		var life := fposmod(_time * (0.22 + b * 0.16) + fposmod(i * 0.4142 + b * 3.7, 1.0), 1.0)
		var spot := foot + Vector2((a - 0.5) * 13.0 + sin(_time * 1.3 + i * 2.0) * 1.6, -2.0 - life * (24.0 + b * 10.0 + swell * 10.0))
		spot = (spot * 2.0).round() / 2.0
		var strong := sin(life * PI) * _there
		draw_rect(Rect2(spot, Vector2.ONE * (1.0 if b > 0.5 else 0.5)), Color(1, 0.88, 0.55, strong * 0.9))
		_glow(spot + Vector2(0.5, 0.5), Vector2(7, 7), Color(warm, strong * 0.22))


## The warp light only has a breath of light around it, and a few slow motes. It goes out behind her.
func _draw_warp() -> void:
	var middle := at * T + WarpLight.MIDDLE
	var there := _there * (1.0 - smoothstep(WarpLight.SHUTS.x, WarpLight.SHUTS.x + WarpLight.SHUTS.y, won))
	var color: Color = Worlds.EXITS[Worlds.exit].colors[world]
	var breath := 0.5 + 0.5 * sin(_time * 1.5)
	var swell := smoothstep(0.1, 0.5, won) * 0.10
	_glow(middle, Vector2(34, 24), Color(color, (0.09 + 0.04 * breath + swell) * there))
	for i in 4:
		var way := _time * 0.13 + i * 0.25
		var life := fposmod(way, 1.0)
		var n := floorf(way) * 4 + i
		var spot := middle + Vector2((fposmod(n * 0.618034, 1.0) - 0.5) * 11.0 + sin(_time * 0.9 + i * 2.0) * 1.2, 1.0 - life * 15.0)
		spot = (spot * 2.0).round() / 2.0
		draw_rect(Rect2(spot, Vector2(0.5, 0.5)), Color(color.lerp(Color.WHITE, 0.4), pow(sin(life * PI), 1.5) * 0.8 * there))


func _glow(middle: Vector2, box: Vector2, color: Color) -> void:
	draw_texture_rect(Worlds.LAMP, Rect2(middle - box / 2, box), false, color)
