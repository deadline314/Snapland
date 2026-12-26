shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never, cull_disabled;
// The sky behind a ride photo: a stepped gradient, big heaped clouds with a lit side
// and a shaded foot, stars at night. Painted in cells like the title's sky, but by
// direction, so it stays where it is however the lens is tilted.
uniform vec3 top = vec3(0.25, 0.58, 0.86);
uniform vec3 low = vec3(0.75, 0.9, 0.93);
uniform vec3 cloud = vec3(1.0);
uniform vec3 shade = vec3(0.6, 0.72, 0.85);
uniform float stars = 0.0;
// How full of cloud it is, 0..1.
uniform float cover = 0.6;
uniform float seed = 0.0;
// Where the light comes from, across and up.
uniform vec2 light = vec2(-0.55, 0.83);
// Cells for one degree.
const float FINE = 3.2;
varying vec3 ray;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	// Only for the photo's own lens; the park is watched by one without perspective.
	if (PROJECTION_MATRIX[3][3] > 0.5) POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	else {
		POSITION = vec4(VERTEX.xy * 2.0, 0.000001, 1.0);
		vec3 seen = vec3(VERTEX.x * 2.0 / PROJECTION_MATRIX[0][0], VERTEX.y * 2.0 / PROJECTION_MATRIX[1][1], -1.0);
		ray = (INV_VIEW_MATRIX * vec4(seen, 0.0)).xyz;
	}
}

// One heap: lit part in x, 1 inside it in y, how near its rim in z.
vec3 heap(vec2 p, vec2 foot, float wide, float own) {
	vec3 result = vec3(0.0);
	// A ragged rim, in steps, as if dabbed on.
	vec2 rough = vec2(noise(p * 0.16 + own * 9.0), noise(p * 0.16 + own * 9.0 + 40.0)) - 0.5;
	vec2 q = p + rough * wide * 0.2 + (vec2(noise(p * 0.45 + own), noise(p * 0.45 + own + 17.0)) - 0.5) * wide * 0.07;
	float nearest = 0.0;
	for (int index = 0; index < 11; index++) {
		float n = float(index);
		float side = (n / 10.0) * 2.0 - 1.0;
		float hump = 1.0 - side * side;
		float r = wide * (0.13 + 0.17 * hump * (0.55 + 0.6 * hash(vec2(n, own))));
		vec2 heart = foot + vec2(side * wide * 0.78, r * 0.55 + wide * 0.34 * hump * hash(vec2(own, n + 5.0)));
		vec2 off = (q - heart) / r;
		float inside = 1.0 - dot(off, off);
		if (inside > 0.0 && inside > nearest) {
			nearest = inside;
			result.x = dot(off, light) * 0.62 + 0.44 + (p.y - foot.y) / wide * 0.5;
			result.y = 1.0;
			result.z = inside;
		}
	}
	// The foot is flat, only a little worn.
	if (q.y < foot.y + wide * 0.03 * noise(vec2(p.x * 0.12, own))) result.y = 0.0;
	return result;
}

void fragment() {
	vec3 way = normalize(ray);
	float up = degrees(asin(clamp(way.y, -1.0, 1.0)));
	float round_way = degrees(atan(way.x, -way.z));
	vec2 p = floor(vec2(round_way, up) * FINE);
	float checker = mod(p.x + p.y, 2.0) * 0.5;
	float rise = clamp(p.y / FINE / 32.0, 0.0, 1.0);
	float band = floor(pow(rise, 0.7) * 15.0 + checker) / 15.0;
	vec3 colour = mix(low, top, band);
	vec2 cell = floor(p / 13.0);
	float own_star = hash(cell + 3.0);
	vec2 spot = floor(vec2(hash(cell + 11.0), hash(cell + 23.0)) * 11.0) + 1.0;
	if (own_star > 0.45 && distance(mod(p, 13.0), spot) < (own_star > 0.9 ? 1.1 : 0.5)) colour += vec3(0.95, 0.93, 1.0) * stars * (0.35 + 0.65 * hash(cell + 31.0)) * smoothstep(0.03, 0.25, rise);
	// Far heaps low over the park first, the large near ones on top of them.
	for (int layer = 0; layer < 3; layer++) {
		float far = float(2 - layer);
		float spacing = mix(150.0, 62.0, far * 0.5);
		float column = floor(p.x / spacing + far * 0.37);
		for (int beside = -1; beside <= 1; beside++) {
			float c = mod(column + float(beside), floor(360.0 * FINE / spacing));
			float own = hash(vec2(c + seed, far * 7.0 + 1.0));
			if (own > cover) continue;
			float turn = hash(vec2(c + 13.0, seed + far));
			float wide = spacing * mix(0.38, 0.62, turn);
			vec2 foot = vec2((column + float(beside) - far * 0.37 + 0.3 + 0.4 * hash(vec2(c, seed + 8.0))) * spacing, FINE * mix(11.5, 1.2, far * 0.5) + hash(vec2(seed + c, 4.0)) * FINE * mix(12.0, 3.5, far * 0.5));
			vec3 seen = heap(p, floor(foot), wide, own * 37.0 + c);
			if (seen.y < 0.5) continue;
			// Four tones with a checker between them.
			float tone = floor(clamp(seen.x, 0.0, 1.0) * 3.0 + checker + 0.25) / 3.0;
			vec3 paint = mix(shade, cloud, clamp(tone, 0.0, 1.0));
			// What is far away takes on the colour of the air.
			colour = mix(paint, mix(low, top, band), far * 0.13);
		}
	}
	ALBEDO = colour;
}
