shader_type canvas_item;
render_mode unshaded;
// The crystal cave behind the path, in one full-screen pass. It sits on its
// own canvas layer, so the world's darkness and lights never reach it: it is
// dark by itself, and shines along with the crystals through `flash`.
//
// Back to front: the cavern wall with its strata, a cathedral of huge
// crystal spires far off, crystal dust glinting in the walls, hanging and
// standing columns of rock, nearer crystal clusters with their halos, and
// mist over the abyss. World-locked on top of that: the giants' doorway
// with misty morning daylight at the start, and the cave mouth at the end,
// opening onto a warm afternoon over the forest and the lake far below.
//
// `flash` (0..1, already stepped) is the brightest crystal light near the
// camera, `charge` the glow gathering before the next one, `dead` dims the
// crystals in the deep where they have gone dark, and `morning` / `warm`
// let daylight in at the doorway and the mouth. Everything snaps to the
// 320x180 grid and blends with ordered dithering.

uniform vec2 cam = vec2(0.0);          // camera top-left, world pixels
uniform vec2 sun = vec2(250.0, 40.0);  // the sun outside the mouth, screen pixels
uniform float tod : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float dead : hint_range(0.0, 1.0) = 0.0;
uniform float morning : hint_range(0.0, 1.0) = 0.0;
uniform float warm : hint_range(0.0, 1.0) = 0.0;
uniform vec3 door = vec3(30.0, 20.0, 120.0);    // world: doorway's inner edge x, lintel y, floor y
uniform vec2 mouth = vec2(3880.0, 92.0);        // world: where the opening starts, and its floor

const vec2 RES = vec2(320.0, 180.0);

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

// A hexagonal crystal standing on `foot` (pointing up; flip `up` to hang it
// from the roof), `w` wide and `h` tall, leaning by `tilt`.
// 0 outside, 1 the lit face, 2 the face toward us, 3 the shadow face.
float prism(vec2 p, vec2 foot, float w, float h, float tilt, float up) {
	vec2 r = p - foot;
	r.y = -r.y * up;
	float c = cos(-tilt);
	float s = sin(-tilt);
	float u = r.x * c - r.y * s;
	float v = r.x * s + r.y * c;
	float hw = w * 0.5;
	float tip = w * 0.9;
	if (abs(u) > hw || v < 0.0 || v > h - tip * abs(u) / hw) return 0.0;
	float third = hw / 3.0;
	if (v > h - tip) return u < -third * 0.5 ? 1.0 : (u < third ? 2.0 : 3.0);
	if (u < -third) return 1.0;
	if (u <= third) return 2.0;
	return 3.0;
}

vec3 crystal_col(float face, float glow) {
	vec3 lit = vec3(0.36, 0.62, 0.95);
	vec3 front = vec3(0.17, 0.34, 0.68);
	vec3 shade = vec3(0.08, 0.15, 0.36);
	vec3 c = face < 1.5 ? lit : (face < 2.5 ? front : shade);
	return c * glow;
}

// The light falling on the cavern at this pixel: a dim cold ambience (darker
// low down, where the path runs), the crystals' flash, misty daylight
// through the door and warm afternoon light from the mouth. Quantised with
// ordered dithering so it lands in hard 8-bit steps.
vec3 light_at(vec2 px, vec2 w, float sy) {
	vec3 l = vec3(0.10, 0.105, 0.17) * mix(1.0, 0.32, smoothstep(0.3, 0.62, sy)) * (1.0 - dead * 0.35);
	l += vec3(0.30, 0.48, 0.85) * dither(flash, 3.0, px) * (1.0 - dead * 0.3);
	float near_door = clamp(1.0 - (w.x - door.x) / 320.0, 0.0, 1.0);
	l += vec3(0.62, 0.68, 0.70) * morning * dither(near_door * near_door, 5.0, px);
	float near_mouth = clamp(1.0 - (mouth.x - w.x) / 520.0, 0.0, 1.0);
	l += vec3(1.05, 0.74, 0.46) * warm * dither(near_mouth * near_mouth * (0.4 + 0.6 * smoothstep(-80.0, 60.0, w.y)), 6.0, px);
	return l;
}

void fragment() {
	vec2 px = floor(UV * RES);
	vec2 c = floor(cam);
	vec2 w = px + c;                          // this pixel in world space
	float sy = clamp(px.y / 180.0, 0.0, 1.0);
	vec3 L = light_at(px, w, sy);

	// The crystals glow by themselves: faintly in the dark, fully in a flash.
	float glow_dim = 0.13 * (1.0 - dead * 0.75);
	float shine = max(flash, charge * 0.4);
	float glow = mix(glow_dim, 1.0, shine);

	// --- the cavern wall, in long layers of slate ------------------------------
	vec2 bp = vec2(px.x + floor(c.x * 0.08), px.y + floor(c.y * 0.06));
	float strata = noise2(vec2(bp.x * 0.02, bp.y * 0.16 + noise(bp.x * 0.01) * 3.0));
	vec3 rock = vec3(0.30, 0.31, 0.37);
	if (strata > 0.62) rock = vec3(0.40, 0.41, 0.47);
	else if (strata < 0.25) rock = vec3(0.21, 0.22, 0.27);
	if (hash2(floor(bp / vec2(3.0, 1.0))) > 0.93) rock *= 0.8;   // grit
	vec3 col = rock * L;

	// --- a cathedral of huge crystal spires, far off (0.12x) -------------------
	vec2 sp = vec2(px.x + floor(c.x * 0.12), px.y + floor(c.y * 0.1));
	float si = floor(sp.x / 74.0);
	for (int k = -1; k <= 1; k++) {
		float idx = si + float(k);
		float hgt = 70.0 + 110.0 * hash(idx * 3.1);
		float wid = 12.0 + 14.0 * hash(idx * 7.7);
		float tilt = (hash(idx * 5.3) - 0.5) * 0.5;
		vec2 foot = vec2((idx + 0.5) * 74.0 + (hash(idx * 1.9) - 0.5) * 30.0, 214.0);
		float f = prism(sp, foot, wid, hgt, tilt, 1.0);
		if (f > 0.0) col = crystal_col(f, glow * 0.55) + crystal_col(f, 0.5) * L * 0.6;
		// And their twins hanging from the roof.
		if (hash(idx * 9.2) > 0.45) {
			vec2 roof = vec2((idx + 0.2) * 74.0 + 20.0 * hash(idx * 4.4), -12.0);
			float g = prism(sp, roof, wid * 0.8, hgt * 0.55, -tilt, -1.0);
			if (g > 0.0) col = crystal_col(g, glow * 0.5) + crystal_col(g, 0.5) * L * 0.6;
		}
	}

	// --- crystal dust glinting in the walls (0.1x) -----------------------------
	vec2 gp = vec2(px.x + floor(c.x * 0.1), px.y + floor(c.y * 0.08));
	float gh = hash2(floor(gp / 3.0));
	if (gh > 0.986 && mod(gp.x, 3.0) < 1.0 && mod(gp.y, 3.0) < 1.0) {
		float tw = step(0.2, sin(TIME * (1.5 + gh * 3.0) + gh * 400.0));
		col = mix(col, vec3(0.6, 0.85, 1.0), (0.25 + 0.6 * shine) * tw * (1.0 - sy * 0.6));
	}

	// --- columns of rock: stalactites from the roof, stalagmites from below (0.25x)
	vec2 cp = vec2(px.x + floor(c.x * 0.25), px.y + floor(c.y * 0.2));
	float ci = floor(cp.x / 58.0);
	vec3 column = vec3(0.16, 0.16, 0.2);
	vec3 column_lit = vec3(0.42, 0.43, 0.5);
	for (int k = -1; k <= 1; k++) {
		float idx = ci + float(k);
		float cx = (idx + 0.5) * 58.0 + (hash(idx * 2.7) - 0.5) * 24.0;
		float half_w = 7.0 + 9.0 * hash(idx * 6.1);
		float len = 30.0 + 60.0 * hash(idx * 8.3);
		float dy = cp.y + 6.0;
		float wobble = 2.0 * noise(cp.y * 0.2 + idx);
		float hw = half_w * (1.0 - dy / len);
		if (abs(cp.x - cx) < hw + wobble && dy < len) {
			col = (cp.x - cx < -hw + wobble + 1.5 ? column_lit : column) * L;
		}
		float up = 222.0 - cp.y;
		float glen = 26.0 + 50.0 * hash(idx * 4.9);
		float gx = cx + 21.0;
		float gw = half_w * 0.9 * (1.0 - up / glen);
		if (abs(cp.x - gx) < gw + wobble && up < glen && up > 0.0) {
			col = (cp.x - gx < -gw + wobble + 1.5 ? column_lit : column) * L * 0.8;
		}
	}

	// --- nearer crystal clusters on the walls, with their halos (0.35x) ---------
	vec2 np = vec2(px.x + floor(c.x * 0.35), px.y + floor(c.y * 0.3));
	float ni = floor(np.x / 140.0);
	for (int k = -1; k <= 1; k++) {
		float idx = ni + float(k);
		if (hash(idx * 3.3) < 0.35) continue;
		vec2 foot = vec2((idx + 0.5) * 140.0 + (hash(idx * 7.1) - 0.5) * 60.0, 40.0 + 70.0 * hash(idx * 5.5));
		float hang = hash(idx * 2.2) > 0.6 ? -1.0 : 1.0;
		float size = 0.7 + 0.6 * hash(idx * 8.8);
		// A halo of light round the cluster while it shines.
		float hd = length(np - foot - vec2(0.0, -14.0 * size * hang));
		float halo = clamp(1.0 - hd / (46.0 * size), 0.0, 1.0);
		col = mix(col, vec3(0.3, 0.55, 0.9), dither(halo * halo, 3.0, px) * 0.35 * shine * (1.0 - dead));
		for (int j = 0; j < 3; j++) {
			float fj = float(j) - 1.0;
			float f = prism(np, foot + vec2(fj * 6.0 * size, 0.0), (7.0 - abs(fj) * 2.0) * size, (30.0 - abs(fj) * 12.0) * size, fj * 0.45, hang);
			if (f > 0.0) col = crystal_col(f, glow * 0.8) + crystal_col(f, 0.5) * L * 0.6;
		}
	}

	// --- mist over the abyss -------------------------------------------------
	float mist = smoothstep(120.0, 178.0, px.y) * noise2(vec2(w.x * 0.012 + TIME * 0.05, px.y * 0.06));
	col = mix(col, vec3(0.3, 0.34, 0.42) * L + vec3(0.04, 0.07, 0.13) * shine, dither(mist, 3.0, px) * 0.5);
	col = mix(col, vec3(0.006, 0.006, 0.012), dither(smoothstep(140.0, 186.0, px.y), 3.0, px) * 0.8);

	// --- the giants' doorway: misty morning daylight at the start ---------------
	if (morning > 0.0 && w.x < door.x && w.y > door.y - 8.0) {
		// The giants' misty forest outside: pale haze, huge soft trunks
		// fading into it, ferns at their feet.
		vec3 mist_c = vec3(0.70, 0.76, 0.74);
		vec3 trunk_c = vec3(0.42, 0.48, 0.47);
		vec3 o = mix(vec3(0.80, 0.84, 0.80), mist_c, dither(smoothstep(door.y, door.z, w.y), 4.0, px));
		float tx = w.x * 0.6 + floor(c.x * 0.4);
		if (mod(tx + 5.0, 26.0) < 9.0) o = mix(o, trunk_c, 0.5 + 0.2 * step(mod(tx + 5.0, 26.0), 2.0));
		if (mod(w.x + 3.0, 19.0) < 3.0) o = mix(o, trunk_c * 0.9, 0.7);
		if (w.y > door.z - 10.0 + 3.0 * noise(w.x * 0.5)) o = vec3(0.36, 0.44, 0.32);
		col = mix(col, o, morning);
	}

	// --- the cave mouth: a warm afternoon over the forest and the lake ---------
	float edge = mouth.x + 10.0 * noise(w.y * 0.08) - 6.0 * noise(w.y * 0.3);
	if (warm > 0.0 && w.x > edge && w.y < mouth.y + 2.0) {
		vec2 o = vec2(px.x + floor(c.x * 0.1), px.y + floor(c.y * 0.12));
		float oy = w.y - mouth.y;                       // 0 at the floor, negative above
		vec3 sky_top = vec3(0.98, 0.80, 0.55);
		vec3 sky_hor = vec3(1.0, 0.70, 0.42);
		vec3 haze = vec3(0.86, 0.62, 0.50);
		vec3 o_col = mix(sky_top, sky_hor, dither(clamp((oy + 140.0) / 90.0, 0.0, 1.0), 6.0, px));
		// The sun, low and golden, with its halo.
		float d = length(px - sun);
		o_col = mix(o_col, vec3(1.0, 0.95, 0.80), dither(clamp(1.0 - (d - 8.0) / 50.0, 0.0, 1.0), 4.0, px) * 0.75);
		if (d < 8.0) o_col = vec3(1.0, 0.98, 0.9);
		// A long ridge of hazy blue hills across the valley.
		float hill = floor(-58.0 - 12.0 * noise(o.x * 0.02) - 5.0 * noise(o.x * 0.09));
		if (oy > hill) {
			o_col = mix(vec3(0.56, 0.50, 0.60), haze, 0.3);
			if (oy < hill + 1.0) o_col = mix(o_col, sky_hor, 0.5);
		}
		// The lake below them, glittering in a path under the sun, and on its
		// far shore a tiny cabin with its lamp lit.
		float lake_y = hill + 6.0;
		if (oy > lake_y) {
			o_col = mix(vec3(0.34, 0.50, 0.66), sky_hor, dither(clamp(1.0 - (oy - lake_y) / 14.0, 0.0, 1.0), 3.0, px) * 0.45);
			float r = hash2(vec2(floor((px.x + floor(TIME * 5.0) * (mod(px.y, 2.0) < 1.0 ? 1.0 : -1.0)) / 5.0), px.y));
			if (r > 0.86) o_col = mix(o_col, sky_top, 0.55);
			if (abs(px.x - sun.x) < 3.0 + (oy - lake_y) * 0.7 && r > 0.45) o_col = vec3(1.0, 0.93, 0.76);
		}
		float hx = o.x - (floor(mouth.x * 0.1) + 232.0);
		if (hx >= 0.0 && hx < 5.0 && oy >= lake_y - 3.0 && oy < lake_y) {
			o_col = vec3(0.30, 0.24, 0.26);
			if (oy == lake_y - 3.0 && (hx < 1.0 || hx > 3.0)) o_col = mix(vec3(0.56, 0.50, 0.60), haze, 0.3);
			if (hx == 2.0 && oy == lake_y - 1.0) o_col = vec3(1.0, 0.84, 0.42);
		}
		// The sunny forest down the slope: rounded crowns lit gold on top,
		// darker in the hollows between them.
		float fo = o.x * 1.6 + floor(c.x * 0.1);
		float wave = abs(sin(fo * 0.11 + noise(fo * 0.03) * 3.0));
		float crown = floor(-14.0 - 10.0 * wave - 5.0 * noise(fo * 0.07));
		if (oy > crown) {
			o_col = vec3(0.27, 0.40, 0.18);
			if (oy < crown + 2.0) o_col = vec3(0.74, 0.76, 0.34);
			else if (oy < crown + 4.0) o_col = vec3(0.48, 0.58, 0.24);
			if (hash2(floor(vec2(fo, oy) / 2.0)) > 0.9) o_col = vec3(0.46, 0.56, 0.22);
			if (wave < 0.18) o_col *= 0.8;
		}
		col = mix(col, o_col, clamp(warm * 1.5, 0.0, 1.0));
	}

	COLOR = vec4(col, 1.0);
}
