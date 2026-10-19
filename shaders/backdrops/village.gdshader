shader_type canvas_item;
render_mode unshaded;
// The storm village's sky and countryside, in one full-screen pass.
//
// Back to front: sky, the morning sun, a cloud deck, the far blue fells with
// the great falls pouring off the cliff to the north (where the road goes
// next), two ranks of damp green hills with fields and hedgerows, then a
// middle distance that depends on where the crew is (`zone`):
//   0 the square and 1 the old town: rooftops, chimneys, the church spire
//     and the windmill; 2 the mill pond: willows and the mill with its wheel;
//   3 the riverbank: the swollen river and the far bank's trees;
//   4 the orchard: rows of round fruit trees and a barn.
// Over it all lies low mist, and rain while it lasts.
//
// `warmth` is the village's recovery, 0..1 (tasks done / 4): a cold grey
// overcast with drizzle at 0, breaking cloud at 0.5, warm morning sunshine
// at 1, with chimney smoke and the windmill turning. Everything snaps to the
// 320x180 grid and blends with ordered dithering, like the rest of the game.

uniform vec2 cam = vec2(0.0);          // camera top-left, world pixels
uniform vec2 sun = vec2(240.0, 50.0);  // sun centre, screen pixels
uniform float warmth : hint_range(0.0, 1.0) = 0.0;
uniform float zone = 0.0;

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

float fell_h(float x) {
	float ridge = 1.0 - abs(noise(x * 0.012) * 2.0 - 1.0);
	return floor(112.0 - 40.0 * ridge - 10.0 * noise(x * 0.05));
}

// The cloud deck: dense and low at dawn, broken into fair-weather puffs later.
float cloud(vec2 p, float w) {
	float n = noise2(p * vec2(0.012, 0.045)) * 0.65 + noise2(p * vec2(0.04, 0.11)) * 0.35;
	float band = smoothstep(-6.0, 20.0, p.y) * smoothstep(mix(120.0, 74.0, w), mix(70.0, 34.0, w), p.y);
	return n * band + mix(0.32, -0.05, w) * band;
}

// A row of houses in the middle distance. Returns 0 sky, 1 wall, 2 roof,
// 3 lit window, 4 chimney.
float houses(vec2 p, float base, float seed, float w) {
	float cell = 30.0;
	float ci = floor(p.x / cell);
	float res = 0.0;
	for (int k = -1; k <= 1; k++) {
		float idx = ci + float(k);
		float h0 = hash(idx * 3.1 + seed);
		if (h0 < 0.18) continue;
		float hw = 9.0 + floor(5.0 * hash(idx * 5.3 + seed));
		float cx = (idx + 0.5) * cell + floor((hash(idx * 7.7 + seed) - 0.5) * 8.0);
		float wall_h = 10.0 + floor(10.0 * hash(idx * 2.9 + seed));
		float roof_h = 6.0 + floor(5.0 * hash(idx * 4.1 + seed));
		float top = base - wall_h;
		float dx = abs(p.x - cx);
		if (p.y >= top && p.y < base && dx <= hw) {
			res = max(res, 1.0);
			// A window or two, lit once the village is warm again.
			float wx = mod(p.x - cx + 40.0, 6.0);
			float wy = p.y - top;
			if (wx >= 2.0 && wx < 4.0 && wy >= 3.0 && wy < 5.0 && dx < hw - 2.0 && hash(idx * 9.1 + floor((p.x - cx) / 6.0)) < 0.2 + 0.6 * w) res = 3.0;
		}
		if (p.y < top && p.y >= top - roof_h && dx <= hw + 1.0 - (top - p.y) * (hw + 1.0) / roof_h * 0.9) res = 2.0;
		// The chimney.
		float chx = cx + hw * 0.5;
		if (p.y < top && p.y >= top - roof_h - 3.0 && abs(p.x - chx) < 1.5 && hash(idx * 6.6 + seed) > 0.3) res = max(res, 4.0);
	}
	return res;
}

void fragment() {
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE) - margin;
	vec2 c = floor(cam);
	float w = warmth;
	float z = floor(zone + 0.5);

	vec3 sky_top = mix(vec3(0.49, 0.53, 0.60), vec3(0.46, 0.67, 0.86), w);
	vec3 sky_hor = mix(vec3(0.71, 0.71, 0.72), vec3(1.00, 0.87, 0.66), w);
	vec3 sun_c = vec3(1.0, 0.96, 0.84);
	vec3 haze = mix(vec3(0.64, 0.66, 0.70), vec3(0.96, 0.86, 0.70), w);
	vec3 cloud_lit = mix(vec3(0.72, 0.73, 0.76), vec3(1.0, 0.97, 0.91), w);
	vec3 cloud_mid = mix(vec3(0.58, 0.60, 0.65), vec3(0.93, 0.86, 0.84), w);
	vec3 cloud_dk = mix(vec3(0.43, 0.46, 0.53), vec3(0.76, 0.72, 0.80), w);
	vec3 fell_c = mix(vec3(0.53, 0.57, 0.64), vec3(0.60, 0.66, 0.76), w);
	vec3 fell_dk = mix(vec3(0.45, 0.49, 0.56), vec3(0.50, 0.55, 0.68), w);
	vec3 hill_far = mix(vec3(0.46, 0.53, 0.52), vec3(0.62, 0.72, 0.52), w);
	vec3 hill_near = mix(vec3(0.34, 0.43, 0.38), vec3(0.45, 0.60, 0.32), w);
	vec3 hill_lit = mix(vec3(0.52, 0.58, 0.54), vec3(0.88, 0.86, 0.50), w);
	vec3 wall_c = mix(vec3(0.46, 0.47, 0.50), vec3(0.80, 0.70, 0.58), w);
	vec3 roof_c = mix(vec3(0.33, 0.33, 0.38), vec3(0.58, 0.40, 0.34), w);
	vec3 tree_c = mix(vec3(0.27, 0.35, 0.31), vec3(0.32, 0.48, 0.26), w);
	vec3 tree_lit = mix(vec3(0.38, 0.46, 0.40), vec3(0.62, 0.70, 0.34), w);
	vec3 window_c = vec3(1.0, 0.82, 0.45);

	// --- sky ---------------------------------------------------------------
	float sy = clamp((px.y + c.y * 0.03) / 140.0, 0.0, 1.0);
	vec3 col = mix(sky_top, sky_hor, dither(sy, 7.0, px));

	// --- the sun, low in the east -------------------------------------------
	float d = length(px - sun);
	float halo = clamp(1.0 - (d - 9.0) / 80.0, 0.0, 1.0) * smoothstep(0.0, 0.5, w);
	col = mix(col, sun_c, dither(halo * halo, 4.0, px) * 0.7);
	if (d < 9.0 && w > 0.15) col = mix(col, sun_c, smoothstep(0.15, 0.4, w));

	// --- the cloud deck -------------------------------------------------------
	vec2 cp = vec2(px.x + floor(c.x * 0.04) + floor(TIME * mix(2.5, 1.2, w)), px.y + floor(c.y * 0.03));
	float cl = cloud(cp, w);
	if (cl > 0.5) {
		float above = cloud(cp - vec2(0.0, 2.0), w);
		float below = cloud(cp + vec2(0.0, 3.0), w);
		vec3 cc = cloud_mid;
		if (cl > 0.72) cc = mix(cloud_mid, cloud_dk, dither(clamp((cl - 0.72) * 3.0, 0.0, 1.0), 3.0, px));
		if (below < 0.5) cc = cloud_dk;
		if (above < 0.5) cc = cloud_lit;
		// The sun shines through the thinning edges.
		float sl = clamp(1.0 - d / 90.0, 0.0, 1.0) * w;
		if (above < 0.5 && sl > 0.0) cc = mix(cc, sun_c, sl);
		col = cc;
	}

	// --- the far fells, and the falls to the north ----------------------------
	float fx = px.x + floor(c.x * 0.05);
	float fy = px.y + floor(c.y * 0.05);
	float fh = fell_h(fx);
	// The great cliff the road climbs next, with the falls pouring off it.
	float cliff_x = 330.0;
	float cliff = smoothstep(60.0, 0.0, abs(fx - cliff_x));
	fh = min(fh, floor(mix(fh, 62.0 + 4.0 * noise(fx * 0.3), cliff)));
	if (fy > fh) {
		col = fell_c;
		if (fell_h(fx + 3.0) < fh) col = fell_dk;
		// The cliff face: sheer, banded rock, darker than the fells.
		if (cliff > 0.6) {
			col = mix(fell_dk, fell_c, 0.25 * step(0.5, fract(fy / 7.0)));
			if (fx > cliff_x + 8.0) col = fell_dk * 0.92;
		}
		// The falls: a white ribbon pouring off the lip, spray at the foot.
		float fall_w = 2.5 + (fy - fh) * 0.03;
		if (abs(fx - cliff_x) < fall_w && fy < 118.0) {
			float fall = hash2(vec2(fx, floor(fy - TIME * 24.0)));
			col = mix(vec3(0.82, 0.88, 0.93), vec3(1.0), step(0.55, fall));
		}
		if (fy > 106.0 && fy < 120.0 && abs(fx - cliff_x) < 12.0 - (120.0 - fy) * 0.4) {
			col = mix(col, vec3(0.94, 0.96, 0.98), 0.6 * step(0.45, hash2(vec2(floor(fx / 2.0), floor(fy / 2.0 - TIME * 3.0)))));
		}
		col = mix(col, haze, 0.28);
	}

	// --- far hills (0.1x) and near hills (0.2x) -------------------------------
	float hx = px.x + floor(c.x * 0.1);
	float hy = px.y + floor(c.y * 0.1);
	float h1 = floor(118.0 - 14.0 * noise(hx * 0.012) - 6.0 * noise(hx * 0.04));
	if (hy > h1) {
		col = mix(hill_far, haze, 0.3);
		if (mod(floor((hy - h1) / 4.0) + floor(hx / 36.0), 2.0) < 1.0) col = mix(col, hill_lit, 0.15);
		if (hy < h1 + 1.0) col = mix(hill_lit, haze, 0.3);
		float tc = floor(hx / 19.0);
		if (hash(tc * 3.3) > 0.55 && length(vec2(hx - tc * 19.0 - 9.0, (hy - h1 + 3.0) * 1.3)) < 3.0) col = mix(hill_near, haze, 0.4);
	}
	float hx2 = px.x + floor(c.x * 0.2);
	float hy2 = px.y + floor(c.y * 0.2);
	float h2 = floor(134.0 - 16.0 * noise(hx2 * 0.009 + 3.0) - 5.0 * noise(hx2 * 0.05));
	if (hy2 > h2) {
		col = hill_near;
		if (hy2 < h2 + 2.0) col = mix(hill_near, hill_lit, 0.6);
		if (hash2(vec2(floor(hx2 / 3.0), floor(hy2 / 2.0))) > 0.94) col = mix(col, hill_lit, 0.4);
		float hedge = floor(hx2 / 53.0);
		if (hash(hedge * 1.7) > 0.45 && abs(hx2 - (hedge * 53.0 + 26.0)) < 12.0 && hy2 < h2 + 4.0 + 2.0 * noise(hx2 * 0.5)) col = mix(hill_near, tree_c, 0.6);
	}

	// --- the middle distance (0.35x), by zone -----------------------------------
	float mx = px.x + floor(c.x * 0.35);
	float my = px.y + floor(c.y * 0.35);
	float base = 150.0;
	if (z < 1.5) {
		// Rooftops of the rest of the village; a spire; the windmill.
		float hs = houses(vec2(mx, my), base, 1.0, w);
		if (hs > 0.5) {
			col = hs > 3.5 ? roof_c * 0.8 : (hs > 2.5 ? window_c : (hs > 1.5 ? roof_c : wall_c));
			col = mix(col, haze, 0.35);
		}
		// The church: a stone tower with a belfry slit and a tall slate spire.
		float spire_x = 140.0;
		vec3 stone = mix(wall_c, roof_c, 0.45);
		if (abs(mx - spire_x) < 5.0 && my > base - 34.0 && my < base) {
			col = mix(stone, haze, 0.3);
			if (mx - spire_x >= 2.0) col = mix(stone * 0.8, haze, 0.3);
			if (abs(mx - spire_x) < 1.0 && my > base - 30.0 && my < base - 25.0) col = mix(roof_c * 0.5, haze, 0.3);
		}
		if (my <= base - 34.0 && my > base - 60.0 && abs(mx - spire_x + 0.5) <= (my - (base - 60.0)) * 0.21) {
			col = mix(mx > spire_x ? roof_c * 0.8 : roof_c, haze, 0.3);
		}
		if (abs(mx - spire_x) < 0.5 && my <= base - 60.0 && my > base - 64.0) col = mix(roof_c * 0.7, haze, 0.3);
		float mill_x = 470.0;
		if (abs(mx - mill_x) < 4.0 + (my - (base - 40.0)) * 0.08 && my > base - 40.0 && my < base) col = mix(wall_c * 0.9, haze, 0.3);
		// Sails: they start turning as the village comes back to life.
		vec2 hub = vec2(mill_x, base - 38.0);
		vec2 q = vec2(mx, my) - hub;
		float ang = atan(q.y, q.x) + TIME * 0.9 * smoothstep(0.4, 0.9, w);
		float arm = abs(sin(ang * 2.0));
		if (length(q) < 18.0 && length(q) > 2.0 && arm < 0.16) col = mix(roof_c * 0.9, haze, 0.25);
	} else if (z < 2.5) {
		// Willows by the water, and the mill with its wheel.
		float ti = floor(mx / 44.0);
		for (int k = -1; k <= 1; k++) {
			float idx = ti + float(k);
			float tx = (idx + 0.5) * 44.0 + (hash(idx * 2.2) - 0.5) * 16.0;
			float r = 13.0 + 6.0 * hash(idx * 4.4);
			vec2 q = vec2(mx - tx, my - (base - 20.0 - r * 0.6));
			if (length(q * vec2(1.0, 1.3)) < r || (abs(q.x) < r * 0.9 && q.y > 0.0 && q.y < r + 8.0 * hash(floor(mx / 2.0)) && mod(mx, 2.0) < 1.0)) {
				col = mix(q.y < -r * 0.4 ? tree_lit : tree_c, haze, 0.35);
			}
		}
		float mill = 900.0;
		if (mx > mill - 20.0 && mx < mill + 20.0 && my > base - 26.0 && my < base) col = mix(wall_c, haze, 0.3);
		if (my <= base - 26.0 && my > base - 38.0 && abs(mx - mill) < 22.0 - (base - 26.0 - my) * 1.6) col = mix(roof_c, haze, 0.3);
		vec2 wq = vec2(mx - (mill + 24.0), my - (base - 10.0));
		float spoke = abs(sin(atan(wq.y, wq.x) * 4.0 + TIME * 1.5));
		if (length(wq) < 11.0 && (length(wq) > 9.0 || spoke < 0.2)) col = mix(roof_c, haze, 0.3);
	} else if (z < 3.5) {
		// The swollen river running away into the haze, the far bank's trees.
		float ry = base - 18.0;
		if (my > ry) {
			col = mix(mix(vec3(0.50, 0.50, 0.45), vec3(0.50, 0.66, 0.64), w), haze, 0.3);
			if (hash2(vec2(floor((mx + floor(TIME * 18.0)) / 7.0), my)) > 0.9) col = mix(col, sky_hor, 0.5);
		}
		float bank = floor(ry - 3.0 - 10.0 * noise(mx * 0.05));
		if (my < ry && my > bank) col = mix(tree_c, haze, 0.35);
		if (my <= bank && my > bank - 3.0 && hash(floor(mx / 3.0)) > 0.4) col = mix(tree_lit, haze, 0.35);
	} else {
		// The orchard: rows of round fruit trees, a barn among them.
		float ti = floor(mx / 26.0);
		for (int k = -1; k <= 1; k++) {
			float idx = ti + float(k);
			float tx = (idx + 0.5) * 26.0;
			vec2 q = vec2(mx - tx, my - (base - 24.0));
			if (length(q) < 10.0) {
				col = mix(q.y < -3.0 ? tree_lit : tree_c, haze, 0.35);
				if (hash2(floor(vec2(mx, my) / 2.0)) > 0.9) col = mix(vec3(0.85, 0.3, 0.25), haze, 0.4);
			}
			if (abs(q.x) < 1.5 && q.y >= 8.0 && my < base) col = mix(vec3(0.35, 0.25, 0.2), haze, 0.4);
		}
		if (abs(mx - 700.0) < 26.0 && my > base - 30.0 && my < base) col = mix(vec3(0.55, 0.3, 0.24), haze, 0.35);
	}
	if (my >= base) {
		col = mix(hill_near * 0.9, haze, 0.3);
		if (my < base + 1.0) col = mix(hill_lit, haze, 0.3);
	}

	// --- low mist, heavier while it's grey ---------------------------------------
	float mist = smoothstep(110.0, 150.0, my) * (0.5 + 0.5 * noise2(vec2(mx * 0.02 + TIME * 0.05, my * 0.1)));
	col = mix(col, haze, dither(mist * mix(0.8, 0.35, w), 4.0, px) * 0.6);

	// --- drizzle -------------------------------------------------------------------
	float rain = clamp(1.0 - w * 2.2, 0.0, 1.0);
	if (rain > 0.0) {
		float lane = floor(px.x + px.y * 0.22);
		if (hash(lane * 1.31) > 0.93 && fract((px.y + TIME * 190.0 + hash(lane) * 300.0) / 41.0) < 0.14) {
			col = mix(col, vec3(0.80, 0.84, 0.90), rain * 0.45);
		}
	}

	COLOR = vec4(col, 1.0);
}
