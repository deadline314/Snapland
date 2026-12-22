shader_type spatial;
#include "res://game/world/building_shade.gdshaderinc"
#include "res://game/world/decay.gdshaderinc"
// How much of the region's wear this surface takes; 0 keeps it factory clean.
uniform float wear = 1.0;
uniform vec4 base_color : source_color = vec4(0.43, 0.29, 0.18, 1.0);
uniform float plank_scale = 1.0;
varying vec3 local_position;
varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	local_position = VERTEX;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float backdrop = building_shade(IN_SHADOW_PASS, -VERTEX.z, SCREEN_UV, FRAGCOORD.xy);
	if (backdrop < 0.0) { discard; }
	vec2 grain = local_position.xz * vec2(1.5, 17.0) * plank_scale;
	float fibers = sin(grain.y + sin(grain.x * 1.7) * 0.42) * 0.035;
	float seam = smoothstep(0.018, 0.0, abs(fract(grain.y * 0.11) - 0.5));
	float printed = 0.94 + fibers - seam * 0.09;
	ALBEDO = base_color.rgb * printed;
	ROUGHNESS = 0.94;
	SPECULAR = 0.3;
	vec3 worn_albedo = ALBEDO;
	float worn_roughness = ROUGHNESS;
	float worn_specular = SPECULAR;
	apply_decay_on(worn_albedo, worn_roughness, worn_specular, world_position, world_normal, wear, 0.15);
	ALBEDO = worn_albedo;
	ROUGHNESS = worn_roughness;
	SPECULAR = worn_specular;
	ALBEDO *= backdrop;
}
