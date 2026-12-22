shader_type spatial;
render_mode diffuse_burley;
// Every level surface of the runaway plant laboratory: tile, concrete and steel
// art in world metres, moss in the joints, bare earth where the slab gave way,
// and the strands the specimen has pushed out under all of it. They start at the
// tank, fork each time their distance doubles, and carry its slow double beat.

#include "res://game/world/building_shade.gdshaderinc"
#include "res://game/world/decay.gdshaderinc"
#include "res://game/world/wind.gdshaderinc"

uniform sampler2D surface_art : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D soil_art : source_color, repeat_enable, filter_nearest_mipmap;
uniform float metres = 2.4;
uniform vec4 tint : source_color = vec4(0.7, 0.75, 0.7, 1.0);
uniform float surface_roughness = 0.6;
uniform float metal = 0.0;
uniform float wear = 0.9;
uniform float moss = 0.5;
// How much of the slab has broken down to earth.
uniform float soil : hint_range(0.0, 1.0) = 0.0;
// World x/z of the tank the strands grow from.
uniform vec2 heart = vec2(0.0);
uniform float strands = 1.0;
uniform vec4 accent : source_color = vec4(0.302, 1.0, 0.722, 1.0);
uniform float glow = 1.0;
uniform float motion = 1.0;
// A knock on the tank runs out along the strands, 1 fading to 0.
uniform float surge = 0.0;

const float TEXEL = 0.0625;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Distance in metres to the nearest strand, and how far along the net we are.
float strand_distance(vec2 from_heart, out float reach) {
	vec2 bent = from_heart + (vec2(wind_noise(from_heart * 0.8 + 3.0), wind_noise(from_heart * 0.8 + 41.0)) - 0.5) * 1.3;
	bent += (vec2(wind_noise(from_heart * 2.7 + 9.0), wind_noise(from_heart * 2.7 + 23.0)) - 0.5) * 0.34;
	reach = length(bent);
	float ring = floor(log2(max(reach, 1.6) / 1.6));
	float inner = 1.6 * exp2(ring);
	float count = 7.0 * exp2(ring);
	float along = clamp((reach - inner) / inner, 0.0, 1.0);
	float lane = (atan(bent.y, bent.x) / 6.2831853 + 0.5) * count;
	float spread = 0.25 * smoothstep(0.05, 1.0, along);
	float side = fract(lane) - 0.5;
	float gap = min(abs(side - spread), abs(side + spread));
	// Some branches never made it.
	float dead = step(0.93 - 0.10 * ring, wind_hash(vec2(floor(lane), ring)));
	return gap * 6.2831853 * reach / count + dead;
}

void fragment() {
	float backdrop = building_shade(IN_SHADOW_PASS, -VERTEX.z, SCREEN_UV, FRAGCOORD.xy);
	if (backdrop < 0.0) { discard; }
	vec3 facing = normalize(world_normal);
	bool level = facing.y > 0.7;
	vec2 at = level ? world_position.xz : (abs(facing.x) > abs(facing.z) ? world_position.zy : world_position.xy);
	vec3 art = texture(surface_art, at / metres).rgb;
	vec3 albedo = art * tint.rgb * 1.9;
	float roughness = surface_roughness;
	float specular = 0.3;
	vec2 grain = (floor(at / TEXEL) + 0.5) * TEXEL;
	float patchy = wind_noise(grain * 0.42 + 11.0) * 0.65 + wind_noise(grain * 1.9) * 0.35;
	// Moss sits where the art is darkest: joints, cracks, the lee of rivets.
	float dark = 1.0 - smoothstep(0.10, 0.34, dot(art, vec3(0.33)));
	float mossy = moss * clamp(smoothstep(0.50, 0.72, patchy) + dark * smoothstep(0.25, 0.5, patchy), 0.0, 1.0);
	vec3 moss_tone = mix(vec3(0.016, 0.040, 0.022), vec3(0.052, 0.104, 0.046), wind_hash(floor(at / TEXEL)));
	albedo = mix(albedo, moss_tone, mossy * 0.85);
	float earth = 0.0;
	if (soil > 0.0 && level) {
		float broken = wind_noise(grain * 0.21 + 5.0) * 0.6 + wind_noise(grain * 0.8 + 2.0) * 0.28 + wind_noise(grain * 3.1) * 0.12;
		earth = step(1.0 - soil, broken);
		float lip = step(1.0 - soil - 0.025, broken) - earth;
		vec3 ground = texture(soil_art, at / 5.0).rgb * vec3(0.46, 0.56, 0.48);
		albedo = mix(albedo * (1.0 - 0.45 * lip), mix(ground, moss_tone, smoothstep(0.55, 0.8, patchy) * 0.6), earth);
		roughness = mix(roughness, 0.95, earth);
	}
	apply_decay(albedo, roughness, specular, world_position, facing, wear * (1.0 - 0.4 * earth));
	vec3 light = vec3(0.0);
	if (level && strands > 0.0) {
		float reach;
		float gap = strand_distance(grain - heart, reach);
		float width = mix(0.085, 0.032, smoothstep(1.5, 14.0, reach));
		float core = 1.0 - step(width, gap);
		// The slab is stained and lifted for a hand's width either side.
		albedo *= 1.0 - 0.5 * (1.0 - smoothstep(width, width * 4.0, gap)) * strands;
		float beat = fract(reach * 0.085 - TIME * motion * 0.23);
		float pulse = exp(-60.0 * beat * beat) + 0.55 * exp(-90.0 * (beat - 0.14) * (beat - 0.14));
		pulse = mix(0.45, pulse, step(0.5, motion));
		float near = walker_brush(world_position.xz, 2.6);
		float shock = surge * exp(-1.6 * abs(reach - (1.0 - surge) * 16.0));
		float level_now = 0.20 + 0.85 * pulse + 1.1 * near + 3.0 * shock;
		light = accent.rgb * core * strands * level_now * glow * (1.0 - smoothstep(17.0, 25.0, reach));
		light += accent.rgb * (1.0 - smoothstep(width, 0.32, gap)) * (near * 0.10 + shock * 0.4 + 0.03) * glow * strands;
	}
	ALBEDO = albedo * backdrop;
	EMISSION = light;
	// Wet slab shines but never mirrors the sun into one white patch.
	ROUGHNESS = max(roughness, 0.42);
	SPECULAR = specular;
	METALLIC = metal * (1.0 - mossy) * (1.0 - earth);
}
