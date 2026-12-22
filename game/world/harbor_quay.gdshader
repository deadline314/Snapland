shader_type spatial;
// Working ground of the drowned port: two materials worn into each other,
// painted container bays, crane rails, oil and standing water. Metres are the
// port's own (`origin` is where the port stands in the world).
#include "res://game/world/wet_ground.gdshaderinc"

uniform sampler2D base_art : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D worn_art : source_color, repeat_enable, filter_nearest_mipmap;
uniform float base_metres = 4.0;
uniform float worn_metres = 4.0;
uniform vec4 base_tint : source_color = vec4(1.0);
uniform vec4 worn_tint : source_color = vec4(1.0);
uniform vec2 origin = vec2(0.0);
// Container bays: length and width of one bay in metres, 0 for none.
uniform vec2 bay = vec2(0.0);
uniform vec2 bay_offset = vec2(0.0);
// Crane rails running along x (rail_z) or along z (rail_x); two each, 999 for none.
uniform vec2 rail_z = vec2(999.0);
uniform vec2 rail_x = vec2(999.0);
uniform float flood = 0.03;
uniform vec4 sky_color : source_color = vec4(0.1, 0.13, 0.14, 1.0);
uniform float motion = 1.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float stripe(float value, float half_width) {
	return 1.0 - step(half_width, abs(value));
}

void fragment() {
	vec2 ground = at.xz;
	if (facing.y < 0.7) {
		// Quay wall: slime below the tide mark, rust running down from the edge.
		vec2 plane = abs(facing.x) > 0.7 ? at.zy : at.xy;
		vec3 wall = texture(base_art, plane / base_metres).rgb * base_tint.rgb * 0.62;
		vec4 dirt = texture(snapland_grime, plane * vec2(0.31, 0.09));
		wall = mix(wall, vec3(0.018, 0.030, 0.024), smoothstep(0.06, -0.10, at.y + dirt.g * 0.08));
		wall = mix(wall, RUST * 0.8, smoothstep(0.55, 0.8, dirt.b) * 0.7);
		ALBEDO = wall;
		ROUGHNESS = 0.6;
		SPECULAR = 0.3;
	} else {
		vec2 local = floor((ground - origin) * 24.0) / 24.0;
		vec4 broad = texture(snapland_grime, ground * 0.043 + vec2(0.71, 0.23));
		vec4 near = texture(snapland_grime, ground * 0.21);
		float worn = smoothstep(0.46, 0.54, broad.g * 0.72 + near.g * 0.30);
		vec3 tone = mix(texture(base_art, ground / base_metres).rgb * base_tint.rgb, texture(worn_art, ground / worn_metres).rgb * worn_tint.rgb, worn);
		float roughness = 0.88;
		// Paint survives in chips.
		float chips = step(0.34, near.g + near.r * 0.2) * (1.0 - near.r * 0.7);
		if (bay.x > 0.0) {
			vec2 slot = mod(local - bay_offset, bay);
			slot = min(slot, bay - slot);
			float line = max(stripe(slot.x, 0.05), stripe(slot.y, 0.05));
			vec2 index = floor((local - bay_offset) / bay);
			// A cross in every third bay: nothing may stand there.
			vec2 inside = (mod(local - bay_offset, bay) / bay - 0.5);
			float cross_out = step(0.5, fract((index.x + index.y * 2.0) / 3.0 + 0.1)) * stripe(abs(inside.x) - abs(inside.y), 0.022) * step(max(abs(inside.x), abs(inside.y)), 0.40);
			tone = mix(tone, vec3(0.36, 0.24, 0.07), max(line, cross_out * 0.8) * chips * 0.62);
		}
		float rail = min(min(abs(local.y - rail_z.x), abs(local.y - rail_z.y)), min(abs(local.x - rail_x.x), abs(local.x - rail_x.y)));
		float groove = 1.0 - step(0.15, rail);
		float steel = 1.0 - step(0.055, rail);
		tone = mix(tone, vec3(0.020, 0.022, 0.022), groove * 0.85);
		tone = mix(tone, vec3(0.20, 0.19, 0.18), steel);
		roughness = mix(roughness, 0.32, steel);
		// Rust chips and cracks.
		tone = mix(tone, RUST * (0.6 + near.g), smoothstep(0.70, 0.95, near.b * 0.7 + broad.b * 0.5) * 0.55);
		tone *= 1.0 - near.r * 0.55;
		// Oil soaked into the ground, then water standing on top with a thin film.
		float oil = smoothstep(0.52, 0.68, texture(snapland_grime, ground * 0.031 + vec2(0.13, 0.57)).g);
		tone *= 1.0 - oil * 0.45;
		float water = standing_water(ground, flood);
		float ring = rain_rings(ground, TIME * motion, 0.9) * water;
		vec3 film = 0.5 + 0.5 * cos(6.283 * (near.a * 1.6 + broad.g + vec3(0.0, 0.33, 0.67)));
		tone = mix(tone, tone * 0.22, water);
		tone += film * water * oil * vec3(0.040, 0.030, 0.034);
		ALBEDO = tone + ring * 0.05;
		EMISSION = sky_color.rgb * water * (0.055 + ring * 0.10);
		ROUGHNESS = mix(roughness, 0.10, water);
		SPECULAR = mix(0.22, 0.5, water);
	}
}
