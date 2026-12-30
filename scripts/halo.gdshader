shader_type canvas_item;
// The light that falls out of the rift onto the old world, in bands like the rest of the art.
#include "res://scripts/rift.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform float strong = 1.0;
varying vec2 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec2 q = floor(spot * 2.0);
	vec2 p = q / 2.0 + 0.25 - center;
	float a = 0.0;
	float off = mod(q.x + q.y, 2.0) * 1.5;      // the bands end in a pattern of dots
	for (int i = 1; i <= 6; i++) {
		if (inside(p, float(i * i) * 1.1 + 3.0 + off)) {
			a = 1.0 - float(i - 1) / 6.0;
			break;
		}
	}
	COLOR = vec4(edge == 2 ? mix(tint, vec3(1.0), 0.4) : color.rgb, a * a * 0.8 * strong);
}
