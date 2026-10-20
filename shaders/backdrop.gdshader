shader_type canvas_item;
render_mode unshaded;
// The whole world behind the branches, in one full-screen pass.
//
// Back to front: sky, stars, sun, clouds, birds, snowy mountains, two ranks of
// misty pines, the lake (with mirrored pines and a glittering sun path), the
// sun's glow washing through the haze, backlit jungle trunks, drifting mist,
// the leafy canopy roof with glinting flecks, near silhouette trunks, and the
// glowing forest floor far below.
//
// `tod` runs the day from golden afternoon (0) to sunset (0.5) to dusk (1).
// `canopy` thins the jungle away, `lake` raises the water into view,
// `hills` swaps the pine ranks for rolling green plains, `front` brings a
// black storm wall in from the east, and `storm` / `flash` darken the sky,
// streak it with rain and light it up. Everything snaps to the
// 320x180 grid and blends with ordered dithering, like an 8-bit background.

uniform vec2 cam = vec2(0.0);          // camera top-left, world pixels
uniform vec2 sun = vec2(70.0, 26.0);   // sun centre, screen pixels
uniform float tod : hint_range(0.0, 1.0) = 0.0;
uniform float canopy : hint_range(0.0, 1.0) = 1.0;
uniform float lake : hint_range(0.0, 1.0) = 0.0;
uniform float storm : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float hills : hint_range(0.0, 1.0) = 0.0;
uniform float front : hint_range(0.0, 1.0) = 0.0;
uniform float aurora : hint_range(0.0, 1.0) = 0.0;  // the northern lights over the lake at dusk
uniform float night : hint_range(0.0, 1.0) = 0.0;   // deep blue night falling (the cabin's woods)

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

// Afternoon -> sunset -> dusk.
vec3 k3(vec3 a, vec3 s, vec3 d, float t) {
	return t < 0.5 ? mix(a, s, t * 2.0) : mix(s, d, t * 2.0 - 1.0);
}

float cloud_at(vec2 p) {
	float n = noise2(p * vec2(0.016, 0.055)) * 0.7 + noise2(p * vec2(0.05, 0.13)) * 0.3;
	return n * smoothstep(6.0, 26.0, p.y) * smoothstep(84.0, 46.0, p.y);
}

float mountain_h(float x) {
	float ridge = 1.0 - abs(noise(x * 0.011) * 2.0 - 1.0);
	return floor(120.0 - 58.0 * ridge - 12.0 * noise(x * 0.05));
}

// A rank of tiered pine silhouettes standing on `base`. 1.0 if p is inside one.
float pines(vec2 p, float cell, float base, float hmin, float hmax, float seed) {
	if (p.y > base - 1.0) return 1.0;
	float ci = floor(p.x / cell);
	for (int k = -1; k <= 1; k++) {
		float idx = ci + float(k);
		float cx = (idx + 0.2 + 0.6 * hash(idx * 7.31 + seed)) * cell;
		float h = mix(hmin, hmax, hash(idx * 3.17 + seed));
		float dx = abs(p.x - cx);
		float tier = step(2.5, mod(p.y - base, 5.0));
		if (dx < 1.0 && p.y >= base - h - 2.0) return 1.0; // the leader
		if (p.y >= base - h + dx * (2.0 + 0.9 * tier)) return 1.0;
	}
	return 0.0;
}

void fragment() {
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE) - margin;
	vec2 c = floor(cam);
	float t = tod;

	vec3 sky_top = k3(vec3(1.00, 0.92, 0.70), vec3(0.93, 0.55, 0.50), vec3(0.16, 0.13, 0.29), t);
	vec3 sky_hor = k3(vec3(0.99, 0.77, 0.48), vec3(1.00, 0.63, 0.29), vec3(0.80, 0.37, 0.33), t);
	vec3 sun_c   = k3(vec3(1.00, 0.98, 0.86), vec3(1.00, 0.90, 0.58), vec3(1.00, 0.66, 0.42), t);
	vec3 haze    = k3(vec3(0.96, 0.79, 0.56), vec3(0.95, 0.57, 0.37), vec3(0.44, 0.29, 0.41), t);
	vec3 mount   = k3(vec3(0.80, 0.70, 0.67), vec3(0.72, 0.46, 0.47), vec3(0.31, 0.23, 0.37), t);
	vec3 snow    = k3(vec3(1.00, 0.97, 0.91), vec3(1.00, 0.81, 0.67), vec3(0.80, 0.58, 0.62), t);
	vec3 pine_fa = k3(vec3(0.68, 0.67, 0.51), vec3(0.60, 0.41, 0.37), vec3(0.25, 0.19, 0.31), t);
	vec3 pine_c  = k3(vec3(0.41, 0.48, 0.34), vec3(0.37, 0.26, 0.26), vec3(0.13, 0.12, 0.21), t);
	vec3 trunk   = k3(vec3(0.47, 0.33, 0.24), vec3(0.30, 0.18, 0.16), vec3(0.11, 0.09, 0.15), t);
	vec3 rim     = k3(vec3(1.00, 0.81, 0.49), vec3(1.00, 0.63, 0.31), vec3(0.76, 0.39, 0.33), t);
	vec3 leaf    = k3(vec3(0.33, 0.41, 0.21), vec3(0.27, 0.23, 0.16), vec3(0.08, 0.09, 0.13), t);
	vec3 leaf_hi = k3(vec3(0.71, 0.73, 0.31), vec3(0.86, 0.56, 0.25), vec3(0.36, 0.25, 0.28), t);
	vec3 floor_c = k3(vec3(0.25, 0.31, 0.16), vec3(0.21, 0.16, 0.12), vec3(0.06, 0.07, 0.11), t);
	vec3 glow_c  = k3(vec3(1.00, 0.91, 0.46), vec3(1.00, 0.71, 0.33), vec3(0.96, 0.93, 0.52), t);
	vec3 water_c = k3(vec3(0.36, 0.52, 0.52), vec3(0.42, 0.30, 0.36), vec3(0.09, 0.10, 0.20), t);
	vec3 abyss   = k3(vec3(0.17, 0.13, 0.08), vec3(0.13, 0.08, 0.07), vec3(0.04, 0.04, 0.08), t);

	// --- sky ---------------------------------------------------------------
	float sy = clamp((px.y + c.y * 0.04) / 150.0, 0.0, 1.0);
	vec3 col = mix(sky_top, sky_hor, dither(sy, 7.0, px));
	float sh = hash2(px + floor(c * 0.02));
	if (t > 0.6 && sh > 0.995 && px.y < 110.0 && sin(TIME * 2.0 + sh * 900.0) > -0.3) {
		col = mix(col, vec3(1.0, 0.95, 0.86), smoothstep(0.6, 0.9, t));
	}

	// --- the northern lights, out over the lake at dusk ---------------------
	if (aurora > 0.0 && px.y < 120.0) {
		float ax = px.x + floor(c.x * 0.03);
		float tt = TIME * 0.35;
		float hem = 58.0 + 12.0 * sin(ax * 0.011 + tt * 0.6) + 6.0 * sin(ax * 0.031 - tt * 0.9);
		float up = hem - px.y;
		if (up > -2.0 && up < 56.0) {
			float rays = smoothstep(0.32, 0.9, noise(ax * 0.42 + tt * 1.3) * 0.65 + noise(ax * 0.11 - tt * 0.4) * 0.35);
			float fall = 1.0 - up / 56.0;
			float a = rays * fall * fall * aurora;
			vec3 ac = mix(vec3(0.30, 0.95, 0.60), vec3(0.62, 0.42, 0.98), smoothstep(8.0, 40.0, up));
			col = mix(col, col + ac * 0.8, dither(clamp(a, 0.0, 1.0), 5.0, px));
		}
	}

	// --- sun ---------------------------------------------------------------
	float d = length(px - sun);
	float halo = clamp(1.0 - (d - 10.0) / 75.0, 0.0, 1.0);
	col = mix(col, sun_c, dither(halo * halo, 4.0, px) * 0.8);
	if (d < 10.0 + t * 5.0) col = sun_c;

	// --- clouds: puffy, lit from the sun side on top -------------------------
	vec2 cp = vec2(px.x + floor(c.x * 0.05) + floor(TIME * 1.5), px.y + floor(c.y * 0.04));
	if (cloud_at(cp) > 0.5) {
		vec3 sky_here = mix(sky_top, sky_hor, sy);
		vec3 body = mix(sky_here, vec3(1.0, 0.97, 0.92), 0.45 * (1.0 - t * 0.8));
		col = cloud_at(cp + vec2(0.0, 3.0)) < 0.5 ? mix(sky_here, haze, 0.35) : body;
		if (cloud_at(cp - vec2(0.0, 2.0)) < 0.5) col = mix(body, sun_c, 0.6 * (1.0 - t * 0.5));
	}

	// --- a lazy V of birds ---------------------------------------------------
	if (storm < 0.5 && t < 0.9) {
		for (int i = 0; i < 5; i++) {
			float fi = float(i);
			vec2 b = floor(vec2(mod(TIME * 13.0 - c.x * 0.05, 620.0) - 120.0 - abs(fi - 2.0) * 7.0,
				36.0 + abs(fi - 2.0) * 3.0 + sin(TIME * 0.7) * 3.0));
			vec2 q = px - b - vec2(fi * 3.0 - 6.0, 0.0);
			float flap = step(0.0, sin(TIME * 9.0 + fi * 1.7));
			if ((abs(q.x) == 1.0 && q.y == -flap) || (q.x == 0.0 && q.y == 0.0)) col = mix(trunk, sky_top, 0.25);
		}
	}

	// --- snowy mountains (0.06x) ---------------------------------------------
	float mx = px.x + floor(c.x * 0.06);
	float my = px.y + floor(c.y * 0.06);
	float mh = mountain_h(mx);
	if (my > mh) {
		col = mountain_h(mx + 3.0) < mh ? mix(mount, pine_fa, 0.3) : mount;  // shadowed east faces
		if (mh < 76.0 && my < mh + 2.0 + 8.0 * noise(mx * 0.13) * smoothstep(80.0, 60.0, mh)) {
			col = mountain_h(mx + 3.0) < mh ? mix(snow, mount, 0.4) : snow;   // snow on the high peaks only
		}
		col = mix(col, haze, 0.25);
	}

	// --- far pines (0.13x), then a band of mist ------------------------------
	vec2 fp = vec2(px.x + floor(c.x * 0.13), px.y + floor(c.y * 0.12));
	// A thin, hazy forest of distant trunks behind the far pines.
	float dx_ = px.x + floor(c.x * 0.1);
	float di = floor(dx_ / 9.0);
	float dw = 1.0 + floor(2.0 * hash(di * 4.1));
	// (Only under the jungle: over open plains or a lake they would stand in
	// the sky like posts.)
	if (canopy > 0.3 && hills < 0.5 && mod(dx_, 9.0) < dw && hash(di * 2.9) > 0.25 && px.y > 20.0) col = mix(col, mix(pine_fa, haze, 0.5), 0.75);
	if (pines(fp, 9.0, 126.0, 14.0, 34.0, 1.0) > 0.5) col = mix(pine_fa, haze, 0.25);
	float mist1 = smoothstep(96.0, 122.0, fp.y) * smoothstep(150.0, 124.0, fp.y);
	col = mix(col, haze, dither(mist1 * (0.55 + 0.45 * noise(fp.x * 0.02 + TIME * 0.05)), 4.0, px) * 0.6);

	// --- rolling plains (0.16x and 0.3x): fields, hedgerows and lone trees ----
	if (hills > 0.0) {
		vec3 hill_far = k3(vec3(0.62, 0.70, 0.40), vec3(0.62, 0.48, 0.34), vec3(0.22, 0.20, 0.30), t);
		vec3 hill_near = k3(vec3(0.45, 0.60, 0.25), vec3(0.47, 0.38, 0.22), vec3(0.14, 0.15, 0.20), t);
		vec3 hill_lit = k3(vec3(0.78, 0.82, 0.40), vec3(0.95, 0.66, 0.36), vec3(0.36, 0.28, 0.34), t);
		float hx = px.x + floor(c.x * 0.16);
		float hy = px.y + floor(c.y * 0.12);
		float h1 = floor(112.0 - 18.0 * noise(hx * 0.011) - 7.0 * noise(hx * 0.037) + 26.0 * (1.0 - hills));
		if (hy > h1) {
			col = mix(hill_far, haze, 0.35);
			if (mod(floor((hy - h1) / 5.0) + floor(hx / 40.0), 2.0) < 1.0) col = mix(col, hill_lit, 0.18); // fields
			if (hy < h1 + 1.0) col = mix(hill_lit, haze, 0.3);
		}
		float tree_cell = floor(hx / 23.0);
		float tcx = tree_cell * 23.0 + 11.0;
		float th = h1 - 1.0;
		if (hash(tree_cell * 3.3) > 0.6 && length(vec2(hx - tcx, (hy - th + 4.0) * 1.2)) < 3.5) col = mix(hill_near, haze, 0.45);
		float hx2 = px.x + floor(c.x * 0.3);
		float hy2 = px.y + floor(c.y * 0.24);
		float h2 = floor(140.0 - 22.0 * noise(hx2 * 0.008 + 3.0) - 6.0 * noise(hx2 * 0.05) + 40.0 * (1.0 - hills));
		if (hy2 > h2) {
			col = hill_near;
			if (hy2 < h2 + 2.0) col = mix(hill_near, hill_lit, 0.7);
			if (hash2(vec2(floor(hx2 / 3.0), floor(hy2 / 2.0))) > 0.93) col = mix(col, hill_lit, 0.5); // flowers in the grass
			float hedge = floor(hx2 / 61.0);
			if (hash(hedge * 1.7) > 0.5 && abs(hx2 - (hedge * 61.0 + 30.0)) < 10.0 && hy2 < h2 + 5.0 + 3.0 * noise(hx2 * 0.4)) col = mix(hill_near, trunk, 0.4);
		}
	}

	// --- near pines (0.22x), rim-lit on the sun side --------------------------
	vec2 np = vec2(px.x + floor(c.x * 0.22), px.y + floor(c.y * 0.2));
	float in_pine = hills > 0.5 ? 0.0 : pines(np, 14.0, 136.0, 26.0, 56.0, 9.0);
	if (in_pine > 0.5) {
		col = pine_c;
		vec2 toward = normalize(sun - px + vec2(0.001));
		if (pines(np + floor(toward * 1.6 + 0.5), 14.0, 136.0, 26.0, 56.0, 9.0) < 0.5) col = mix(pine_c, rim, 0.55);
	}

	// --- a closer rank of tall, dark pines (0.32x) -----------------------------
	vec2 cp3 = vec2(px.x + floor(c.x * 0.32), px.y + floor(c.y * 0.28));
	if (hills < 0.5 && pines(cp3, 19.0, 150.0, 40.0, 78.0, 23.0) > 0.5) {
		col = mix(pine_c, trunk, 0.45);
		vec2 toward3 = normalize(sun - px + vec2(0.001));
		if (pines(cp3 + floor(toward3 * 1.6 + 0.5), 19.0, 150.0, 40.0, 78.0, 23.0) < 0.5) col = mix(col, rim, 0.45);
	}

	// --- the lake: rises into view as `lake` grows ---------------------------
	float wy = floor(mix(250.0, 134.0, lake) - c.y * 0.2);
	if (px.y >= wy) {
		float depth = clamp((px.y - wy) / 46.0, 0.0, 1.0);
		float my2 = clamp((2.0 * wy - px.y + c.y * 0.04) / 150.0, 0.0, 1.0);
		vec3 refl = mix(sky_top, sky_hor, dither(my2, 7.0, px));
		if (pines(vec2(np.x, 136.0 - (px.y - wy)), 14.0, 136.0, 26.0, 56.0, 9.0) > 0.5) refl = pine_c;
		col = mix(refl, water_c, 0.35 + depth * 0.4);
		float row = px.y - wy;
		float dir = mod(row, 2.0) < 1.0 ? 1.0 : -1.0;
		float ripple = hash2(vec2(floor((px.x + floor(TIME * 6.0) * dir) / 7.0), row));
		if (ripple > 0.86) col = mix(col, sky_hor, 0.55);
		float path = 5.0 + row * 0.6;
		if (abs(px.x - sun.x) < path && ripple > 0.55 && t < 0.92) col = mix(col, sun_c, 0.85);
		if (row < 1.0) col = mix(col, sun_c, 0.5);
	}

	// --- sunlight pouring through the haze (backlights everything in front) ---
	float g = clamp(1.0 - d / (120.0 + t * 50.0), 0.0, 1.0);
	col = mix(col, mix(sun_c, haze, 0.25), dither(g * g, 5.0, px) * 0.8 * (1.0 - storm));

	// --- jungle trunks (0.3x): they thin out as the canopy opens ---------------
	float tx = px.x + floor(c.x * 0.3);
	float ty = px.y + floor(c.y * 0.3);
	float ti = floor(tx / 26.0);
	for (int k = -1; k <= 1; k++) {
		float idx = ti + float(k);
		if (hash(idx * 5.7) > canopy) continue;
		float w = floor(4.0 + 8.0 * hash(idx * 2.3));
		float left = floor((idx + 0.15 + 0.5 * hash(idx * 9.1)) * 26.0);
		if (tx >= left && tx < left + w && px.y < wy + 2.0) {
			float sx = left - floor(c.x * 0.3) + w * 0.5;
			col = mix(trunk, haze, 0.4 * (1.0 - g));
			bool lit_side = sun.x < sx ? tx < left + 1.5 : tx >= left + w - 1.5;
			if (lit_side) col = mix(col, rim, 0.7);
		}
	}

	// --- drifting mist -----------------------------------------------------
	float mist2 = smoothstep(70.0, 125.0, ty) * smoothstep(185.0, 140.0, ty) * noise2(vec2(tx * 0.012 + TIME * 0.04, ty * 0.05));
	col = mix(col, haze, dither(mist2, 4.0, px) * 0.4);

	// --- canopy roof (0.55x) with sun-glints in the leaves --------------------
	float rx = px.x + floor(c.x * 0.55);
	float ry = px.y + floor(c.y * 0.5);
	float gap = smoothstep(0.55, 0.8, noise(rx * 0.012));
	float sway = floor(sin(TIME * 0.7 + rx * 0.05) * 1.2);
	// As the canopy thins it draws back far enough that even a camera at the
	// very top of a level (and a window taller than 16:9) never sees its edge.
	float h3 = floor((mix(38.0, 8.0, gap) + 14.0 * noise(rx * 0.045) + 3.0 * step(0.55, hash(floor(rx / 3.0)))) * canopy - (1.0 - canopy) * 96.0) + sway;
	if (canopy > 0.01 && ry < h3) {
		float fl = hash2(floor(vec2(rx, ry) / 2.0));
		col = noise2(vec2(rx, ry) * 0.09) > 0.6 ? mix(leaf, leaf_hi, 0.35) : leaf;
		if (fl > 0.93) col = leaf_hi;
		if (fl > 0.985 && sin(TIME * 3.0 + fl * 400.0) > 0.0) col = mix(leaf_hi, sun_c, 0.8);
		if (ry > h3 - 2.0) col = leaf_hi;
	}
	float vine = hash(floor(rx / 7.0));
	if (canopy > 0.3 && vine > 0.86 && mod(rx, 7.0) < 1.0 && ry >= h3 && ry < h3 + 18.0 + vine * 40.0) col = leaf;

	// --- near silhouette trunks (0.6x), framing the jungle --------------------
	float nx = px.x + floor(c.x * 0.6);
	float ni = floor(nx / 120.0);
	for (int k = -1; k <= 1; k++) {
		float idx = ni + float(k);
		if (hash(idx * 3.9) > canopy - 0.2) continue;
		float w = floor(16.0 + 10.0 * hash(idx * 1.7));
		float left = floor((idx + 0.2 + 0.5 * hash(idx * 4.4)) * 120.0);
		if (nx >= left && nx < left + w) {
			col = trunk * 0.7;
			float sx = left - floor(c.x * 0.6) + w * 0.5;
			bool lit_side = sun.x < sx ? nx < left + 2.0 : nx >= left + w - 2.0;
			if (lit_side) col = mix(trunk, rim, 0.6);
			if (hash2(vec2(floor(nx / 2.0), floor(px.y / 6.0))) > 0.9) col = mix(col, leaf, 0.6); // moss
		}
	}

	// --- forest floor far below (0.75x): glowing grass and red toadstools -----
	float fx = px.x + floor(c.x * 0.75);
	float fy = px.y + floor(c.y * 0.75);
	float h4 = floor(166.0 + 10.0 * noise(fx * 0.035) + 3.0 * step(0.5, hash(floor(fx / 2.0))) + (1.0 - canopy) * 40.0);
	if (fy > h4 && px.y < wy && hills < 0.5) {
		col = fy < h4 + 2.0 ? mix(leaf_hi, floor_c, 0.3) : floor_c;
		float hh = hash2(vec2(fx, fy));
		if (fy < h4 + 7.0 && hh > 0.92) col = glow_c;
		float shroom = hash(floor(fx / 23.0) * 1.3);
		float sxm = floor(fx / 23.0) * 23.0 + 11.0;
		if (shroom > 0.6 && abs(fx - sxm) < 2.0 && fy > h4 - 1.0 && fy < h4 + 2.0) {
			col = (fy == h4 && fx == sxm) ? vec3(1.0, 0.95, 0.88) : vec3(0.85, 0.2, 0.16);
		}
		col = mix(col, abyss, dither(clamp((fy - h4 - 6.0) / 40.0, 0.0, 1.0), 3.0, px));
	}

	// --- the storm front: a towering wall of cloud rolling in from the east ---
	// Billowing lumps along its face, an anvil leaning out over the top, lit
	// rims on the billows, a darker core, and a curtain of rain beneath it.
	if (front > 0.0) {
		float y = px.y;
		float lump = 24.0 * noise(y * 0.03 + TIME * 0.12) + 11.0 * noise(y * 0.09 - TIME * 0.25) + 4.0 * noise(y * 0.33);
		float anvil = 150.0 * smoothstep(64.0, 4.0, y) * (0.6 + 0.4 * noise(px.x * 0.02 + TIME * 0.05));
		float edge = mix(470.0, 110.0, front) + lump - anvil;
		float d = px.x - edge;
		if (d > 0.0 && y < 150.0 - 30.0 * noise(px.x * 0.02)) {
			float depth = clamp(d / 70.0, 0.0, 1.0);
			vec3 rim_c = vec3(0.50, 0.52, 0.60);
			vec3 body = vec3(0.20, 0.20, 0.27);
			vec3 core = vec3(0.07, 0.07, 0.10);
			vec3 cc = mix(body, core, dither(depth, 3.0, px));
			if (d < 2.0) cc = rim_c;
			else if (d < 5.0) cc = mix(body, rim_c, 0.5);
			// The tops of the billows inside catch a little light.
			float bill = noise2(vec2(px.x * 0.045 + TIME * 0.05, px.y * 0.06));
			float bill_up = noise2(vec2(px.x * 0.045 + TIME * 0.05, (px.y - 2.0) * 0.06));
			if (bill > 0.6 && bill_up <= 0.6) cc = mix(cc, rim_c, 0.6);
			col = mix(col, cc, dither(clamp(front * 1.6, 0.0, 1.0), 4.0, px));
		} else if (d > -20.0 && y >= 120.0) {
			// Rain falling out of the cloud base in grey sheets.
			float sheet = step(0.5, noise(px.x * 0.15 + y * 0.05 - TIME * 3.0));
			col = mix(col, vec3(0.30, 0.31, 0.38), front * 0.5 * sheet * clamp((d + 20.0) / 20.0, 0.0, 1.0));
		}
	}

	// --- weather -------------------------------------------------------------
	if (storm > 0.0) {
		float l = dot(col, vec3(0.3, 0.5, 0.2));
		col = mix(col, vec3(0.13, 0.16, 0.22) + l * 0.35, storm * 0.8);
		float lane = floor(px.x + px.y * 0.3);
		if (hash(lane * 1.31) > 0.9 && fract((px.y + TIME * 230.0 + hash(lane) * 300.0) / 34.0) < 0.18) {
			col = mix(col, vec3(0.62, 0.68, 0.78), storm * 0.7);
		}
	}
	col = mix(col, vec3(0.9, 0.92, 1.0), flash * 0.75);

	// --- night ---------------------------------------------------------------
	// Dusk deepening into a blue night: everything keeps its light and dark,
	// only cooler and lower, the northern lights still green over it.
	if (night > 0.0) {
		float l = dot(col, vec3(0.3, 0.55, 0.15));
		float green = max(col.g - max(col.r, col.b), 0.0);
		vec3 nc = vec3(0.09, 0.11, 0.24) + l * vec3(0.32, 0.40, 0.70) + vec3(0.0, green * 1.6, green * 0.8);
		col = mix(col, nc, dither(night, 4.0, px) * 0.9);
	}

	COLOR = vec4(col, 1.0);
}
