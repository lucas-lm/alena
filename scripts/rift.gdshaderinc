// What a rift looks like: its shape and its edge. For the rift in a stage, its glow, and the one between two screens.
// Everything here is in pixels of the map.

uniform int shape = 0;         // see Trial.SHAPES
uniform int edge = 0;          // see Trial.EDGES
uniform int kind = 2;          // the world inside, as in Worlds.ALL
uniform vec2 center;
uniform vec2 opening;          // half width and half height
uniform float turn = 0.0;
uniform float wave = 0.0;      // how far its edge sways
uniform float clock = 0.0;
uniform float way = 1.0;       // 1: from above, -1: from below
uniform vec3 tint = vec3(1.0);

float chance(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// How far each world's own shape reaches in this direction, 0.6 to 1.
float petal(float a) {
	if (kind == 0) {           // a cloud
		return 0.80 + 0.20 * abs(sin(a * 3.5));
	} else if (kind == 1) {    // a snowflake
		return 0.62 + 0.38 * pow(abs(fract(a / TAU * 6.0) - 0.5) * 2.0, 1.4);
	} else if (kind == 2) {    // a flower
		return 0.66 + 0.34 * sqrt(abs(cos(a * 2.5)));
	} else if (kind == 3) {    // a bubble of the swamp
		return 0.87 + 0.08 * sin(a * 3.0 + clock * 7.0) + 0.05 * sin(a * 5.0 - clock * 5.0);
	}
	float side = TAU / 5.0;    // a crystal
	return 0.809 / cos(mod(a + 0.31, side) - side / 2.0);
}

// Is this spot in the opening, or not further than this from it?
bool inside(vec2 p, float more) {
	p += vec2(sin(p.y * 0.16 + clock * 11.0), sin(p.x * 0.13 - clock * 9.0)) * wave;
	if (shape == 3) {          // a tide
		return p.y * way < opening.y + more + sin(p.x * 0.09 + clock * 8.0) * 3.0 + sin(p.x * 0.21 - clock * 6.0) * 1.5;
	}
	if (shape == 4) {          // tile by tile
		vec2 cell = floor(p / 16.0 + 0.5);
		vec2 off = abs(p - cell * 16.0);
		float far = opening.x - length(cell) * 16.0 - chance(dot(cell, vec2(3.1, 7.7))) * 22.0;
		float grown = clamp(far / 34.0, 0.0, 1.0);
		if (grown <= 0.0) {
			return more > 5.0 && far + more * 1.5 > 0.0;
		}
		return max(off.x, off.y) < grown * 8.01 + (grown < 1.0 ? min(more, 3.0) : 0.0);
	}
	p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	if (shape == 1) {          // a drop on water
		return length(p) < opening.x + more + sin(atan(p.y, p.x) * 6.0 + clock * 12.0) * min(opening.x * 0.05, 2.5);
	}
	if (shape == 2) {          // a tear
		float at = p.y / 6.0 + (p.x < 0.0 ? 40.0 : 0.0);
		float jag = mix(chance(floor(at)), chance(floor(at) + 1.0), fract(at)) * 9.0 * min(1.0, opening.x / 14.0);
		float v = p.y / (opening.y + more * 1.6);
		return abs(v) < 1.0 && abs(p.x) + jag < (opening.x + more) * (1.0 - v * v);
	}
	if (shape == 5) {
		return length(p) < (opening.x + more) * petal(atan(p.y, p.x));
	}
	float u = p.x / (opening.x + more * 1.6);        // an eye
	return abs(u) < 1.0 && abs(p.y) < (opening.y + more) * (1.0 - u * u);
}

float dither(vec2 q) {
	q = mod(q, 4.0);
	vec2 a = mod(q, 2.0);
	vec2 b = floor(q / 2.0);
	return (4.0 * mod(a.x * 2.0 + a.y * 3.0, 4.0) + mod(b.x * 2.0 + b.y * 3.0, 4.0) + 0.5) / 16.0;
}

// q: the same spot in dots. Alpha -1 means that the new world shows here, 0 the old one, and more is the edge between them.
vec4 rift_at(vec2 p, vec2 q) {
	const vec3 white = vec3(1.0, 0.96, 0.88);
	const vec3 red = vec3(0.78, 0.13, 0.24);
	if (inside(p, edge == 5 ? dither(q) * 16.0 : 0.0)) {
		return vec4(-1.0);
	}
	if (edge == 5) {           // no line, the worlds run into each other
		return vec4(0.0);
	}
	if (edge == 4) {           // paper
		float rough = chance(dot(floor(q / 2.0), vec2(1.7, 9.2))) * 1.6;
		if (inside(p, 4.0 + rough)) {
			return vec4(1.0, 0.965, 0.878, 1.0);
		}
		return inside(p, 6.5 + rough) ? vec4(0.16, 0.10, 0.16, 0.45) : vec4(0.0);
	}
	if (edge == 1) {           // gold
		return inside(p, 1.0) ? vec4(1.0, 1.0, 0.95, 1.0) : inside(p, 2.2) ? vec4(1.0, 0.89, 0.58, 1.0) : inside(p, 3.4) ? vec4(0.91, 0.55, 0.18, 1.0) : vec4(0.0);
	}
	if (inside(p, 1.2)) {
		return vec4(white, 1.0);
	}
	if (inside(p, 3.0)) {
		return vec4(edge == 2 ? tint : red, 1.0);
	}
	if (edge == 2 && inside(p, 4.5)) {
		return vec4(tint * 0.45, 1.0);
	}
	if (edge == 3) {           // rings run ahead of it
		for (int i = 1; i <= 3; i++) {
			float at = 1.0 + float(i) * 8.0;
			if (inside(p, at + 1.5)) {
				return inside(p, at) ? vec4(0.0) : vec4(white, 0.9 - float(i) * 0.22);
			}
		}
	}
	return vec4(0.0);
}
