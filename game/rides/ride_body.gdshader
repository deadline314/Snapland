shader_type spatial;
render_mode diffuse_burley;
// Painted steel of a ride. The vertex colour is the paint; the art wears it in
// the part's own space, so scratches travel with a moving car. The ride's own
// bulbs light it from below and from its middle: `power` is how many are on.
#include "res://game/world/building_shade.gdshaderinc"

uniform sampler2D surface_art : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D grime_art : source_color, repeat_enable, filter_nearest_mipmap;
uniform float metres = 2.2;
// How deep the art's seams cut into the paint: low for sheet steel, whose lines
// would read as stitches on a thin pipe.
uniform float seams = 0.72;
uniform float gloss = 0.42;
uniform float metal = 0.18;
uniform float wear = 0.55;
uniform vec4 glow_tint : source_color = vec4(1.0, 0.78, 0.5, 1.0);
uniform float power = 0.4;
// World-space centre and reach of the ride's light.
uniform vec3 glow_from = vec3(0.0);
uniform float glow_reach = 9.0;

varying vec3 own;
varying vec3 own_normal;
varying vec3 spot;
varying vec3 facing;

void vertex() {
	own = VERTEX;
	own_normal = NORMAL;
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float backdrop = building_shade(IN_SHADOW_PASS, -VERTEX.z, SCREEN_UV, FRAGCOORD.xy);
	if (backdrop < 0.0) { discard; }
	vec3 side = abs(own_normal);
	vec2 at = side.y > 0.6 ? own.xz : (side.x > side.z ? own.zy : own.xy);
	vec3 art = texture(surface_art, at / metres).rgb;
	float relief = dot(art, vec3(0.333));
	float dirt = texture(grime_art, at / (metres * 2.3) + 0.37).r;
	vec3 paint = COLOR.rgb * mix(1.0, relief * 1.9, seams);
	// Chips show grey steel; dirt gathers below and in the seams.
	float chip = smoothstep(0.62, 0.72, dirt) * wear;
	paint = mix(paint, vec3(0.13, 0.12, 0.115) * (0.6 + relief), chip * 0.75);
	paint *= mix(1.0, 0.62 + 0.38 * smoothstep(0.1, 0.6, dirt), wear);
	ALBEDO = paint * backdrop;
	ROUGHNESS = mix(gloss, 0.92, chip);
	METALLIC = metal;
	SPECULAR = 0.4;
	float near = 1.0 - smoothstep(0.0, glow_reach, distance(spot, glow_from));
	float under = 0.55 + 0.45 * clamp(-facing.y, -0.4, 1.0) + 0.25 * max(dot(facing, normalize(glow_from - spot + vec3(0.001))), 0.0);
	EMISSION = paint * glow_tint.rgb * near * under * power * 0.85;
}
