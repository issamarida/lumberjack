shader_type canvas_item;
render_mode unshaded;
// Level 2's chase: when the falling forest is close behind but out of view,
// its dust creeps in at the left edge of the screen, dithered, with the odd
// ember tumbling in it. `amount` (0..1) is how close it is.

uniform float amount : hint_range(0.0, 1.0) = 0.0;

const vec2 RES = vec2(320.0, 180.0);
// How far the screen reaches past the 320x180 design frame on each side
// (View.margin): px below is in design pixels, from -margin to RES + margin.
uniform vec2 margin = vec2(0.0);

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }

void fragment() {
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE) - margin;
	float reach = 8.0 + 46.0 * amount;
	float wave = sin(px.y * 0.07 + TIME * 2.0) * 3.0 + sin(px.y * 0.19 - TIME * 3.1) * 2.0;
	float v = clamp(1.0 - (px.x - wave) / reach, 0.0, 1.0) * amount;
	float q = floor(v * 4.0 + bayer4(px)) / 4.0;
	if (q <= 0.0) discard;
	vec3 col = vec3(0.1, 0.085, 0.1);
	if (hash2(floor(vec2(px.x * 0.5 - TIME * 20.0, px.y * 0.5 + TIME * 9.0))) > 0.985) col = vec3(0.95, 0.55, 0.25);
	COLOR = vec4(col, min(q, 0.9));
}
