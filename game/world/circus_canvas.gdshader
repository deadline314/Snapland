shader_type spatial;
render_mode cull_disabled;
#include "res://game/world/decay.gdshaderinc"
// Striped tent canvas after the fire: walls, roofs, valances, awnings and runners share one
// mesh. UV.x counts stripes along the cloth, UV.y runs from the pinned edge (0)
// to the hem (1). The vertex colour is the coloured stripe; UV2.x is the number
// of scallops cut into the hem per stripe (0 keeps it straight) and UV2.y how
// far the hem may billow in the wind (below 0 the cloth never burned). With motion at 0 the cloth holds still.

uniform vec4 pale_stripe : source_color = vec4(0.55, 0.53, 0.48, 1.0);
uniform vec4 hem_trim : source_color = vec4(0.23, 0.10, 0.09, 1.0);
// Share of the cloth that burned away, from the hem inwards.
uniform float burned = 0.55;
uniform float motion = 1.0;

varying vec3 dye;
varying vec2 cut;
varying vec3 world_position;

void vertex() {
	dye = COLOR.rgb;
	cut = UV2;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * motion * 1.7 + world_position.x * 0.9 + world_position.z * 0.7) + 0.5 * sin(TIME * motion * 2.9 + world_position.x * 1.6);
	VERTEX += NORMAL * sway * max(UV2.y, 0.0) * UV.y;
}

void fragment() {
	// Holes follow the same grime the walls wear, in pixel steps.
	vec2 plane = floor(vec2(world_position.x + world_position.z, world_position.y) * 16.0) / 16.0;
	vec4 grime = texture(snapland_grime, plane * 0.043 + vec2(0.13, 0.4));
	float fire = grime.g * 0.6 + grime.a * 0.4 + UV.y * 0.35 * step(0.001, burned);
	float edge = 1.18 - burned * 0.62;
	if (cut.y >= 0.0 && fire > edge) {
		discard;
	}
	float scallop = 0.0;
	if (cut.x > 0.0) {
		float across = fract(UV.x * cut.x) * 2.0 - 1.0;
		// The hem hangs lowest in the middle of each scallop.
		float hem = 0.45 + 0.55 * sqrt(max(0.0, 1.0 - across * across));
		if (UV.y > hem) {
			discard;
		}
		scallop = smoothstep(hem - 0.16, hem - 0.1, UV.y);
	}
	float coloured = step(0.5, fract(UV.x * 0.5));
	vec3 cloth = mix(pale_stripe.rgb, dye, coloured);
	// A soft fold down the middle of every stripe and a coarse weave grain.
	cloth *= 0.86 + 0.14 * cos((fract(UV.x) - 0.5) * 6.2832);
	vec2 weave = floor(vec2(UV.x * 14.0, UV.y * 40.0));
	cloth *= 0.97 + 0.05 * fract(sin(dot(weave, vec2(12.9898, 78.233))) * 43758.5453);
	cloth *= mix(1.0, 0.82, smoothstep(0.75, 1.0, UV.y) * (1.0 - step(0.001, cut.x)));
	cloth = mix(cloth, hem_trim.rgb, scallop);
	cloth *= mix(1.0, 0.16, smoothstep(edge - 0.16, edge - 0.02, fire) * step(0.0, cut.y));
	cloth *= 0.55 + 0.45 * (1.0 - grime.g * 0.8);
	ALBEDO = cloth;
	ROUGHNESS = 0.92;
}
