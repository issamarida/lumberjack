shader_type canvas_item;
render_mode unshaded;
// The First Frost Pass, behind everything, in one full-screen pass.
//
// Back to front: a deep blue night sky with stars (fewer as dawn comes), a
// thin moon, the northern lights rippling across it (green along their
// lower hems, violet above, hung in vertical rays that drift and shimmer:
// the same lights Barnaby watches from his porch), three ranks of moonlit
// peaks, distant snow falling, cold mist in the valleys, a rank of snowy
// pines that thins away above the treeline, and far to the north-east, the
// black knot of the Old Squall sitting over Stormcrag with lightning in it.
//
// `dawn` pales the sky at the very end of the night, `aurora` sets how
// strongly the lights burn, `squall` raises the storm on the horizon,
// `trees` how many pines still stand, `snow` how hard it falls. Everything
// snaps to the 320x180 grid and blends with ordered dithering.

uniform vec2 cam = vec2(0.0);           // camera top-left, world pixels
uniform float dawn : hint_range(0.0, 1.0) = 0.0;
uniform float aurora : hint_range(0.0, 1.0) = 0.6;
uniform float squall : hint_range(0.0, 1.0) = 0.0;
uniform float trees : hint_range(0.0, 1.0) = 1.0;
uniform float snow : hint_range(0.0, 1.0) = 0.4;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;              // the shared level clock (the lights ripple on it)

const vec2 RES = vec2(320.0, 180.0);
// How far the screen reaches past the 320x180 design frame on each side
// (View.margin): px below is in design pixels, from -margin to RES + margin.
uniform vec2 margin = vec2(0.0);

float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(i), hash(i + 1.0), f);
}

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

float dither(float v, float levels, vec2 px) {
	return clamp(floor(v * levels + bayer4(px)) / levels, 0.0, 1.0);
}

// A ridge line: the height (screen y) of a range of peaks at x.
float range_h(float x, float base, float tall, float seed) {
	float ridge = 1.0 - abs(noise(x * 0.012 + seed) * 2.0 - 1.0);
	float crags = noise(x * 0.05 + seed * 3.0);
	return floor(base - tall * ridge - tall * 0.25 * crags);
}

// One curtain of the aurora: brightness at (x, y). Its hem waves across the
// sky; rays hang up from it, flickering slowly along their length.
float curtain(vec2 p, float seed, float hem, float height) {
	float t = clock * 0.35;
	// The hem folds and drifts like a ribbon hung in the wind.
	float wave = hem + 18.0 * sin(p.x * 0.008 + seed + t * 0.5) + 6.0 * sin(p.x * 0.023 - t * 0.8 + seed * 2.0);
	float above = wave - p.y;              // how far up the curtain this is
	if (above < -3.0 || above > height) return 0.0;
	// Soft rays hanging up from it, wide and narrow ones drifting past each other.
	float rays = noise(p.x * 0.16 + seed * 7.0 + t * 0.9) * 0.55 + noise(p.x * 0.05 - t * 0.3 + seed) * 0.45;
	rays = 0.25 + 0.75 * smoothstep(0.3, 0.85, rays);
	float fall = 1.0 - above / height;     // brightest at the hem, fading up
	fall = fall * fall * (0.6 + 0.4 * fall);
	// A bright, continuous hem along the bottom edge.
	float hem_line = smoothstep(-3.0, 0.5, above) * (above < 4.0 ? 1.6 : 1.0);
	float pulse = 0.75 + 0.25 * sin(t * 1.7 + p.x * 0.015 + seed);
	return rays * fall * hem_line * pulse;
}

void fragment() {
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE) - margin;
	vec2 c = floor(cam);

	vec3 sky_top = mix(vec3(0.02, 0.03, 0.10), vec3(0.10, 0.16, 0.30), dawn);
	vec3 sky_mid = mix(vec3(0.05, 0.08, 0.20), vec3(0.24, 0.36, 0.52), dawn);
	vec3 sky_low = mix(vec3(0.12, 0.17, 0.36), vec3(0.62, 0.76, 0.84), dawn);
	vec3 snow_lit = vec3(0.70, 0.78, 0.96);
	vec3 snow_dim = vec3(0.36, 0.44, 0.70);
	vec3 rock_far = vec3(0.10, 0.13, 0.26);
	vec3 rock_mid = vec3(0.07, 0.09, 0.20);
	vec3 pine_c = vec3(0.04, 0.08, 0.12);
	vec3 green = vec3(0.30, 0.95, 0.60);
	vec3 violet = vec3(0.62, 0.42, 0.98);

	// --- sky -----------------------------------------------------------------
	float sy = clamp((px.y + c.y * 0.02 + 30.0) / 200.0, 0.0, 1.0);
	vec3 col = sy < 0.55 ? mix(sky_top, sky_mid, dither(sy / 0.55, 6.0, px)) : mix(sky_mid, sky_low, dither((sy - 0.55) / 0.45, 6.0, px));

	// --- stars, twinkling; they fade as dawn comes ----------------------------
	vec2 sp = px + floor(c * 0.01);
	float star = hash2(sp);
	if (star > 0.9935 - 0.004 * (1.0 - sy) && px.y < 150.0) {
		float tw = 0.6 + 0.4 * sin(TIME * (2.0 + star * 6.0) + star * 400.0);
		col = mix(col, vec3(0.9, 0.94, 1.0), tw * (1.0 - dawn) * (1.0 - sy * 0.6));
	}
	// A thin moon, high in the east.
	vec2 mp = px - vec2(258.0 - floor(c.x * 0.004), 30.0);
	float md = length(mp);
	if (md < 6.0 && length(mp - vec2(-2.0, -1.0)) > 5.0) col = mix(col, vec3(0.95, 0.97, 1.0), 1.0 - dawn * 0.5);

	// --- the northern lights ---------------------------------------------------
	vec2 ap = vec2(px.x + floor(c.x * 0.03), px.y + floor(c.y * 0.015));
	float a1 = curtain(ap, 1.3, 64.0, 70.0);
	float a2 = curtain(ap + vec2(170.0, 0.0), 4.1, 82.0, 54.0) * 0.8;
	float a3 = curtain(ap + vec2(-90.0, 0.0), 7.7, 46.0, 40.0) * 0.6;
	float a = clamp(a1 + a2 + a3, 0.0, 1.2) * aurora * (1.0 - dawn * 0.85);
	if (a > 0.0) {
		// Green at the hem, violet higher up (where the curtain is fainter).
		float up = clamp(1.0 - (a1 + a2 + a3) * 1.3, 0.0, 1.0);
		vec3 ac = mix(green, violet, smoothstep(0.25, 0.85, up + noise(ap.x * 0.05 + clock * 0.2) * 0.3));
		col = mix(col, col + ac * 0.9, dither(clamp(a, 0.0, 1.0), 5.0, px));
	}

	// --- the far ranges (0.04x): peaks rimed in moonlight -----------------------
	float fx = px.x + floor(c.x * 0.04);
	float fy = px.y + floor(c.y * 0.03);
	float h1 = range_h(fx, 118.0, 46.0, 2.0);
	if (fy > h1) {
		// Moonlight on the west faces near the tops; snow, then rock below.
		bool lit = range_h(fx - 5.0, 118.0, 46.0, 2.0) > h1 + 1.0 && fy < h1 + 10.0;
		col = mix(lit ? snow_lit : snow_dim, sky_low, 0.55);
		if (fy > h1 + 14.0 + 10.0 * noise(fx * 0.1)) col = mix(rock_far, sky_low, 0.55);
		// The aurora's glow on the snow.
		col += green * 0.06 * aurora * (1.0 - dawn);
	}

	// --- the Old Squall over Stormcrag, far off to the north-east ----------------
	if (squall > 0.0) {
		vec2 q = vec2(px.x + floor(c.x * 0.05), px.y + floor(c.y * 0.03));
		float cx = 250.0 + floor(c.x * 0.0);
		float rx = abs(q.x - cx);
		float top = 70.0 + rx * rx * 0.004 - 18.0 * squall + 6.0 * noise(q.x * 0.08 + TIME * 0.1);
		if (rx < 120.0 && q.y > top && q.y < 128.0) {
			vec3 cloud = mix(vec3(0.16, 0.12, 0.24), vec3(0.08, 0.06, 0.14), smoothstep(top, top + 30.0, q.y));
			if (q.y < top + 2.0) cloud = vec3(0.32, 0.26, 0.44);
			col = mix(col, cloud, squall);
			if (flash > 0.0 && hash2(floor(q / 3.0)) > 0.4) col = mix(col, vec3(0.80, 0.76, 1.0), flash * squall * 0.7);
		}
	}

	// --- the middle ranges (0.1x) ---------------------------------------------------
	float mx = px.x + floor(c.x * 0.1);
	float my = px.y + floor(c.y * 0.08);
	float h2 = range_h(mx + 300.0, 140.0, 54.0, 9.0);
	if (my > h2) {
		bool lit2 = range_h(mx + 295.0, 140.0, 54.0, 9.0) > h2 + 1.0 && my < h2 + 8.0 + 6.0 * noise(mx * 0.07);
		col = mix(lit2 ? snow_lit : snow_dim, sky_low, 0.3);
		if (my > h2 + 6.0 && noise(mx * 0.09 + my * 0.05) > 0.62) col = mix(rock_mid, sky_low, 0.3);
		col += green * 0.04 * aurora * (1.0 - dawn);
	}

	// --- falling snow, far off -------------------------------------------------------
	vec2 fp = vec2(px.x + floor(c.x * 0.15) - floor(TIME * 4.0), px.y + floor(c.y * 0.1) - floor(TIME * 14.0));
	if (hash2(floor(fp / 2.0)) > 0.992 - 0.01 * snow) col = mix(col, vec3(0.85, 0.9, 1.0), 0.6);

	// --- cold mist in the valleys ------------------------------------------------------
	float m = smoothstep(120.0, 168.0, my) * (0.6 + 0.4 * noise2(vec2(mx * 0.02 + TIME * 0.03, my * 0.05)));
	col = mix(col, mix(sky_low, snow_dim, 0.4), dither(m, 4.0, px) * 0.6);

	// --- the near range (0.22x) and its pines, thinning above the treeline ------------
	float nx = px.x + floor(c.x * 0.22);
	float ny = px.y + floor(c.y * 0.18);
	float h3 = range_h(nx + 900.0, 168.0, 40.0, 15.0);
	if (ny > h3) {
		col = mix(snow_dim, rock_mid, 0.35);
		if (ny < h3 + 2.0) col = mix(snow_lit, sky_low, 0.15);
	}
	float cell = floor(nx / 11.0);
	if (hash(cell * 3.7) < trees) {
		float cxp = cell * 11.0 + 5.0;
		float base = range_h(cxp + 900.0, 168.0, 40.0, 15.0) + 2.0;
		float ph = 18.0 + 22.0 * hash(cell * 1.9);
		float dx = abs(nx - cxp);
		if (ny < base && ny > base - ph && dx < (ny - (base - ph)) * 0.32 + 0.5) {
			col = pine_c;
			if (mod(ny - (base - ph), 5.0) < 1.0 && nx < cxp) col = mix(snow_dim, sky_low, 0.25);
		}
	}

	COLOR = vec4(col, 1.0);
}
