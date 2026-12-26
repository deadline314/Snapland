shader_type spatial;
render_mode diffuse_burley;
// Pixel-grain material art for the ruined park: concrete, container steel,
// panels, tiles, planks. Mapped in metres from the world position, so any box
// can be any size without stretching; drums unroll around their own axis.
// Instance or vertex colour is the paint; the texture brings the wear.
#include "res://game/world/building_shade.gdshaderinc"
#include "res://game/world/decay.gdshaderinc"
#include "res://game/world/nudge.gdshaderinc"

uniform sampler2D surface_art : source_color, repeat_enable, filter_nearest_mipmap;
uniform float metres = 4.0;
uniform vec4 tint : source_color = vec4(1.0);
// A sunny district's own paint over its bare grey, and how much of it.
uniform vec4 cheer : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform bool unrolled = false;
uniform float surface_roughness = 0.86;
uniform float metal = 0.0;
uniform float wear = 0.8;
uniform float rusting = 1.0;
// Parts that move carry their surface with them instead of sliding under it.
uniform bool rides = false;

varying vec3 world_position;
varying vec3 world_normal;
varying vec3 art_position;
varying vec3 art_normal;
varying vec2 roll;
varying float cap;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Paint a little see-through marks a loose prop: it rocks when brushed past.
	if (COLOR.a < 0.999) {
		vec3 foot = MODEL_MATRIX[3].xyz - vec3(0.0, length(MODEL_MATRIX[1].xyz) * 0.5, 0.0);
		VERTEX += (inverse(MODEL_MATRIX) * vec4(nudge(foot.xz, world_position.y - foot.y, 1.0 - COLOR.a), 0.0)).xyz;
	}
	art_position = rides ? VERTEX : world_position;
	art_normal = rides ? NORMAL : world_normal;
	float round_scale = length(MODEL_MATRIX[0].xyz);
	cap = step(0.7, abs(NORMAL.y));
	roll = cap > 0.5 ? VERTEX.xz * round_scale : vec2(UV.x * 3.14159 * round_scale, -VERTEX.y * length(MODEL_MATRIX[1].xyz));
}

void fragment() {
	float backdrop = building_shade(IN_SHADOW_PASS, -VERTEX.z, SCREEN_UV, FRAGCOORD.xy);
	if (backdrop < 0.0) { discard; }
	vec3 facing = normalize(art_normal);
	vec2 at;
	if (unrolled) {
		at = roll;
	} else if (abs(facing.y) > 0.7) {
		at = art_position.xz;
	} else {
		// Along the wall whatever its yaw, and up.
		vec2 along = normalize(vec2(facing.z, -facing.x));
		at = vec2(dot(art_position.xz, along), -art_position.y);
	}
	vec3 paint = tint.rgb * COLOR.rgb;
	float most = max(paint.r, max(paint.g, paint.b));
	float bare = 1.0 - smoothstep(0.12, 0.5, (most - min(paint.r, min(paint.g, paint.b))) / max(most, 0.001));
	paint = mix(paint, paint * cheer.rgb * 1.5, bare * cheer.a);
	paint = max(mix(vec3(dot(paint, vec3(0.3, 0.59, 0.11))), paint, 1.0 + 0.45 * cheer.a), vec3(0.0));
	vec3 albedo = texture(surface_art, at / metres).rgb * paint * 1.9;
	float roughness = surface_roughness;
	float specular = 0.25;
	apply_decay_on(albedo, roughness, specular, world_position, normalize(world_normal), rides ? wear * 0.4 : wear, rusting);
	ALBEDO = albedo * backdrop;
	// Wet steel shines but never mirrors the sun into one white patch.
	ROUGHNESS = max(roughness, 0.36);
	SPECULAR = specular;
	METALLIC = metal;
}
