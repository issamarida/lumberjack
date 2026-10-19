shader_type canvas_item;
// The avalanche (Level 7): a wall of snow pouring down the mountain behind
// the crew. Its front is a stack of great boiling billows, lit white on
// their crowns and folded blue beneath, outlined so it never melts into the
// snowfield behind it; the wall stands taller the further back you look,
// with powder streaming off its crest and spraying ahead of it, and chunks
// of ice tumbling through. Everything behind it is buried. Drawn over the
// playfield in world space, snapped to the game's pixel grid and
// ordered-dithered.

uniform vec2 cam = vec2(0.0);       // view top-left (design frame), world px
uniform vec2 margin = vec2(0.0);    // View.margin
uniform float front = -99999.0;     // the front's world x
uniform vec2 ground = vec2(0.0);    // a point on the snow at the front
uniform float slope = 0.3;          // the snow's fall to the east (dy/dx)
uniform float tall = 150.0;         // how tall the wall gets, far behind
uniform float power = 1.0;          // 0..1: how much of it there is

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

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

// Big round billows rolling forward: a bumpy offset for a point, from a
// grid of puffs that tumble along with the slide.
float billows(vec2 w) {
	vec2 p = w * vec2(0.045, 0.05) + vec2(-TIME * 1.1, TIME * 0.5);
	return noise2(p) * 0.6 + noise2(p * 2.1 + 3.7) * 0.3 + noise2(p * 4.3 - 1.3) * 0.1;
}

// How far inside the wall a world point is (<0: outside).
float body(vec2 w) {
	float g = ground.y + (w.x - ground.x) * slope;
	float b = billows(w);
	float d = front - w.x + (b - 0.5) * 34.0;
	if (d < 0.0) return d;
	// The front leans forward at the top and climbs steeply behind it.
	float h = min(tall, 22.0 + d * 1.05) * power;
	float crest = g - h + (b - 0.5) * 24.0;
	return min(w.y - crest, d);
}

void fragment() {
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE) - margin;
	vec2 w = px + floor(cam);
	if (power <= 0.0) discard;
	float inside = body(w);
	float g = ground.y + (w.x - ground.x) * slope;
	float d = front - w.x;
	vec3 lit = vec3(0.97, 0.98, 1.0);
	vec3 mid = vec3(0.82, 0.86, 0.96);
	vec3 fold = vec3(0.62, 0.68, 0.88);
	vec3 deep = vec3(0.40, 0.46, 0.70);
	vec3 ink = vec3(0.24, 0.28, 0.50);
	if (inside >= 0.0) {
		vec3 col = mid;
		// The outline: where a pixel just beside it is outside.
		float left = body(w + vec2(-1.0, 0.0));
		float up = body(w + vec2(0.0, -1.0));
		float right = body(w + vec2(1.0, 0.0));
		float down = body(w + vec2(0.0, 1.0));
		if (min(min(left, up), min(right, down)) < 0.0) {
			col = ink;
		} else {
			// Crowns of the billows catch the moon; their undersides fold blue.
			float above = body(w + vec2(0.0, -4.0));
			float b = billows(w);
			float b_up = billows(w + vec2(0.0, -3.0));
			if (above < 0.0 || b > b_up + 0.035) col = lit;
			else if (b < b_up - 0.03) col = fold;
			// Deeper in, the slide darkens in dithered steps.
			float k = clamp((inside - 10.0) / 60.0, 0.0, 1.0);
			if (bayer4(px) < k * 0.6) col = mix(col, deep, 0.6);
			// Chunks of packed snow and ice tumbling in it.
			float chunk = hash2(floor(vec2(w.x * 0.25 + TIME * 22.0, w.y * 0.25 - TIME * 6.0)));
			if (chunk > 0.988) col = vec3(1.0);
			else if (chunk > 0.978) col = deep;
		}
		COLOR = vec4(col, 1.0);
	} else {
		// Powder streaming off the crest and spraying out ahead of the front.
		float near = clamp(1.0 + inside / 34.0, 0.0, 1.0);
		float ahead = clamp(1.0 + d / 50.0, 0.0, 1.0);
		float haze = near * ahead * (0.55 + 0.45 * noise2(vec2(w.x * 0.04 - TIME * 1.4, w.y * 0.05 + TIME * 0.4)));
		float q = floor(haze * 4.0 + bayer4(px)) / 4.0;
		if (q <= 0.0 || w.y > g + 4.0) discard;
		COLOR = vec4(mix(mid, lit, 0.5), q * 0.8 * power);
	}
}
