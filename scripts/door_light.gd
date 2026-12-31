class_name DoorLight
extends Node2D
## The light of the door. It breathes smoothly, small motes rise from it, and it grows when she comes home.

const T := WorldLayer.T

var at := Vector2(-1, -1)      ## the tile of the door, or -1 when it is not in this world
var won := -1.0                ## seconds since she reached it, or -1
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
	_time += delta * (1.4 if won >= 0.0 and won < Leaving.TIME else 1.0)
	_there = minf(_there + delta / 0.3, 1.0)
	queue_redraw()


func _draw() -> void:
	if at.x < 0:
		return
	var foot := (at + Vector2(0.5, 0.9)) * T
	var home := clampf(won / Leaving.TIME, 0.0, 1.0)
	var swell := sin(home * PI) * 0.9 + home * 0.1
	var breath := 0.5 + 0.5 * sin(_time * 1.7)
	var looks := Worlds.EXITS[Worlds.exit]
	var warm: Color = looks.warm
	var core: Color = looks.core
	_glow(foot - Vector2(0, 5), Vector2(58, 50) * (1.0 + breath * 0.08 + swell * 0.8), Color(warm, (0.13 + 0.07 * breath + swell * 0.20) * _there))
	_glow(foot - Vector2(0, 9), Vector2(20, 30) * (1.0 + swell * 0.5), Color(core, (0.12 + 0.10 * breath + swell * 0.30) * _there))
	if looks.get("candles", false):       # each flame flickers in its own time
		for i in 2:
			var flicker := 0.8 + 0.12 * sin(_time * 7.3 + i * 2.1) + 0.08 * sin(_time * 12.7 + i * 4.4)
			_glow(foot + Vector2(-9.75 if i == 0 else 9.75, -5.5), Vector2(15, 15) * flicker, Color(1, 0.72, 0.32, 0.42 * flicker * _there))
	var many := 7 + int(swell * 14.0)
	for i in many:
		var a := fposmod(i * 0.618034, 1.0)
		var b := fposmod(i * 0.7548777 + 0.3, 1.0)
		var life := fposmod(_time * (0.22 + b * 0.16) + fposmod(i * 0.4142 + b * 3.7, 1.0), 1.0)
		var spot := foot + Vector2((a - 0.5) * 13.0 + sin(_time * 1.3 + i * 2.0) * 1.6, -2.0 - life * (24.0 + b * 10.0 + swell * 10.0))
		spot = (spot * 2.0).round() / 2.0
		var strong := sin(life * PI) * _there
		draw_rect(Rect2(spot, Vector2.ONE * (1.0 if b > 0.5 else 0.5)), Color(core, strong * 0.9))
		_glow(spot + Vector2(0.5, 0.5), Vector2(7, 7), Color(warm, strong * 0.22))


func _glow(middle: Vector2, box: Vector2, color: Color) -> void:
	draw_texture_rect(Worlds.LAMP, Rect2(middle - box / 2, box), false, color)
