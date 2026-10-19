shader_type canvas_item;
// The churning front of the forest coming down (Level 2's chase): a wall of
// dust, splinters and rain-dark spray rolling along the path. Everything
// behind the front is swallowed in it; ahead of it the air is clear. Drawn
// over the playfield, snapped to the 320x180 grid and ordered-dithered.

uniform vec2 cam = vec2(0.0);      // view top-left, world pixels
uniform float front = -99999.0;    // the front's world x

const vec2 RES = vec2(320.0, 180.0);
// How far the screen reaches past the 320x180 design frame on each side
// (View.margin): px below is in design pixels, from -margin to RES + margin.
uniform vec2 margin = vec2(0.0);

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash2(i);
	float b = hash2(i + vec2(1.0, 0.0));
	float c = hash2(i + vec2(0.0, 1.0));
	float d = hash2(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }

void fragment() {
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE) - margin;
	vec2 w = px + floor(cam);
	// Billows boiling up and forward along the face.
	float boil = noise2(vec2(w.x * 0.06 - TIME * 1.4, w.y * 0.045 + TIME * 0.6)) * 0.65
		+ noise2(vec2(w.x * 0.15 - TIME * 2.6, w.y * 0.12)) * 0.35;
	float d = front - w.x + (boil - 0.5) * 22.0;
	if (d < 0.0) discard;
	// Spray at the very front, thickening fast into a choking wall.
	float dens = clamp(d / 34.0, 0.0, 1.0);
	float q = floor(dens * 4.0 + bayer4(px)) / 4.0;
	if (q <= 0.0) discard;
	vec3 deep = vec3(0.13, 0.11, 0.13);
	vec3 body = vec3(0.27, 0.23, 0.23);
	vec3 lit = vec3(0.66, 0.58, 0.52);
	vec3 col = mix(body, deep, smoothstep(30.0, 90.0, d));
	// The leading billows catch what light there is.
	float up = noise2(vec2(w.x * 0.06 - TIME * 1.4, (w.y - 2.0) * 0.045 + TIME * 0.6));
	if (d < 26.0 && boil > 0.5 && up < boil - 0.02) col = lit;
	if (d < 3.0) col = mix(col, lit, 0.6);
	// Embers and splinters tumbling inside.
	float spark = hash2(floor(vec2(w.x * 0.5 + TIME * 30.0, w.y * 0.5 - TIME * 12.0)));
	if (d > 6.0 && spark > 0.993) col = vec3(1.0, 0.62, 0.28);
	COLOR = vec4(col, min(q * 1.1, 0.97));
}
