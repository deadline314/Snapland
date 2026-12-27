shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
// A fighter's cast shadow or wet reflection, painted on the floor by following
// the light (or the mirrored view ray) back to the standing sprite. Exact for
// any pose and height, and it costs one small quad.
#include "res://game/combat/stage/arena_light.gdshaderinc"
#include "res://game/world/body_motion.gdshaderinc"

uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0);
uniform float flip = 0.0;
// Sprite plane: left edge x, bottom y, width, height; its depth is plane_z.
uniform vec4 plane = vec4(0.0, 0.0, 1.0, 1.0);
uniform float plane_z = 0.0;
uniform bool mirror = false;
uniform float strength = 0.6;
uniform float wet = 0.5;
uniform float clock = 0.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float at_plane(vec2 xy) {
	vec2 uv = vec2((xy.x - plane.x) / plane.z, 1.0 - (xy.y - plane.y) / plane.w);
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) return 0.0;
	uv = body_at(uv, flip);
	return textureLod(sheet, cell.xy + uv * cell.zw, 0.0).a;
}

void fragment() {
	if (mirror) {
		float pool = puddle_at(world.xz, wet);
		if (pool <= 0.01) discard;
		vec3 ray = normalize(world - CAMERA_POSITION_WORLD);
		ray.y = -ray.y;
		ray.x += (noise2(world.xz * 9.0 + clock * 0.7) - 0.5) * 0.03;
		float k = (plane_z - world.z) / min(ray.z, -0.001);
		if (k < 0.0) discard;
		vec2 xy = vec2(world.x + ray.x * k, ray.y * k);
		vec2 uv = vec2((xy.x - plane.x) / plane.z, 1.0 - (xy.y - plane.y) / plane.w);
		if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) discard;
		uv = body_at(uv, flip);
		vec4 c = textureLod(sheet, cell.xy + uv * cell.zw, 0.0);
		if (c.a < 0.5) discard;
		ALBEDO = c.rgb * (arena_light(world, vec3(0.0, 0.6, 0.8)) + vec3(0.2)) * 0.8;
		ALPHA = pool * strength * clamp(1.0 - xy.y * 0.35, 0.0, 1.0);
	} else {
		float k = (world.z - plane_z) / max(key_dir.z, 0.05);
		if (k < 0.0) discard;
		vec2 xy = vec2(world.x - key_dir.x * k, -key_dir.y * k);
		float soft = 0.015 + k * 0.03;
		float a = at_plane(xy) * 0.36 + (at_plane(xy + vec2(soft, 0.0)) + at_plane(xy - vec2(soft, 0.0)) + at_plane(xy + vec2(0.0, soft)) + at_plane(xy - vec2(0.0, soft))) * 0.16;
		if (a <= 0.01) discard;
		ALBEDO = ambient_low * 0.18;
		ALPHA = a * strength * clamp(1.15 - k * 0.16, 0.0, 1.0) * house;
	}
}
