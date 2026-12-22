shader_type spatial;
render_mode unshaded, shadows_disabled;
// Painted ground under the arena light, with puddles that mirror the backdrop.
#include "res://game/combat/stage/arena_light.gdshaderinc"

uniform sampler2D paint : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D backdrop : source_color, filter_linear_mipmap, repeat_disable;
uniform float metres = 8.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float wet = 0.5;
// Backdrop plane: centre x, bottom y, width, height; depth is backdrop_z.
uniform vec4 backdrop_plane = vec4(0.0, -0.3, 26.0, 11.0);
uniform float backdrop_z = -5.0;
uniform float rain = 0.0;
uniform float clock = 0.0;
// Playable edge, marked by wear rather than a line.
uniform vec2 half_size = vec2(8.6, 2.1);
// Running belts (toy district): speed, 0 = none.
uniform float belt = 0.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 g = world.xz;
	vec2 uv = g / metres;
	float on_belt = belt != 0.0 ? step(abs(abs(g.y) - 1.35), 0.62) : 0.0;
	if (on_belt > 0.5) uv.x -= clock * belt * sign(g.y) / metres;
	vec3 c = texture(paint, uv).rgb * tint;
	if (on_belt > 0.5) {
		float rung = step(0.9, fract((g.x - clock * belt * sign(g.y)) * 1.6));
		c = mix(c * 0.55, c * 0.2, rung);
		c = mix(c, vec3(0.75, 0.55, 0.08), step(0.57, abs(abs(g.y) - 1.35)) * step(0.5, fract(g.x * 1.2 + g.y)) * 0.75);
	}
	float edge = smoothstep(0.0, 1.6, abs(g.y) - half_size.y);
	c *= mix(1.0, 0.5, edge);
	float pool = puddle_at(g, wet) * (1.0 - on_belt);
	float rimmed = clamp(puddle_at(g, wet + 0.09) - pool, 0.0, 1.0);
	c *= mix(1.0, 0.55, max(rimmed, pool));
	vec3 lit = c * arena_light(world, vec3(0.0, 1.0, 0.0));
	// Mirror the painting in the water; damp ground keeps a dull streak of it.
	vec3 ray = normalize(world - CAMERA_POSITION_WORLD);
	ray.y = -ray.y;
	float ripple = noise2(g * 7.0 + clock * 0.6) - 0.5;
	if (rain > 0.0) {
		vec2 cellp = floor(g * 2.6);
		float seed = hash21(cellp);
		vec2 at = fract(g * 2.6) - 0.5 - (vec2(seed, hash21(cellp + 9.0)) - 0.5) * 0.6;
		float age = fract(clock * 1.3 + seed);
		float ring = smoothstep(0.05, 0.0, abs(length(at * vec2(1.0, 1.5)) - age * 0.42)) * (1.0 - age);
		ripple += ring * rain * 1.4;
		lit += vec3(0.25, 0.32, 0.38) * ring * rain * pool * 0.7;
	}
	ray.x += ripple * 0.05;
	ray.y += ripple * 0.03;
	float k = (backdrop_z - world.z) / min(ray.z, -0.001);
	vec2 hit = vec2(world.x + ray.x * k, ray.y * k);
	vec2 buv = vec2((hit.x - backdrop_plane.x) / backdrop_plane.z + 0.5, 1.0 - (hit.y - backdrop_plane.y) / backdrop_plane.w);
	vec3 sky = textureLod(backdrop, buv, 2.2).rgb;
	vec3 streak = textureLod(backdrop, vec2(buv.x, 0.45), 4.5).rgb;
	float glance = pow(1.0 - clamp(-normalize(world - CAMERA_POSITION_WORLD).y, 0.0, 1.0), 3.0);
	lit += sky * pool * (0.55 + glance * 0.7) * house;
	lit += streak * streak * (1.0 - pool) * wet * 0.32 * glance * house;
	ALBEDO = lit;
}
