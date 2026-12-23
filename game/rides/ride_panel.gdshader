shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Hand-painted scenery boards: rounding boards, backdrops, booth fronts. Each
// board shows one cell of a shared sheet through its UVs and is lit by its own
// row of bulbs.
#include "res://game/world/building_shade.gdshaderinc"
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float power = 0.4;
uniform vec4 glow_tint : source_color = vec4(1.0, 0.82, 0.6, 1.0);

void fragment() {
	float backdrop = building_shade(IN_SHADOW_PASS, -VERTEX.z, SCREEN_UV, FRAGCOORD.xy);
	if (backdrop < 0.0) { discard; }
	vec4 art = texture(sheet, UV);
	if (art.a < 0.5) { discard; }
	ALBEDO = art.rgb * backdrop * COLOR.rgb;
	ROUGHNESS = 0.55;
	SPECULAR = 0.3;
	EMISSION = art.rgb * glow_tint.rgb * mix(0.12, 0.55, power);
}
