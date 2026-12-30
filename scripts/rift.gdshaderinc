// What a rift looks like: the other world comes tile by tile. Each tile grows from its middle, a little sooner or later than the ones
// beside it, and has no line around it, only dots. For the rift in a stage, its glow, and the one between two screens.
// Everything here is in pixels of the map. rift.gd says how far it is open.

uniform vec2 center;
uniform float opening;

float chance(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// Is this spot in the opening, or not further than this from it?
bool inside(vec2 p, float more) {
	vec2 cell = floor(p / 16.0 + 0.5);
	vec2 off = abs(p - cell * 16.0);
	float far = opening - length(cell) * 16.0 - chance(dot(cell, vec2(3.1, 7.7))) * 22.0;
	float grown = clamp(far / 34.0, 0.0, 1.0);
	if (grown <= 0.0) {
		return more > 5.0 && far + more * 1.5 > 0.0;
	}
	return max(off.x, off.y) < grown * 8.01 + (grown < 1.0 ? min(more, 3.0) : 0.0);
}

float dither(vec2 q) {
	q = mod(q, 4.0);
	vec2 a = mod(q, 2.0);
	vec2 b = floor(q / 2.0);
	return (4.0 * mod(a.x * 2.0 + a.y * 3.0, 4.0) + mod(b.x * 2.0 + b.y * 3.0, 4.0) + 0.5) / 16.0;
}

// Does the new world show here? q: the same spot in dots.
bool is_open(vec2 p, vec2 q) {
	return inside(p, dither(q) * 16.0);
}
