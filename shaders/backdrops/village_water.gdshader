shader_type canvas_item;
render_mode unshaded;
// Water in the storm village: the mill pond, the swollen river and the
// little brook through the square. Drawn on a rect whose top edge is the
// surface. Pixel-snapped rows, ordered dithering, a bright lip along the
// top, ripples that drift with the current (or rock in place on still
// water) and the sky's light lying on the surface. `warmth` takes it from
// the grey storm water of dawn to clear, sunlit green-blue.

uniform vec2 size = vec2(100.0, 60.0);   // the rect in pixels
uniform vec2 origin = vec2(0.0);         // its world position (keeps patterns put)
uniform float warmth : hint_range(0.0, 1.0) = 0.0;
uniform float flow = 0.0;                // current, px/s (0: still water)
uniform float muddy : hint_range(0.0, 1.0) = 0.0;

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }

void fragment() {
	vec2 lp = floor(UV * size);
	vec2 wp = lp + floor(origin);
	float depth = clamp(lp.y / 46.0, 0.0, 1.0);

	vec3 top_grey = vec3(0.47, 0.55, 0.58);
	vec3 deep_grey = vec3(0.18, 0.23, 0.27);
	vec3 top_warm = vec3(0.42, 0.66, 0.66);
	vec3 deep_warm = vec3(0.12, 0.27, 0.30);
	vec3 mud = vec3(0.45, 0.38, 0.27);
	vec3 top_c = mix(mix(top_grey, top_warm, warmth), mud, muddy * 0.55);
	vec3 deep_c = mix(mix(deep_grey, deep_warm, warmth), mud * 0.45, muddy * 0.5);
	float level = floor(depth * 4.0 + bayer4(wp)) / 4.0;
	vec3 col = mix(top_c, deep_c, clamp(level, 0.0, 1.0));

	// Ripples: short bright dashes, each row drifting its own way.
	float row = lp.y;
	float dir = flow > 0.0 ? 1.0 : (mod(row, 2.0) < 1.0 ? 1.0 : -1.0);
	float speed = flow > 0.0 ? flow * (1.0 - depth * 0.6) : 5.0;
	float shift = floor(TIME * speed * dir);
	float dash = hash2(vec2(floor((wp.x - shift) / (flow > 0.0 ? 9.0 : 6.0)), row));
	vec3 sky = mix(vec3(0.78, 0.82, 0.86), vec3(1.0, 0.93, 0.75), warmth);
	if (dash > 0.9 - 0.04 * warmth && depth < 0.7) col = mix(col, sky, 0.55 - depth * 0.5);
	// Foam streaks on fast water.
	if (flow > 20.0 && hash2(vec2(floor((wp.x - shift) / 4.0), floor(row / 3.0))) > 0.97) col = mix(col, vec3(0.92, 0.94, 0.95), 0.6);
	// Sun glitter once the clouds break.
	float glint = hash2(vec2(floor(wp.x / 2.0), row) + floor(TIME * 3.0));
	if (warmth > 0.4 && glint > 0.992 && depth < 0.4) col = vec3(1.0, 0.97, 0.85);
	// The lip: a lit line on top with a darker one under it.
	if (lp.y < 1.0) col = mix(sky, vec3(1.0), 0.3);
	else if (lp.y < 2.0) col = mix(col, sky, 0.35);
	COLOR = vec4(col, 1.0);
}
