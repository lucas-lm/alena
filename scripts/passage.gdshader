shader_type canvas_item;
// PROTOTYPE: the picture of the old screen, with a rift in it through which the new one is seen.

uniform vec2 center;           // in our own units, like opening
uniform vec2 opening;
uniform float dot_size = 1.5;
uniform float dark = 0.0;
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
	vec2 q = floor(spot / dot_size);
	vec2 p = (q + 0.5) * dot_size - center;
	if (inside(p, opening)) {
		discard;
	}
	COLOR.rgb *= mix(vec3(1.0), vec3(0.55, 0.5, 0.62), dark);
	COLOR.a = 1.0;
	if (inside(p, opening + vec2(4.0, 2.0) * dot_size)) {
		COLOR.rgb = glow.rgb;
	} else if (inside(p, opening + vec2(10.0, 6.0) * dot_size)) {
		COLOR.rgb = rim.rgb;
	} else {
		float off = mod(q.x + q.y, 2.0) * 1.5;
		for (int i = 1; i <= 6; i++) {
			float wide = (float(i * i) * 1.1 + 6.0 + off) * dot_size;
			if (inside(p, opening + vec2(wide * 1.5, wide))) {
				float a = 1.0 - float(i - 1) / 6.0;
				COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.85, 0.62), a * a * 0.7);
				break;
			}
		}
	}
}
