shader_type canvas_item;
render_mode unshaded;
// Level 2, the Destroyed Forest, behind the path: a night storm over a
// smashed wood, and the dawn that ends it.
//
// Back to front: an indigo sky, the storm deck rolling overhead (lit amber
// from inside by lightning, glowing over a mark that is about to be struck),
// a low ridge of snapped pines, three ranks of broken trunks (hazy, then
// dark with torn branches hanging and fallen trunks leaning, then huge
// near silhouettes with embers in their splits), the far layer of rain, and
// ground mist. `dawn` breaks the clouds, warms the sky, raises a low sun
// and thins the forest away to show the valley and a village on its hill.
// Everything snaps to the 320x180 grid and blends with ordered dithering.

uniform vec2 cam = vec2(0.0);           // camera top-left, world pixels
uniform vec2 sun = vec2(250.0, 120.0);  // the dawn sun, screen pixels
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float flash_x = 160.0;          // where the bolt lit the clouds (screen x)
uniform float far_flash : hint_range(0.0, 1.0) = 0.0;
uniform float far_x = 160.0;
uniform vec2 warn = vec2(160.0, 0.0);   // screen x of a mark about to be struck, and how soon
uniform float dawn : hint_range(0.0, 1.0) = 0.0;
uniform float forest : hint_range(0.0, 1.0) = 1.0;
uniform float village_x = 180.0;        // screen x of the village on its hill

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

// Heavy storm cloud: big slow masses with ragged smaller lumps.
float cloud(vec2 p) {
	return noise2(p * vec2(0.012, 0.04)) * 0.55 + noise2(p * vec2(0.035, 0.09)) * 0.3 + noise2(p * vec2(0.09, 0.2)) * 0.15;
}

// A rank of broken trunks standing on `base`. Returns 1 inside one, and
// sets `edge` to -1/1 on its left/right outline column (0 elsewhere).
float broken(vec2 p, float cell, float wmin, float wmax, float base, float hmin, float hmax, float seed, float density, out float edge) {
	edge = 0.0;
	float ci = floor(p.x / cell);
	for (int k = -1; k <= 1; k++) {
		float idx = ci + float(k);
		if (hash(idx * 1.71 + seed) > density) continue;
		float w = floor(mix(wmin, wmax, hash(idx * 2.33 + seed)));
		float lean = (hash(idx * 5.13 + seed) - 0.5) * 0.45 * step(0.55, hash(idx * 9.71 + seed));
		float top = base - mix(hmin, hmax, hash(idx * 3.77 + seed));
		float cx = (idx + 0.2 + 0.6 * hash(idx * 7.31 + seed)) * cell + floor((base - p.y) * lean);
		float rel = p.x - (cx - floor(w * 0.5));
		if (rel < 0.0 || rel >= w) continue;
		// A ragged, splintered break, one side standing taller.
		float side = hash(idx * 4.4 + seed) > 0.5 ? rel / w : 1.0 - rel / w;
		float jag = floor(hash(floor(rel) + idx * 13.1 + seed) * 4.0) + floor(side * side * mix(4.0, 16.0, hash(idx * 6.6 + seed)));
		if (p.y < top + jag) continue;
		if (rel < 1.0) edge = -1.0;
		if (rel >= w - 1.0) edge = 1.0;
		return 1.0;
	}
	return 0.0;
}

// Torn branches hanging down out of the broken canopy.
float hanging(vec2 p, float cell, float seed, float density) {
	float ci = floor(p.x / cell);
	for (int k = -1; k <= 1; k++) {
		float idx = ci + float(k);
		if (hash(idx * 2.9 + seed) > density) continue;
		float x0 = (idx + 0.3 + 0.4 * hash(idx * 8.1 + seed)) * cell;
		float len = mix(40.0, 120.0, hash(idx * 3.3 + seed));
		float slope = (hash(idx * 6.1 + seed) - 0.5) * 0.7;
		float y = p.y + 30.0;
		if (y < 0.0 || y > len) continue;
		float sway = floor(sin(TIME * 0.8 + idx) * (y / len) * 1.5 + 0.5);
		float x = x0 + floor(y * slope) + sway;
		float thick = y < len * 0.5 ? 1.0 : 2.0;
		if (p.x >= x && p.x < x + thick) return 1.0;
		// Twigs and clumps of dead leaves near the end.
		if (y > len * 0.55 && hash2(floor(vec2(p.x - x, y) / 2.0) + idx) > 0.62 && abs(p.x - x) < 5.0 - (len - y) * 0.06) return 1.0;
	}
	return 0.0;
}

// Fallen trunks lying slantwise at the foot of a rank.
float fallen(vec2 p, float cell, float base, float seed, float density) {
	float ci = floor(p.x / cell);
	for (int k = -1; k <= 1; k++) {
		float idx = ci + float(k);
		if (hash(idx * 4.7 + seed) > density) continue;
		float x0 = (idx + 0.1 * hash(idx * 5.5 + seed)) * cell;
		float len = mix(50.0, 100.0, hash(idx * 2.1 + seed));
		float rise = mix(0.2, 0.55, hash(idx * 7.7 + seed)) * (hash(idx * 1.3 + seed) > 0.5 ? 1.0 : -1.0);
		float t = (p.x - x0) / len;
		if (t < 0.0 || t > 1.0) continue;
		float yc = base - (rise > 0.0 ? t : 1.0 - t) * abs(rise) * len;
		float th = mix(4.0, 7.0, hash(idx * 9.9 + seed));
		if (abs(p.y - yc) < th * 0.5) return 1.0;
	}
	return 0.0;
}

void fragment() {
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE) - margin;
	vec2 c = floor(cam);
	float d = dawn;
	vec3 amber = vec3(1.0, 0.76, 0.48);

	// Light inside the clouds: the last bolt, a far flash, a mark about to go.
	float lit = flash * clamp(1.0 - abs(px.x - flash_x) / 170.0, 0.0, 1.0);
	lit = max(lit, far_flash * 0.75 * clamp(1.0 - length(vec2(px.x - far_x, (px.y - 30.0) * 1.6)) / 120.0, 0.0, 1.0));
	float flick = 0.75 + 0.25 * step(0.5, fract(TIME * 13.0));
	float glow_w = warn.y * flick * clamp(1.0 - length(vec2((px.x - warn.x) * 0.9, px.y - 10.0)) / 72.0, 0.0, 1.0);

	// --- sky: indigo overhead, a smouldering violet glow along the horizon ------
	vec3 n_top = vec3(0.06, 0.055, 0.14);
	vec3 n_mid = vec3(0.13, 0.105, 0.23);
	vec3 n_hor = vec3(0.33, 0.2, 0.33);
	vec3 d_top = vec3(0.26, 0.23, 0.44);
	vec3 d_mid = vec3(0.72, 0.45, 0.52);
	vec3 d_hor = vec3(1.00, 0.75, 0.50);
	float sy = clamp((px.y + c.y * 0.04) / 165.0, 0.0, 1.0);
	vec3 night = sy < 0.5 ? mix(n_top, n_mid, dither(sy / 0.5, 6.0, px)) : mix(n_mid, n_hor, dither((sy - 0.5) / 0.5, 6.0, px));
	vec3 day = sy < 0.55 ? mix(d_top, d_mid, dither(sy / 0.55, 6.0, px)) : mix(d_mid, d_hor, dither((sy - 0.55) / 0.45, 6.0, px));
	vec3 col = mix(night, day, dither(d, 6.0, px));
	// Lightning lights the whole sky from behind for an instant.
	col = mix(col, mix(vec3(0.62, 0.42, 0.42), amber, sy), dither(lit * 0.55, 4.0, px));

	// The last stars, glimpsed as the clouds part.
	float st = hash2(px + floor(c * 0.02));
	if (d > 0.2 && d < 0.95 && st > 0.996 && px.y < 70.0 && sin(TIME * 2.0 + st * 900.0) > -0.4) {
		col = mix(col, vec3(1.0, 0.95, 0.88), 0.8 * (1.0 - d));
	}

	// The dawn sun, low over the far hills.
	float sd = length(px - sun);
	vec3 sun_c = vec3(1.0, 0.93, 0.72);
	if (d > 0.0) {
		float halo = clamp(1.0 - (sd - 9.0) / 95.0, 0.0, 1.0);
		col = mix(col, vec3(1.0, 0.82, 0.55), dither(halo * halo * d, 4.0, px) * 0.85);
		if (sd < 9.0 && d > 0.3) col = mix(col, sun_c, smoothstep(0.3, 0.6, d));
	}

	// --- the storm deck: rolling masses, lit edges, warm undersides --------------
	vec2 cp = vec2(px.x + floor(c.x * 0.04) + floor(TIME * 3.0), px.y + floor(c.y * 0.03));
	float cover = mix(0.4, 0.57, d);
	float reach = smoothstep(150.0, 40.0, px.y + 34.0 * d);
	float cl = cloud(cp) * reach;
	vec3 c_body = mix(vec3(0.17, 0.145, 0.28), vec3(0.5, 0.36, 0.48), d);
	vec3 c_deep = mix(vec3(0.11, 0.095, 0.2), vec3(0.38, 0.27, 0.4), d);
	vec3 c_top = mix(vec3(0.3, 0.26, 0.44), vec3(1.0, 0.8, 0.62), d);
	vec3 c_under = mix(vec3(0.27, 0.16, 0.25), vec3(1.0, 0.64, 0.42), d);
	if (cl > cover) {
		float depth = clamp((cl - cover) / 0.22, 0.0, 1.0);
		vec3 cc = mix(c_body, c_deep, dither(depth, 3.0, px));
		float above = cloud(cp - vec2(0.0, 2.0)) * smoothstep(150.0, 40.0, px.y - 2.0 + 34.0 * d);
		float below = cloud(cp + vec2(0.0, 3.0)) * smoothstep(150.0, 40.0, px.y + 3.0 + 34.0 * d);
		if (above <= cover) cc = c_top;
		else if (below <= cover && depth > 0.2) cc = mix(cc, c_under, d > 0.0 ? clamp(1.0 - sd / 220.0, 0.3, 1.0) : 0.55);
		cc = mix(cc, amber, dither(lit * (0.45 + 0.55 * (1.0 - depth)), 4.0, px) * 0.9);
		cc = mix(cc, vec3(1.0, 0.62, 0.32), dither(glow_w * (1.0 - depth * 0.5), 4.0, px) * 0.85);
		col = cc;
	} else {
		col = mix(col, vec3(0.9, 0.5, 0.3), dither(glow_w * 0.35, 3.0, px));
	}
	// Ragged scud racing under the deck.
	vec2 cp2 = vec2(px.x + floor(c.x * 0.08) + floor(TIME * 9.0), px.y * 1.4 + floor(c.y * 0.05) + 40.0);
	float scud = cloud(cp2 * 1.3) * smoothstep(118.0, 30.0, px.y) * smoothstep(0.0, 18.0, px.y);
	if (scud > 0.6 + d * 0.15) {
		vec3 sc = mix(c_deep, c_body, 0.5);
		sc = mix(sc, amber, dither(lit * 0.6, 3.0, px) * 0.7);
		col = scud > 0.66 + d * 0.15 ? sc : mix(col, sc, 0.5);
	}

	// --- a ridge of snapped pines far off (0.05x) --------------------------------
	vec3 haze = mix(vec3(0.27, 0.19, 0.32), vec3(0.8, 0.56, 0.55), d);
	haze = mix(haze, amber, lit * 0.35);
	vec3 ridge_c = mix(vec3(0.19, 0.14, 0.26), vec3(0.5, 0.36, 0.44), d);
	float rx = px.x + floor(c.x * 0.05);
	float ry = px.y + floor(c.y * 0.05);
	float rh = floor(120.0 - 16.0 * noise(rx * 0.013) - 7.0 * noise(rx * 0.05));
	float pine = floor(rx / 6.0);
	float stub = hash(pine * 3.1) > 0.4 ? floor(hash(pine * 1.7) * 9.0) + 2.0 : 0.0;
	if (ry > rh || (abs(mod(rx, 6.0) - 3.0) < 1.0 && ry > rh - stub)) {
		col = mix(ridge_c, haze, 0.3);
		if (d > 0.0 && ry < rh + 1.0) col = mix(col, vec3(1.0, 0.7, 0.45), 0.5 * d);
	}

	// --- the far valley and the village on its hill (dawn) ---------------------
	if (forest < 0.99) {
		float open_k = 1.0 - forest;
		float vx = px.x + floor(c.x * 0.1);
		float vy = px.y + floor(c.y * 0.08);
		float hill = floor(134.0 - 16.0 * noise(vx * 0.02) - 10.0 * clamp(1.0 - abs(px.x - village_x - 50.0) / 120.0, 0.0, 1.0));
		vec3 hill_c = mix(vec3(0.30, 0.24, 0.36), vec3(0.62, 0.46, 0.48), d);
		if (vy > hill) {
			col = mix(col, hill_c, open_k);
			if (vy < hill + 1.0) col = mix(col, vec3(1.0, 0.74, 0.5), 0.6 * d * open_k);
		}
		// Roofs on the hill: little gables, a bell tower, warm windows.
		float hx = px.x - village_x;
		float hb = 128.0;
		vec3 house_c = mix(vec3(0.2, 0.16, 0.24), vec3(0.4, 0.28, 0.34), d);
		for (int i = 0; i < 6; i++) {
			float fi = float(i);
			float rcx = fi * 17.0 + hash(fi * 3.7) * 6.0;
			float rw = 6.0 + floor(hash(fi * 1.9) * 5.0);
			float rht = 6.0 + floor(hash(fi * 5.3) * 5.0);
			float dx = abs(hx - rcx);
			float roof_top = hb - rht - (rw - dx);
			if (dx < rw && px.y > roof_top && px.y < hb + 2.0) {
				vec3 house = house_c;
				// Missing shingles: the storm got here too.
				if (px.y < hb - rht + 2.0 && hash2(vec2(hx, px.y)) > 0.8) house = mix(house, col, 0.5);
				if (px.y > hb - rht + 3.0 && px.y < hb - rht + 5.0 && abs(dx - 2.0) < 1.0) house = vec3(1.0, 0.78, 0.4);
				col = mix(col, house, open_k);
			}
		}
		float tower = abs(hx - 54.0);
		if (tower < 3.0 && px.y > hb - 26.0 && px.y < hb + 2.0) col = mix(col, house_c, open_k);
		if (tower < 4.0 - (hb - 26.0 - px.y) && px.y <= hb - 26.0 && px.y > hb - 31.0) col = mix(col, house_c, open_k);
		// Chimney smoke, back at last.
		float smoke_x = hx - 23.0 - (hb - 14.0 - px.y) * 0.3 - sin(px.y * 0.2 + TIME) * 1.5;
		if (abs(smoke_x) < 1.5 && px.y < hb - 14.0 && px.y > hb - 44.0 && hash2(vec2(floor(px.y / 2.0) - floor(TIME * 4.0), 1.0)) > 0.35) {
			col = mix(col, vec3(0.85, 0.78, 0.8), 0.45 * open_k * d);
		}
	}

	// --- far broken trunks (0.14x), hazy ----------------------------------------
	float e;
	float mist0 = smoothstep(80.0, 140.0, px.y);
	vec2 a = vec2(px.x + floor(c.x * 0.14), px.y + floor(c.y * 0.12));
	vec3 rank_a = mix(vec3(0.2, 0.15, 0.27), vec3(0.46, 0.32, 0.42), d);
	if (broken(a, 11.0, 2.0, 4.0, 150.0, 40.0, 92.0, 3.0, 0.8 * forest, e) > 0.5) {
		col = mix(rank_a, haze, 0.25 * mist0);
		if (e != 0.0) col = mix(col, amber, 0.4 * lit);
	}
	float mist1 = smoothstep(92.0, 128.0, a.y) * smoothstep(168.0, 132.0, a.y);
	col = mix(col, haze, dither(mist1 * (0.5 + 0.5 * noise(a.x * 0.02 + TIME * 0.06)), 4.0, px) * 0.6);

	// --- the far rain -------------------------------------------------------------
	float rain = 1.0 - d;
	vec2 rp = px + floor(c * 0.4);
	float lane = rp.x + floor(rp.y / 2.0);
	float lh = hash(lane * 0.913);
	if (lh > 1.0 - 0.16 * rain) {
		float per = 40.0 + floor(hash(lane * 2.7) * 40.0);
		float v = mod(rp.y - TIME * 240.0 + hash(lane * 4.1) * per, per);
		if (v < 4.0) col = mix(col, mix(vec3(0.46, 0.46, 0.64), amber, lit), 0.4 * rain);
	}

	// --- broken trunks (0.28x): torn branches, fallen trunks ---------------------
	vec2 b = vec2(px.x + floor(c.x * 0.28), px.y + floor(c.y * 0.24));
	vec3 rank_b = mix(vec3(0.115, 0.09, 0.17), vec3(0.32, 0.21, 0.29), d);
	if (fallen(b, 83.0, 168.0, 11.0, 0.55 * forest) > 0.5) col = mix(rank_b, haze, 0.15);
	if (broken(b, 27.0, 4.0, 9.0, 176.0, 50.0, 140.0, 17.0, 0.85 * forest, e) > 0.5) {
		col = rank_b;
		vec3 rim = mix(mix(vec3(0.26, 0.19, 0.33), amber, lit), vec3(1.0, 0.7, 0.45), d);
		bool toward = d > 0.0 ? e > 0.0 : (lit > 0.05 ? (flash_x > px.x ? e > 0.0 : e < 0.0) : e < 0.0);
		if (e != 0.0 && toward) col = mix(col, rim, 0.65);
	}
	if (hanging(b, 47.0, 5.0, 0.5 * forest) > 0.5) col = rank_b;

	// --- ground mist ---------------------------------------------------------------
	float mist2 = smoothstep(118.0, 172.0, b.y) * (0.4 + 0.6 * noise2(vec2(b.x * 0.015 + TIME * 0.05, b.y * 0.06)));
	col = mix(col, mix(haze, vec3(0.32, 0.26, 0.4), 0.4), dither(mist2, 4.0, px) * 0.55);

	// --- huge near trunks (0.5x), embers glinting in their splits ----------------
	vec2 nn = vec2(px.x + floor(c.x * 0.5), px.y + floor(c.y * 0.45));
	vec3 rank_c = mix(vec3(0.05, 0.042, 0.08), vec3(0.2, 0.13, 0.18), d);
	if (broken(nn, 97.0, 12.0, 21.0, 230.0, 120.0, 230.0, 29.0, 0.7 * forest, e) > 0.5) {
		col = rank_c;
		if (e != 0.0) col = mix(col, mix(vec3(0.17, 0.13, 0.24), vec3(0.9, 0.6, 0.4), d), 0.5);
		col = mix(col, amber * 0.6, lit * 0.3 * abs(e));
		// A lightning split down the trunk, a few embers still alive in it.
		float split = floor(nn.x / 97.0);
		float sx = mod(nn.x, 97.0) - (0.2 + 0.6 * hash(split * 7.31 + 29.0)) * 97.0;
		float wob = floor(sin(nn.y * 0.25 + split) * 1.5);
		if (hash(split * 2.2) > 0.45 && nn.y > 70.0 && nn.y < 125.0 && abs(sx - 1.0 - wob) < 1.0) {
			col = vec3(0.025, 0.02, 0.04);
			float g = hash2(vec2(floor(nn.y / 2.0), split));
			if (g > 0.86) col = sin(TIME * 2.3 + g * 40.0) > 0.0 ? vec3(1.0, 0.6, 0.26) : vec3(0.6, 0.24, 0.12);
		}
	}
	if (hanging(nn, 71.0, 41.0, 0.45 * forest) > 0.5) col = rank_c;

	// --- lightning lights everything for an instant -------------------------------
	col = mix(col, vec3(1.0, 0.92, 0.78), dither(flash * 0.3, 3.0, px));

	COLOR = vec4(col, 1.0);
}
