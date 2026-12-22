shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, shadows_disabled;
// The culture globe: thick glass full of stock, lit from its base. Whatever
// hangs inside stays visible through the middle and drowns toward the rim.

uniform vec4 stock_color : source_color = vec4(0.92, 0.12, 0.46, 1.0);
uniform vec4 glass_color : source_color = vec4(0.72, 0.78, 0.78, 1.0);
uniform float glow = 0.4;
uniform float motion = 1.0;
// Knocking on the glass, 1 fading to 0.
uniform float knock = 0.0;

varying vec3 local_position;

float cell_hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	vec3 p = local_position;
	float t = TIME * motion;
	float level = 1.28 + 0.012 * sin(p.x * 5.0 + t * 1.3) + knock * 0.05 * sin(p.x * 14.0 - TIME * 20.0);
	float wet = step(p.y, level);
	float low = clamp(0.55 - p.y * 0.42, 0.0, 1.0);
	// Columns of small bubbles.
	vec2 cell = vec2(floor(atan(p.x, p.z) * 17.0), floor((p.y - t * 0.16) * 20.0));
	float bubble = step(0.95, cell_hash(cell)) * wet;
	float line = (1.0 - smoothstep(0.0, 0.03, abs(p.y - level)));
	vec3 stock = stock_color.rgb * (0.35 + low);
	vec3 color = mix(glass_color.rgb * 0.5, stock, wet);
	ALBEDO = color * 0.5;
	EMISSION = (stock * wet * (0.22 + rim * 1.0) + stock_color.rgb * (bubble * 0.9 + line * 0.8)) * (glow + knock * 0.8);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	ALPHA = clamp(mix(0.08, 0.12, wet) + rim * 0.55 + bubble * 0.4 + line * 0.35, 0.0, 0.94);
}
