shader_type canvas_item;
render_mode unshaded;
// A gushing spout: white water roaring down in the same three shades as the
// great falls, its edges churning in and out as it drops, a deeper blue rim
// so it stands out in front of the falls, a frothing front while it is still
// falling and a ragged tail as it ends.

uniform vec2 origin = vec2(0.0);   // world position of this rect's top-left
uniform vec2 size = vec2(12.0, 40.0);
uniform float front = 0.0;         // 1 while the leading edge is still falling
uniform float tail = 0.0;          // 1 while the tail is falling away

const vec3 W_DARK = vec3(0.30, 0.54, 0.72);
const vec3 W_MID = vec3(0.60, 0.82, 0.92);
const vec3 W_LIGHT = vec3(0.86, 0.96, 1.00);
const vec3 RIM = vec3(0.13, 0.24, 0.36);
const vec3 RIM2 = vec3(0.30, 0.52, 0.70);

float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }

float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	vec2 lp = floor(UV * size);
	vec2 wp = origin + lp;
	// The edges churn: each side bulges in and out as the water drops.
	float scroll = wp.y - TIME * 160.0;
	float wl = floor(noise(scroll * 0.21) * 1.7);
	float wr = floor(noise(scroll * 0.23 + 17.0) * 1.7);
	float l = lp.x - wl;
	float r = size.x - 1.0 - lp.x - wr;
	float a = (l < 0.0 || r < 0.0) ? 0.0 : 1.0;
	// Streaks racing down, mostly white near the middle.
	float s = 170.0 * (0.85 + 0.3 * hash(wp.x * 1.37));
	float len = 7.0 + 12.0 * hash(wp.x * 2.71);
	float v = fract((wp.y - TIME * s) / len + hash(wp.x * 0.91));
	float mid = 1.0 - abs((lp.x + 0.5) / size.x * 2.0 - 1.0);
	vec3 c = v < 0.3 + 0.25 * mid ? W_LIGHT : (v < 0.75 ? W_MID : W_DARK);
	if (v < 0.08 && mid > 0.4) c = vec3(1.0);
	float edge = min(l, r);
	if (edge < 1.0) c = RIM;
	else if (edge < 2.0) c = RIM2;
	else if (edge < 3.0) c = fract(wp.y * 0.37 + hash(lp.x) + TIME * 3.0) < 0.7 ? vec3(1.0) : W_LIGHT;
	// Froth on the falling front, a ragged end on the tail.
	float ragged = floor(hash(lp.x + floor(TIME * 12.0)) * 4.0);
	if (front > 0.5 && lp.y > size.y - 6.0) {
		c = lp.y > size.y - 3.0 - ragged ? vec3(1.0) : W_LIGHT;
		if (lp.y > size.y - 1.0 - ragged * 0.5 && edge < 2.0) a = 0.0;
	}
	if (tail > 0.5 && lp.y < ragged) a = 0.0;
	COLOR = vec4(c, a);
}
