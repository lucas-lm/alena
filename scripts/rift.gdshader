shader_type canvas_item;
// Shows the new world only inside a rift that opens around Alena.
#include "res://scripts/rift.gdshaderinc"

varying vec2 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec2 q = floor(spot * 2.0);
	vec4 here = rift_at(q / 2.0 + 0.25 - center, q);
	if (here.a == 0.0) {
		discard;
	}
	if (here.a > 0.0) {
		COLOR = here;
	}
}
