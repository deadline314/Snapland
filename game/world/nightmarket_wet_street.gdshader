shader_type spatial;
render_mode diffuse_burley;
// Black-market ground that never dries: worn asphalt patched with tile, water in
// every dip, and the whole street of signs smeared down it. There is no screen
// space reflection; the smears are made up from columns of light that run toward
// the camera, broken where the puddles end (see wet_ground.gdshaderinc).
#include "res://game/world/wet_ground.gdshaderinc"

uniform sampler2D base_art : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D worn_art : source_color, repeat_enable, filter_nearest_mipmap;
uniform float base_metres = 5.0;
uniform float worn_metres = 2.4;
uniform bool rooftop = false;
uniform vec4 stone_tint : source_color = vec4(0.63, 0.65, 0.69, 1.0);
uniform vec4 reflected_sky : source_color = vec4(0.29, 0.38, 0.52, 1.0);
uniform vec4 west_lantern : source_color = vec4(1.0);
uniform vec4 east_lantern : source_color = vec4(1.0);
uniform vec4 roof_lantern : source_color = vec4(1.0);
uniform vec2 west_pool;
uniform vec2 east_pool;
uniform vec2 roof_pool;
uniform vec4 shelter_rect;
uniform vec4 neon_hot : source_color = vec4(1.0, 0.14, 0.52, 1.0);
uniform vec4 neon_cool : source_color = vec4(0.18, 0.78, 0.88, 1.0);
uniform float reflection_energy = 0.62;
uniform bool reflections_move = true;
// Share of the ground under water; negative keeps only the deepest dips.
uniform float flood = 0.07;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float dice(float seed) {
	return fract(sin(seed * 12.9898) * 43758.5453);
}

float sheltered_floor(vec2 position) {
	vec2 edge = min(position - shelter_rect.xy, shelter_rect.zw - position);
	return smoothstep(-0.15, 0.36, min(edge.x, edge.y));
}

// Signs of the street behind, pulled into streaks: `across` picks the sign,
// `along` breaks it into dashes.
vec3 sign_smear(vec2 ground, vec2 front, float t) {
	float along = dot(ground, front);
	float across = dot(ground, vec2(front.y, -front.x));
	across += (sin(along * 8.0 + t * 1.5) + sin(along * 19.0 - t * 2.3)) * 0.045;
	vec3 sum = vec3(0.0);
	for (int layer = 0; layer < 2; layer++) {
		float width = layer == 0 ? 0.85 : 0.47;
		float column = floor(across / width);
		float seed = column * 1.7 + float(layer) * 31.0;
		float inside = abs(fract(across / width) - 0.5) * 2.0;
		// Every column carries a few signs of its own along the street.
		float reach = along / 6.5 + dice(seed) * 5.0;
		float seat = floor(reach);
		float lit = step(0.50, dice(seed * 3.1 + seat * 7.7));
		float fade = fract(reach);
		fade = smoothstep(0.0, 0.10, fade) * (1.0 - smoothstep(0.35, 1.0, fade));
		float dash = 0.55 + 0.45 * step(0.4, dice(floor(along * 7.0) + seed));
		vec3 tone = dice(seed * 5.3 + seat) > 0.80 ? neon_cool.rgb : neon_hot.rgb;
		float body = pow(max(0.0, 1.0 - inside), 1.6);
		sum += tone * body * lit * fade * dash * (0.45 + 0.55 * dice(seed + seat * 2.0));
	}
	return sum;
}

// The lamp that hangs over a pool of ground, stretched toward the camera.
float lamp_smear(vec2 position, vec2 source, vec2 front, float t) {
	vec2 offset = position - source;
	float along = dot(offset, front);
	float across = abs(dot(offset, vec2(front.y, -front.x)) + sin(along * 9.0 + t) * 0.05);
	float extent = rooftop ? 2.6 : 5.0;
	return (1.0 - smoothstep(0.05, 0.55 + max(along, 0.0) * 0.12, across)) * smoothstep(-0.6, 0.2, along) * (1.0 - smoothstep(extent * 0.4, extent, along));
}

void fragment() {
	vec3 normal = normalize(world_normal);
	vec3 axis = abs(normal);
	bool level = normal.y > 0.5;
	vec2 at = world_position.xz;
	vec2 plane = level ? at : (axis.x >= axis.z ? world_position.zy : world_position.xy);
	vec4 broad = texture(snapland_grime, plane * 0.047 + vec2(0.19, 0.63));
	vec4 near = texture(snapland_grime, plane * 0.23);
	// Tile survives in patches where the asphalt has gone.
	float patchy = smoothstep(0.50, 0.55, broad.g * 0.7 + near.g * 0.28);
	vec3 stone = mix(texture(base_art, plane / base_metres).rgb, texture(worn_art, plane / worn_metres).rgb * 0.92, patchy) * stone_tint.rgb;
	stone *= 1.0 - near.r * 0.5;
	stone = mix(stone, stone * vec3(0.55, 0.52, 0.50), smoothstep(0.50, 0.80, near.g * 0.6 + broad.b * 0.5) * 0.8);
	ALBEDO = stone;
	ROUGHNESS = 0.72;
	SPECULAR = 0.2;

	if (level) {
		float t = reflections_move ? TIME : 0.0;
		vec2 dot_at = floor(at * 24.0) / 24.0;
		float shelter = rooftop ? 0.0 : sheltered_floor(at);
		float open_sky = 1.0 - shelter * 0.75;
		float puddle = standing_water(at, flood) * mix(1.0, 0.55, shelter);
		// Between the puddles the ground is only wet, and keeps its grain.
		float film = mix(0.30, 0.55, smoothstep(0.25, 0.70, broad.a)) * mix(1.0, 0.5, shelter);
		float ring = rain_rings(dot_at, t, 0.55) * open_sky;

		ALBEDO = mix(stone * 0.80, stone * 0.20, puddle);
		ROUGHNESS = mix(0.52, 0.10, puddle);
		SPECULAR = mix(0.30, 0.55, puddle);

		vec2 front = normalize(INV_VIEW_MATRIX[2].xz + vec2(0.0001));
		vec3 signs = sign_smear(dot_at, front, t);
		vec3 lamps = rooftop ? roof_lantern.rgb * lamp_smear(dot_at, roof_pool, front, t)
				: west_lantern.rgb * lamp_smear(dot_at, west_pool, front, t) + east_lantern.rgb * lamp_smear(dot_at, east_pool, front, t);
		float mirror = max(film * 0.34, puddle);
		vec3 glow = reflected_sky.rgb * (0.014 + puddle * 0.060);
		glow += signs * mirror * reflection_energy * (rooftop ? 0.16 : 0.34);
		glow += lamps * mirror * reflection_energy * 0.55;
		glow += (reflected_sky.rgb * 0.30 + signs * 0.5) * ring * mix(0.16, 0.50, puddle) * reflection_energy;
		EMISSION = glow;
	}
}
