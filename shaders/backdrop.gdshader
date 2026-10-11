shader_type canvas_item;
render_mode unshaded;
// The whole parallax jungle in one full-screen pass: a banded sunset-gold sky,
// the sun, hazy distant canopy, mid-distance trunks, the canopy roof overhead
// and the dark understory below. Each layer scrolls at its own speed.
// Everything snaps to the 320x180 grid and blends with ordered dithering,
// so it reads like an 8-bit background yet costs nothing on the CPU.

uniform vec2 cam = vec2(0.0); // camera top-left in world pixels

const vec2 RES = vec2(320.0, 180.0);
const vec3 SKY_TOP = vec3(1.0, 0.93, 0.70);
const vec3 SKY_BOT = vec3(0.98, 0.70, 0.40);
const vec3 SUN = vec3(1.0, 0.98, 0.86);
const vec3 FAR = vec3(0.93, 0.68, 0.43);
const vec3 FAR_TRUNK = vec3(0.86, 0.58, 0.38);
const vec3 MID = vec3(0.74, 0.56, 0.31);
const vec3 MID_HI = vec3(0.86, 0.68, 0.38);
const vec3 MID_TRUNK = vec3(0.62, 0.42, 0.26);
const vec3 ROOF = vec3(0.42, 0.42, 0.18);
const vec3 ROOF_HI = vec3(0.62, 0.62, 0.25);
const vec3 DEEP = vec3(0.30, 0.27, 0.13);
const vec3 DEEP_HI = vec3(0.45, 0.42, 0.19);
const vec3 ABYSS = vec3(0.17, 0.12, 0.08);

float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }

float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(i), hash(i + 1.0), f);
}

float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }

// Ordered-dither a 0..1 value into `levels` flat steps.
float dither(float v, float levels, vec2 px) {
	return clamp(floor(v * levels + bayer4(px)) / levels, 0.0, 1.0);
}

void fragment() {
	vec2 px = floor(UV * RES);
	vec2 c = floor(cam);

	// Sky: six dithered bands of warm gold.
	float g = clamp((px.y + c.y * 0.05) / RES.y, 0.0, 1.0);
	vec3 col = mix(SKY_TOP, SKY_BOT, dither(g, 6.0, px));

	// Sun with a stepped halo, barely moving (it's very far away).
	vec2 sun = vec2(66.0, 30.0) - floor(c * vec2(0.02, 0.04));
	float d = length(px - sun);
	col = mix(col, SUN, dither(clamp(1.0 - (d - 11.0) / 46.0, 0.0, 1.0), 4.0, px) * 0.6);
	if (d < 11.0) col = SUN;

	// Far canopy (0.12x): hazy trunks and a soft treeline.
	float fx = px.x + floor(c.x * 0.12);
	float fy = px.y + floor(c.y * 0.12);
	if (fract(fx / 83.0) < 0.07 && fy > 30.0) col = FAR_TRUNK;
	float h1 = floor(96.0 + 18.0 * noise(fx * 0.022) + 6.0 * noise(fx * 0.13));
	if (fy > h1) col = FAR;

	// Mid canopy (0.35x): stouter trunks and leafy domes, sunlit on top.
	float mx = px.x + floor(c.x * 0.35);
	float my = px.y + floor(c.y * 0.3);
	float tr = fract(mx / 131.0 + 0.37);
	if (tr < 0.11 && my > 0.0) col = tr < 0.025 ? MID_HI : MID_TRUNK;
	float h2 = floor(118.0 + 20.0 * noise(mx * 0.03) + 5.0 * noise(mx * 0.17) + step(0.5, hash(floor(mx / 2.0))));
	if (my > h2) col = my < h2 + 2.0 ? MID_HI : MID;

	// Canopy roof overhead (0.55x), swaying, with gaps where the sun gets in.
	float rx = px.x + floor(c.x * 0.55);
	float ry = px.y + floor(c.y * 0.5);
	float gap = smoothstep(0.55, 0.8, noise(rx * 0.012));
	float sway = floor(sin(TIME * 0.7 + rx * 0.05) * 1.2);
	float h3 = floor(mix(34.0, 6.0, gap) + 12.0 * noise(rx * 0.045) + 3.0 * step(0.55, hash(floor(rx / 3.0)))) + sway;
	if (ry < h3) col = ry > h3 - 2.0 ? ROOF_HI : ROOF;
	// Vines hanging from the roof.
	float vine = hash(floor(rx / 7.0));
	if (vine > 0.86 && mod(rx, 7.0) < 1.0 && ry < h3 + 18.0 + vine * 40.0 && ry >= h3) col = ROOF;

	// Understory (0.75x) and the dark below.
	float ux = px.x + floor(c.x * 0.75);
	float uy = px.y + floor(c.y * 0.75);
	float h4 = floor(168.0 + 10.0 * noise(ux * 0.035) + 3.0 * step(0.5, hash(floor(ux / 2.0))));
	if (uy > h4) {
		col = uy < h4 + 2.0 ? DEEP_HI : DEEP;
		col = mix(col, ABYSS, dither(clamp((uy - h4 - 6.0) / 40.0, 0.0, 1.0), 3.0, px));
	}

	COLOR = vec4(col, 1.0);
}
