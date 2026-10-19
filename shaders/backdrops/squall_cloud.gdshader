shader_type canvas_item;
render_mode unshaded;
// The Old Squall: a mountain of cloud piled up over the crag, drawn in the
// world behind the rock (one quad, one pass). `mode` 1 draws only the wall
// of churning storm it leans on the far edge of the crag (the way down,
// shut until it is beaten).
//
// The body is a heap of round billows, each lit from above like a cumulus,
// outlined where it overlaps the one behind, its rim fluffed with noise and
// breathing on the shared clock. Its face (eyes, mouth) is drawn on top by
// SquallFace; here, its chest parts around the heart to show the vortex
// the eye sits in. Lightning flickers inside it, brighter as it charges up.
// `dark` turns it into a black mass lit only from inside (the tempest);
// `crack` splits it with seams of gold, and `sun` and `fade` warm it and
// thin it away into the sunbreak. Snapped to whole pixels, ordered-dithered.

uniform vec2 size = vec2(600.0, 410.0);  // the quad, px
uniform vec2 heart = vec2(300.0, 290.0); // the eye, quad px
uniform float clock = 0.0;               // the shared level clock
uniform float open : hint_range(0.0, 1.0) = 0.0;   // chest parted around the eye
uniform float puff : hint_range(0.0, 1.0) = 0.0;   // cheeks swelling (a breath in)
uniform float lean = 0.0;                          // -1..1, blowing a gale
uniform float inner : hint_range(0.0, 1.0) = 0.0;  // lightning charging inside
uniform float awake : hint_range(0.0, 1.0) = 1.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float flash_x = 300.0;           // quad x where the last bolt fell
uniform float dark : hint_range(0.0, 1.0) = 0.0;
uniform float hurt : hint_range(0.0, 1.0) = 0.0;
uniform float sun : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 0.0;
uniform float crack : hint_range(0.0, 1.0) = 0.0;
uniform float rain : hint_range(0.0, 1.0) = 1.0;  // curtains of rain under its base
uniform int mode = 0;
uniform vec2 wall_at = vec2(0.0);        // the wall's foot, quad px
uniform float wall : hint_range(0.0, 1.0) = 1.0;

// Billows around the heart, back to front, laid out by OldSquall.billows():
// (dx, dy, radius, kind) with kind 0 mass, 1 cheek, 2 chest, 3 brow.
const int MAX_B = 64;
uniform vec4 billows[MAX_B];
uniform int count = 0;
const int W = 7;
const vec3 WALL[W] = vec3[W](
	vec3(-4.0, -6.0, 24.0), vec3(14.0, -30.0, 26.0), vec3(-10.0, -56.0, 26.0), vec3(10.0, -84.0, 28.0),
	vec3(-6.0, -112.0, 27.0), vec3(8.0, -140.0, 30.0), vec3(-2.0, -170.0, 32.0)
);

float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }
float dither(float v, float levels, vec2 px) { return clamp(floor(v * levels + bayer4(px)) / levels, 0.0, 1.0); }

// Storm palette, deepest crease to the lit tops; and the sunbreak's.
vec3 storm_c(int k) {
	if (k <= 0) return vec3(0.06, 0.047, 0.094);
	if (k == 1) return vec3(0.11, 0.09, 0.16);
	if (k == 2) return vec3(0.165, 0.137, 0.25);
	if (k == 3) return vec3(0.23, 0.196, 0.337);
	if (k == 4) return vec3(0.34, 0.29, 0.46);
	return vec3(0.52, 0.46, 0.65);
}
vec3 sun_c(int k) {
	if (k <= 0) return vec3(0.36, 0.25, 0.36);
	if (k == 1) return vec3(0.5, 0.34, 0.44);
	if (k == 2) return vec3(0.68, 0.46, 0.52);
	if (k == 3) return vec3(0.86, 0.6, 0.58);
	if (k == 4) return vec3(0.98, 0.78, 0.66);
	return vec3(1.0, 0.93, 0.8);
}

// One billow, breathing and drifting on the clock. Returns centre and radius.
vec3 billow(int i) {
	vec4 b = billows[i];
	float fi = float(i);
	vec2 c = heart + b.xy;
	float r = b.z * (1.0 + 0.04 * sin(clock * 0.8 + fi * 1.7));
	c += vec2(sin(clock * 0.35 + fi * 2.3), cos(clock * 0.3 + fi * 1.1)) * 1.6;
	// The whole heap leans into a gale, the top most.
	c.x += lean * 12.0 * clamp(-b.y / 180.0, 0.0, 1.0);
	c.y -= fade * fade * 40.0;
	if (b.w == 1.0) r *= 1.0 + 0.4 * puff;
	if (b.w == 2.0) {
		// The chest parts around the eye.
		c.x += sign(b.x) * open * 14.0;
		c.y += open * (abs(b.x) < 4.0 ? 10.0 : 3.0);
		r *= 1.0 - 0.3 * open;
	}
	return vec3(floor(c), r);
}

void fragment() {
	vec2 p = floor(UV * size);
	int front = -1;
	float fkind = 0.0;
	int holders = 0;
	vec2 fo = vec2(0.0);
	float fd = 2.0;
	float fr = 1.0;
	// Rained out, every billow thins from its rim inward and lifts away.
	float lim = 1.0 - fade * 1.15 + (fade > 0.0 ? (bayer4(p) - 0.5) * 0.2 : 0.0);
	if (mode == 0) {
		for (int i = 0; i < MAX_B; i++) {
			if (i >= count) break;
			vec3 b = billow(i);
			vec2 o = (p - b.xy) / b.z;
			float d = length(o * vec2(1.0, 1.08));
			if (d > lim + 0.05) continue;
			// Rims that boil slowly.
			d += (noise2(p * 0.2 + vec2(float(i) * 13.1, clock * 0.4)) - 0.5) * 0.08;
			if (d < lim) {
				holders++;
				front = i;
				fo = o;
				fd = d;
				fr = b.z;
				fkind = billows[i].w;
			}
		}
	} else {
		// The wall: a column of storm boiling up off the rock, lifting away at the end.
		float rise = (1.0 - wall) * 140.0;
		for (int i = 0; i < W; i++) {
			vec3 b = WALL[i];
			float fi = float(i);
			vec2 c = wall_at + b.xy + vec2(sin(clock * 1.3 + fi * 2.1) * 4.0, -rise * (0.6 + fi * 0.12));
			float r = b.z * (1.0 + 0.06 * sin(clock * 1.7 + fi)) * mix(0.4, 1.0, wall);
			vec2 o = (p - floor(c)) / r;
			float d = length(o) + (noise2(p * 0.2 + vec2(fi * 9.0, clock * 1.2)) - 0.5) * 0.18;
			if (d < 1.0) {
				holders++;
				front = i;
				fo = o;
				fd = d;
				fr = r;
			}
		}
	}
	// A storm cloud's flat, ragged base; only its chest bulges below it.
	float base = heart.y + 15.0 + floor((noise2(vec2(p.x * 0.05, clock * 0.25)) - 0.5) * 7.0);
	base += floor((noise2(vec2(p.x * 0.21, clock * 0.6)) - 0.5) * 3.0);
	if (mode == 0 && front >= 0 && p.y > base && fkind != 2.0) front = -1;
	bool curtain_px = false;
	vec4 curtain_col = vec4(0.0);
	if (front < 0) {
		// Under the base: grey curtains of rain sweeping down out of it.
		if (mode == 0 && rain > 0.0 && p.y > base && abs(p.x - heart.x) < 205.0) {
			float below = (p.y - base) / 95.0;
			float curtain = noise2(vec2(p.x * 0.035 + clock * 0.08, 3.0));
			float lane = p.x + floor(p.y / 3.0);
			float h1 = hash(lane * 0.731);
			if (below < 1.0 && curtain > 0.5 && h1 > 0.8) {
				float per = 26.0 + floor(hash(lane * 1.9) * 20.0);
				float v = mod(p.y - clock * 210.0 + hash(lane * 5.3) * per, per);
				if (v < 6.0) {
					vec3 rc = mix(vec3(0.42, 0.38, 0.6), vec3(0.85, 0.82, 1.0), flash);
					rc = mix(rc, vec3(1.0, 0.84, 0.6), sun);
					curtain_px = true;
					curtain_col = vec4(rc, (1.0 - below) * 0.55 * rain * (1.0 - fade));
				}
			}
		}
		if (!curtain_px) discard;
	}

	// Flat cumulus shading: a lit cap on top of every billow, a shadowed
	// underside, dark seams where one sits in front of another.
	float sh = -fo.y * 0.9 - fo.x * 0.3 + (bayer4(p) - 0.5) * 0.1;
	int band = sh > 0.5 ? 4 : (sh > -0.62 ? 3 : 2);
	float shade = clamp(sh * 0.5 + 0.5, 0.0, 1.0);
	bool crease = holders > 1 && (1.0 - fd) * fr < 1.5;
	if (crease) band = sh > 0.12 ? 1 : 0;
	if (!crease && fd > 0.88 && sh > 0.35) band = 5;
	// The underside of the whole heap is in its own shadow, darkest at the base.
	if (mode == 0 && p.y > heart.y + 2.0 && band > 2) band = 2;
	if (mode == 0 && p.y > base - 3.0 && fkind != 2.0) band = min(band, 1);
	band = clamp(band, 0, 5);
	vec3 col = mix(storm_c(band), sun_c(band), dither(sun, 5.0, p));

	// Lightning moving about inside: a billow lights up from its heart now
	// and then; more and brighter while it charges.
	float fi = float(front);
	float beat = floor(clock * 7.0);
	float spark = step(0.965 - 0.12 * inner, hash(beat + fi * 17.3)) * (0.35 + 0.65 * inner) * mix(0.35, 1.0, awake) * (1.0 - sun);
	float core = clamp(1.0 - fd * 1.15, 0.0, 1.0);
	vec3 bolt_c = vec3(0.86, 0.8, 1.0);
	if (spark > 0.0 && !crease) {
		// The billow lights up from within, and a fork of lightning shows in it.
		col = mix(col, storm_c(min(band + 2, 5)) * vec3(1.05, 1.0, 1.2), 0.75 * spark);
		float bx = (noise2(vec2(fo.y * 4.0 + beat * 7.1, fi)) - 0.5) * 0.9 + (noise2(vec2(fo.y * 13.0, beat + fi)) - 0.5) * 0.25;
		if (abs(fo.x - bx) * fr < 0.8 && abs(fo.y) < 0.75) col = mix(col, vec3(1.0, 0.98, 1.0), spark);
	}

	// The tempest: a black mass, lit from inside and by the flashes.
	col = mix(col, storm_c(0) * 0.7, dark * 0.78 * (1.0 - spark));

	// A bolt's light washes across it, strongest near where it fell.
	float near = clamp(1.0 - abs(p.x - flash_x) / 260.0, 0.35, 1.0);
	col = mix(col, vec3(0.9, 0.86, 1.0), dither(flash * near * (0.25 + 0.6 * shade), 4.0, p) * 0.85);

	if (mode == 0) {
		vec2 h = p - heart;
		float hr = length(h);
		// The vortex around the eye, spiralling, once the chest parts.
		float hole = 15.0 * open;
		if (hr < hole) {
			float ang = atan(h.y, h.x) - hr * 0.32 + clock * 3.2;
			float arm = step(0.62, fract(ang / 6.2832 * 3.0));
			col = mix(vec3(0.05, 0.035, 0.09), vec3(0.42, 0.34, 0.72), arm * (1.0 - hr / max(hole, 1.0)));
			if (hr > hole - 1.0) col = vec3(0.62, 0.55, 0.9);
		}
		// A hit: the chest flares white-hot.
		// A hit: the chest flashes bright, and a ring of light bursts out of the eye.
		if (hurt > 0.0) {
			if (fkind == 2.0 && hurt > 0.45) col = mix(col, vec3(0.95, 0.92, 1.0), 0.6);
			float ring = (1.0 - hurt) * 46.0 + 8.0;
			if (abs(hr - ring) < 1.0 + hurt) col = mix(vec3(1.0, 0.94, 0.78), vec3(0.8, 0.74, 1.0), 1.0 - hurt);
		}
		// The sky splitting: seams of gold racing out from the eye.
		if (crack > 0.0) {
			float ang = atan(h.y, h.x);
			for (int k = 0; k < 7; k++) {
				float fk = float(k);
				float a = fk * 0.8976 + 0.4 + (noise2(vec2(hr * 0.06, fk * 7.0)) - 0.5) * 0.7;
				float da = abs(mod(ang - a + 3.14159, 6.28318) - 3.14159) * hr;
				if (hr < crack * 330.0 && da < 0.8 + crack * 1.4 * (1.0 - hr / 330.0)) {
					col = da < 0.6 ? vec3(1.0, 0.97, 0.82) : vec3(1.0, 0.72, 0.36);
				}
			}
			// Light pours out along the seams.
			float glow = 0.0;
			for (int k = 0; k < 7; k++) {
				float fk = float(k);
				float a = fk * 0.8976 + 0.4 + (noise2(vec2(hr * 0.06, fk * 7.0)) - 0.5) * 0.7;
				float da = abs(mod(ang - a + 3.14159, 6.28318) - 3.14159) * hr;
				if (hr < crack * 330.0) glow = max(glow, clamp(1.0 - da / (3.0 + crack * 5.0), 0.0, 1.0));
			}
			col = mix(col, vec3(1.0, 0.8, 0.5), dither(glow * crack * 0.6, 4.0, p));
		}
	} else {
		// Wind tearing sideways through the wall.
		float lane = floor(p.y / 3.0);
		float run = mod(p.x * 1.0 + clock * 140.0 + hash(lane) * 90.0, 46.0);
		if (hash(lane * 3.7) > 0.55 && run < 7.0) col = mix(col, vec3(0.7, 0.66, 0.86), 0.55 * (1.0 - dark * 0.5));
	}

	if (curtain_px) {
		COLOR = curtain_col;
	} else {
		if (mode == 1 && bayer4(p) > wall * 1.4) discard;
		COLOR = vec4(col, 1.0);
	}
}
