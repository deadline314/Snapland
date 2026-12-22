shader_type spatial;
render_mode cull_disabled;
// The algae raceway and its drains: black nutrient, rafts of culture that burn
// brighter where something disturbs them. `channel_flow` other than zero makes a
// narrow channel: UV.x runs along it in metres. `splashes` are rings from
// whatever just dropped in; a surge (the feed valve) lights the whole pool.

#include "res://game/world/wind.gdshaderinc"

uniform bool reduced_motion = false;
uniform float channel_flow = 0.0;
// 1 crusts the rim of a rectangular pool; 0 for basins of any shape.
uniform float bank = 1.0;
uniform vec4 deep_color : source_color = vec4(0.012, 0.030, 0.028, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.030, 0.085, 0.066, 1.0);
uniform vec4 sheen_color : source_color = vec4(0.30, 0.48, 0.42, 1.0);
uniform vec4 accent : source_color = vec4(0.302, 1.0, 0.722, 1.0);
uniform float glow = 0.6;
uniform float surge = 0.0;
// x, z, age in seconds (negative when unused), unused.
uniform vec4 splashes[4];
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float phase = reduced_motion ? 0.0 : TIME;
	vec2 at = (floor(world_position.xz * 16.0) + 0.5) / 16.0;
	vec3 water;
	float culture;
	float sheen;
	if (channel_flow != 0.0) {
		float along = floor(UV.x * 16.0) / 16.0 - phase * channel_flow;
		float streak = wind_noise(vec2(along * 1.6, UV.y * 3.0));
		culture = smoothstep(0.55, 0.75, streak);
		sheen = step(0.86, wind_noise(vec2(along * 5.0, UV.y * 6.0)));
		water = shallow_color.rgb;
	} else {
		// The paddle drives the pool round, so the rafts slide and shear.
		vec2 drift = vec2(sin(at.y * 0.5 + phase * 0.05) * 0.5, phase * 0.09);
		float raft = wind_noise(at * 0.75 + drift) * 0.62 + wind_noise(at * 2.6 + drift * 1.7) * 0.38;
		culture = smoothstep(0.50, 0.60, raft) * (0.45 + 0.55 * smoothstep(0.60, 0.74, raft));
		culture += (step(0.50, raft) - step(0.525, raft)) * 0.6;
		sheen = step(0.80, wind_noise(at * vec2(2.2, 7.0) + vec2(phase * 0.2, phase * 0.35)));
		vec2 rim = min(UV, 1.0 - UV);
		float crust = 1.0 - smoothstep(0.0, 0.05, min(rim.x, rim.y) + 0.02 * wind_noise(at * 5.0));
		water = mix(deep_color.rgb, shallow_color.rgb, 0.4 + 0.6 * wind_noise(at * 0.4));
		culture = max(culture, crust * bank * 0.8);
	}
	float stirred = walker_brush(world_position.xz, 2.4);
	float ring_light = 0.0;
	for (int index = 0; index < 4; index++) {
		float age = splashes[index].z;
		if (age >= 0.0) {
			float ring = abs(distance(world_position.xz, splashes[index].xy) - age * 0.75);
			ring_light += (1.0 - smoothstep(0.03, 0.14, ring)) * (1.0 - smoothstep(0.6, 1.6, age));
		}
	}
	float light = culture * (0.30 + 0.9 * stirred + 1.6 * surge) + ring_light * 1.4;
	ALBEDO = mix(water, accent.rgb * 0.16, clamp(culture, 0.0, 1.0)) + sheen_color.rgb * sheen * 0.10;
	EMISSION = accent.rgb * light * glow;
	ROUGHNESS = 0.22;
	SPECULAR = 0.45;
}
