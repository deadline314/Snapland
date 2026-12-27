shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add;
// What the eye keeps of a fast blade: a thin line of light where the edge went
// by, thinning to nothing at both ends, and a few scratches of glare inside it.
// UV.x runs along the swing, UV.y from the inner to the outer edge. `head` is
// how far the blade has travelled.
uniform float head = 0.0;
uniform float tail = 0.0;
uniform vec3 core : source_color = vec3(0.9, 1.0, 1.0);
uniform vec3 glow : source_color = vec3(0.12, 0.7, 0.95);
uniform float power = 1.0;

float hash1(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void fragment() {
	float u = UV.x;
	if (u > head || u < tail) discard;
	float life = (u - tail) / max(head - tail, 0.02);
	// A sickle: it grows from the tail and closes again at the blade itself.
	float width = pow(life, 0.8) * (1.0 - smoothstep(0.86, 1.0, life) * 0.75) * 0.62;
	float across = (UV.y - (1.0 - width)) / max(width, 0.01);
	if (across < 0.0) discard;
	float edge = smoothstep(0.80, 0.97, across) * (1.0 - smoothstep(0.985, 1.0, UV.y) * 0.6);
	float row = floor(UV.y * 30.0);
	float scratch = step(0.52, hash1(row)) * smoothstep(hash1(row + 9.0) * 0.6, 1.0, life);
	float haze = across * across * 0.20;
	float light = (edge * 1.1 * smoothstep(0.1, 0.7, life) + scratch * across * 0.42 + haze) * smoothstep(0.0, 0.3, life);
	ALBEDO = mix(glow, core * 1.3, edge * life) * power;
	ALPHA = clamp(light, 0.0, 1.0);
}
