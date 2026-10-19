shader_type canvas_item;
render_mode unshaded;
// Level 8, Stormcrag: everything beyond the last ridge home, in one pass.
//
// Back to front: a bruised storm sky (or, once the Squall is beaten, a
// washed gold-and-blue one with the sun breaking through), a heavy deck of
// cloud rolling overhead and racing with the gale, the snowy peaks of the
// north far off, and far below: wooded hills, the crew's lake in a ring of
// pines, and on its shore the cabin with its window lit and its chimney
// smoking (the reason to fight). A rainbow stands over the lake at the end.
// Scud flies low across the valley, far rain slants through it all, bolts
// come down on the far hills, and the crag's own spires stand dark in front.
// Everything snaps to the 320x180 grid and blends with ordered dithering.

uniform vec2 cam = vec2(0.0);            // camera top-left, world pixels
uniform float clock = 0.0;               // the shared level clock
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float flash_x = 160.0;           // where the light came from (screen x)
uniform float bolt = 0.0;                // 1 while a far bolt is drawn
uniform float bolt_x = 120.0;            // its screen x
uniform float dark : hint_range(0.0, 1.0) = 0.0;
uniform float sun : hint_range(0.0, 1.0) = 0.0;     // the sunbreak
uniform float rainbow : hint_range(0.0, 1.0) = 0.0;
uniform float rain : hint_range(0.0, 1.0) = 1.0;
uniform float wind = 0.0;                // -1..1, the gale
uniform vec2 sun_pos = vec2(252.0, 30.0);
uniform sampler2D cabin_tex : filter_nearest;
uniform float lamp = 1.0;

const vec2 RES = vec2(320.0, 180.0);
// How far the screen reaches past the 320x180 design frame on each side
// (View.margin): px below is in design pixels, from -margin to RES + margin.
uniform vec2 margin = vec2(0.0);
// The lake, in valley space (x pans at 0.12x): centre x, centre y, half-width.
const vec3 LAKE = vec3(244.0, 124.0, 78.0);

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
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }
float dither(float v, float levels, vec2 px) { return clamp(floor(v * levels + bayer4(px)) / levels, 0.0, 1.0); }

float cloud(vec2 p) {
	return noise2(p * vec2(0.011, 0.034)) * 0.55 + noise2(p * vec2(0.032, 0.085)) * 0.3 + noise2(p * vec2(0.085, 0.19)) * 0.15;
}

// Pines along a line: 1 inside a tree. Base y, spacing, height range.
float pines(vec2 p, float cell, float base, float hmin, float hmax, float seed) {
	float ci = floor(p.x / cell);
	for (int k = -1; k <= 1; k++) {
		float idx = ci + float(k);
		float cx = (idx + 0.5) * cell + (hash(idx * 3.1 + seed) - 0.5) * cell * 0.6;
		float th = mix(hmin, hmax, hash(idx * 7.7 + seed));
		float top = base - th;
		float half_w = (p.y - top) * 0.36;
		if (p.y >= top && p.y <= base + 2.0 && abs(p.x - cx) <= floor(half_w)) return 1.0;
	}
	return 0.0;
}

void fragment() {
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE) - margin;
	vec2 c = floor(cam);
	float s = sun;
	float lit = flash * clamp(1.0 - abs(px.x - flash_x) / 200.0, 0.3, 1.0);

	// --- the sky: a bruise of violet over a sick yellow band, or washed gold ----
	float sy = clamp((px.y + c.y * 0.05) / 120.0, 0.0, 1.0);
	vec3 st_top = vec3(0.07, 0.06, 0.13);
	vec3 st_mid = vec3(0.2, 0.15, 0.27);
	vec3 st_hor = vec3(0.46, 0.34, 0.38);
	vec3 su_top = vec3(0.3, 0.46, 0.72);
	vec3 su_mid = vec3(0.64, 0.74, 0.86);
	vec3 su_hor = vec3(1.0, 0.86, 0.62);
	vec3 storm_sky = sy < 0.55 ? mix(st_top, st_mid, dither(sy / 0.55, 6.0, px)) : mix(st_mid, st_hor, dither((sy - 0.55) / 0.45, 6.0, px));
	vec3 sun_sky = sy < 0.5 ? mix(su_top, su_mid, dither(sy / 0.5, 6.0, px)) : mix(su_mid, su_hor, dither((sy - 0.5) / 0.5, 6.0, px));
	vec3 col = mix(storm_sky, sun_sky, dither(s, 6.0, px));
	col = mix(col, vec3(0.62, 0.55, 0.8), dither(lit * 0.5, 4.0, px));

	// The sun, breaking through, with a wide warm halo.
	float sd = length(px - sun_pos);
	if (s > 0.0) {
		float halo = clamp(1.0 - (sd - 8.0) / 120.0, 0.0, 1.0);
		col = mix(col, vec3(1.0, 0.9, 0.66), dither(halo * halo * s, 4.0, px) * 0.8);
		if (sd < 8.0 && s > 0.35) col = mix(col, vec3(1.0, 0.98, 0.86), smoothstep(0.35, 0.7, s));
	}

	// --- the deck of cloud overhead, racing with the gale; it breaks up at the end
	vec2 cp = vec2(px.x + floor(c.x * 0.05) + floor(clock * (4.0 + wind * 30.0)), px.y + floor(c.y * 0.04));
	float cover = mix(0.38, 0.66, s);
	float reach = smoothstep(130.0, 30.0, px.y + 40.0 * s);
	float cl = cloud(cp) * reach;
	vec3 c_body = mix(vec3(0.15, 0.12, 0.22), vec3(0.86, 0.72, 0.72), s);
	vec3 c_deep = mix(vec3(0.09, 0.075, 0.15), vec3(0.7, 0.56, 0.62), s);
	vec3 c_top = mix(vec3(0.3, 0.26, 0.42), vec3(1.0, 0.93, 0.8), s);
	vec3 c_under = mix(vec3(0.3, 0.2, 0.3), vec3(1.0, 0.76, 0.52), s);
	if (cl > cover) {
		float depth = clamp((cl - cover) / 0.22, 0.0, 1.0);
		vec3 cc = mix(c_body, c_deep, dither(depth, 3.0, px));
		float above = cloud(cp - vec2(0.0, 2.0)) * smoothstep(130.0, 30.0, px.y - 2.0 + 40.0 * s);
		float below = cloud(cp + vec2(0.0, 3.0)) * smoothstep(130.0, 30.0, px.y + 3.0 + 40.0 * s);
		if (above <= cover) cc = c_top;
		else if (below <= cover && depth > 0.2) cc = c_under;
		cc = mix(cc, vec3(0.78, 0.72, 1.0), dither(lit * (0.4 + 0.6 * (1.0 - depth)), 4.0, px) * 0.85);
		col = cc;
	}

	// --- the peaks of the north, far off: sharp, snow-capped ---------------------
	float mx = px.x + floor(c.x * 0.03);
	float my = px.y + floor(c.y * 0.05);
	float ridge = 400.0;
	float apex = 0.0;
	float pc = floor(mx / 46.0);
	for (int k = -1; k <= 1; k++) {
		float idx = pc + float(k);
		float pkx = (idx + 0.2 + 0.6 * hash(idx * 3.1)) * 46.0;
		float pky = 64.0 + hash(idx * 7.3) * 22.0;
		float y_here = pky + abs(mx - pkx) * (0.55 + hash(idx * 5.1) * 0.45);
		if (y_here < ridge) {
			ridge = y_here;
			apex = pky;
		}
	}
	ridge += floor((noise(mx * 0.35) - 0.5) * 2.5);
	if (my > ridge) {
		vec3 rock = mix(vec3(0.15, 0.12, 0.23), vec3(0.4, 0.45, 0.6), s);
		vec3 snow = mix(vec3(0.36, 0.33, 0.5), vec3(0.98, 0.96, 0.93), s);
		vec3 m = rock;
		// Snow on the upper slopes, ragged at its lower edge.
		if (my < apex + 9.0 + 4.0 * noise(mx * 0.4)) m = snow;
		if (my < ridge + 1.0) m = mix(m, vec3(0.7, 0.66, 0.9), 0.35 + 0.45 * lit);
		// Haze toward the valley.
		m = mix(m, mix(st_hor, su_hor, s), dither(clamp((my - 92.0) / 16.0, 0.0, 1.0), 3.0, px) * 0.5);
		col = m;
	}

	// --- far below: the valley, the lake, home ---------------------------------
	float vx = px.x + floor(c.x * 0.12);
	float vy = px.y + floor(c.y * 0.1);
	float hill = 100.0 + 5.0 * noise(vx * 0.04) - 4.0 * noise(vx * 0.11 + 3.0);
	vec3 haze = mix(vec3(0.24, 0.19, 0.3), vec3(0.8, 0.74, 0.74), s);
	if (vy > hill) {
		vec3 g = mix(vec3(0.13, 0.12, 0.17), vec3(0.36, 0.46, 0.3), s);
		vec3 wood = mix(vec3(0.09, 0.09, 0.13), vec3(0.2, 0.32, 0.22), s);
		vec3 v = g;
		if (pines(vec2(vx, vy), 4.0, hill + 7.0, 3.0, 7.0, 3.0) > 0.5 || hash2(floor(vec2(vx, vy) / 2.0)) > 0.55) v = wood;
		if (vy < hill + 1.0) v = mix(v, vec3(0.5, 0.42, 0.6), 0.5 * (1.0 - s));
		// A river threading down out of the hills into the lake.
		float rv = vy - (LAKE.y - 10.0);
		float rx = LAKE.x - 90.0 + rv * 3.0 + sin(vy * 0.4) * 2.0;
		if (rv > -14.0 && rv < 8.0 && abs(vx - rx) < 0.8) v = mix(vec3(0.3, 0.3, 0.42), vec3(0.7, 0.82, 0.92), s);
		// The lake: the storm (or the sun) in it, rain rings, a path of light.
		float lx = (vx - LAKE.x) / LAKE.z;
		float ly = (vy - LAKE.y) / 9.0;
		float shore = length(vec2(lx, ly)) + (noise(vx * 0.13) - 0.5) * 0.14;
		vec3 water = mix(vec3(0.18, 0.16, 0.28), vec3(0.44, 0.6, 0.78), s);
		if (shore < 1.0) {
			v = mix(water, mix(st_hor, su_hor, s), dither(clamp(-ly * 0.5 + 0.3, 0.0, 1.0), 3.0, px) * 0.5);
			float ring = hash2(vec2(floor(vx / 3.0), floor(vy)) + floor(clock * 4.0));
			if (ring > 1.0 - 0.06 * rain) v = mix(v, vec3(0.6, 0.6, 0.8), 0.6);
			if (s > 0.2 && abs(vx - (sun_pos.x + floor(c.x * 0.12))) < 2.0 + (vy - LAKE.y + 9.0) * 0.6 && hash2(vec2(floor(vx / 2.0), vy + floor(clock * 3.0))) > 0.5) v = mix(v, vec3(1.0, 0.95, 0.8), s);
			v = mix(v, vec3(0.8, 0.76, 1.0), lit * 0.4);
		} else if (shore < 1.1) {
			v = mix(v, mix(vec3(0.3, 0.27, 0.36), vec3(0.86, 0.8, 0.62), s), 0.7);
		}
		// Pines ringing the far shore.
		if (pines(vec2(vx, vy), 3.0, LAKE.y - 7.0 + floor(abs(lx) * 3.0), 2.0, 5.0, 11.0) > 0.5 && abs(lx) < 1.2 && vy < LAKE.y - 5.0) v = wood;
		// Home: the cabin on the near shore, its window lit, smoke from the chimney.
		vec2 csz = vec2(textureSize(cabin_tex, 0));
		vec2 corner = vec2(LAKE.x + 22.0, LAKE.y + 10.0 - csz.y);
		vec2 lp = vec2(vx, vy) - corner;
		if (lp.x >= 0.0 && lp.y >= 0.0 && lp.x < csz.x && lp.y < csz.y) {
			vec4 t = texelFetch(cabin_tex, ivec2(lp), 0);
			if (t.a > 0.5) {
				v = t.rgb * mix(vec3(0.55, 0.52, 0.7), vec3(1.0), s);
				// The window keeps its own warm light, storm or no storm.
				if (t.r > 0.9 && t.g > 0.7 && t.b < 0.5) v = mix(vec3(0.9, 0.6, 0.3), vec3(1.0, 0.86, 0.45), lamp);
			}
		}
		vec2 window = corner + vec2(5.0, 7.0);
		float wd = length(vec2(vx, vy) - window);
		v = mix(v, vec3(1.0, 0.78, 0.38), dither(clamp(1.0 - wd / 9.0, 0.0, 1.0) * lamp * (1.0 - s * 0.6), 3.0, px) * 0.7);
		vec2 chimney = corner + vec2(csz.x - 3.0, -1.0);
		float up = chimney.y - vy;
		if (up > 0.0 && up < 16.0 && mod(up, 2.0) < 1.0) {
			float sx = chimney.x + floor(sin((up + clock * 5.0) * 0.45) * 1.2 + up * 0.35 * (1.0 + wind));
			if (vx == sx && hash(floor(up / 2.0) + floor(clock * 2.5)) > up / 20.0) v = mix(vec3(0.85, 0.84, 0.9), v, up / 18.0);
		}
		// Haze over the far valley.
		v = mix(v, haze, dither(clamp(1.0 - (vy - hill) / 26.0, 0.0, 1.0), 4.0, px) * 0.5);
		col = v;
	}

	// The rainbow over the lake, once the sun is out.
	if (rainbow > 0.0) {
		vec2 rc = vec2(LAKE.x - floor(c.x * 0.12) - 10.0, 168.0 - floor(c.y * 0.1));
		float rr = length((px - rc) * vec2(1.0, 1.15));
		float band = (104.0 - rr) / 2.0;
		if (band >= 0.0 && band < 6.0 && px.y < 128.0) {
			vec3 bows[6] = vec3[6](vec3(0.92, 0.42, 0.42), vec3(1.0, 0.68, 0.38), vec3(1.0, 0.92, 0.5), vec3(0.56, 0.82, 0.5), vec3(0.46, 0.66, 0.92), vec3(0.62, 0.5, 0.86));
			vec3 bow = bows[int(band)];
			float fade_ends = smoothstep(128.0, 96.0, px.y);
			col = mix(col, bow, dither(rainbow * 0.6 * fade_ends, 4.0, px));
		}
	}

	// Scud racing low across the valley in the gale.
	vec2 sp = vec2(px.x + floor(c.x * 0.2) + floor(clock * (16.0 + wind * 60.0)), px.y * 1.5 + floor(c.y * 0.1) + 30.0);
	float scud = cloud(sp * 1.3) * smoothstep(150.0, 70.0, px.y) * smoothstep(40.0, 80.0, px.y) * (1.0 - s);
	if (scud > 0.62) {
		vec3 sc = mix(vec3(0.2, 0.16, 0.27), vec3(0.6, 0.55, 0.85), lit * 0.6);
		col = scud > 0.68 ? sc : mix(col, sc, 0.5);
	}

	// A far bolt, down onto the hills.
	if (bolt > 0.0 && px.y < hill + 2.0 && s < 0.5) {
		float yy = px.y;
		float bx = bolt_x + floor((noise(yy * 0.12 + bolt_x) - 0.5) * 16.0 + (noise(yy * 0.5 + bolt_x * 3.0) - 0.5) * 4.0);
		if (abs(px.x - bx) < 1.0) col = vec3(0.95, 0.92, 1.0);
	}

	// The far rain, slanting with the wind.
	vec2 rp = px + floor(c * 0.4);
	float slant = 2.0 - clamp(wind, -1.0, 1.0);
	float lane = rp.x + floor(rp.y / slant);
	float lh = hash(lane * 0.913);
	if (lh > 1.0 - 0.15 * rain) {
		float per = 40.0 + floor(hash(lane * 2.7) * 40.0);
		float v = mod(rp.y - clock * 240.0 + hash(lane * 4.1) * per, per);
		if (v < 4.0) col = mix(col, mix(vec3(0.46, 0.44, 0.62), vec3(1.0, 0.9, 0.7), max(lit, s)), 0.4 * rain);
	}

	// --- the crag's spires, dark against it all (0.3x) --------------------------
	float nx = px.x + floor(c.x * 0.3);
	float ny = px.y + floor(c.y * 0.3);
	float ci = floor(nx / 70.0);
	float sx = (ci + 0.5) * 70.0 + (hash(ci * 2.3) - 0.5) * 30.0;
	float sh = 120.0 + hash(ci * 5.1) * 46.0;
	float sw = 6.0 + hash(ci * 3.3) * 8.0 + max(0.0, ny - sh) * 0.28;
	if (hash(ci * 9.1) > 0.35 && abs(nx - sx) < sw && ny > sh) {
		vec3 sp_c = mix(vec3(0.07, 0.06, 0.11), vec3(0.34, 0.27, 0.32), s);
		if (nx - sx < -sw + 1.5) sp_c = mix(sp_c, mix(vec3(0.3, 0.27, 0.42), vec3(1.0, 0.8, 0.6), s), 0.6 + 0.4 * lit);
		col = sp_c;
	}

	// The tempest: the world goes black but for the flashes.
	col = mix(col, vec3(0.03, 0.025, 0.05), dark * (1.0 - lit) * 0.85);
	col = mix(col, vec3(0.9, 0.88, 1.0), flash * 0.18);
	COLOR = vec4(col, 1.0);
}
