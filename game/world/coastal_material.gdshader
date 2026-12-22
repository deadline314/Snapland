shader_type spatial;
render_mode diffuse_burley;

// 0 dry .. 1 soaked: set by a passing shower (ART-72).
global uniform float snapland_wetness;
uniform sampler2D atlas_texture : source_color, filter_nearest;
uniform int tile_index = 0;
uniform float world_tile_size = 2.0;
uniform vec4 tint : source_color = vec4(1.0);
// Registered buildings use a controller-owned copy of the source material.
// Floors retain their untouched source; no per-mesh instance buffer is needed.
#include "res://game/world/building_shade.gdshaderinc"
#include "res://game/world/decay.gdshaderinc"
// How much of the region's wear this surface takes; 0 keeps it factory clean.
uniform float wear = 1.0;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float backdrop = building_shade(IN_SHADOW_PASS, -VERTEX.z, SCREEN_UV, FRAGCOORD.xy);
	if (backdrop < 0.0) { discard; }
	vec3 n = abs(normalize(world_normal));
	vec2 material_position;
	if (n.y >= n.x && n.y >= n.z) {
		material_position = world_position.xz;
	} else if (n.x >= n.z) {
		material_position = world_position.zy;
	} else {
		material_position = world_position.xy;
	}
	vec2 tile_uv = fract(material_position / max(world_tile_size, 0.01));
	vec2 cell_size = vec2(0.25, 0.5);
	vec2 cell_origin = vec2(float(tile_index % 4) * cell_size.x, float(tile_index / 4) * cell_size.y);
	// The source atlas is 1774x887 (cells are 443.5px square). Leave a two-pixel
	// inset inside each cell so nearest sampling cannot bleed a neighboring tile.
	vec2 inset = vec2(2.0 / (1774.0 * cell_size.x), 2.0 / (887.0 * cell_size.y));
	vec2 safe_uv = inset + tile_uv * (vec2(1.0) - 2.0 * inset);
	ALBEDO = texture(atlas_texture, cell_origin + safe_uv * cell_size).rgb * tint.rgb;
	ROUGHNESS = 0.86;
	SPECULAR = 0.14;
	// Rain darkens stone and boards and leaves a sheen on them.
	ALBEDO *= 1.0 - 0.3 * snapland_wetness;
	ROUGHNESS = mix(0.86, 0.3, snapland_wetness);
	SPECULAR = mix(0.14, 0.5, snapland_wetness);
	vec3 worn_albedo = ALBEDO;
	float worn_roughness = ROUGHNESS;
	float worn_specular = SPECULAR;
	// Tile 7 of the atlas is riveted plate; the rest is stone, timber and roofing.
	apply_decay_on(worn_albedo, worn_roughness, worn_specular, world_position, world_normal, wear, tile_index == 7 ? 1.0 : 0.12);
	ALBEDO = worn_albedo;
	ROUGHNESS = worn_roughness;
	SPECULAR = worn_specular;
	ALBEDO *= backdrop;
}
