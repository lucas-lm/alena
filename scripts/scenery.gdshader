shader_type canvas_item;
// Paints a map from its cells. Used only while a Scenery paints itself, so it may take its time.
// The first pass draws ground and walls; the second draws the things that stand on them. Both get the same light.

const float T = 32.0;          // dots per tile
const float UP = 10.0;         // how high the walls are, in dots
const float FAR = 8.0;         // Scenery.FAR
const float SHARP = 2.0;       // how square the paths are: 1 is very round
const float SPAN = T / SHARP;  // the dots over which open() goes from 1 to 0

uniform bool ground = true;                                        // the first pass
uniform sampler2D cells : filter_nearest, repeat_disable;          // red: open or wall; green: how far from the paths; blue: water or a cliff; alpha: thirds, 1 for a cliff and 2 for a bridge
uniform sampler2D noise : filter_linear, repeat_enable;            // see tools/art.py
uniform sampler2D sheet : filter_nearest, repeat_disable;          // the picture of the world
uniform vec2 size;             // of the cells
uniform vec2 margin;           // cells around the map
uniform vec2 edge = vec2(2.0, 3.0);        // how wide the edge of the ground is: at least, and up to this much more
uniform vec4 rim : source_color = vec4(0.0);   // a line along the upper edge of the walls
uniform float rim_width = 0.0;

uniform vec3 sun = vec3(1.0);        // the colour of the light. It may be brighter than 1
uniform vec3 shade = vec3(0.6);      // of a shadow
uniform vec3 deep = vec3(0.6);       // of what is far from the paths
uniform vec4 beams = vec4(0.0);      // sunbeams: their colour, and how strong they are
uniform float aurora = 0.0;
uniform vec4 abyss : source_color = vec4(0.1, 0.1, 0.2, 1.0);   // the bottom of a cliff
uniform vec4 mist : source_color = vec4(0.5, 0.6, 0.7, 1.0);    // and what drifts there
uniform vec4 glare = vec4(0.0);      // water that shines on its banks: the colour, and how strong it is
uniform float rise = 7.0;           // how high the ground is above the water, in dots
uniform vec4 foam : source_color = vec4(1.0, 1.0, 1.0, 0.3);    // where the water meets the bank
uniform float ember = 0.0;          // how strongly the foot of the bank glows
uniform float tint = 0.3;            // on dark ground a lamp adds light; on bright ground it only warms it, or it would burn out
const int LAMPS = 12;              // Scenery.LAMPS: the door and the landmarks
uniform int lamps = 0;
uniform vec4 lamp_spots[LAMPS];      // x, y, how far it reaches, how strong
uniform vec4 lamp_colors[LAMPS];

varying vec2 spot;

void vertex() {
	spot = VERTEX;
}

float bayer(vec2 p) {
	ivec2 i = ivec2(p) & ivec2(3);
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return float(m[i.y * 4 + i.x]) / 16.0 - 0.47;
}

vec2 cell(ivec2 c) {
	return texelFetch(cells, clamp(c, ivec2(0), ivec2(size) - 1), 0).rg;
}

// How open this spot is: 1 in the middle of a tile of the path, 0.5 at its edge, 0 in the middle of a wall. Corners come out round.
float open(vec2 p) {
	vec2 g = p / T + margin - 0.5;
	ivec2 i = ivec2(floor(g));
	vec2 f = clamp((g - floor(g) - 0.5) * SHARP + 0.5, 0.0, 1.0);
	float a = cell(i).r, b = cell(i + ivec2(1, 0)).r, c = cell(i + ivec2(0, 1)).r, d = cell(i + ivec2(1, 1)).r;
	float o = mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
	if (a == d && b == c && a != b) {   // two tiles that only touch with a corner: there is no way through
		o -= 0.43 * (1.0 - smoothstep(0.0, 0.45, length(f - 0.5)));
	}
	// uneven near the edge only, or spots in the middle of a wall would be taken for its rim
	return o + (texture(noise, p / 256.0).r - 0.5) * 0.36 * smoothstep(0.0, 0.06, o);
}

// How much of this spot is water or a cliff, like open(). x: all of it, y: without what lies under a bridge, z: only cliffs.
vec3 wet(vec2 p) {
	vec2 g = p / T + margin - 0.5;
	ivec2 i = ivec2(floor(g));
	vec2 f = clamp((g - floor(g) - 0.5) * SHARP + 0.5, 0.0, 1.0);
	vec3 s = vec3(0.0);
	for (int k = 0; k < 4; k++) {
		ivec2 at = ivec2(k & 1, k >> 1);
		vec4 c = texelFetch(cells, clamp(i + at, ivec2(0), ivec2(size) - 1), 0);
		vec2 part = mix(1.0 - f, f, vec2(at));
		int kind = int(c.a * 3.0 + 0.5);
		s += vec3(c.b, kind > 1 ? 0.0 : c.b, float(kind & 1)) * part.x * part.y;
	}
	return s + (texture(noise, p / 256.0 + 0.37).r - 0.5) * 0.36 * step(0.01, s) * step(s, vec3(0.99));
}

float distance_out(vec2 p) {      // from the paths, in dots
	vec2 g = p / T + margin - 0.5;
	ivec2 i = ivec2(floor(g));
	vec2 f = g - floor(g);
	return mix(mix(cell(i).g, cell(i + ivec2(1, 0)).g, f.x), mix(cell(i + ivec2(0, 1)).g, cell(i + ivec2(1, 1)).g, f.x), f.y) * FAR * T;
}

vec4 from_sheet(float n, vec2 p) {
	return texelFetch(sheet, ivec2(int(n) * 256, 0) + (ivec2(floor(p)) & ivec2(255)), 0);
}

// How many dots it is from here to the edge of the gap, this way, up to most.
float to_edge(vec2 p, vec2 way, float most) {
	for (float i = 3.0; i <= most; i += 3.0) {
		if (wet(p + way * i).x <= 0.5) {
			return wet(p + way * (i - 2.0)).x <= 0.5 ? i - 2.0 : (wet(p + way * (i - 1.0)).x <= 0.5 ? i - 1.0 : i);
		}
	}
	return most;
}

// Looking down a cliff: the rock goes down in three ledges, each darker, and at the bottom it is dark with a little mist.
// The rock behind is seen from the front, so it is higher there than on the sides.
vec3 down_the_cliff(vec2 p, float dots) {
	float drift = texture(noise, p / vec2(300.0, 170.0)).b * 0.55 + texture(noise, p / vec2(190.0, 80.0) + 0.3).b * 0.45;
	vec3 bottom = mix(abyss.rgb, mist.rgb, floor(clamp((drift - 0.56) * 4.0, 0.0, 1.0) * 5.0 + dots * 0.9 + 0.5) / 5.0 * 0.5);
	float behind = to_edge(p, vec2(0.0, -1.0), 84.0) / 2.2;
	float left = to_edge(p, vec2(-1.0, 0.0), 39.0);
	float right = to_edge(p, vec2(1.0, 0.0), 39.0);
	float down = min(behind, min(left, right));
	bool front = behind <= min(left, right);
	float along = floor((front ? p.x : p.y) / 4.0);
	float crack = fract(sin(along * 12.99 + (front ? 0.0 : 4.0)) * 4375.5);              // the rock is split in columns
	float jag = (texture(noise, p / 150.0).g - 0.5) * 7.0 + (crack - 0.5) * 4.0;
	float ends[4] = float[](0.0, 11.0 + jag, 22.0 - jag * 0.7, 34.0 + jag);
	for (int i = 0; i < 3; i++) {
		if (down < ends[i + 1]) {
			float dark = 1.0 - float(i) * 0.27;
			if (i > 0 && down < ends[i] + 2.5) {
				return mix(abyss.rgb, from_sheet(0.0, p).rgb, dark * 0.85);                  // what lies on the ledge
			}
			vec3 rock = from_sheet(3.0, p).rgb * (0.72 + 0.36 * crack) * (front ? 0.9 : (left < right ? 0.66 : 1.05));
			float low = floor((down - ends[i]) / (ends[i + 1] - ends[i]) * 4.0 + dots) / 4.0;
			return mix(abyss.rgb, rock, clamp(dark * (0.95 - 0.4 * low), 0.0, 1.0));
		}
	}
	return bottom;
}

const float EDGE = 0.25;          // the paths are 4 dots wider than their tiles on each side, so that there is air between her and the walls

void fragment() {
	vec2 p = floor(spot) + 0.5;
	float dots = bayer(floor(p));
	float here = open(p);
	bool path = here > EDGE && open(p + vec2(0.0, UP)) > EDGE;     // seen, and not behind the wall in front of it
	vec3 light = sun;
	float glow = tint;
	bool water = false;
	if (ground) {
		vec3 river = wet(p);
		water = path && river.x > 0.5;
		if (water && river.z * 2.0 > river.x) {
			COLOR = vec4(down_the_cliff(p, dots), 1.0);
		} else if (water) {
			if (wet(p - vec2(0.0, rise)).x <= 0.5) {              // the bank behind it, and its edge
				COLOR = from_sheet(3.0, p);
				float down = to_edge(p, vec2(0.0, -1.0), rise) / rise;
				COLOR.rgb *= 0.8;
				COLOR.rgb = mix(COLOR.rgb, foam.rgb, ember * floor(clamp((down - 0.45) * 6.0 + dots * 0.9, 0.0, 3.0)) / 3.0);
			} else {
				COLOR = texelFetch(sheet, ivec2(768, 320) + (ivec2(floor(p)) & ivec2(255)), 0);
				if (wet(p - vec2(0.0, rise + 2.0)).x <= 0.5 || river.x < 0.5 + 2.0 / SPAN) {
					COLOR.rgb = mix(COLOR.rgb, foam.rgb, foam.a);
				}
			}
		} else if (path) {
			float inside = min(here - EDGE, 0.5 - river.y) * SPAN;
			float n = texture(noise, p / 256.0).g;
			COLOR = from_sheet(inside < edge.x + n * edge.y ? 1.0 : 0.0, p);
			if (inside < edge.x + 2.5 + n * edge.y && inside >= edge.x + n * edge.y) {
				COLOR.rgb *= 0.86;
			}
		} else if (here > EDGE || open(p + vec2(0.0, UP)) <= EDGE) {
			COLOR = from_sheet(2.0, p);
			float back = (EDGE - open(p + vec2(0.0, UP))) * SPAN;
			if (back < rim_width && back >= 0.0) {
				COLOR.rgb = rim.rgb;
			}
			COLOR.rgb *= 0.93 + 0.14 * texture(noise, p / 512.0).b;
		} else {
			COLOR = from_sheet(3.0, p);
		}
	} else {
		COLOR = texture(sheet, UV);
		if (COLOR.a < 0.05) {
			discard;
		}
	}
	if (ground && path) {
		float near = water ? 0.0 : clamp(1.0 - (here - EDGE) * SPAN / 7.0 + dots * 0.3, 0.0, 1.0);
		light *= 1.0 - floor(near * 4.0) / 4.0 * 0.2;
		for (float i = 3.0; i <= 9.0; i += 3.0) {      // the shadow of the wall behind and to the left
			if (open(p - vec2(i * 0.75, i)) <= EDGE) {
				light = sun * shade;
				break;
			}
		}
	} else {
		float away = clamp((distance_out(p) - 14.0) / 115.0 + dots * 0.09, 0.0, 1.0);
		light *= mix(vec3(1.0), deep, floor(away * 9.0) / 9.0);
	}
	vec3 add = vec3(0.0);
	if (glare.a > 0.0) {
		if (water) {
			light = mix(light, vec3(1.05), glare.a);              // it does not get dark
		} else {
			float much = 0.0;
			for (int i = 0; i < 24; i++) {
				float turn = float(i % 8) * 0.7854;
				much += wet(p + vec2(cos(turn), sin(turn) * 0.8) * (12.0 + 14.0 * float(i / 8))).x / 24.0;
			}
			much = floor(clamp(much * 7.0 + dots * 0.9, 0.0, 7.0)) / 7.0;
			add += glare.rgb * much * glare.a * 0.55;
			light += glare.rgb * much * glare.a;
		}
	}
	for (int i = 0; i < lamps; i++) {
		vec4 l = lamp_spots[i];
		float q = pow(clamp(1.0 - length((p - l.xy) / vec2(1.0, 0.8)) / l.z, 0.0, 1.0), 1.35);
		q = floor(clamp(q * 7.0 + dots * 0.9, 0.0, 7.0)) / 7.0 * l.w;
		vec3 c = lamp_colors[i].rgb;
		add += c * q * glow;
		light = mix(light, glow < 0.2 ? max(light, vec3(0.92)) * (c * 0.62 + 0.44) : light + c * 0.5, min(q, 1.0) * 0.75);
	}
	if (beams.a > 0.0) {
		float u = p.x + p.y * 0.62;
		float b = clamp(sin(u / 27.0) + sin(u / 13.3 + 1.2) * 0.6 - 0.55, 0.0, 1.0);
		add += beams.rgb * floor(clamp(b * 5.0 + dots * 0.9, 0.0, 5.0)) / 5.0 * beams.a;
	}
	if (aurora > 0.0) {
		for (int i = 0; i < 2; i++) {
			float n = texture(noise, p / vec2(700.0, 1500.0) + vec2(float(i) * 0.37, 0.0)).b;
			float b = clamp(1.0 - abs(n - 0.5 - float(i) * 0.12) * 7.0, 0.0, 1.0);
			add += (i == 0 ? vec3(0.27, 0.94, 0.75) : vec3(0.67, 0.47, 1.0)) * floor(clamp(b * 6.0 + dots * 0.9, 0.0, 6.0)) / 6.0 * aurora;
		}
	}
	vec3 lit = clamp(COLOR.rgb * light, 0.0, 1.0);
	COLOR.rgb = lit + clamp(add, 0.0, 1.0) * (1.0 - lit);
}
