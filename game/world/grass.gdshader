shader_type spatial;
render_mode cull_back;

#include "res://game/world/decay.gdshaderinc"
// What the lawn became once nobody watered it.
global uniform sampler2D snapland_dead_ground : source_color, repeat_enable, filter_linear_mipmap;

// 0 dry .. 1 soaked: set by a passing shower (ART-72).
global uniform float snapland_wetness;

#include "res://game/world/wind.gdshaderinc"

// Toward a themed district the lawn takes on that district's ground colour:
// rgb is the colour and alpha the amount, laid over the island's shore grid.
uniform bool district_blend = false;
uniform sampler2D district_tint : source_color, filter_linear, repeat_disable;
uniform vec2 tint_origin;
uniform vec2 tint_inverse_size;
// World rects (min x, min z, max x, max z) where a district sinks water or a
// channel below the lawn.
uniform vec4 cutouts[8];
uniform int cutout_count = 0;

varying vec3 world_position;

// A district under heavy canopy darkens the island's meadow instead of painting its own.
uniform vec3 shade : source_color = vec3(1.0);

// World detail is snapped to this grid so the lawn keeps a pixel-art grain.
const float TEXEL = 0.2;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	for (int index = 0; index < cutout_count; index++) {
		vec4 hole = cutouts[index];
		if (world_position.x > hole.x && world_position.z > hole.y && world_position.x < hole.z && world_position.z < hole.w) {
			discard;
		}
	}
	vec2 cell = floor(world_position.xz / TEXEL) * TEXEL;
	// Irregular meadow patches instead of a checkerboard: two noise scales,
	// posterised into a few flat tones.
	float patches = wind_noise(cell * 0.11 + vec2(3.7, 9.1)) * 0.65 + wind_noise(cell * 0.37 + vec2(21.0, 4.0)) * 0.35;
	float tone = floor(patches * 4.0) / 3.0;
	vec3 meadow = mix(vec3(0.098, 0.2, 0.128), vec3(0.142, 0.243, 0.152), clamp(tone, 0.0, 1.0));
	// Dry clover drifts where the two scales disagree.
	float clover = step(0.78, wind_noise(cell * 0.23 + vec2(51.0, 17.0))) * step(0.5, patches);
	meadow = mix(meadow, vec3(0.158, 0.236, 0.128), clover * 0.55);

	// A gust lifts the blades: the lawn brightens in travelling fronts and the
	// scattered blade flecks lean over by a texel.
	float gust = wind_gust(cell);
	vec2 blade_cell = floor((world_position.xz + WIND_DIRECTION * gust * TEXEL * 1.5) * vec2(2.4, 3.1));
	float blade_seed = wind_hash(blade_cell + vec2(4.13, 71.7));
	float blade = step(0.93, blade_seed) * step(0.3, fract(world_position.z * 0.42 + blade_seed));
	float speckle = wind_hash(floor(world_position.xz * 7.0) + vec2(18.1, 3.7));
	meadow += vec3((speckle - 0.5) * 0.012 + blade * 0.02);
	meadow += vec3(0.03, 0.042, 0.012) * gust;

	if (district_blend) {
		vec4 tint = texture(district_tint, (cell - tint_origin) * tint_inverse_size);
		// Stepped and stippled, so the change keeps the lawn's pixel grain.
		float amount = floor(tint.a * 5.0 + wind_hash(cell * 1.7 + vec2(9.2, 3.3))) / 5.0;
		meadow = mix(meadow, tint.rgb * (0.40 + tone * 0.12 + blade * 0.05), clamp(amount, 0.0, 1.0));
	}

	// Fresh and sunny: a warm leaf green, never mint.
	meadow *= vec3(0.98, 0.94, 0.50);

	// Grass presses down in a small ring around the walker.
	float pressed = walker_brush(cell, 0.9);
	meadow *= 1.0 - pressed * 0.1;

	// The lawn receives the key light, so its albedo stays about half of an
	// ambient-only value: sunlit grass keeps the authored meadow tone and cast
	// shadows read as shadows instead of disappearing on grass.
	ALBEDO = meadow * shade * (1.0 - 0.18 * snapland_wetness);
	ROUGHNESS = mix(0.97, 0.6, snapland_wetness);
	SPECULAR = 0.2;
	float worn = decay_at(world_position.xz);
	// The lawn dies in patches, not along a ruler.
	// Green all the way out, with dry patches where nobody waters it.
	worn *= smoothstep(0.60, 0.80, patches) * 0.6;
	if (worn > 0.0) {
		vec3 dead = texture(snapland_dead_ground, world_position.xz * 0.085).rgb;
		// A second, turned sampling breaks the repeat across open ground.
		vec3 far_dead = texture(snapland_dead_ground, mat2(vec2(0.76, 0.65), vec2(-0.65, 0.76)) * world_position.xz * 0.031 + 0.4).rgb;
		dead = dead * (0.45 + 1.1 * dot(far_dead, vec3(0.33))) * 1.25;
		if (district_blend) {
			vec4 tint = texture(district_tint, (cell - tint_origin) * tint_inverse_size);
			dead = mix(dead, dead * (0.55 + tint.rgb), tint.a * 0.7);
		}
		// Weeds hold on where the old turf patches were.
		dead = mix(dead, vec3(0.105, 0.125, 0.085) * (0.7 + tone * 0.6), clover * 0.5 + blade * 0.35);
		ALBEDO = mix(ALBEDO, dead, worn);
		vec4 broad = texture(snapland_grime, world_position.xz * 0.031);
		float pool = standing_water(broad.a, worn);
		ALBEDO = puddled(ALBEDO, broad.a, worn);
		ROUGHNESS = mix(ROUGHNESS, 0.12, pool);
		SPECULAR = mix(SPECULAR, 0.42, pool);
	}
}
