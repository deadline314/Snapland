shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// A flat sheet of drifting smoke, steam or lit fog: the cheap stand-in for
// volumetric air. Stack two or three at different depths. Fades where it meets
// geometry only by its own soft edge, so it needs no depth read.

uniform vec4 colour : source_color = vec4(0.5, 0.6, 0.65, 1.0);
uniform float strength = 0.25;
uniform vec2 drift = vec2(0.03, 0.05);
uniform float scale = 2.2;
uniform float motion = 1.0;

// Integer hash: a sine hash rounds differently on the two sides of a cell and
// leaves hard rectangles in the smoke.
float cell_hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + ivec2(4096)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n >> 8u) / 16777216.0;
}

float puff(vec2 p) {
	vec2 cell = floor(p);
	vec2 blend = fract(p);
	blend = blend * blend * (3.0 - 2.0 * blend);
	return mix(mix(cell_hash(cell), cell_hash(cell + vec2(1.0, 0.0)), blend.x), mix(cell_hash(cell + vec2(0.0, 1.0)), cell_hash(cell + vec2(1.0, 1.0)), blend.x), blend.y);
}

void fragment() {
	vec2 p = UV * scale;
	float t = TIME * motion;
	float body = puff(p + drift * t * 6.0) * 0.6 + puff(p * 2.3 + drift * t * 11.0 + 7.0) * 0.4;
	vec2 rim = smoothstep(vec2(0.0), vec2(0.28), UV) * smoothstep(vec2(0.0), vec2(0.28), 1.0 - UV);
	ALBEDO = colour.rgb * COLOR.rgb;
	ALPHA = clamp(smoothstep(0.28, 0.85, body) * rim.x * rim.y * strength, 0.0, 1.0);
}
