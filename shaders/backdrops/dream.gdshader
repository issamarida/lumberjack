shader_type canvas_item;
render_mode unshaded;
// Level 5's sky: the endless purple night of the mushroom trip, in one
// full-screen pass.
//
// Back to front: a deep violet sky warming to rose at the horizon, drifting
// nebulae, three ranks of twinkling pixel stars (some flash on the beat),
// slowly drifting planets (one ringed), a far-off shooting star now and
// then, Moss, enormous and fast asleep, floating serenely through it all
// (a baked sprite at 2x, never smoothly scaled), far floating islands with
// glowing toadstools, a rank of giant mushroom silhouettes, rose mist, and a
// soft glow rising from the void below.
//
// `beat` counts beats since the level began (from the shared clock), so the
// sky's pulse lands with the platforms on every screen. The far layers
// shimmer sideways by whole pixels, row by row: trippy, never blurry.
// Everything snaps to the 320x180 grid and blends with ordered dithering.

uniform vec2 cam = vec2(0.0);          // camera top-left, world pixels
uniform vec2 sun = vec2(70.0, 26.0);   // unused here (shared with the rays)
uniform float tod = 0.0;               // unused here
uniform float beat = 0.0;              // beats since the level began
uniform sampler2D moss_tex : filter_nearest;
uniform vec2 moss_pos = vec2(170.0, 20.0);   // Moss's top-left, screen pixels
uniform float moss_frame = 0.0;
uniform vec2 moss_size = vec2(56.0, 30.0);   // one frame, before the 2x
uniform float zz = 0.0;                      // seconds, for the floating Zs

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

// A planet: lit from the upper left, banded, with a dithered terminator.
// Returns rgb in .xyz and coverage in .w.
vec4 planet(vec2 px, vec2 c, float r, vec3 light, vec3 dark, vec3 band, float bands, vec2 dpx) {
	vec2 d = px - c;
	float l = length(d);
	if (l > r) return vec4(0.0);
	vec3 n = vec3(d / r, sqrt(max(0.0, 1.0 - dot(d, d) / (r * r))));
	float lit = clamp(dot(n, normalize(vec3(-0.6, -0.5, 0.65))), 0.0, 1.0);
	vec3 col = mix(dark, light, dither(lit, 3.0, dpx));
	if (bands > 0.0 && mod(floor((d.y + r) / bands + 0.3 * sin(d.x * 0.2)), 2.0) < 1.0) col = mix(col, band, 0.45 * dither(lit + 0.2, 2.0, dpx));
	if (l > r - 1.0) col = mix(col, dark, 0.35);
	return vec4(col, 1.0);
}

float island_h(float cell) { return 92.0 + 34.0 * hash(cell * 1.7); }

void fragment() {
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE) - margin;
	vec2 c = floor(cam);
	float pulse = 1.0 - fract(beat);              // 1 on the beat, fading
	float on_beat = step(0.78, pulse);             // the first fifth of a beat

	// Far layers shimmer sideways, a whole pixel at a time, row by row.
	float wob = floor(sin(px.y * 0.09 + TIME * 1.4) * 1.2 + 0.5);
	vec2 fx = vec2(px.x + wob, px.y);

	// --- sky: deep violet overhead, rose at the horizon ----------------------
	vec3 top_c = vec3(0.07, 0.04, 0.15);
	vec3 mid_c = vec3(0.16, 0.08, 0.30);
	vec3 low_c = vec3(0.36, 0.15, 0.42);
	vec3 rose = vec3(0.62, 0.26, 0.50);
	float sy = clamp((px.y + c.y * 0.03) / 180.0, 0.0, 1.0);
	vec3 col = sy < 0.5 ? mix(top_c, mid_c, dither(sy * 2.0, 6.0, px)) : mix(mid_c, low_c, dither(sy * 2.0 - 1.0, 6.0, px));
	col = mix(col, rose, dither(smoothstep(0.72, 1.0, sy), 4.0, px) * 0.7);

	// --- nebulae: slow clouds of magenta and teal ----------------------------
	vec2 np = fx + floor(c * 0.02) + vec2(floor(TIME * 0.8), 0.0);
	float neb = noise2(np * vec2(0.012, 0.03)) * 0.65 + noise2(np * vec2(0.04, 0.07)) * 0.35;
	float neb2 = noise2((np + vec2(400.0, 90.0)) * vec2(0.016, 0.035));
	col = mix(col, vec3(0.42, 0.14, 0.46), dither(smoothstep(0.52, 0.85, neb), 3.0, px) * 0.55);
	col = mix(col, vec3(0.12, 0.30, 0.46), dither(smoothstep(0.6, 0.9, neb2), 3.0, px) * 0.45);
	// An aurora: hanging curtains of light whose colours cycle a step at a
	// time with the beat (palette cycling, never a smooth gradient).
	float ax = fx.x + floor(c.x * 0.03);
	float a_top = 14.0 + 10.0 * noise(ax * 0.02 + TIME * 0.05) + 3.0 * sin(ax * 0.11 + TIME * 0.6);
	float a_len = 26.0 + 22.0 * noise(ax * 0.035 - TIME * 0.04);
	float a_in = (px.y - a_top) / a_len;
	if (a_in > 0.0 && a_in < 1.0) {
		float fold = noise(ax * 0.09 + TIME * 0.15);
		float k = (1.0 - a_in) * (0.35 + 0.65 * fold) * smoothstep(0.0, 0.15, a_in);
		int band = int(mod(floor(ax / 7.0) + floor(beat), 4.0));
		vec3 ac = band == 0 ? vec3(1.0, 0.55, 0.85) : (band == 1 ? vec3(0.70, 0.55, 1.0) : (band == 2 ? vec3(0.45, 0.90, 1.0) : vec3(0.85, 0.65, 1.0)));
		col = mix(col, ac, dither(k * 0.75, 3.0, px) * 0.42);
	}
	// A milky band of faint stars and dust across the sky.
	float band_y = 40.0 + (fx.x + c.x * 0.02) * 0.18;
	float in_band = 1.0 - smoothstep(0.0, 22.0, abs(mod(px.y - band_y + 90.0, 180.0) - 90.0));
	col = mix(col, vec3(0.30, 0.20, 0.50), dither(in_band * 0.6 * noise2(fx * 0.08), 3.0, px) * 0.5);

	// --- stars ----------------------------------------------------------------
	// Far dust: tiny, dim, twinkling slowly.
	vec2 s1 = fx + floor(c * 0.015);
	float h1 = hash2(s1);
	if (h1 > 0.9935 - in_band * 0.01) {
		float tw = sin(TIME * (1.0 + h1 * 3.0) + h1 * 500.0);
		col = mix(col, vec3(0.85, 0.80, 1.0), tw > 0.3 ? 0.75 : 0.35);
	}
	// Bright stars, some pink, some cyan; the brightest wear a cross.
	vec2 s2 = px + floor(c * 0.03);
	vec2 cell = floor(s2 / 9.0);
	float h2 = hash2(cell + 17.0);
	if (h2 > 0.82) {
		vec2 sp = cell * 9.0 + floor(vec2(hash(h2 * 91.0), hash(h2 * 37.0)) * 8.0);
		vec2 d = s2 - sp;
		vec3 star = h2 > 0.95 ? vec3(1.0, 0.78, 0.92) : (h2 > 0.9 ? vec3(0.72, 0.96, 1.0) : vec3(1.0, 0.97, 0.88));
		float tw = sin(TIME * (2.0 + h2 * 5.0) + h2 * 300.0);
		// One star in five flashes with the beat.
		bool beat_star = hash(h2 * 7.7) > 0.8;
		float glow = beat_star ? (on_beat > 0.5 ? 1.0 : 0.35) : (tw > -0.2 ? 1.0 : 0.4);
		if (d == vec2(0.0)) col = mix(col, star, glow);
		float arm = (h2 > 0.97 || (beat_star && on_beat > 0.5)) ? 2.0 : (h2 > 0.93 && tw > 0.6 ? 1.0 : 0.0);
		if (arm > 0.0 && ((d.x == 0.0 && abs(d.y) <= arm && d.y != 0.0) || (d.y == 0.0 && abs(d.x) <= arm && d.x != 0.0))) {
			col = mix(col, star, glow * (abs(d.x) + abs(d.y) > 1.0 ? 0.45 : 0.8));
		}
	}

	// --- a shooting star far away, every few seconds ---------------------------
	float slot = floor(TIME / 4.3);
	float st = fract(TIME / 4.3);
	if (st < 0.25) {
		vec2 a = vec2(40.0 + 240.0 * hash(slot * 3.1), 8.0 + 40.0 * hash(slot * 5.7));
		vec2 head = a + vec2(-1.0, 0.45) * st * 4.0 * 70.0;
		vec2 d = px - floor(head);
		float along = -d.x;
		if (along >= 0.0 && along < 14.0 && abs(d.y + floor(along * 0.45 + 0.5)) < 0.5) {
			col = mix(col, vec3(1.0, 0.95, 1.0), (1.0 - along / 14.0) * (1.0 - st * 4.0));
		}
	}

	// --- planets, drifting ------------------------------------------------------
	float drift = TIME * 0.6;
	vec2 pp = px + floor(c * vec2(0.025, 0.02));
	vec2 big_c = vec2(mod(78.0 - drift * 0.5 + 60.0, 420.0) - 60.0, 46.0);
	// The ringed one: back half of the ring, the globe, then the front half.
	vec2 rd = pp - big_c;
	vec2 rr = vec2(rd.x * 0.96 + rd.y * 0.28, rd.y * 0.96 - rd.x * 0.28);
	float ring = length(rr / vec2(31.0, 6.0));
	bool on_ring = ring > 0.82 && ring < 1.0 && mod(floor(ring * 14.0), 3.0) > 0.0;
	vec3 ring_c = mix(vec3(0.80, 0.70, 1.0), vec3(0.95, 0.80, 0.95), step(0.91, ring));
	if (on_ring && rr.y < 0.0) col = mix(ring_c, col, 0.15);
	vec4 g = planet(pp, big_c, 17.0, vec3(1.0, 0.76, 0.68), vec3(0.42, 0.20, 0.42), vec3(0.98, 0.58, 0.62), 4.0, px);
	if (g.w > 0.0) col = g.rgb;
	if (on_ring && rr.y >= 0.0) col = mix(ring_c, vec3(0.45, 0.30, 0.65), dither(clamp(rr.y / 6.0, 0.0, 1.0), 2.0, px) * 0.6);
	// A banded teal giant and a small rose moon, further off.
	vec2 pp2 = px + floor(c * vec2(0.035, 0.02));
	vec4 g2 = planet(pp2, vec2(mod(262.0 + drift * 0.35, 420.0) - 50.0, 30.0), 10.0, vec3(0.62, 0.95, 0.95), vec3(0.16, 0.28, 0.46), vec3(0.85, 0.98, 1.0), 3.0, px);
	if (g2.w > 0.0) col = g2.rgb;
	vec4 g3 = planet(pp2, vec2(mod(196.0 - drift * 0.8, 420.0) - 50.0, 74.0), 5.0, vec3(1.0, 0.80, 0.86), vec3(0.45, 0.22, 0.40), vec3(0.0), 0.0, px);
	if (g3.w > 0.0) col = g3.rgb;
	vec4 g4 = planet(pp2, vec2(mod(20.0 + drift * 0.2, 420.0) - 50.0, 108.0), 3.0, vec3(0.86, 0.80, 1.0), vec3(0.32, 0.25, 0.52), vec3(0.0), 0.0, px);
	if (g4.w > 0.0) col = g4.rgb;

	// --- Moss, enormous, asleep, floating by ---------------------------------
	vec2 mq = floor((px - moss_pos) / 2.0);
	vec2 mc = moss_pos + moss_size;           // his middle, on screen
	float md = length((px - mc) / vec2(1.25, 1.0));
	col = mix(col, vec3(0.46, 0.38, 0.72), dither(clamp(1.0 - (md - 30.0) / 34.0, 0.0, 1.0) * 0.8, 3.0, px) * 0.5);
	if (mq.x >= 0.0 && mq.y >= 0.0 && mq.x < moss_size.x && mq.y < moss_size.y) {
		vec4 m = texelFetch(moss_tex, ivec2(int(mq.x + moss_frame * moss_size.x), int(mq.y)), 0);
		// Far off in the violet haze: a little of the sky shows through him.
		if (m.a > 0.5) col = mix(m.rgb, vec3(0.42, 0.30, 0.66), 0.22);
	}
	// A slow trail of Zs drifting up from his nose.
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float k = fract(zz * 0.22 + fi / 3.0);
		vec2 z0 = floor(moss_pos + vec2(94.0 + k * 16.0 + sin(k * 6.0 + fi) * 3.0, 14.0 - k * 34.0));
		vec2 q = px - z0;
		float zs = k < 0.5 ? 3.0 : 4.0;
		if (q.x >= 0.0 && q.y >= 0.0 && q.x < zs && q.y < zs) {
			bool ink = q.y == 0.0 || q.y == zs - 1.0 || q.x + q.y == zs - 1.0;
			if (ink) col = mix(col, vec3(0.92, 0.88, 1.0), 1.0 - k * 0.8);
		}
	}

	// --- far floating islands (0.1x) -----------------------------------------
	vec2 ip = vec2(fx.x + floor(c.x * 0.1), px.y + floor(c.y * 0.08));
	float icell = floor(ip.x / 130.0);
	for (int k = -1; k <= 1; k++) {
		float id = icell + float(k);
		if (hash(id * 2.3) < 0.35) continue;
		float ih = island_h(id);
		float iw = 18.0 + 30.0 * hash(id * 4.1);
		float icx = (id + 0.25 + 0.5 * hash(id * 6.7)) * 130.0;
		float dx = abs(ip.x - icx);
		float keel = (1.0 - pow(min(dx / iw, 1.0), 1.4)) * iw * 0.8;
		if (dx < iw && ip.y >= ih && ip.y < ih + 2.0 + keel) {
			col = ip.y < ih + 1.0 ? vec3(0.42, 0.62, 0.66) : mix(vec3(0.19, 0.11, 0.30), vec3(0.13, 0.07, 0.22), dither((ip.y - ih) / (keel + 2.0), 2.0, px));
		}
		// Little toadstools on top, glowing with the beat.
		float tx = floor(ip.x / 6.0);
		if (dx < iw - 2.0 && hash(tx * 3.3 + id) > 0.7 && ip.y >= ih - 2.0 && ip.y < ih && mod(ip.x, 6.0) < 1.0) {
			col = mix(vec3(0.55, 0.85, 0.95), vec3(1.0, 0.75, 0.95), hash(tx)) * (0.7 + 0.3 * on_beat);
		}
		// A thread of glitter spilling off one end.
		if (hash(id * 9.1) > 0.5 && abs(ip.x - (icx + iw - 3.0)) < 0.5 && ip.y > ih && ip.y < ih + 60.0) {
			if (fract((ip.y - TIME * 18.0) / 7.0) < 0.3) col = mix(col, vec3(0.75, 0.95, 1.0), 0.6 * (1.0 - (ip.y - ih) / 60.0));
		}
	}

	// --- giant mushrooms rising out of the deep (0.3x) ---------------------------
	vec2 gp = vec2(px.x + floor(c.x * 0.3), px.y + floor(c.y * 0.22));
	float gcell = floor(gp.x / 92.0);
	for (int k = -1; k <= 1; k++) {
		float id = gcell + float(k);
		if (hash(id * 5.3) < 0.3) continue;
		float gx = (id + 0.2 + 0.6 * hash(id * 1.9)) * 92.0;
		float cap_y = 72.0 + 46.0 * hash(id * 8.3);
		float cap_w = 16.0 + 18.0 * hash(id * 2.9);
		float sway = floor(sin(TIME * 0.5 + id) * 1.5 + 0.5);
		float sx = gx + floor(sin((gp.y - cap_y) * 0.05 + id) * 2.0) + sway;
		vec3 stalk = vec3(0.25, 0.14, 0.36);
		vec3 cap = vec3(0.30, 0.13, 0.40);
		vec3 rim_c = vec3(0.62, 0.36, 0.72);
		if (gp.y > cap_y && abs(gp.x - sx) < 3.0 + floor((gp.y - cap_y) * 0.03)) {
			col = gp.x - sx < -1.5 ? mix(stalk, rim_c, 0.35) : stalk;
		}
		vec2 cd = vec2(gp.x - gx - sway, gp.y - cap_y);
		float dome = cd.y + (1.0 - pow(abs(cd.x) / cap_w, 2.0)) * cap_w * 0.55;
		if (abs(cd.x) < cap_w && cd.y <= 2.0 && dome >= 0.0) {
			col = dome < 1.5 ? rim_c : cap;
			if (cd.y > 0.5) col = mix(cap, vec3(0.16, 0.08, 0.24), 0.6);
			// Scattered round spots that glow on the beat.
			vec2 sc = floor(cd / 5.0);
			float spot = hash2(sc + id * 13.0);
			vec2 sp = sc * 5.0 + floor(vec2(hash(spot * 31.0), hash(spot * 17.0)) * 3.0);
			if (spot > 0.6 && dome > 3.0 && cd.y < -1.0 && all(greaterThanEqual(cd, sp)) && all(lessThan(cd, sp + 2.0))) {
				col = mix(vec3(0.30, 0.50, 0.62), vec3(0.70, 0.95, 1.0), on_beat * step(0.5, fract(spot * 7.0)));
			}
		}
	}

	// --- rose mist low down, and the glow of the void ---------------------------
	float my = px.y + floor(c.y * 0.3);
	float mist = smoothstep(120.0, 170.0, my) * (0.55 + 0.45 * noise2(vec2((px.x + floor(c.x * 0.4)) * 0.02 + TIME * 0.05, my * 0.05)));
	col = mix(col, vec3(0.74, 0.40, 0.66), dither(mist, 4.0, px) * 0.45);
	float deep = smoothstep(150.0, 200.0, px.y + c.y * 0.5 - 30.0);
	col = mix(col, vec3(0.95, 0.66, 0.86), dither(deep * (0.45 + 0.15 * pulse), 3.0, px) * 0.5);

	COLOR = vec4(col, 1.0);
}
