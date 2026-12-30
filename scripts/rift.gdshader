shader_type canvas_item;
// Shows the new world only inside a rift that opens around Alena.
#include "res://scripts/rift.gdshaderinc"

varying vec2 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec2 q = floor(spot * 2.0);
	if (!is_open(q / 2.0 + 0.25 - center, q)) {
		discard;
	}
}
