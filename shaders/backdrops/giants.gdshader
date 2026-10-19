shader_type canvas_item;
render_mode unshaded;
// The giants' wood on a misty morning, in one full-screen pass.
//
// Back to front: a pale morning sky, the low sun glowing through the haze,
// shafts of light fanning down through the mist, three ranks of colossal
// trunks (each nearer rank darker and broader, furrowed, rim-lit on the sun
// side, the middle one throwing out great boughs), the giants' cottages far
// off in the hollow with smoke going straight up, banks of mist, the
// underside of a canopy so high it hangs in heavy leafy masses, and a sea
// of fog at the bottom. The gaps between trunks stay bright, so the shared
// god-ray pass slices them into long beams.
//
// `tod` runs the morning on (the mist thins and warms), `village` brings the
// cottages into the distance, `clearing` opens up the chief's clearing.
// Everything snaps to the 320x180 grid with ordered dithering.

uniform vec2 cam = vec2(0.0);           // camera top-left, world pixels
uniform vec2 sun = vec2(64.0, 22.0);    // sun centre, screen pixels
uniform float tod : hint_range(0.0, 1.0) = 0.0;
uniform float village : hint_range(0.0, 1.0) = 0.0;
uniform float clearing : hint_range(0.0, 1.0) = 0.0;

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

// One rank of colossal trunks at parallax-shifted pixel p. Returns
// (inside, 0..1 across the trunk from its left edge, trunk index).
vec3 trunks(vec2 p, float cell, float wmin, float wmax, float seed, float ground, float gap) {
	float ci = floor(p.x / cell);
	for (int k = -1; k <= 1; k++) {
		float idx = ci + float(k);
		if (hash(idx * 3.1 + seed) < gap) continue;
		float w = floor(mix(wmin, wmax, hash(idx * 7.7 + seed)));
		float left = floor((idx + 0.1 + 0.6 * hash(idx * 5.3 + seed)) * cell);
		float flare = pow(smoothstep(ground - 46.0, ground + 6.0, p.y), 1.6) * w * 0.7;
		float sway = floor(sin(p.y * 0.015 + idx) * 2.0);
		float l = left - flare + sway;
		float r = left + w + flare + sway;
		if (p.x >= l && p.x < r) return vec3(1.0, (p.x - l) / max(r - l, 1.0), idx);
	}
	return vec3(0.0, 0.0, 0.0);
}

// A great bough reaching out of a mid-rank trunk: 1.0 if p is on it.
float bough(vec2 p, float cell, float seed) {
	float ci = floor(p.x / cell);
	for (int k = -1; k <= 1; k++) {
		float idx = ci + float(k);
		if (hash(idx * 9.3 + seed) < 0.45) continue;
		float left = floor((idx + 0.1 + 0.6 * hash(idx * 5.3 + seed)) * cell);
		float w = floor(mix(30.0, 58.0, hash(idx * 7.7 + seed)));
		float side = hash(idx * 2.2 + seed) < 0.5 ? -1.0 : 1.0;
		float root_x = side < 0.0 ? left : left + w;
		float y0 = 18.0 + 40.0 * hash(idx * 4.4 + seed);
		float run = (p.x - root_x) * side;
		if (run < 0.0 || run > 70.0 + 50.0 * hash(idx * 6.6 + seed)) continue;
		float y = y0 + run * 0.18 + run * run * 0.0035;
		float th = mix(7.0, 2.0, run / 120.0);
		if (abs(p.y - y) < th) return 1.0;
	}
	return 0.0;
}

void fragment() {
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE) - margin;
	vec2 c = floor(cam);
	float t = tod;

	vec3 sky_top = mix(vec3(0.72, 0.78, 0.83), vec3(0.78, 0.84, 0.87), t);
	vec3 sky_hor = mix(vec3(0.98, 0.88, 0.70), vec3(1.00, 0.92, 0.75), t);
	vec3 sun_c   = vec3(1.00, 0.98, 0.88);
	vec3 haze    = mix(vec3(0.86, 0.84, 0.78), vec3(0.92, 0.89, 0.80), t);
	vec3 shaft_c = vec3(1.00, 0.95, 0.80);
	vec3 far_t   = vec3(0.60, 0.60, 0.58);
	vec3 mid_t   = vec3(0.40, 0.36, 0.33);
	vec3 near_t  = vec3(0.25, 0.20, 0.18);
	vec3 rim     = vec3(1.00, 0.86, 0.60);
	vec3 moss    = vec3(0.42, 0.50, 0.28);
	vec3 leaf    = vec3(0.22, 0.28, 0.20);
	vec3 leaf_mid= vec3(0.32, 0.40, 0.24);
	vec3 leaf_hi = vec3(0.60, 0.66, 0.36);
	vec3 roof    = vec3(0.44, 0.36, 0.30);
	vec3 wall    = vec3(0.56, 0.44, 0.33);
	vec3 window  = vec3(1.00, 0.84, 0.46);

	// --- sky ---------------------------------------------------------------
	float sy = clamp((px.y + c.y * 0.03 + 20.0) / 170.0, 0.0, 1.0);
	vec3 col = mix(sky_top, sky_hor, dither(sy, 7.0, px));
	float d = length(px - sun);
	float halo = clamp(1.0 - (d - 8.0) / 90.0, 0.0, 1.0);
	col = mix(col, sun_c, dither(halo * halo, 5.0, px) * 0.8);
	if (d < 9.0) col = sun_c;

	// --- shafts of light fanning down from the sun through the mist ----------
	vec2 rel = px - sun;
	float ang = atan(rel.y, rel.x);
	float fan = noise(ang * 26.0 + floor(c.x * 0.02) * 0.37) * noise(ang * 61.0 + 3.0);
	float reach = smoothstep(320.0, 20.0, d) * smoothstep(-10.0, 20.0, rel.y);
	// Softer in the open clearing, where nothing frames them and they glare.
	float shaft = smoothstep(0.32, 0.55, fan) * reach * (1.0 - 0.4 * clearing);

	// --- the far rank: tall ghosts of trunks in the haze (0.05x) -------------
	vec2 fp = vec2(px.x + floor(c.x * 0.05), px.y + floor(c.y * 0.04));
	vec3 tf = trunks(fp, 78.0, 22.0, 40.0, 1.0, 210.0, 0.2);
	if (tf.x > 0.5) {
		col = mix(far_t, haze, 0.42);
		if (mod(fp.x + floor(fp.y / 19.0) * 2.0, 7.0) < 1.0) col = mix(col, far_t, 0.35);
		if (tf.y < 0.14) col = mix(col, rim, 0.3);
	}
	col = mix(col, shaft_c, dither(shaft * 0.5, 3.0, px));

	// --- far cottages in the hollow, chimney smoke going straight up (0.12x) --
	if (village > 0.0) {
		vec2 vp = vec2(px.x + floor(c.x * 0.12), px.y + floor(c.y * 0.1));
		float hi = floor(vp.x / 70.0);
		float hx = hi * 70.0 + 10.0 + 20.0 * hash(hi * 2.3);
		float hw = 34.0 + 10.0 * hash(hi * 4.1);
		float wall_top = 128.0 - 6.0 * hash(hi * 1.9);
		float dx = vp.x - hx;
		bool here = hash(hi * 6.1) < village;
		if (here && dx >= 0.0 && dx < hw) {
			float peak = wall_top - hw * 0.45;
			float roof_y = mix(peak, wall_top, abs(dx - hw * 0.5) / (hw * 0.5));
			vec3 hc = col;
			bool hit = false;
			if (vp.y >= roof_y - 2.0 && vp.y < wall_top) { hc = roof; hit = true; }
			else if (vp.y >= wall_top) {
				hc = wall;
				hit = true;
				if (mod(vp.y - wall_top, 4.0) < 1.0) hc = wall * 0.85;
				if (abs(dx - hw * 0.7) < 3.0 && vp.y > wall_top + 4.0 && vp.y < wall_top + 10.0) hc = window;
			}
			float chx = hx + hw * 0.72;
			if (abs(vp.x - chx) < 2.0 && vp.y > peak + 2.0 && vp.y < wall_top) { hc = vec3(0.5, 0.47, 0.44); hit = true; }
			if (hit) col = mix(hc, haze, 0.4);
		}
		float chx2 = hx + hw * 0.72 + sin(vp.y * 0.08 + TIME * 0.6) * (wall_top - vp.y) * 0.04;
		float rise = wall_top - hw * 0.45 - vp.y;
		if (here && rise > 0.0 && rise < 110.0) {
			float puff = noise2(vec2(vp.x * 0.2, vp.y * 0.1 + TIME * 0.5));
			float widen = 2.0 + rise * 0.06;
			if (abs(vp.x - chx2) < widen && puff > 0.35) col = mix(col, vec3(0.97, 0.95, 0.92), dither(0.6 * (1.0 - rise / 110.0), 3.0, px));
		}
	}

	// --- mist between the ranks ----------------------------------------------
	float m1 = smoothstep(90.0, 150.0, fp.y) * (0.6 + 0.4 * noise2(vec2(fp.x * 0.02 + TIME * 0.03, fp.y * 0.05)));
	col = mix(col, haze, dither(m1, 4.0, px) * 0.65);

	// --- the mid rank (0.14x), with its great boughs -------------------------
	vec2 mp = vec2(px.x + floor(c.x * 0.14), px.y + floor(c.y * 0.12));
	vec3 tm = trunks(mp, 104.0, 30.0, 58.0, 13.0, 185.0, 0.25 + 0.5 * clearing);
	float mid_haze = 0.3;
	if (tm.x > 0.5) {
		col = mid_t;
		float furrow = mod(mp.x + floor(sin(mp.y * 0.05 + tm.z) * 2.0), 6.0);
		if (furrow < 1.0) col = mix(mid_t, near_t, 0.5);
		if (tm.y < 0.07) col = mix(col, rim, 0.75);
		else if (tm.y < 0.15) col = mix(col, rim, 0.3);
		else if (tm.y > 0.85) col = mix(col, near_t, 0.4);
		if (hash2(vec2(floor(mp.x / 3.0), floor(mp.y / 5.0) + tm.z)) > 0.94 && tm.y < 0.5) col = mix(col, moss, 0.6);
		col = mix(col, haze, mid_haze + 0.45 * smoothstep(110.0, 175.0, mp.y));
	} else if (bough(mp, 104.0, 13.0) > 0.5 && clearing < 0.7) {
		col = mix(mix(mid_t, near_t, 0.2), haze, mid_haze);
	}
	col = mix(col, shaft_c, dither(shaft * 0.35, 3.0, px) * (tm.x > 0.5 ? 0.3 : 1.0));

	// --- the canopy overhead: heavy leafy masses hanging from far above -------
	vec2 cp = vec2(px.x + floor(c.x * 0.1), px.y + floor(c.y * 0.08));
	float lift = clearing * 34.0;
	float in_leaf = 0.0;
	float lit = 0.0;
	if (cp.y < 10.0 + 6.0 * noise(cp.x * 0.05) - lift) in_leaf = 1.0;
	float cc = floor(cp.x / 38.0);
	for (int k = -1; k <= 1; k++) {
		float idx = cc + float(k);
		vec2 ctr = vec2((idx + 0.5 + 0.5 * (hash(idx * 3.3) - 0.5)) * 38.0, 2.0 + 22.0 * hash(idx * 1.7) - lift);
		float r = 20.0 + 16.0 * hash(idx * 5.1);
		vec2 dd = (cp - ctr) / vec2(1.25, 1.0);
		float l = length(dd);
		if (l < r) {
			in_leaf = 1.0;
			lit = max(lit, clamp(-(dd.x + dd.y) / (r * 1.4), 0.0, 1.0));
		}
	}
	if (in_leaf > 0.5) {
		float clump = noise2(cp * 0.11);
		col = clump > 0.55 ? leaf_mid : leaf;
		if (lit > 0.45) col = mix(col, leaf_hi, 0.5);
		float fl = hash2(floor(cp / 2.0));
		if (fl > 0.95) col = leaf_hi;
		if (fl > 0.99 && sin(TIME * 2.0 + fl * 300.0) > 0.2) col = mix(leaf_hi, sun_c, 0.7);
		col = mix(col, haze, 0.18 + 0.15 * clearing);
	}
	// Moss streamers hanging from the canopy.
	float strand = hash(floor(cp.x / 5.0) + 0.5);
	if (strand > 0.92 && mod(cp.x, 5.0) < 1.0 && in_leaf < 0.5 && cp.y < 30.0 + strand * 60.0 - lift && clearing < 0.8) {
		col = mix(leaf_mid, haze, 0.35);
	}

	// --- light pouring through the haze around the sun ------------------------
	float g = clamp(1.0 - d / 150.0, 0.0, 1.0);
	col = mix(col, mix(sun_c, haze, 0.3), dither(g * g, 5.0, px) * 0.35);

	// --- the near rank (0.28x), roots plunging into the fog -------------------
	vec2 np = vec2(px.x + floor(c.x * 0.28), px.y + floor(c.y * 0.24));
	vec3 tn = trunks(np, 176.0, 40.0, 68.0, 29.0, 200.0, 0.3 + 0.7 * clearing);
	if (tn.x > 0.5) {
		col = near_t;
		float furrow = mod(np.x + floor(sin(np.y * 0.04 + tn.z) * 3.0), 8.0);
		if (furrow < 1.5) col = near_t * 0.72;
		if (tn.y < 0.06) col = mix(near_t, rim, 0.75);
		else if (tn.y < 0.12) col = mix(near_t, rim, 0.3);
		if (hash2(vec2(floor(np.x / 3.0), floor(np.y / 7.0) + tn.z)) > 0.92 && tn.y < 0.45) col = mix(col, moss, 0.5);
		col = mix(col, haze, 0.12 + 0.4 * smoothstep(130.0, 190.0, np.y));
	}

	// --- the fog sea below everything ---------------------------------------
	float fy = px.y + floor(c.y * 0.4);
	float fog = smoothstep(122.0, 178.0, fy + 8.0 * noise(px.x * 0.03 + TIME * 0.05 + c.x * 0.004));
	col = mix(col, mix(haze, vec3(1.0, 0.96, 0.9), 0.3), dither(fog, 4.0, px) * 0.85);

	COLOR = vec4(col, 1.0);
}
