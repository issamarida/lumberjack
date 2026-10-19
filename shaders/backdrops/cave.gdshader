shader_type canvas_item;
render_mode unshaded;
// The crystal cave behind the path, in one full-screen pass. It sits on its
// own canvas layer, so the world's darkness and lights never reach it: it is
// dark by itself, and shines along with the crystals through `flash`.
//
// Back to front: the cavern wall with its strata, a cathedral of huge
// crystal spires far off, crystal dust glinting in the walls, hanging and
// standing columns of rock, nearer crystal clusters with their halos, and
// mist over the abyss. Landmarks, world-placed with their own parallax:
//   the geode   (`geode`, the bell hall) a hollow the size of a church lined
//               with amethyst points, glimpsed whole when a bell rings
//   the heart   (`dead`, the deep) a crystal like a cathedral spire, dead
//               grey and split down the middle
//   the lake    (`lake`) the far water, mirroring the far wall
// At the start, the giants' doorway with misty morning daylight; at the end
// the cave mouth, opening onto Stormcrag under a storm-dark late afternoon:
// rain, heavy cloud, a pale break, the crags, the Old Squall hunched over the
// ridge with its knot of lightning, and the lightning itself.
//
// `flash` (0..1, already stepped) is the brightest crystal light near the
// camera, `charge` the glow gathering before the next one, `dead` dims the
// crystals in the deep, `bell` (rgb, level) is a bell ringing nearby,
// `morning` / `storm` let daylight in at the doorway and the mouth, `bolt`
// is the lightning (already scaled by how near the mouth it is), `shiver`
// judders the rock. Everything snaps to the 320x180 grid and blends with
// ordered dithering.

uniform vec2 cam = vec2(0.0);          // camera top-left, world pixels
uniform vec2 sun = vec2(250.0, 40.0);  // the break in the clouds, screen pixels
uniform float tod : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float dead : hint_range(0.0, 1.0) = 0.0;
uniform float morning : hint_range(0.0, 1.0) = 0.0;
uniform float storm : hint_range(0.0, 1.0) = 0.0;
uniform float bolt : hint_range(0.0, 1.0) = 0.0;
uniform float shiver : hint_range(0.0, 1.0) = 0.0;
uniform float strike = 0.0;                     // which lightning strike (places the fork)
uniform vec4 bell = vec4(0.7, 0.55, 1.0, 0.0);  // colour, level
uniform vec2 geode = vec2(-9999.0, -9999.0);    // world x span of the bell hall
uniform float heart = -9999.0;                  // world x of the dead heart of the mountain
uniform vec3 lake = vec3(-9999.0, -9999.0, 150.0);   // world x span and surface y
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

// Crystal faces: blue, or amethyst by `amy`, or grey husk by `husk`.
vec3 crystal_col(float face, float glow, float amy, float husk) {
	vec3 lit = mix(vec3(0.36, 0.62, 0.95), vec3(0.66, 0.48, 0.98), amy);
	vec3 front = mix(vec3(0.17, 0.34, 0.68), vec3(0.42, 0.25, 0.78), amy);
	vec3 shade = mix(vec3(0.08, 0.15, 0.36), vec3(0.2, 0.1, 0.42), amy);
	vec3 c = face < 1.5 ? lit : (face < 2.5 ? front : shade);
	c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.8, 0.82, 0.9), husk);
	return c * glow;
}

// The light falling on the cavern at this pixel: a dim cold ambience (darker
// low down, where the path runs), the crystals' flash, a bell's colour in the
// geode, misty daylight through the door, the storm's grey light from the
// mouth and the lightning. Quantised with ordered dithering so it lands in
// hard 8-bit steps.
vec3 light_at(vec2 px, vec2 w, float sy, float geo) {
	vec3 l = vec3(0.10, 0.105, 0.17) * mix(1.0, 0.32, smoothstep(0.3, 0.62, sy)) * (1.0 - dead * 0.35);
	l += vec3(0.30, 0.48, 0.85) * dither(flash, 3.0, px) * (1.0 - dead * 0.3);
	l += bell.rgb * 0.7 * dither(bell.a, 3.0, px) * geo;
	float near_door = clamp(1.0 - (w.x - door.x) / 320.0, 0.0, 1.0);
	l += vec3(0.62, 0.68, 0.70) * morning * dither(near_door * near_door, 5.0, px);
	float near_mouth = clamp(1.0 - (mouth.x - w.x) / 520.0, 0.0, 1.0);
	float reach = near_mouth * near_mouth * (0.4 + 0.6 * smoothstep(-80.0, 60.0, w.y));
	l += vec3(0.5, 0.5, 0.64) * storm * dither(reach, 6.0, px);
	l += vec3(0.75, 0.78, 1.0) * dither(bolt * clamp(0.35 + near_mouth, 0.0, 1.0), 3.0, px);
	return l;
}

// The cavern itself at screen pixel `px`: wall, far spires, glints, columns
// and near clusters. `geo` turns the crystals amethyst (the bell hall).
vec3 cavern(vec2 px, vec2 c, vec3 L, float glow, float shine, float geo) {
	float sy = clamp(px.y / 180.0, 0.0, 1.0);
	float bell_glow = bell.a * geo;

	// --- the cavern wall, in long layers of slate ------------------------------
	vec2 bp = vec2(px.x + floor(c.x * 0.08), px.y + floor(c.y * 0.06));
	float strata = noise2(vec2(bp.x * 0.02, bp.y * 0.16 + noise(bp.x * 0.01) * 3.0));
	vec3 rock = vec3(0.30, 0.31, 0.37);
	if (strata > 0.62) rock = vec3(0.40, 0.41, 0.47);
	else if (strata < 0.25) rock = vec3(0.21, 0.22, 0.27);
	rock = mix(rock, rock * vec3(1.0, 0.9, 1.15), geo);
	if (hash2(floor(bp / vec2(3.0, 1.0))) > 0.93) rock *= 0.8;   // grit
	vec3 col = rock * L;

	// --- a cathedral of huge crystal spires, far off (0.12x) -------------------
	float g = max(glow, bell_glow);
	vec2 sp = vec2(px.x + floor(c.x * 0.12), px.y + floor(c.y * 0.1));
	float si = floor(sp.x / 74.0);
	for (int k = -1; k <= 1; k++) {
		float idx = si + float(k);
		float hgt = 70.0 + 110.0 * hash(idx * 3.1);
		float wid = 12.0 + 14.0 * hash(idx * 7.7);
		float tilt = (hash(idx * 5.3) - 0.5) * 0.5;
		vec2 foot = vec2((idx + 0.5) * 74.0 + (hash(idx * 1.9) - 0.5) * 30.0, 214.0);
		float f = prism(sp, foot, wid, hgt, tilt, 1.0);
		if (f > 0.0) col = crystal_col(f, g * 0.55, geo, dead) + crystal_col(f, 0.5, geo, dead) * L * 0.6;
		// And their twins hanging from the roof.
		if (hash(idx * 9.2) > 0.45) {
			vec2 roof = vec2((idx + 0.2) * 74.0 + 20.0 * hash(idx * 4.4), -12.0);
			float gg = prism(sp, roof, wid * 0.8, hgt * 0.55, -tilt, -1.0);
			if (gg > 0.0) col = crystal_col(gg, g * 0.5, geo, dead) + crystal_col(gg, 0.5, geo, dead) * L * 0.6;
		}
	}

	// --- crystal dust glinting in the walls (0.1x) -----------------------------
	vec2 gp = vec2(px.x + floor(c.x * 0.1), px.y + floor(c.y * 0.08));
	float gh = hash2(floor(gp / 3.0));
	if (gh > 0.986 && mod(gp.x, 3.0) < 1.0 && mod(gp.y, 3.0) < 1.0) {
		float tw = step(0.2, sin(TIME * (1.5 + gh * 3.0) + gh * 400.0));
		col = mix(col, mix(vec3(0.6, 0.85, 1.0), vec3(0.85, 0.7, 1.0), geo), (0.25 + 0.6 * max(shine, bell_glow)) * tw * (1.0 - sy * 0.6));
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
		vec3 halo_c = mix(vec3(0.3, 0.55, 0.9), vec3(0.6, 0.4, 0.95), geo);
		col = mix(col, halo_c, dither(halo * halo, 3.0, px) * 0.35 * max(shine, bell_glow) * (1.0 - dead));
		for (int j = 0; j < 3; j++) {
			float fj = float(j) - 1.0;
			float f = prism(np, foot + vec2(fj * 6.0 * size, 0.0), (7.0 - abs(fj) * 2.0) * size, (30.0 - abs(fj) * 12.0) * size, fj * 0.45, hang);
			if (f > 0.0) col = crystal_col(f, g * 0.8, geo, dead) + crystal_col(f, 0.5, geo, dead) * L * 0.6;
		}
	}
	return col;
}

// The geode: a hollow the size of a church at 0.2x, its rind banded like
// agate and its inside bristling with amethyst points that all face in.
// `cl` is where its centre sits in the layer, `glow` how lit it is.
vec3 geode_at(vec2 px, vec2 c, vec3 col, vec3 L, float glow, float amount) {
	vec2 lp = vec2(px.x + floor(c.x * 0.2), px.y + floor(c.y * 0.15));
	float centre = 160.0 + ((geode.x + geode.y) * 0.5 - 160.0) * 0.2;
	vec2 rel = (lp - vec2(centre, 72.0)) / vec2(250.0, 118.0);
	float r = length(rel);
	if (r < 0.6 || r > 1.12) return col;
	float a = atan(rel.y, rel.x);
	float seg = floor((a + PI) / (2.0 * PI) * 56.0);
	float u = fract((a + PI) / (2.0 * PI) * 56.0);
	float spike = 0.12 + 0.22 * hash(seg * 3.7);
	float edge = 1.0 - spike * (1.0 - abs(u * 2.0 - 1.0));
	vec3 out_c = col;
	if (r > 1.0) {
		// The rind: bands of grey, lilac and white agate.
		float band = floor((r - 1.0) / 0.03);
		vec3 rind = mod(band, 3.0) < 1.0 ? vec3(0.34, 0.3, 0.42) : (mod(band, 3.0) < 2.0 ? vec3(0.5, 0.42, 0.6) : vec3(0.66, 0.62, 0.72));
		out_c = rind * L * 1.1 + rind * 0.4 * glow;
	} else if (r > edge) {
		// A point of amethyst: lit along one side, shadowed along the other.
		float face = u < 0.4 ? 1.0 : (u < 0.7 ? 2.0 : 3.0);
		if (r > 0.97) face = 1.0;
		out_c = crystal_col(face, 0.12 + 0.95 * glow, 1.0, 0.0) + crystal_col(face, 0.5, 1.0, 0.0) * L * 0.5;
	}
	return mix(col, out_c, amount);
}

// The heart of the mountain: one crystal like a cathedral spire, dead grey
// and split down the middle, standing far off in the deep (0.15x).
vec3 heart_at(vec2 px, vec2 c, vec3 col, vec3 L, float glow) {
	vec2 lp = vec2(px.x + floor(c.x * 0.15), px.y + floor(c.y * 0.12));
	float centre = 160.0 + (heart - 160.0) * 0.15;
	float f = prism(lp, vec2(centre, 230.0), 70.0, 250.0, 0.06, 1.0);
	float f2 = prism(lp, vec2(centre - 46.0, 226.0), 34.0, 130.0, -0.32, 1.0);
	float f3 = prism(lp, vec2(centre + 44.0, 228.0), 28.0, 100.0, 0.36, 1.0);
	float face = max(f, max(f2, f3));
	if (face <= 0.0) return col;
	vec3 husk = crystal_col(face, 0.1 + 0.6 * glow, 0.0, 1.0) + crystal_col(face, 0.6, 0.0, 1.0) * L * 0.7;
	// The great split down its middle, and smaller cracks.
	float split = abs(lp.x - centre - 3.0 * sin(lp.y * 0.07) - 0.04 * (230.0 - lp.y));
	if (f > 0.0 && split < 1.0 && lp.y > 40.0) husk = vec3(0.02, 0.02, 0.04);
	if (hash2(floor(lp / vec2(2.0, 5.0))) > 0.985) husk *= 0.5;
	return husk;
}

// Outside the mouth: Stormcrag under a storm-dark late afternoon.
vec3 stormcrag(vec2 px, vec2 c, vec2 w) {
	vec2 o = vec2(px.x + floor(c.x * 0.1), px.y + floor(c.y * 0.12));
	float oy = w.y - mouth.y;                       // 0 at the floor, negative above
	float t = TIME;
	vec3 sky_top = vec3(0.17, 0.16, 0.24);
	vec3 sky_low = vec3(0.36, 0.34, 0.45);
	vec3 s = mix(sky_top, sky_low, dither(clamp((oy + 150.0) / 120.0, 0.0, 1.0), 6.0, px));
	// Heavy cloud rolling past in bands: dark bellies, paler undersides.
	float cl = noise2(vec2((o.x + t * 6.0) * 0.018, o.y * 0.05)) * 0.65 + noise2(vec2((o.x + t * 11.0) * 0.05, o.y * 0.12)) * 0.35;
	float lvl = dither(cl, 4.0, px);
	s = mix(s, vec3(0.11, 0.1, 0.16), step(0.74, lvl) * 0.8);
	s = mix(s, vec3(0.46, 0.44, 0.56), step(lvl, 0.26) * 0.5);
	// The pale break, where the light gets through.
	float d = length(px - sun);
	s = mix(s, vec3(0.62, 0.6, 0.72), dither(clamp(1.0 - (d - 6.0) / 46.0, 0.0, 1.0), 4.0, px) * 0.7);
	// The Old Squall: a mountain of cloud shouldering in from the east, its
	// edge billowing and lit, a knot of lightning glowing in its heart.
	float sq_x = floor(mouth.x * 0.1) + 226.0;
	float billow = 22.0 * sin(oy * 0.045 + 1.3) + 12.0 * noise(oy * 0.09 + t * 0.25) + 7.0 * noise(oy * 0.27 - t * 0.4);
	float dome = oy < -96.0 ? (-96.0 - oy) * (-96.0 - oy) * 0.02 : 0.0;
	float into = o.x - (sq_x + billow + dome);
	if (into > 0.0) {
		float inner = noise2(vec2(o.x * 0.04 + t * 0.05, oy * 0.06));
		vec3 body = mix(vec3(0.08, 0.075, 0.12), vec3(0.15, 0.14, 0.21), dither(inner * smoothstep(60.0, 0.0, into), 3.0, px));
		if (into < 2.0) body = vec3(0.46, 0.44, 0.58);
		else if (into < 4.0) body = mix(body, vec3(0.3, 0.28, 0.4), 0.7);
		// The knot: a pulsing glow, and now and then a crackle out of it.
		vec2 kp = vec2(o.x - sq_x - 46.0, oy + 78.0);
		float knot = length(kp * vec2(1.0, 1.3));
		float pulse = 0.5 + 0.5 * sin(t * 4.3) * sin(t * 1.7 + 1.0);
		body = mix(body, vec3(0.62, 0.55, 0.9), dither(clamp(1.0 - knot / (26.0 + 8.0 * pulse), 0.0, 1.0), 4.0, px) * 0.85);
		body = mix(body, vec3(0.92, 0.9, 1.0), dither(clamp(1.0 - knot / (9.0 + 4.0 * pulse), 0.0, 1.0), 3.0, px));
		float crackle = step(0.82, fract(t * 0.7 + 0.3)) + bolt;
		float ang = atan(kp.y, kp.x);
		if (crackle > 0.0 && knot < 34.0 && knot > 8.0 && abs(sin(ang * 3.0 + floor(t * 7.0)) ) < 0.06) body = vec3(0.95, 0.94, 1.0);
		s = body * (1.0 + bolt * 0.9);
	}
	// Lightning: the clouds light up from inside, and a fork stabs down.
	s = mix(s, vec3(0.8, 0.8, 0.95), dither(bolt * 0.6, 3.0, px));
	float fx = floor(mouth.x * 0.1) + 60.0 + 150.0 * hash(strike * 1.37);
	float fork_x = fx + 9.0 * noise(o.y * 0.15 + strike) - 4.5 + floor(o.y / 9.0) * (hash(strike) - 0.5) * 2.0;
	if (bolt > 0.5 && abs(o.x - fork_x) < 1.0 && oy > -140.0 && oy < -30.0) s = vec3(1.0, 1.0, 1.0);
	// Stormcrag: the crags across the gorge, and a nearer, darker ridge.
	float crag = floor(-52.0 - 26.0 * noise(o.x * 0.03) - 12.0 * abs(sin(o.x * 0.09)) - 4.0 * noise(o.x * 0.3));
	if (oy > crag) {
		s = mix(vec3(0.2, 0.19, 0.27), s, 0.25);
		if (oy < crag + 1.0) s = vec3(0.42, 0.4, 0.52) * (1.0 + bolt * 0.6);
	}
	float near = floor(-18.0 - 14.0 * noise(o.x * 1.4 * 0.05 + 3.0) - 5.0 * noise(o.x * 0.2));
	if (oy > near) {
		s = vec3(0.1, 0.1, 0.14) * (1.0 + bolt * 0.8);
		if (hash2(floor(vec2(o.x * 1.4, oy) / 2.0)) > 0.93) s *= 1.3;
	}
	// Rain slanting across it all, catching the light.
	vec2 rp = px + vec2(floor(c.x * 0.6), 0.0);
	float lane = rp.x + floor(rp.y / 3.0);
	float h = hash(lane * 0.731);
	if (h > 0.9) {
		float v = mod(rp.y - t * (240.0 + h * 50.0) + hash(lane * 5.7) * 90.0, 90.0);
		if (v < 6.0) s = mix(s, vec3(0.68, 0.7, 0.86), 0.35 + 0.3 * bolt);
	}
	return s;
}

void fragment() {
	vec2 px = floor(UV * RES);
	vec2 c = floor(cam);
	// The rock judders a pixel while it shivers with thunder.
	if (shiver > 0.0) c.x += mod(floor(TIME * 22.0), 2.0) < 1.0 ? 1.0 : -1.0;
	vec2 w = px + c;                          // this pixel in world space
	float cx = c.x + 160.0;                   // the middle of the view
	float sy = clamp(px.y / 180.0, 0.0, 1.0);
	float geo = smoothstep(geode.x - 160.0, geode.x + 40.0, cx) * (1.0 - smoothstep(geode.y - 40.0, geode.y + 110.0, cx));
	vec3 L = light_at(px, w, sy, geo);

	// The crystals glow by themselves: faintly in the dark, fully in a flash.
	float glow_dim = 0.13 * (1.0 - dead * 0.75);
	float shine = max(flash, charge * 0.4);
	float glow = mix(glow_dim, 1.0, shine);
	vec3 col = cavern(px, c, L, glow, shine, geo);

	// --- landmarks ---------------------------------------------------------------
	if (geo > 0.0) col = geode_at(px, c, col, L, max(bell.a, flash * 0.5), geo);
	if (dead > 0.0) col = mix(col, heart_at(px, c, col, L, max(flash, charge * 0.3)), dead);

	// --- the far water of the lake, mirroring the far wall ---------------------
	float on_lake = smoothstep(lake.x - 30.0, lake.x + 30.0, w.x) * (1.0 - smoothstep(lake.y - 30.0, lake.y + 30.0, w.x));
	float shore = lake.z - 16.0;
	if (on_lake > 0.0 && w.y >= shore && w.y < lake.z + 2.0) {
		float d = w.y - shore;
		vec2 mp = vec2(px.x + floor(sin(d * 1.3 + TIME * 1.7) * 1.2), (shore - c.y) - d * 3.0 - 1.0);
		vec3 refl = cavern(mp, c, L, glow, shine, geo);
		vec3 water = vec3(0.01, 0.015, 0.03) + refl * vec3(0.5, 0.65, 0.8) * 0.55;
		if (mod(d, 3.0) < 1.0 && hash2(vec2(floor((w.x + floor(TIME * 4.0)) / 5.0), d)) > 0.7) water *= 1.4;
		if (d < 1.0) water = mix(water, vec3(0.35, 0.45, 0.62) * (0.4 + shine), 0.5);
		col = mix(col, water, on_lake);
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

	// --- the cave mouth: Stormcrag under the storm ------------------------------
	float edge = mouth.x + 10.0 * noise(w.y * 0.08) - 6.0 * noise(w.y * 0.3);
	if (storm > 0.0 && w.x > edge && w.y < mouth.y + 2.0) {
		col = mix(col, stormcrag(px, c, w), clamp(storm * 1.5, 0.0, 1.0));
	}

	COLOR = vec4(col, 1.0);
}
