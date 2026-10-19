shader_type canvas_item;
render_mode unshaded;
// The near rain of Level 2: chunky diagonal streaks slanting in on the wind,
// falling in front of everything, faster than the world scrolls (1.3x), so
// the storm feels right up against the lens. The far rain lives in the
// backdrop. Each streak is a two-down-one-across pixel staircase.

uniform vec2 cam = vec2(0.0);   // view top-left, world pixels
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform float lit : hint_range(0.0, 1.0) = 0.0;   // lightning catching the drops

const vec2 RES = vec2(320.0, 180.0);
// How far the screen reaches past the 320x180 design frame on each side
// (View.margin): px below is in design pixels, from -margin to RES + margin.
uniform vec2 margin = vec2(0.0);

float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }

void fragment() {
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE) - margin;
	vec2 p = px + floor(cam * 1.3);
	// Falling down and to the left: one pixel across for every two down.
	float lane = p.x + floor(p.y / 2.0);
	float h = hash(lane * 0.731);
	float a = 0.0;
	if (h > 1.0 - 0.07 * amount) {
		float len = 7.0 + floor(hash(lane * 1.93) * 5.0);
		float period = 70.0 + floor(hash(lane * 3.1) * 60.0);
		float v = mod(p.y - TIME * (330.0 + h * 60.0) + hash(lane * 5.7) * period, period);
		if (v < len) a = v >= len - 2.0 ? 0.75 : 0.45;
	}
	if (a <= 0.0) discard;
	vec3 col = mix(vec3(0.62, 0.68, 0.86), vec3(1.0, 0.9, 0.7), lit);
	COLOR = vec4(col, a * amount * (0.65 + 0.35 * lit));
}
