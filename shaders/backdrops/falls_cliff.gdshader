shader_type canvas_item;
render_mode unshaded;
// The cliff the crew climbs, drawn in world space right behind the rocks:
// the great face of sunlit sandstone, bedded and jointed and mossy, the
// waterfall pouring down its middle in three shades of moving water, the
// river sliding over the lip at the top, and at the foot the plunge pool.
// Spray boils up from the pool, and from a broad ledge halfway up, each
// cloud with a small rainbow in it.
//
// The face's outline comes in per row from `edge_tex` (left edge in red,
// right edge in green), so the code that lays out the climb knows exactly
// where the cliff is. Outside it, the backdrop shows through.

uniform sampler2D edge_tex : filter_nearest;
uniform vec2 origin = vec2(0.0);       // world position of this rect's top-left
uniform vec2 size = vec2(320.0, 1700.0);
uniform float lip_y = -1268.0;         // where the river tips over
uniform float plateau_y = -1278.0;     // the top of the cliff
uniform float pool_y = 164.0;          // the plunge pool's surface
uniform vec4 band = vec4(152.0, 200.0, 132.0, 220.0);  // falls: left/right at the lip, at the pool
uniform vec3 mist2 = vec3(176.0, -906.0, 30.0);        // the ledge halfway up: x, y, size

const vec3 W_DARK = vec3(0.36, 0.60, 0.76);
const vec3 W_MID = vec3(0.60, 0.82, 0.92);
const vec3 W_LIGHT = vec3(0.86, 0.96, 1.00);
const vec3 FOAM = vec3(1.0, 1.0, 1.0);
const vec3 MOSS = vec3(0.56, 0.68, 0.24);
const vec3 MOSS_HI = vec3(0.76, 0.81, 0.35);
const vec3 MOSS_DK = vec3(0.30, 0.43, 0.17);
const vec3 STONE_A = vec3(0.64, 0.60, 0.53);
const vec3 STONE_B = vec3(0.59, 0.55, 0.50);
const vec3 STONE_C = vec3(0.68, 0.63, 0.54);
const vec3 STONE_LIT = vec3(0.83, 0.79, 0.68);
const vec3 STONE_SHADE = vec3(0.45, 0.42, 0.40);
const vec3 CRACK = vec3(0.29, 0.26, 0.26);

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

float dither(float v, float levels, vec2 px) {
	return clamp(floor(v * levels + bayer4(px)) / levels, 0.0, 1.0);
}

vec2 edges(float row) {
	vec4 e = texelFetch(edge_tex, ivec2(0, int(row)), 0);
	return vec2(floor(e.r * 255.0 + 0.5) - 16.0, floor(e.g * 255.0 + 0.5) + 80.0);
}

// The falls' left and right edges at world height y (they spread as they drop).
vec2 falls_at(float y) {
	float t = clamp((y - lip_y) / (pool_y - lip_y), 0.0, 1.0);
	float wob = floor(sin(y * 0.05 + TIME * 0.7) * 1.2);
	return floor(vec2(mix(band.x, band.z, t), mix(band.y, band.w, t))) + vec2(wob, -wob);
}

// Falling water: long streaks sliding down at slightly different speeds per
// column, picked from three shades, with foam frothing along the edges.
vec3 water_at(vec2 wp, vec2 f, float speed) {
	float u = (wp.x - f.x) / max(f.y - f.x, 1.0);
	float col_id = wp.x;
	float s = speed * (0.85 + 0.35 * hash(col_id * 1.37));
	float len = 10.0 + 22.0 * hash(col_id * 2.71);
	float v = fract((wp.y - TIME * s) / len + hash(col_id * 0.91));
	float rope = noise(wp.x * 0.35 + floor(wp.y / 60.0) * 0.3);
	vec3 base = rope > 0.55 ? W_MID : W_DARK;
	vec3 c = v < 0.18 ? W_LIGHT : (v < 0.55 ? base : (rope > 0.3 ? W_MID : W_DARK));
	if (v < 0.05 && hash(col_id * 4.1) > 0.5) c = FOAM;
	float edge = min(u, 1.0 - u) * (f.y - f.x);
	if (edge < 2.0 + 2.0 * noise(wp.y * 0.2 - TIME * 3.0)) c = fract(wp.y * 0.5 + hash(col_id)) < 0.7 ? FOAM : W_LIGHT;
	// The midday sun glinting off the water: a little four-point star that
	// winks out as fast as it came, sliding down with the falls.
	vec2 gp = vec2(wp.x, wp.y - floor(TIME * 90.0));
	vec2 gc = floor(gp / vec2(9.0, 13.0));
	vec2 gs = gc * vec2(9.0, 13.0) + floor(vec2(hash(gc.x * 3.1 + gc.y * 7.7), hash(gc.x * 5.3 + gc.y * 1.9)) * vec2(7.0, 11.0)) + 1.0;
	float wink = fract(TIME * 1.3 + hash(gc.x * 1.7 + gc.y * 4.3));
	if (hash(gc.x * 9.1 + gc.y * 2.3) > 0.82 && wink < 0.18) {
		vec2 d = abs(gp - gs);
		if (d.x + d.y < 0.5) c = vec3(1.0);
		else if (wink < 0.09 && d.x + d.y < 1.5 && min(d.x, d.y) < 0.5) c = mix(c, vec3(1.0), 0.8);
	}
	return c;
}

// A cloud of spray rising from `at`, `spread` wide and `height` tall, with a
// small rainbow arching through it (radius `bow`).
vec4 spray(vec2 wp, vec4 outc, vec2 at, float spread0, float height, float bow) {
	float rise = at.y - wp.y;
	float spread = spread0 + max(rise, 0.0) * 0.5;
	float k = exp(-pow((wp.x - at.x) / spread, 2.0)) * smoothstep(height, 0.0, rise) * smoothstep(-24.0, 6.0, rise);
	if (k < 0.02) return outc;
	float boil = noise2(vec2(wp.x * 0.06, (wp.y + TIME * 14.0) * 0.08)) * 0.6 + noise2(vec2(wp.x * 0.15 - TIME * 0.4, (wp.y + TIME * 22.0) * 0.2)) * 0.4;
	float m = clamp(k * (0.35 + boil), 0.0, 1.0);
	float a = dither(m * 0.95, 4.0, wp) * 0.85;
	if (a <= 0.0) return outc;
	float r = length(wp - vec2(at.x - 6.0, at.y + bow * 0.5));
	float ri = r - bow;
	vec3 mc = vec3(1.0);
	if (ri >= 0.0 && ri < 6.0 && wp.y < at.y - 4.0) {
		int bi = int(ri);
		vec3 rb = bi == 0 ? vec3(0.62, 0.48, 0.86) : bi == 1 ? vec3(0.42, 0.62, 0.92) : bi == 2 ? vec3(0.50, 0.82, 0.50) : bi == 3 ? vec3(1.0, 0.90, 0.40) : bi == 4 ? vec3(1.0, 0.66, 0.36) : vec3(0.94, 0.42, 0.40);
		mc = mix(vec3(1.0), rb, 0.75);
		a = max(a, dither(k * 0.9, 3.0, wp) * 0.8);
	}
	return outc.a > 0.0 ? vec4(mix(outc.rgb, mc, a), 1.0) : vec4(mc, a);
}

void fragment() {
	vec2 lp = floor(UV * size);
	vec2 wp = origin + lp;
	vec2 e = edges(lp.y);
	vec4 outc = vec4(0.0);

	bool face = wp.x >= e.x && wp.x <= e.y;
	if (face) {
		// --- the rock face: layered sandstone, split into blocks by joints --------
		// Beds of rock stacked like the pages of a book, gently wavy, some
		// split in two; vertical joints cut each bed into blocks, staggered
		// from bed to bed. Every block is sunlit along its top and west side.
		// The beds wander: their lines are warped so no two look alike.
		float warp = floor((noise2(vec2(wp.x * 0.018, wp.y * 0.012)) - 0.5) * 16.0);
		float band_h = 28.0;
		float sy = wp.y + warp;
		float bi = floor(sy / band_h);
		float by = mod(sy, band_h);
		float split = 9.0 + floor(hash(bi * 5.1) * 12.0);
		bool two = hash(bi * 2.3) > 0.45;
		bool lower = two && by >= split;
		float bed = lower ? by - split : by;
		float bed_id = bi * 2.0 + (lower ? 1.0 : 0.0);
		float bed_h = two ? (lower ? band_h - split : split) : band_h;
		// Short joints across each bed (some missing, so blocks merge), and
		// long cracks running down through many beds.
		float jw = 16.0 + floor(hash(bed_id * 3.7) * 26.0);
		float jx = wp.x + floor(hash(bed_id * 1.9) * jw) + floor(noise(wp.y * 0.3 + bed_id) * 3.0);
		float bk = floor(jx / jw);
		float bx = mod(jx, jw);
		bool joint = hash2(vec2(bk * 1.3, bed_id)) > 0.3;
		float lx = wp.x + floor(noise(wp.y * 0.045) * 7.0);
		float li = floor(lx / 31.0);
		bool long_crack = mod(lx, 31.0) < 1.0 && hash(li * 7.7) > 0.5 && noise(wp.y * 0.008 + li * 3.0) > 0.45;
		float tone = hash2(vec2(bk, bed_id));
		vec3 c = tone < 0.33 ? STONE_A : (tone < 0.7 ? STONE_B : STONE_C);
		// Broad sunlit buttresses and shady recesses, and mottling within.
		float buttress = noise(wp.x * 0.03 + 7.0) * 0.7 + noise2(wp * 0.01) * 0.3;
		c *= 0.88 + 0.18 * dither(buttress, 3.0, wp);
		if (noise2(wp * vec2(0.16, 0.32)) > 0.62) c *= 0.93;
		float sp = hash2(wp);
		if (sp > 0.95) c *= 0.86;
		else if (sp < 0.025) c = mix(c, STONE_LIT, 0.5);
		// Lit tops and west faces, shaded undersides and east faces, dark joints.
		if (bed < 1.0) c = mix(STONE_LIT, c, step(0.75, noise(wp.x * 0.3 + bed_id)) * 0.6);
		else if (bed < 2.0) c = mix(c, STONE_LIT, 0.35);
		else if (bed > bed_h - 2.0) c = mix(c, STONE_SHADE, 0.8);
		if (joint && bed >= 1.0) {
			if (bx < 1.0) c = CRACK;
			else if (bx < 2.0) c = mix(c, STONE_LIT, 0.35);
			else if (bx > jw - 2.0 && bed >= 2.0) c = mix(c, STONE_SHADE, 0.55);
			// Weathered, rounded corners.
			if (bx < 2.0 && bed < 2.0) c = STONE_SHADE;
		}
		if (long_crack) c = CRACK;
		else if (mod(lx, 31.0) < 2.0 && hash(li * 7.7) > 0.5 && noise(wp.y * 0.008 + li * 3.0) > 0.45) c = mix(c, STONE_LIT, 0.3);
		// Pits and pockets worn into the stone.
		vec2 pc = floor(wp / vec2(9.0, 7.0));
		vec2 po = pc * vec2(9.0, 7.0) + floor(vec2(hash2(pc) * 6.0, hash2(pc + 3.1) * 4.0)) + 1.0;
		if (hash2(pc * 1.7) > 0.88) {
			if (wp == po || wp == po + vec2(1.0, 0.0)) c = CRACK;
			else if (wp == po + vec2(0.0, 1.0) || wp == po + vec2(1.0, 1.0)) c = mix(c, STONE_LIT, 0.4);
		}
		// Moss and grass along some bed tops, with ragged fringes hanging off.
		float mossy = noise(wp.x * 0.07 + bed_id * 3.1);
		if (mossy > 0.55 && bed < 2.0) c = bed < 1.0 ? MOSS_HI : MOSS;
		float fringe = floor(hash(floor(wp.x) + bed_id * 13.0) * 5.0);
		if (mossy > 0.6 && bed >= 2.0 && bed < 2.0 + fringe && hash(floor(wp.x / 2.0) * 1.7 + bed_id) > 0.4) c = MOSS_DK;
		// Water stains streaking down from some joints.
		if (hash(floor(wp.x / 2.0) * 0.37) > 0.94 && noise(wp.y * 0.015 + wp.x) > 0.45 && bx > 1.0) c *= 0.82;
		// Wet, dark, lush rock beside the falls.
		vec2 f = falls_at(wp.y);
		float near_f = min(abs(wp.x - f.x), abs(wp.x - f.y));
		if (wp.y > lip_y && near_f < 16.0) {
			float wet = 1.0 - near_f / 16.0;
			c = mix(c, c * vec3(0.66, 0.74, 0.82), dither(wet, 3.0, wp));
			if (noise2(wp * 0.15) > 0.6 && near_f > 3.0) c = mix(MOSS_DK, MOSS, step(0.7, hash2(wp)));
			if (hash2(wp + floor(TIME * 4.0)) > 0.995) c = W_LIGHT;
		}
		// Sunlit rim on the west edge, deep shade on the east edge.
		if (wp.x < e.x + 2.0) c = mix(c, STONE_LIT, 0.7);
		if (wp.x > e.y - 3.0) c = mix(c, STONE_SHADE, 0.7);
		// Grass wherever the cliff's outline steps out and leaves a top: the
		// summit, the plateau, and every crag along the edges.
		vec2 e1 = edges(lp.y - 1.0);
		vec2 e3 = edges(lp.y - 3.0);
		bool open1 = lp.y < 1.0 || wp.x < e1.x || wp.x > e1.y;
		bool open3 = lp.y < 3.0 || wp.x < e3.x || wp.x > e3.y;
		if (open1) c = MOSS_HI;
		else if (open3) c = hash2(wp) > 0.3 ? MOSS : MOSS_DK;
		outc = vec4(c, 1.0);

		// --- the falls -----------------------------------------------------------
		if (wp.y >= lip_y && wp.x >= f.x && wp.x <= f.y) {
			vec3 w = water_at(wp, f, 96.0);
			// The lip: water bending over the edge, bright where it catches the sun.
			float below = wp.y - lip_y;
			if (below < 3.0) w = below < 1.0 ? FOAM : W_LIGHT;
			else if (below < 7.0 && fract((wp.x + floor(TIME * 8.0)) / 5.0) < 0.4) w = W_LIGHT;
			outc = vec4(w, 1.0);
		} else if (wp.y >= lip_y && near_f < 1.0) {
			outc = vec4(c * 0.55, 1.0);
		}
		// The river sliding toward the lip from across the plateau.
		vec2 f0 = falls_at(lip_y);
		if (wp.y >= plateau_y && wp.y < lip_y && wp.x >= f0.x - 2.0 && wp.x <= f0.y + 2.0) {
			float k = (wp.y - plateau_y) / max(lip_y - plateau_y, 1.0);
			float rip = fract((wp.x * 0.5 + floor(wp.y) * 7.0) / 9.0 + TIME * 0.6 * (0.5 + k));
			vec3 w = rip < 0.25 ? W_LIGHT : (k < 0.4 ? W_DARK : W_MID);
			outc = vec4(w, 1.0);
		}
	}

	// --- the plunge pool -------------------------------------------------------
	if (wp.y >= pool_y) {
		float depth = wp.y - pool_y;
		vec2 f = falls_at(pool_y);
		float mid = (f.x + f.y) * 0.5;
		float half_w = (f.y - f.x) * 0.5;
		float dx = abs(wp.x - mid);
		vec3 c = mix(W_MID, W_DARK * 0.85, dither(clamp(depth / 40.0, 0.0, 1.0), 4.0, wp));
		float dir = mod(depth, 2.0) < 1.0 ? 1.0 : -1.0;
		float ripple = hash2(vec2(floor((wp.x + floor(TIME * 7.0) * dir) / 6.0), depth));
		if (ripple > 0.82) c = W_LIGHT;
		// Churning white water where the falls land.
		if (dx < half_w + 10.0 - depth * 0.7 && hash2(vec2(floor(wp.x / 2.0), floor(wp.y / 2.0)) + floor(TIME * 9.0)) > 0.35) c = FOAM;
		if (depth < 1.0) c = W_LIGHT;
		outc = vec4(c, 1.0);
	}

	// --- spray: a cloud of mist boiling up from the pool, and a smaller one
	// where the falls crash onto the broad ledge halfway up ------------------
	vec2 fp = falls_at(pool_y);
	outc = spray(wp, outc, vec2((fp.x + fp.y) * 0.5, pool_y), 50.0, 110.0, 92.0);
	outc = spray(wp, outc, mist2.xy, mist2.z, mist2.z * 1.6, mist2.z * 1.15);

	COLOR = outc;
}
