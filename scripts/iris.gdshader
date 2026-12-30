shader_type canvas_item;
// PROTOTYPE: the world closes around the door, in the shape of a rift. What is outside becomes night.
#include "res://scripts/rift.gdshaderinc"

uniform float grain = 3.0;
varying vec2 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec2 q = floor(spot / grain * 2.0);
	vec2 p = (q + 0.5) / 2.0 - center;
	float d = dither(q);
	float a = inside(p, -3.0 + d * 10.0) ? 0.0 : inside(p, 8.0 + d * 14.0) ? 0.45 : inside(p, 26.0 + d * 14.0) ? 0.7 : 0.86;
	COLOR = vec4(0.10, 0.07, 0.15, a);
}
