shader_type canvas_item;
// Shows the new world only inside an eye-shaped rift that opens around Alena.

uniform vec2 center;
uniform vec2 opening;          // half width and half height, in pixels of the map
uniform vec4 rim : source_color = vec4(0.78, 0.13, 0.24, 1.0);
uniform vec4 glow : source_color = vec4(1.0, 0.96, 0.88, 1.0);
varying vec2 spot;

void vertex() {
	spot = VERTEX;
}

bool inside(vec2 p, vec2 size) {
	float u = p.x / size.x;
	return abs(u) < 1.0 && abs(p.y) < size.y * (1.0 - u * u);
}

void fragment() {
	vec2 p = floor(spot * 2.0) / 2.0 + 0.25 - center;
	if (!inside(p, opening + vec2(5.0, 3.0))) {
		discard;
	}
	if (!inside(p, opening + vec2(2.0, 1.0))) {
		COLOR = rim;
	} else if (!inside(p, opening)) {
		COLOR = glow;
	}
}
