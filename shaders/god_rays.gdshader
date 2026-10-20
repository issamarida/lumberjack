shader_type canvas_item;
render_mode blend_add, unshaded;
// Volumetric sun shafts that belong to the scene.
//
// Every pixel marches toward the sun across the frame that has already been
// drawn (backdrop + world), collecting light only where it passes open, bright
// sky and haze. Anything dark in between (trunks, leaves, rock pillars, the
// lumberjack himself) blocks it, so shafts pour through the gaps in the
// canopy and every silhouette casts a shadow down through the light.
// The light eases toward full instead of clipping, and lands mostly on the
// air in front of darker things: open sky and bright surfaces take little of
// it, so the shafts stay soft and never wash the picture out (open plains
// also ask for a low `strength` in their sky()).
// The result is ordered-dithered into four hard levels to stay 8-bit.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float cam_x = 0.0;
uniform vec2 sun = vec2(70.0, 26.0); // screen pixels (shared with the backdrop)
uniform float strength : hint_range(0.0, 1.0) = 0.42;
uniform vec3 ray_color : source_color = vec3(1.0, 0.82, 0.48);
// What counts as open sky that glows (luminance from glow.x to glow.y), and
// how much of the light bright places and open sky hold back (wash, veil).
// A misty scene raises the glow so only the sun's own haze emits, and holds
// back less, so the shafts show against the pale air.
uniform vec2 glow = vec2(0.55, 0.88);
uniform float wash = 0.7;
uniform float veil = 0.8;

// How far the screen reaches past the 320x180 design frame (View.margin):
// `sun` and the dither are in design pixels, the march in screen pixels.
uniform vec2 margin = vec2(0.0);

const int SAMPLES = 36;
const float REACH = 0.85;   // how far toward the sun each pixel looks (0..1)
const float DECAY = 0.972;

float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }

// How much light a screen pixel lets through: bright sky and haze glow,
// everything darker is an occluder.
float sky(vec2 uv) {
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return 0.0;
	vec3 c = texture(screen_tex, uv).rgb;
	float lum = dot(c, vec3(0.3, 0.55, 0.15));
	return smoothstep(glow.x, glow.y, lum);
}

void fragment() {
	vec2 view = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 sp = floor(SCREEN_UV * view);
	vec2 px = sp - margin;
	vec2 uv = (sp + 0.5) / view;
	vec2 sun_s = sun + margin;
	vec2 step_px = (sp + 0.5 - sun_s) * (REACH / float(SAMPLES));

	float light = 0.0;
	float weight = 1.0;
	vec2 s = sp + 0.5;
	for (int i = 0; i < SAMPLES; i++) {
		s -= step_px;
		// Sky glows brightest around the sun, so whatever stands in front of
		// the sun slices that glow into distinct beams.
		float near_sun = length(s - sun_s);
		light += sky(s / view) * (0.08 + 1.3 * exp(-near_sun * near_sun / 7200.0)) * weight;
		weight *= DECAY;
	}
	light /= float(SAMPLES) * 0.3;
	// Ease into full brightness instead of clipping, so the cuts below bite
	// even right beside the sun.
	light = 1.0 - exp(-1.4 * light);

	// Light the air in front of dark things. Open sky and bright surfaces take
	// little, so shafts read against shadow and never wash the picture out.
	float here = dot(texture(screen_tex, uv).rgb, vec3(0.3, 0.55, 0.15));
	light *= 1.0 - wash * smoothstep(0.45, 0.95, here);
	light *= 1.0 - veil * sky(uv);
	float dist = length(px - sun);
	light *= smoothstep(520.0, 40.0, dist);

	float v = clamp(light, 0.0, 1.0);
	float q = floor(v * 4.0 + bayer4(px)) / 4.0;

	// Dust motes: one possible mote per cell, drifting down, lit only in a shaft.
	vec2 mp = px + vec2(floor(cam_x * 0.6), -floor(TIME * 6.0));
	vec2 cell = floor(mp / 13.0);
	float h1 = hash(cell.x * 7.13 + cell.y * 3.71);
	float h2 = hash(cell.x * 1.97 + cell.y * 9.17);
	vec2 spot = cell * 13.0 + floor(vec2(h1, h2) * 13.0);
	if (h1 > 0.5 && length(floor(mp) - spot) < 0.5 && v > 0.3) {
		q = max(q, 0.9 * step(0.0, sin(TIME * 2.5 + h2 * 40.0)));
	}

	COLOR = vec4(ray_color, q * strength);
}
