shader_type canvas_item;
render_mode blend_premul_alpha;
// Light and shadow that move slowly over the painted world. One picture of noise, read a few times, so it is cheap on a phone.
// What it adds goes into rgb, and how much it darkens into alpha.

uniform sampler2D noise : filter_linear, repeat_enable;
uniform vec2 corner;            // of the camera, in dots
uniform vec2 room;              // the screen, in dots
uniform float time;
uniform vec4 shade : source_color = vec4(0.0);     // cloud shadows: their colour, and how dark they are
uniform vec4 bright : source_color = vec4(0.0);    // light that drifts
uniform vec4 second : source_color = vec4(0.0);    // a second colour beside it
uniform vec2 wind = vec2(6.0, 2.5);                // dots in a second
uniform vec2 stretch = vec2(1.0);
uniform float breath = 0.0;                        // 0: it only drifts, 1: it also comes and goes
uniform float edge = 0.0;                          // how dark the corners of the screen are
uniform vec3 source = vec3(0.0);                   // a strong light in the ground: its place in dots, and how much it keeps the shadows away
varying vec2 spot;

void vertex() {
	spot = UV;
}

float bayer(vec2 p) {
	ivec2 i = ivec2(p) & ivec2(3);
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return float(m[i.y * 4 + i.x]) / 16.0 - 0.47;
}

float steps(float v, float many, float dots) {
	return clamp(floor(v * many + dots * 0.9 + 0.5) / many, 0.0, 1.0);
}

void fragment() {
	vec2 on = floor(spot * room);
	vec2 p = floor(on + corner);
	float dots = bayer(mod(p, 4.0));
	vec2 q = (p - floor(wind * time)) / 620.0 / stretch;
	float a = texture(noise, q).b;
	float b = texture(noise, q * 1.7 + vec2(0.31, time * 0.004)).b;
	float cloud = a * 0.65 + b * 0.35;
	float dark = steps(smoothstep(0.50, 0.62, cloud), 5.0, dots) * shade.a;
	float pulse = mix(1.0, 0.65 + 0.35 * sin(time * 0.9 + b * 9.0), breath);
	float lit = steps(smoothstep(0.50, 0.36, cloud) * pulse, 6.0, dots) * bright.a;
	float other = steps(clamp(1.0 - abs(b - 0.5) * 9.0, 0.0, 1.0) * pulse, 6.0, dots) * second.a;
	vec2 far = abs(spot - 0.5) * 2.0;
	float rim = steps(smoothstep(0.75, 1.45, length(far)), 8.0, dots) * edge;
	vec2 there = (p - source.xy + vec2(0.0, 12.0)) / vec2(44.0, 40.0);
	float free = 1.0 - steps(1.0 - smoothstep(0.45, 1.0, length(there)), 8.0, dots) * source.z;
	dark *= free;
	rim *= free;
	float cover = 1.0 - (1.0 - dark) * (1.0 - rim);
	COLOR = vec4(shade.rgb * dark * (1.0 - rim) + bright.rgb * lit + second.rgb * other, cover);
}
