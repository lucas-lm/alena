shader_type canvas_item;
// The picture of the old screen, with a rift in it through which the new one is seen.
#include "res://scripts/rift.gdshaderinc"

uniform float grain = 3.0;     // our own units in one pixel of the map
uniform float dark = 0.0;
varying vec2 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec2 q = floor(spot / grain * 2.0);
	vec2 p = (q + 0.5) / 2.0 - center;
	vec4 here = rift_at(p, q);
	if (here.a < 0.0) {
		discard;
	}
	COLOR.rgb *= mix(vec3(1.0), vec3(0.55, 0.5, 0.62), dark);
	COLOR.a = 1.0;
	float off = mod(q.x + q.y, 2.0) * 1.5;
	for (int i = 1; i <= 6; i++) {
		if (inside(p, float(i * i) * 1.1 + 3.0 + off)) {
			float a = 1.0 - float(i - 1) / 6.0;
			COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.85, 0.62), a * a * (edge >= 4 ? 0.25 : 0.7));
			break;
		}
	}
	COLOR.rgb = mix(COLOR.rgb, here.rgb, here.a);
}
