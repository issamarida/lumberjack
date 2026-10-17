shader_type canvas_item;
render_mode unshaded;
// The moment the mushrooms kick in, laid over a cutscene's stage.
//
// It re-draws what is already on screen with every row slid sideways by a
// whole number of pixels (alternate rows swaying against each other, like
// an old console's raster wobble), and slides the palette to purple: each
// pixel is swapped for its brightness on a five-step violet ramp, the
// swap spreading through the picture in ordered-dither order as `slide`
// rises. No smooth scaling, no blur: every pixel stays a pixel.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float amp = 0.0;      // how far rows sway, in pixels
uniform float slide = 0.0;    // 0..1: how much of the picture has turned purple
uniform float time = 0.0;

const vec2 RES = vec2(320.0, 180.0);

float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }

vec3 ramp(float l, vec2 px) {
	float k = clamp(floor(l * 4.6 + bayer4(px) * 0.9), 0.0, 4.0);
	if (k < 1.0) return vec3(0.10, 0.05, 0.20);
	if (k < 2.0) return vec3(0.28, 0.13, 0.45);
	if (k < 3.0) return vec3(0.52, 0.27, 0.70);
	if (k < 4.0) return vec3(0.84, 0.50, 0.86);
	return vec3(1.0, 0.86, 0.96);
}

void fragment() {
	vec2 px = floor(SCREEN_UV * RES);
	float a = floor(sin(px.y * 0.13 + time * 3.1) * amp + 0.5);
	float b = floor(sin(px.y * 0.05 - time * 1.9) * amp * 0.7 + 0.5);
	float shift = mod(px.y, 2.0) < 1.0 ? a : -b;
	vec2 src = clamp(vec2(px.x + shift, px.y), vec2(0.0), RES - 1.0);
	vec3 c = texture(screen_tex, (src + 0.5) / RES).rgb;
	float l = dot(c, vec3(0.32, 0.5, 0.18));
	vec3 p = mix(ramp(l, px), c * vec3(0.8, 0.6, 1.0), 0.18);
	COLOR = vec4(bayer4(px) < slide ? p : c, 1.0);
}
