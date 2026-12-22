shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// A rag of smog drifting past at deck height: a card turned to the camera with a
// torn, rolling outline. It takes the hour's light and thins out where it meets
// anything solid, so no card ever shows its edge. Instance colour alpha is how
// thick it is now; instance colour red picks its shape.

uniform float motion = 1.0;
uniform vec4 lit_tone : source_color = vec4(0.72, 0.74, 0.74, 1.0);
uniform vec4 shade_tone : source_color = vec4(0.36, 0.44, 0.51, 1.0);
uniform sampler2D depth_art : hint_depth_texture, filter_nearest;

varying vec4 look;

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

void vertex() {
	look = COLOR;
}

void fragment() {
	vec2 uv = (floor(UV * vec2(72.0, 36.0)) + 0.5) / vec2(72.0, 36.0);
	float t = TIME * motion * 0.12;
	vec2 at = uv * vec2(5.0, 2.6) + vec2(look.r * 57.0, look.r * 23.0);
	float body = puff(at + vec2(-t, t * 0.3)) * 0.6 + puff(at * 2.4 + vec2(-t * 2.2, t)) * 0.4;
	vec2 from_middle = (uv - 0.5) * 2.0;
	float shape = 1.0 - dot(from_middle * vec2(1.0, 1.15), from_middle * vec2(1.0, 1.15));
	float thick = smoothstep(0.12, 0.75, shape * 0.85 + (body - 0.5) * 0.9);
	float scene = textureLod(depth_art, SCREEN_UV, 0.0).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	NORMAL = normalize((VIEW_MATRIX * vec4(-0.25, 0.9, -0.25, 0.0)).xyz);
	ALBEDO = mix(shade_tone.rgb, lit_tone.rgb, smoothstep(0.75, 0.15, uv.y + (body - 0.5) * 0.5));
	ALPHA = thick * look.a * clamp(gap * 1.1, 0.0, 1.0);
}
