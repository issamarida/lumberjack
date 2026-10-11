shader_type canvas_item;
render_mode blend_add, unshaded;
// Sun shafts slanting down through the canopy, plus dust motes glinting
// inside them. Added on top of the whole scene. Brightness is quantised with
// ordered dithering, so the rays are made of hard pixels rather than haze.

uniform float cam_x = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 0.42;
uniform vec3 ray_color : source_color = vec3(1.0, 0.82, 0.48);

const vec2 RES = vec2(320.0, 180.0);
const vec2 SUN = vec2(-70.0, -110.0); // off-screen, up and to the left

float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }

void fragment() {
	vec2 px = floor(UV * RES);
	vec2 d = px - SUN;
	float a = atan(d.y, d.x) + floor(cam_x) * 0.00022;
	float t = TIME * 0.12;

	// A few beam frequencies beating against each other.
	float r = smoothstep(0.62, 1.0, 0.5 + 0.5 * sin(a * 43.0 + t * 1.3));
	r += 0.8 * smoothstep(0.7, 1.0, 0.5 + 0.5 * sin(a * 71.0 - t * 0.9 + 2.0));
	r += 0.9 * smoothstep(0.75, 1.0, 0.5 + 0.5 * sin(a * 19.0 + t * 0.6 + 4.0));
	// Leaves passing in front of the sun make the shafts breathe.
	r *= 0.65 + 0.35 * sin(TIME * 0.8 + a * 11.0);

	float dist = length(d);
	float fall = smoothstep(430.0, 140.0, dist) * (1.0 - UV.y * 0.35);
	float v = clamp(r * fall * 0.55, 0.0, 1.0);
	float q = floor(v * 4.0 + bayer4(px)) / 4.0;

	// Dust motes: one possible mote per cell, drifting down, only lit in a beam.
	vec2 mp = px + vec2(floor(cam_x * 0.6), -floor(TIME * 6.0));
	vec2 cell = floor(mp / 13.0);
	float h1 = hash(cell.x * 7.13 + cell.y * 3.71);
	float h2 = hash(cell.x * 1.97 + cell.y * 9.17);
	vec2 spot = cell * 13.0 + floor(vec2(h1, h2) * 13.0);
	float twinkle = step(0.0, sin(TIME * 2.5 + h2 * 40.0));
	if (h1 > 0.5 && length(floor(mp) - spot) < 0.5 && r * fall > 0.25) {
		q = max(q, 0.9 * twinkle);
	}

	COLOR = vec4(ray_color, q * strength);
}
