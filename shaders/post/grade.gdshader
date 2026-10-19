shader_type canvas_item;
render_mode unshaded;
// The film look: one pass over the finished picture (sky, world and light),
// drawn before any text so menus and dialogue stay crisp.
//
// In order: a whisper of halation around only the brightest sources, a gentle
// grade (contrast, saturation, white balance, lifted warm shadows), a soft
// shoulder so highlights ease into cream instead of clipping to white, a
// cinematic vignette, and a faint ordered-dither grain that lands on whole
// pixels (it also breaks up banding in the vignette). FilmGrade feeds it one
// preset per place; `amount` 0 leaves the picture untouched.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec3 lift = vec3(0.035, 0.022, 0.014);
uniform vec3 gain = vec3(1.0, 0.985, 0.95);
uniform float sat = 1.0;
uniform float contrast = 1.0;
uniform float knee = 0.72;
uniform float white = 0.95;
uniform float vignette = 0.28;
uniform vec3 vig_color = vec3(0.32, 0.18, 0.12);
uniform float grain = 0.012;
uniform float halo = 0.08;
uniform float halo_from = 0.88;
uniform vec3 halo_color = vec3(1.0, 0.78, 0.55);
uniform float amount = 1.0;

// Halation taps on the pixel grid: an inner ring (weight 1) and an outer one (0.5).
const vec2 INNER[8] = vec2[](vec2(2.0, 0.0), vec2(-2.0, 0.0), vec2(0.0, 2.0), vec2(0.0, -2.0),
	vec2(1.0, 1.0), vec2(-1.0, 1.0), vec2(1.0, -1.0), vec2(-1.0, -1.0));
const vec2 OUTER[8] = vec2[](vec2(4.0, 0.0), vec2(-4.0, 0.0), vec2(0.0, 4.0), vec2(0.0, -4.0),
	vec2(3.0, 3.0), vec2(-3.0, 3.0), vec2(3.0, -3.0), vec2(-3.0, -3.0));

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// How much of a tap is "a bright source": nothing below halo_from.
vec3 bright(vec2 uv) {
	uv = clamp(uv, vec2(0.0), vec2(1.0));
	vec3 s = texture(screen_tex, uv).rgb;
	return s * max(luma(s) - halo_from, 0.0) / max(1.0 - halo_from, 0.01);
}

// Straight up to the knee, then easing into `white` instead of clipping.
// Applied to the brightest channel and scaled through, so a peach sky stays
// peach rather than drifting toward yellow.
vec3 shoulder(vec3 c) {
	float m = max(c.r, max(c.g, c.b));
	if (m <= knee) return c;
	float room = max(white - knee, 0.001);
	float soft = (1.0 - knee) * room / max(1.0 - white, 0.001);
	float over = m - knee;
	return c * (knee + over / (1.0 + over / soft)) / m;
}

void fragment() {
	// The whole screen, one value per game pixel (it may be a little larger
	// than 320x180: see View).
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 px = floor(SCREEN_UV * res);
	vec2 uv = (px + 0.5) / res;
	vec3 src = texture(screen_tex, uv).rgb;
	vec3 c = src;

	// Halation: a faint warm fringe that spills off the brightest things
	// (lanterns, fire, crystals, the sun's disc) onto the dark around them.
	if (halo > 0.0) {
		vec3 glow = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			glow += bright(uv + INNER[i] / res) + 0.5 * bright(uv + OUTER[i] / res);
		}
		glow /= 12.0;
		c += glow * halo_color * halo * (1.0 - luma(c));
	}

	// The grade.
	c = (c - 0.45) * contrast + 0.45;
	c = mix(vec3(luma(c)), c, sat);
	c *= gain;
	c = max(c, 0.0);
	c += lift * (1.0 - c);
	c = shoulder(c);

	// Vignette: the corners settle into a warm dark, the middle is untouched.
	vec2 q = (uv - 0.5) * vec2(1.0, 0.82 * res.y / res.x * 16.0 / 9.0);
	float v = smoothstep(0.3, 0.68, length(q)) * vignette;
	c *= mix(vec3(1.0), vig_color, v);

	// Grain: an ordered pattern that jumps about twelve times a second,
	// strongest in the mid-tones, one value per game pixel.
	float frame = floor(TIME * 12.0);
	vec2 jump = floor(vec2(hash(vec2(frame, 1.7)), hash(vec2(3.1, frame))) * 4.0);
	float n = bayer4(px + jump) - 0.47;
	float l = luma(c);
	c += n * grain * (0.35 + 2.6 * l * (1.0 - l));

	COLOR = vec4(mix(src, clamp(c, 0.0, 1.0), amount), 1.0);
}
