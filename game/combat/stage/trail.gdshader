shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add;
// A blade's path as a hard-edged ribbon. UV.x runs along the swing, UV.y from
// the inner to the outer edge. `head` is how far the blade has travelled.
uniform float head = 0.0;
uniform float tail = 0.0;
uniform vec3 core : source_color = vec3(0.9, 1.0, 1.0);
uniform vec3 glow : source_color = vec3(0.12, 0.7, 0.95);
uniform float power = 1.0;

void fragment() {
	float u = floor(UV.x * 96.0) / 96.0;
	float v = UV.y;
	if (u > head || u < tail) discard;
	float life = (u - tail) / max(head - tail, 0.02);
	// The ribbon is widest behind the blade and pinches to nothing at the tail.
	float width = pow(life, 0.7) * 0.92;
	float inner = 1.0 - width;
	if (v < inner) discard;
	float across = (v - inner) / max(width, 0.01);
	float bright = step(0.74, across) * step(0.35, life);
	float mid = step(0.36, across);
	vec3 c = mix(glow * 0.35, glow, mid);
	c = mix(c, core * 1.5, bright);
	ALBEDO = c * power;
	ALPHA = mix(0.35, 1.0, mid) * smoothstep(0.0, 0.35, life);
}
