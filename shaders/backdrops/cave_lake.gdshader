shader_type canvas_item;
render_mode unshaded;
// The underground lake in the crystal cave: black, still water that mirrors
// whatever has already been drawn above it (the stepping stones, the crystals
// as they flash, the crew and their lanterns), so every flash shows twice.
// Drawn on a rect whose top edge is the surface. The mirror wobbles a pixel
// or two row by row, fades and cools with depth in dithered steps, and
// rings spread where drops (or lumberjacks) hit the water.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 size = vec2(400.0, 60.0);   // the rect in pixels
uniform vec2 origin = vec2(0.0);         // its world position (keeps patterns put)
uniform float clock = 0.0;               // the shared level clock
uniform float flash : hint_range(0.0, 1.0) = 0.0;
// Up to six rings: x (local px), start (level clock), strength.
uniform vec3 rings[6];

const vec2 RES = vec2(320.0, 180.0);

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }

void fragment() {
	vec2 lp = floor(UV * size);
	vec2 wp = lp + floor(origin);
	vec2 sp = floor(SCREEN_UV * RES);
	float depth = lp.y;

	// The mirror: the screen above the surface, flipped, swaying a little.
	float sway = floor(sin(lp.y * 0.9 + clock * 2.1 + wp.x * 0.02) * min(1.0 + depth * 0.06, 2.5) + 0.5);
	vec2 m = vec2(sp.x + sway, sp.y - 2.0 * lp.y - 1.0);
	vec3 refl = vec3(0.0);
	if (m.y >= 0.0 && m.x >= 0.0 && m.x < RES.x) {
		refl = texture(screen_tex, (m + 0.5) / RES).rgb;
	}
	// Black water only gives back what shines: dim rock sinks into it,
	// lights and flashes come back bright. Darker and bluer the deeper you
	// look, in dithered steps.
	refl = max(refl - vec3(0.08), vec3(0.0)) * 1.25;
	float fade = clamp(1.0 - depth / 60.0, 0.0, 1.0);
	float q = floor(fade * 4.0 + bayer4(wp)) / 4.0;
	vec3 deep = vec3(0.008, 0.012, 0.026);
	vec3 col = deep + refl * vec3(0.5, 0.68, 0.9) * (0.15 + 0.7 * q);
	// Every few rows a slightly darker band: the water's grain.
	if (mod(lp.y + floor(hash2(vec2(floor(wp.x / 23.0), lp.y)) * 3.0), 5.0) < 1.0) col *= 0.82;

	// Rings spreading from drops: thin bright arcs, flattened.
	for (int i = 0; i < 6; i++) {
		vec3 r = rings[i];
		float age = clock - r.y;
		if (r.z <= 0.0 || age < 0.0 || age > 1.6) continue;
		float rad = 2.0 + age * 22.0;
		vec2 d = vec2(lp.x - r.x, (lp.y - 1.0) * 3.2);
		float on = abs(length(d) - rad);
		if (on < 0.8 && lp.y < 7.0) {
			float a = (1.0 - age / 1.6) * r.z;
			col = mix(col, vec3(0.62, 0.8, 1.0), floor(a * 3.0 + bayer4(wp)) / 3.0 * 0.7);
		}
	}

	// The lip: a line of light lying on the surface, brighter in a flash,
	// and a dark line under it.
	if (lp.y < 1.0) {
		float g = hash2(vec2(floor((wp.x + floor(clock * 6.0)) / 3.0), 0.0));
		col = mix(vec3(0.16, 0.22, 0.34), vec3(0.62, 0.78, 1.0), (0.2 + 0.7 * flash) * step(0.3, g));
	} else if (lp.y < 2.0) {
		col *= 0.5;
	}
	COLOR = vec4(col, 1.0);
}
