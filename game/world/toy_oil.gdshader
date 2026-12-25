shader_type spatial;
// Old oil soaked into the toy works' floor (ART-152): a wobbly dark patch, dull
// where it has dried at the rim and glossy in the middle, with a faint rainbow
// film. One flat quad per patch; the instance colour carries its shape.
//   COLOR.r  seed 0..1 of the outline
//   COLOR.g  how wet the middle still is
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform vec3 soaked : source_color = vec3(0.115, 0.095, 0.078);
uniform vec3 wet : source_color = vec3(0.035, 0.034, 0.040);

varying vec3 ground;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float blotch(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1, 0)), f.x), mix(hash(cell + vec2(0, 1)), hash(cell + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float seed = COLOR.r * 40.0;
	// Pixel-sized steps, like the painted floor underneath.
	vec2 at = floor(ground.xz * 32.0) / 32.0;
	float angle = atan(p.y, p.x);
	float outline = 0.66 + 0.11 * sin(angle * 2.0 + seed) + 0.07 * sin(angle * 5.0 + seed * 1.7) + 0.20 * (blotch(at * 5.0 + seed) - 0.5);
	float inside = outline - length(p);
	// Splashes that landed just outside the patch.
	float drops = step(0.90, blotch(at * 11.0 + seed)) * step(length(p), 0.94) * step(0.25, length(p));
	float body = max(smoothstep(0.0, 0.10, inside), drops * 0.75);
	float middle = smoothstep(0.12, 0.38, inside + 0.16 * (blotch(at * 3.0 - seed) - 0.5)) * COLOR.g;
	float film = middle * smoothstep(0.52, 0.80, blotch(at * 4.0 + seed * 2.0));
	vec3 rainbow = 0.5 + 0.5 * cos(6.2831 * (inside * 2.6 + vec3(0.0, 0.33, 0.67)));
	ALBEDO = mix(mix(soaked, wet, middle), rainbow * 0.30, film * 0.38);
	ROUGHNESS = mix(0.95, 0.28, middle);
	SPECULAR = mix(0.1, 0.45, middle);
	ALPHA = body * mix(0.62, 0.88, middle);
}
