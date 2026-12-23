shader_type spatial;
render_mode diffuse_burley;
// Loose props in a kit's single merged mesh: drums, crate edges, barrier tape.
// UV2 is the foot of the prop each vertex belongs to, UV its foot height and how
// loosely it stands, so every one of them rocks by itself (nudge.gdshaderinc).
// Vertex colour is the paint; a pixel grain keeps round sides from reading flat.
#include "res://game/world/building_shade.gdshaderinc"
#include "res://game/world/nudge.gdshaderinc"
#include "res://game/world/decay.gdshaderinc"

const float TEXEL = 0.0625;
varying vec3 world_position;
varying vec3 world_normal;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	vec3 foot = (MODEL_MATRIX * vec4(UV2.x, UV.x, UV2.y, 1.0)).xyz;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 moved = nudge(foot.xz, world_position.y - foot.y, UV.y);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(moved, 0.0)).xyz;
}

void fragment() {
	float backdrop = building_shade(IN_SHADOW_PASS, -VERTEX.z, SCREEN_UV, FRAGCOORD.xy);
	if (backdrop < 0.0) { discard; }
	vec3 facing = abs(normalize(world_normal));
	vec2 plane = facing.y > 0.7 ? world_position.xz : vec2(world_position.x + world_position.z, world_position.y);
	vec2 cell = floor(plane / TEXEL);
	float shade = 1.0 + (grain(cell) - 0.5) * 0.12 + (grain(floor(cell / vec2(5.0, 3.0))) - 0.5) * 0.14;
	vec3 albedo = COLOR.rgb * shade;
	float roughness = 0.85;
	float specular = 0.2;
	apply_decay(albedo, roughness, specular, world_position, normalize(world_normal), 0.8);
	ALBEDO = albedo * backdrop;
	ROUGHNESS = roughness;
	SPECULAR = specular;
}
