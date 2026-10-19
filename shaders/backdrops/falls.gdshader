shader_type canvas_item;
render_mode unshaded;
// Waterfall Cliffside: everything beyond the falls, in one full-screen pass.
//
// Back to front: a high midday sky, the sun, slow cumulus, a far range of
// snowy peaks, the green valley on the far side of the mountain (with the
// lake, and on its shore a tiny cabin with the lamp lit), forested ridges,
// and the dark, mossy walls of the gorge the falls pour into.
//
// The climb is told through parallax. As the camera rises, the near layers
// sink fast and the far ones slowly: the gorge drops away, the ridges follow,
// the sky opens up and, from the top, the whole valley lies spread out below.
// `cam.x` only moves during the summit pan, which slides the lake into view.
// Everything snaps to the 320x180 grid and blends with ordered dithering.

uniform vec2 cam = vec2(0.0);          // camera top-left, world pixels
uniform vec2 sun = vec2(66.0, 18.0);   // sun centre, screen pixels
uniform sampler2D cabin_tex : filter_nearest;
uniform float lamp = 1.0;              // the cabin lamp's flicker, 0..1
uniform float tilt = 0.0;              // 0..1: the summit view tips down over the valley

const vec2 RES = vec2(320.0, 180.0);
// How far the screen reaches past the 320x180 design frame on each side
// (View.margin): px below is in design pixels, from -margin to RES + margin.
uniform vec2 margin = vec2(0.0);
// The far lake, in valley space: x (the valley pans at 0.9x), rows below
// the horizon, and its half-width.
const vec3 LAKE = vec3(392.0, 12.0, 50.0);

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

// Puffy cumulus: a soft field cut off at a threshold, in a band of sky.
float cloud_at(vec2 p, float band) {
	float n = noise2(p * vec2(0.018, 0.05)) * 0.62 + noise2(p * vec2(0.055, 0.14)) * 0.38;
	return n * smoothstep(band - 34.0, band - 14.0, p.y) * smoothstep(band + 22.0, band + 4.0, p.y);
}

// The far range: ridged peaks rising up to ~64px above the horizon.
float peak_h(float x, float hz) {
	float ridge = 1.0 - abs(noise(x * 0.012) * 2.0 - 1.0);
	return floor(hz - 8.0 - 50.0 * ridge * ridge - 12.0 * noise(x * 0.045));
}

// Forested ridges between us and the valley.
float ridge_h(float x, float base) {
	return floor(base - 20.0 - 26.0 * noise(x * 0.011 + 4.0) - 7.0 * noise(x * 0.05));
}

// Little pine silhouettes standing on a line `base` (1.0 inside one).
float pines(vec2 p, float cell, float base, float hmin, float hmax, float seed) {
	float ci = floor(p.x / cell);
	for (int k = -1; k <= 1; k++) {
		float idx = ci + float(k);
		if (hash(idx * 5.3 + seed) < 0.3) continue;
		float cx = (idx + 0.2 + 0.6 * hash(idx * 7.31 + seed)) * cell;
		float h = mix(hmin, hmax, hash(idx * 3.17 + seed));
		float dx = abs(p.x - cx);
		if (p.y <= base && p.y >= base - h + dx * 2.2) return 1.0;
	}
	return 0.0;
}

void fragment() {
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE) - margin;
	vec2 c = floor(cam);
	// Height climbed: 0 at the foot of the falls.
	float alt = clamp(20.0 - c.y, 0.0, 1700.0);

	vec3 sky_top  = vec3(0.47, 0.71, 0.86);
	vec3 sky_mid  = vec3(0.70, 0.86, 0.90);
	vec3 sky_hor  = vec3(0.99, 0.93, 0.78);
	vec3 sun_c    = vec3(1.00, 0.99, 0.90);
	vec3 cloud_hi = vec3(1.00, 0.99, 0.95);
	vec3 cloud_lo = vec3(0.78, 0.85, 0.92);
	vec3 haze     = vec3(0.90, 0.93, 0.89);
	vec3 far_m    = vec3(0.45, 0.52, 0.71);
	vec3 far_lit  = vec3(0.64, 0.70, 0.85);
	vec3 snow     = vec3(0.99, 0.99, 1.00);
	vec3 snow_sh  = vec3(0.77, 0.83, 0.94);
	vec3 val_far  = vec3(0.64, 0.76, 0.66);
	vec3 val_near = vec3(0.47, 0.65, 0.33);
	vec3 field    = vec3(0.80, 0.81, 0.45);
	vec3 wood     = vec3(0.30, 0.47, 0.31);
	vec3 wood_lit = vec3(0.47, 0.63, 0.34);
	vec3 wood_dk  = vec3(0.21, 0.35, 0.25);
	vec3 ridge    = vec3(0.32, 0.49, 0.43);
	vec3 ridge_lt = vec3(0.60, 0.73, 0.50);
	vec3 gorge    = vec3(0.21, 0.29, 0.24);
	vec3 gorge_lt = vec3(0.52, 0.60, 0.36);
	vec3 water    = vec3(0.55, 0.80, 0.91);

	// The horizon (the foot of the far range) sinks slowly as we climb.
	float hz = floor(36.0 + alt * 0.042 - tilt * 22.0);

	// --- sky ---------------------------------------------------------------
	float sy = clamp(px.y / max(hz, 1.0), 0.0, 1.0);
	vec3 col = sy < 0.55 ? mix(sky_top, sky_mid, dither(sy / 0.55, 6.0, px))
		: mix(sky_mid, sky_hor, dither((sy - 0.55) / 0.45, 6.0, px));

	// --- sun ---------------------------------------------------------------
	float d = length(px - sun);
	float halo = clamp(1.0 - (d - 9.0) / 56.0, 0.0, 1.0);
	col = mix(col, sun_c, dither(halo * halo, 4.0, px) * 0.65);
	if (d < 9.0) col = sun_c;

	// --- cumulus, drifting east, lit on top --------------------------------
	vec2 cp = vec2(px.x + floor(c.x * 0.05) - floor(TIME * 1.2), px.y - floor(alt * 0.02));
	float band = hz - 48.0 - floor(alt * 0.02);
	if (cloud_at(cp, band) > 0.5) {
		col = cloud_at(cp + vec2(0.0, 3.0), band) < 0.5 ? cloud_lo : mix(cloud_lo, cloud_hi, 0.6);
		if (cloud_at(cp - vec2(0.0, 2.0), band) < 0.5) col = cloud_hi;
	}
	vec2 cp2 = vec2(px.x + floor(c.x * 0.08) - floor(TIME * 2.0) + 300.0, px.y - floor(alt * 0.03));
	if (cloud_at(cp2 * vec2(1.3, 1.0), band + 26.0) > 0.56) {
		col = mix(col, cloud_hi, 0.55);
	}

	// --- the far range: snowy peaks, sunlit on their western faces ---------
	float fx = px.x + floor(c.x * 0.06);
	float mh = peak_h(fx, hz);
	if (px.y > mh) {
		// The shadow line runs down each ridge on a slant, not straight down.
		float depth = px.y - mh;
		float sx = fx - depth * 0.8;
		bool lit = peak_h(sx + 2.0, hz) < peak_h(sx - 2.0, hz);
		col = lit ? far_lit : far_m;
		// Gullies and ridgelines streaking the rock.
		if (!lit && hash(floor((fx + depth * 0.5) / 3.0)) > 0.8) col = mix(far_m, far_lit, 0.35);
		if (lit && hash(floor((fx - depth * 0.6) / 4.0) + 3.0) > 0.85) col = mix(far_lit, far_m, 0.4);
		// Snow on the high peaks, its lower edge ragged.
		float cap = 5.0 + 10.0 * noise(fx * 0.21) + floor(hash(floor(fx / 2.0)) * 3.0);
		if (mh < hz - 30.0 && depth < cap * smoothstep(hz - 30.0, hz - 52.0, mh) + 2.0) col = lit ? snow : snow_sh;
		col = mix(col, haze, dither(clamp(depth / 70.0, 0.0, 1.0), 3.0, px) * 0.32 + 0.04);
	}

	// --- the valley beyond the mountain -------------------------------------
	float vy = px.y - hz;
	if (vy >= 0.0) {
		float vx = px.x + floor(c.x * 0.9);
		float near_t = smoothstep(0.0, 70.0, vy);
		col = mix(val_far, val_near, dither(near_t, 5.0, px));
		// Fields and hedges, squashed by distance.
		float rows = floor(vy / (1.0 + vy * 0.09));
		float f = noise2(vec2(vx / (5.0 + vy * 0.8), rows * 0.7));
		if (f > 0.62) col = mix(col, field, 0.45 * (0.4 + near_t));
		// Hedgerows between the fields, and lone trees dotted about.
		if (abs(fract(vy / (1.0 + vy * 0.09)) - 0.5) > 0.42 && noise(vx * 0.05 + rows) > 0.55 && vy > 6.0) col = mix(col, wood, 0.6);
		if (hash2(vec2(floor(vx / 2.0), vy)) > 0.965 - near_t * 0.02) col = wood;
		// Woods, lit along their tops.
		float wf = 0.16 / (0.4 + near_t);
		float w = noise2(vec2(vx * 0.024 + 7.3, vy * wf + 2.1));
		if (w > 0.58) {
			// Rounded crowns, scattered, smaller with distance, each sunlit up
			// and to the left, dark in the gaps between.
			float cs = 3.0 + floor(near_t * 3.0);
			vec2 q = vec2(vx, vy) + 0.5;
			vec2 g = floor(q / cs);
			float best = 99.0;
			vec2 bo = vec2(0.0);
			for (int j = -1; j <= 1; j++) {
				for (int i = -1; i <= 1; i++) {
					vec2 cc = g + vec2(float(i), float(j));
					vec2 ctr = (cc + vec2(hash2(cc), hash2(cc + 7.3)) * 0.8 + 0.1) * cs;
					vec2 dd = q - ctr;
					float dist = length(dd * vec2(1.0, 1.25));
					if (dist < best) {
						best = dist;
						bo = dd;
					}
				}
			}
			col = wood;
			if (bo.x + bo.y < -cs * 0.3) col = wood_lit;
			else if (best > cs * 0.6) col = wood_dk;
			if (noise2(vec2(vx * 0.024 + 7.3, (vy - 1.0) * wf + 2.1)) <= 0.58) col = wood_lit;
		}
		// Haze where the valley meets the far range.
		col = mix(col, haze, dither(clamp(1.0 - vy / 14.0, 0.0, 1.0), 4.0, px) * 0.5);
		// A river winding down from the lake toward us.
		float rv = vy - LAKE.y;
		if (rv > 3.0) {
			float rx = LAKE.x - 34.0 - rv * 2.4 + sin(rv * 0.22) * (3.0 + rv * 0.15);
			if (abs(vx - rx) < 0.8 + rv * 0.06) col = mix(water, sky_hor, 0.3);
		}
		// The lake, mirroring the sky, glinting in the sun.
		float lx = (vx - LAKE.x) / LAKE.z;
		float ly = (vy - LAKE.y) / 6.0;
		float shore = length(vec2(lx, ly)) + (noise(vx * 0.15) - 0.5) * 0.18;
		if (shore < 1.0) {
			col = mix(water, sky_mid, dither(1.0 - ly * 0.5, 3.0, px) * 0.5);
			float glint = hash2(vec2(floor((vx + floor(TIME * 3.0)) / 4.0), vy));
			if (glint > 0.9) col = sky_hor;
			if (glint > 0.97) col = sun_c;
		} else if (shore < 1.12) {
			col = mix(col, vec3(0.86, 0.82, 0.62), 0.6);
		}
		// The far shore: dark firs above the water.
		if (pines(vec2(vx, vy), 3.0, LAKE.y - 4.0 + floor(abs(lx) * 2.0), 2.0, 5.0, 3.0) > 0.5 && abs(lx) < 1.25 && vy < LAKE.y) {
			col = mix(wood, haze, 0.15);
		}
		// Home: the tiny cabin on the near shore, smoke from the chimney, and
		// the porch lamp burning even at midday.
		vec2 csz = vec2(textureSize(cabin_tex, 0));
		vec2 corner = vec2(LAKE.x + 14.0, LAKE.y + 1.0 - csz.y);
		vec2 lp = vec2(vx, vy) - corner;
		if (lp.x >= 0.0 && lp.y >= 0.0 && lp.x < csz.x && lp.y < csz.y) {
			vec4 s = texelFetch(cabin_tex, ivec2(lp), 0);
			if (s.a > 0.5) col = s.rgb;
		}
		vec2 chimney = corner + vec2(csz.x - 3.0, -1.0);
		float up = chimney.y - vy;
		if (up > 0.0 && up < 14.0 && mod(up, 2.0) < 1.0) {
			float sx = chimney.x + floor(sin((up + TIME * 5.0) * 0.45) * 1.2 + up * 0.25);
			if (vx == sx && hash(floor(up / 2.0) + floor(TIME * 2.5)) > up / 18.0) col = mix(vec3(0.95, 0.95, 0.93), col, up / 16.0);
		}
		vec2 lamp_at = corner + vec2(-3.0, csz.y - 5.0);
		float ld = length(vec2(vx, vy) - lamp_at);
		if (vx == lamp_at.x && vy > lamp_at.y && vy < corner.y + csz.y) col = vec3(0.30, 0.20, 0.14);
		col = mix(col, vec3(1.0, 0.82, 0.38), dither(clamp(1.0 - ld / 10.0, 0.0, 1.0) * lamp, 3.0, px) * 0.85);
		if (ld < 0.5) col = vec3(1.0, 0.95, 0.62);
	}

	// --- the Old Squall, squatting over the lake ------------------------------
	// A heavy heap of storm cloud with a flat, dark underside, sitting on the
	// lake where no cloud should be: rain hanging under it, the odd flicker
	// of lightning inside. The cabin on the near shore is just clear of it.
	float qx = px.x + floor(c.x * 0.9) - (LAKE.x - 4.0);
	// Rows below the cloud's underside, which floats well above the water.
	float qy = px.y - (hz + LAKE.y - 22.0);
	float spread = abs(qx) / 58.0;
	if (spread < 1.0) {
		float round_off = 1.0 - spread * spread;
		float heap = 9.0 + 8.0 * noise(qx * 0.085 + 2.0 + TIME * 0.05) + 5.0 * noise(qx * 0.21 + 9.0);
		float top_y = -floor(heap * sqrt(round_off));
		// A scalloped underside, sagging a little in the middle.
		float under = floor(1.0 + 2.0 * round_off + 2.0 * noise(qx * 0.32 + TIME * 0.25));
		vec3 storm_dk = vec3(0.25, 0.26, 0.36);
		vec3 storm_m = vec3(0.39, 0.40, 0.51);
		vec3 storm_lt = vec3(0.68, 0.69, 0.78);
		if (qy >= top_y && qy <= under) {
			float depth = clamp((qy - top_y) / max(under - top_y, 1.0), 0.0, 1.0);
			float puff = noise2(vec2(qx, qy) * 0.16 + vec2(TIME * 0.03, 0.0));
			col = mix(storm_m, storm_dk, dither(clamp(depth * 0.8 + (puff - 0.5) * 0.5, 0.0, 1.0), 3.0, px));
			// Sunlit billows along the top, brightest towards the sun.
			if (qy < top_y + 1.5 || (qy < top_y + 3.0 && puff > 0.62 && qx < 10.0)) col = storm_lt;
			// Lightning, now and then, deep inside.
			float beat = floor(TIME / 2.7);
			vec2 bolt = vec2((hash(beat) - 0.5) * 60.0, top_y * 0.4);
			if (fract(TIME / 2.7) < 0.05 && hash(beat + 3.1) > 0.35 && length(vec2(qx, qy) - bolt) < 10.0) col = mix(col, vec3(0.88, 0.88, 1.0), 0.8);
			col = mix(col, haze, 0.1);
		} else if (qy > under && qy < 20.0 && spread < 0.75) {
			// Rain in slanting grey curtains, down to the water.
			if (mod(px.x - floor(qy * 0.5) + floor(TIME * 14.0), 3.0) < 1.0) col = mix(col, storm_m, 0.45 * (1.0 - qy / 22.0));
			else col = mix(col, storm_m, 0.12);
		}
		// Its shadow on the lake and the shore beneath.
		if (qy > under && qy < 30.0 && spread < 0.85) col = mix(col, storm_dk, dither(0.3 * (1.0 - spread), 3.0, px));
	}

	// --- forested ridges ----------------------------------------------------
	float rb = floor(64.0 + alt * 0.115);
	float rx2 = px.x + floor(c.x * 0.25);
	float rh = ridge_h(rx2, rb);
	if (px.y > rh || pines(vec2(rx2, px.y), 5.0, rh + 1.0, 3.0, 7.0, 11.0) > 0.5) {
		bool rim = px.y <= rh + 1.0 || ridge_h(rx2 - 2.0, rb) > rh + 1.0;
		col = ridge;
		if (hash2(floor(vec2(rx2 / 2.0, px.y / 2.0))) > 0.82) col = mix(ridge, wood, 0.7);
		if (rim) col = ridge_lt;
		col = mix(col, haze, dither(clamp((rb - px.y) / 50.0, 0.0, 1.0), 3.0, px) * 0.35);
	}
	float mist = smoothstep(rb - 30.0, rb - 6.0, px.y) * smoothstep(rb + 16.0, rb, px.y);
	col = mix(col, haze, dither(mist * (0.6 + 0.4 * noise(px.x * 0.03 + TIME * 0.05)), 4.0, px) * 0.7);

	// --- the gorge: dark mossy walls on either side, sinking fast ------------
	float gx = px.x + floor(c.x * 0.4);
	float gtop = floor(-90.0 + alt * 0.36);
	float wall_l = 112.0 + 26.0 * noise(px.y * 0.04 + 1.0) - max(0.0, gtop + 60.0 - px.y) * 0.8;
	float wall_r = 212.0 - 26.0 * noise(px.y * 0.04 + 7.0) + max(0.0, gtop + 60.0 - px.y) * 0.8;
	float top_here = gtop + 14.0 * noise(gx * 0.05) + 6.0 * noise(gx * 0.21);
	if (px.y > top_here && (gx < wall_l || gx > wall_r)) {
		col = gorge;
		if (mod(gx + floor(noise(px.y * 0.1) * 3.0), 7.0) < 1.0) col = gorge * 0.8;
		if (hash2(floor(vec2(gx / 3.0, px.y / 4.0))) > 0.86) col = mix(gorge, gorge_lt, 0.5);
		bool edge_lit = (gx < wall_l && gx > wall_l - 2.0) || px.y < top_here + 2.0;
		if (edge_lit) col = gorge_lt;
		// A thread of a waterfall down the far wall.
		if (abs(gx - 38.0) < 1.0 && px.y > top_here + 8.0) {
			col = fract((px.y - TIME * 40.0) / 9.0 + hash(gx)) < 0.6 ? vec3(0.86, 0.94, 0.98) : vec3(0.66, 0.82, 0.90);
		}
		col = mix(col, haze, 0.18);
	} else if (pines(vec2(gx, px.y), 8.0, top_here + 2.0, 6.0, 14.0, 21.0) > 0.5 && (gx < wall_l + 6.0 || gx > wall_r - 6.0)) {
		col = mix(gorge, haze, 0.1);
	}

	// --- midday light washing through the air ---------------------------------
	float g = clamp(1.0 - d / 130.0, 0.0, 1.0);
	col = mix(col, mix(sun_c, haze, 0.3), dither(g * g, 5.0, px) * 0.22);

	COLOR = vec4(col, 1.0);
}
