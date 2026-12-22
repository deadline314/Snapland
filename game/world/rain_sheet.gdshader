shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Rain as one upright sheet: three depths of falling streaks. Two or three
// sheets at different distances fill a street for the price of two or three
// draws. Without motion there is no rain in the air, only on the ground.

uniform vec4 tint : source_color = vec4(0.62, 0.68, 0.86, 1.0);
uniform float strength = 0.20;
// Streaks per metre of width, and metres the drops fall in one second.
uniform float density = 2.2;
uniform float fall = 13.0;
uniform vec2 size = vec2(24.0, 12.0);
uniform float motion = 1.0;

float dice(uint seed) {
	seed = (seed ^ 61u) ^ (seed >> 16u);
	seed *= 9u;
	seed ^= seed >> 4u;
	seed *= 0x27d4eb2du;
	seed ^= seed >> 15u;
	return float(seed >> 8u) / 16777216.0;
}

float streaks(vec2 metres, float scale, float t) {
	float slot = metres.x * density * scale + metres.y * 0.10;
	uint column = uint(int(floor(slot)) + 4096);
	float seed = dice(column * 7u + uint(scale * 10.0));
	float drop = metres.y * (0.24 + seed * 0.12) + t * fall * (0.22 + seed * 0.08) + seed * 17.0;
	uint number = uint(int(floor(drop)) + 65536);
	float lit = step(0.45, dice(column * 131u + number));
	float body = fract(drop);
	float narrow = 1.0 - smoothstep(0.02, 0.10 * scale, abs(fract(slot) - 0.2 - seed * 0.6));
	return lit * narrow * smoothstep(0.0, 0.03, body) * (1.0 - smoothstep(0.05, 0.22, body));
}

void fragment() {
	vec2 metres = vec2(UV.x, 1.0 - UV.y) * size;
	float t = TIME * motion;
	float rain = streaks(metres, 1.0, t) + streaks(metres + 3.7, 1.7, t) * 0.6 + streaks(metres + 9.1, 0.6, t) * 0.8;
	vec2 rim = smoothstep(vec2(0.0), vec2(0.08, 0.10), UV) * smoothstep(vec2(0.0), vec2(0.08, 0.05), 1.0 - UV);
	ALBEDO = tint.rgb;
	ALPHA = clamp(rain * strength * rim.x * rim.y, 0.0, 1.0) * motion;
}
