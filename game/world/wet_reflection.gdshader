shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// The streak a lamp or a neon tube leaves on wet ground, drawn as a flat quad:
// v 0 lies at the foot of the light and v 1 toward the camera. It stands in for
// screen-space reflections. The instance colour is the light.
#include "res://game/world/wet_ground.gdshaderinc"

uniform float level = 1.0;
uniform float motion = 1.0;
// How much of the streak dry-looking ground still carries.
uniform float dry_share : hint_range(0.0, 1.0) = 0.34;
uniform float flood = 0.06;
uniform float grain = 24.0;

varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = floor(ground * grain) / grain;
	float t = TIME * motion;
	float water = standing_water(p, flood);
	// Rough paving shakes the picture sideways, more so far from the light.
	float shake = sin(p.y * 9.0 + p.x * 2.1 + t * 1.7) * 0.5 + sin(p.y * 23.0 - t * 2.6 + p.x * 5.0) * 0.5;
	float across = abs(UV.x - 0.5 + shake * 0.055 * (0.4 + UV.y)) * 2.0;
	float body = pow(max(0.0, 1.0 - across), 1.7) + 0.5 * pow(max(0.0, 1.0 - across * 2.6), 2.0);
	float along = smoothstep(0.0, 0.16, UV.y) * (1.0 - smoothstep(0.42, 1.0, UV.y));
	// Broken into dashes the way a wet street breaks a tube of light.
	float dash = 0.62 + 0.38 * step(0.36, fract(sin(floor(p.y * 7.0) * 12.9898 + floor(p.x * 2.0) * 4.1) * 43758.5453));
	float ring = rain_rings(p, t, 0.55) * water;
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(body * along * dash * mix(dry_share, 1.0, water) * level * COLOR.a + ring * body * 0.35 * level * COLOR.a, 0.0, 1.0);
}
