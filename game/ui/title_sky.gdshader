shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_opaque, cull_disabled;
// The sky behind the title: a stepped gradient, drifting pixel clouds, stars, one
// sun or moon and the far shore. Painted on one big sheet; UV runs 0..1 across it.
uniform vec3 top : source_color = vec3(0.25, 0.58, 0.86);
uniform vec3 low : source_color = vec3(0.75, 0.9, 0.93);
uniform vec3 glow : source_color = vec3(0.95, 0.98, 0.95);
uniform vec3 cloud : source_color = vec3(1.0);
uniform float stars = 0.0;
uniform float lamps = 0.0;
// Cells: where the sun or moon stands; z 1 for the sun.
uniform vec3 sun = vec3(300.0, 120.0, 1.0);
uniform float motion = 1.0;
const vec2 CELLS = vec2(560.0, 280.0);
uniform float horizon = 70.0;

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

float puff(vec2 p) {
	return noise(p) * 0.52 + noise(p * 2.1 + 7.0) * 0.28 + noise(p * 4.3 + 19.0) * 0.2;
}

void fragment() {
	vec2 p = floor(vec2(UV.x, 1.0 - UV.y) * CELLS);
	float t = TIME * motion;
	float rise = (p.y - horizon) / (CELLS.y - horizon);
	// Steps with a checker between them, the way a sixteen-colour sky was painted.
	float checker = mod(p.x + p.y, 2.0) * 0.5;
	float band = floor(clamp(pow(max(rise, 0.0), 0.72), 0.0, 1.0) * 17.0 + checker) / 17.0;
	vec3 colour = mix(low, top, band);
	float away = length((p - sun.xy) * vec2(1.0, 1.15));
	float halo = floor(clamp(1.0 - away / 150.0, 0.0, 1.0) * 9.0 + checker) / 9.0;
	colour = mix(colour, glow, halo * halo * mix(0.35, 0.85, sun.z));
	// Stars, few and each on its own clock.
	vec2 cell = floor(p / 9.0);
	float seed = hash(cell + 3.0);
	vec2 spot = floor(vec2(hash(cell + 11.0), hash(cell + 23.0)) * 8.0);
	if (seed > 0.62 && distance(mod(p, 9.0), spot) < 0.5) {
		float twinkle = 0.55 + 0.45 * sin(t * (0.8 + seed * 2.0) + seed * 60.0);
		colour += vec3(0.95, 0.93, 1.0) * stars * twinkle * smoothstep(0.05, 0.4, rise);
	}
	// The sun is a disc; the moon has a bite out of it.
	float disc = step(away, mix(13.0, 17.0, sun.z));
	float bite = (1.0 - sun.z) * step(length(p - sun.xy - vec2(6.0, 4.0)), 11.0);
	colour = mix(colour, mix(vec3(0.95, 0.93, 0.82), vec3(1.0, 0.96, 0.78), sun.z), disc * (1.0 - bite));
	// Two layers of cloud with a lit top and a flat, shaded underside.
	for (int layer = 0; layer < 2; layer++) {
		float far = float(layer);
		vec2 at = (p + vec2(-t * (1.5 + far * 1.6), 0.0)) * vec2(0.011, 0.034) * (1.0 - far * 0.32) + far * 31.0;
		float thick = puff(at);
		float cover = smoothstep(0.02, 0.3, rise) * (1.0 - smoothstep(0.72, 1.0, rise));
		float edge = 0.60 - 0.05 * far;
		if (thick * mix(0.8, 1.0, cover) > edge && cover > 0.02) {
			float lit = step(puff(at + vec2(0.0, 0.10)), edge + 0.015);
			vec3 shade = mix(cloud, mix(low, top, 0.5), 0.42);
			colour = mix(colour, mix(shade, mix(cloud, glow, 0.35), lit), 0.78 - far * 0.12);
		}
	}
	// Gulls by day: two strokes that beat, a few birds to a flock.
	for (int bird = 0; bird < 5; bird++) {
		float own = float(bird);
		vec2 seat = vec2(mod(t * 7.0 + own * 9.0 + hash(vec2(own, 5.0)) * 8.0, 260.0) + 200.0, horizon + 40.0 + own * 4.0 + sin(t * 0.5 + own) * 5.0);
		vec2 off = p - floor(seat);
		float wing = 1.0 + 2.0 * sin(t * 6.0 + own * 2.1);
		float line = abs(off.y - floor(wing * abs(off.x) / 3.0));
		if (abs(off.x) < 4.0 && line < 0.6) colour = mix(colour, mix(top, vec3(0.16, 0.2, 0.3), 0.6), (1.0 - lamps) * 0.9);
	}
	// Fireworks once the lamps are on: a rising spark, a ring, sparks that sink.
	for (int shell = 0; shell < 3; shell++) {
		float own = float(shell);
		float clock = t / 5.5 + own * 0.37;
		float turn = floor(clock);
		float age = fract(clock) * 5.5;
		vec2 heart = vec2(248.0 + 160.0 * hash(vec2(turn, own)), horizon + 52.0 + 30.0 * hash(vec2(own, turn + 3.0)));
		vec3 tint = 0.55 + 0.45 * cos(6.283 * (hash(vec2(turn, own + 9.0)) + vec3(0.0, 0.33, 0.67)));
		if (age < 0.9) {
			vec2 climb = vec2(heart.x, mix(horizon + 12.0, heart.y, 1.0 - pow(1.0 - age / 0.9, 2.0)));
			if (distance(p, floor(climb)) < 1.0) colour += vec3(1.0, 0.8, 0.5) * stars;
		} else {
			float open = age - 0.9;
			vec2 off = p - floor(heart) + vec2(0.0, open * open * 4.0);
			float ring = 27.0 * (1.0 - exp(-open * 2.6));
			float spoke = fract(atan(off.y, off.x) / 6.283 * 18.0 + turn * 0.3);
			for (int inner = 0; inner < 2; inner++) {
				float at = ring * (1.0 - 0.42 * float(inner));
				float hit = step(abs(length(off) - at), 1.1) * step(abs(spoke - 0.5), clamp(1.6 / max(at, 1.0) * 2.0, 0.08, 0.3));
				colour += mix(tint, vec3(1.0), 0.25 * float(inner)) * hit * stars * clamp(1.9 - open * 0.8, 0.0, 1.4);
			}
			colour += tint * 0.10 * stars * exp(-open * 3.0) * smoothstep(90.0, 0.0, length(p - heart));
		}
	}
	// The far shore, with the park's other lights coming on along it.
	float ridge = horizon + 5.0 + floor(noise(vec2(p.x * 0.021, 4.0)) * 15.0 + noise(vec2(floor(p.x / 5.0) * 0.41, 9.0)) * 5.0);
	if (p.y < ridge) {
		colour = mix(low, top, 0.55) * 0.62;
		float house = hash(vec2(floor(p.x / 2.0), floor(p.y / 2.0)));
		if (house > 0.93 && mod(p.x, 2.0) < 1.0 && mod(p.y, 2.0) < 1.0) colour = mix(colour, vec3(1.0, 0.78, 0.45), lamps * (0.6 + 0.4 * sin(t * 0.7 + house * 200.0)));
	}
	ALBEDO = pow(colour, vec3(1.0));
}
