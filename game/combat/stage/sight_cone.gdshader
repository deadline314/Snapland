shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
// A patrol's field of view on the ground: a hatched wedge that fills with
// warning colour from the machine outwards as it makes the walker out.
uniform float alert = 0.0;
uniform float half_angle = 0.52;
uniform float clock = 0.0;
uniform vec3 calm_tone : source_color = vec3(0.75, 0.86, 0.9);
uniform vec3 hot_tone : source_color = vec3(1.0, 0.16, 0.1);

varying vec2 g;

void vertex() {
	g = VERTEX.xz;
}

void fragment() {
	float d = length(g);
	float a = abs(atan(g.y, g.x));
	if (d > 1.0 || a > half_angle) discard;
	float side = smoothstep(half_angle, half_angle - 0.035 / max(d, 0.1), a);
	float rim = max(1.0 - side, smoothstep(0.965, 0.985, d));
	float sweep = smoothstep(0.92, 1.0, fract(d - clock * 0.45));
	float filled = step(d, alert);
	vec3 tone = mix(calm_tone, hot_tone, max(filled, step(0.99, alert)));
	ALBEDO = tone;
	ALPHA = (0.05 + 0.12 * sweep + filled * 0.24 + rim * 0.3) * (1.0 - 0.55 * d);
}
