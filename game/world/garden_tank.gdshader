shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, shadows_disabled;
// The containment tank: a tall cylinder still two-thirds full. Culture burns low
// in the stock, bubbles climb past whatever is folded up in there, and the
// cracks all start from the inside.

uniform vec4 stock_color : source_color = vec4(0.302, 1.0, 0.722, 1.0);
uniform vec4 glass_color : source_color = vec4(0.42, 0.55, 0.50, 1.0);
uniform float fill_height = 2.2;
uniform float glow = 0.6;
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
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.7);
	vec3 p = local_position;
	float t = TIME * motion;
	float around = atan(p.x, p.z);
	float level = fill_height + 0.015 * sin(around * 5.0 + t * 1.1) + knock * 0.06 * sin(around * 9.0 - TIME * 18.0);
	float wet = step(p.y, level);
	float low = clamp(1.15 - p.y * 0.42, 0.12, 1.0);
	vec2 cell = vec2(floor(around * 15.0), floor((p.y - t * 0.22) * 16.0));
	float bubble = step(0.955, cell_hash(cell)) * wet;
	float line = 1.0 - smoothstep(0.0, 0.04, abs(p.y - level));
	// Two impact stars on the camera side, struck from within.
	float crack = 0.0;
	for (int star = 0; star < 2; star++) {
		vec2 hit = star == 0 ? vec2(around - 0.45, (p.y - 1.75) * 0.72) : vec2(around + 0.55, (p.y - 2.65) * 0.72);
		float spoke = atan(hit.y, hit.x) * (star == 0 ? 1.91 : 1.43);
		float bend = 0.12 * sin(length(hit) * 40.0);
		float reach = star == 0 ? 0.62 : 0.42;
		crack += (1.0 - step(0.012, abs(fract(spoke + bend) - 0.5) * length(hit))) * (1.0 - step(reach, length(hit)));
		crack += 1.0 - step(0.012, abs(length(hit) - reach * 0.38));
	}
	crack = min(crack, 1.0);
	float scum = step(0.62, cell_hash(floor(vec2(around * 12.0, p.y * 5.0)))) * step(p.y, 0.5);
	vec3 stock = stock_color.rgb * low;
	vec3 color = mix(glass_color.rgb * 0.35, stock * 0.35, wet);
	ALBEDO = mix(color, vec3(0.02, 0.05, 0.03), scum * 0.8);
	EMISSION = (stock * wet * (0.16 + rim * 0.75) + stock_color.rgb * (bubble * 0.7 + line * 0.9 + crack * 0.35)) * (glow + knock * 1.4) * (1.0 - scum * 0.7);
	ROUGHNESS = 0.07;
	SPECULAR = 0.7;
	ALPHA = clamp(mix(0.10, 0.26, wet) + rim * 0.5 + bubble * 0.4 + line * 0.35 + crack * 0.7 + scum * 0.4, 0.0, 0.95);
}
