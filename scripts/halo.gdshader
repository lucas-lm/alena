shader_type canvas_item;
// PROTOTYPE: the light that falls out of the rift onto the old world, in bands like the rest of the art.

uniform vec2 center;
uniform vec2 opening;
uniform vec4 color : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform float strong = 1.0;
varying vec2 spot;

void vertex() {
	spot = VERTEX;
}

bool inside(vec2 p, vec2 size) {
	float u = p.x / size.x;
	return abs(u) < 1.0 && abs(p.y) < size.y * (1.0 - u * u);
}

void fragment() {
	vec2 q = floor(spot * 2.0);
	vec2 p = q / 2.0 + 0.25 - center;
	float a = 0.0;
	float off = mod(q.x + q.y, 2.0) * 1.5;      // the bands end in a pattern of dots
	for (int i = 1; i <= 6; i++) {
		float wide = float(i * i) * 1.1 + 3.0 + off;
		if (inside(p, opening + vec2(wide * 1.5, wide))) {
			a = 1.0 - float(i - 1) / 6.0;
			break;
		}
	}
	COLOR = vec4(color.rgb, a * a * 0.8 * strong);
}
