shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;
// A cut-out prop. In the middle ground it takes the arena light; in front of
// the action it is a dark silhouette, softened by reading a smaller mip.
#include "res://game/combat/stage/arena_light.gdshaderinc"

uniform sampler2D paint : source_color, filter_nearest_mipmap, repeat_disable;
uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0);
uniform float level = 0.8;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 c = textureLod(paint, cell.xy + UV * cell.zw, 0.0);
	if (c.a < 0.5) discard;
	float hot = smoothstep(0.72, 1.0, max(c.r, max(c.g, c.b)));
	vec3 lit = c.rgb * (arena_light(world, vec3(0.0, 0.35, 0.94)) + ambient_high * 0.8) * level;
	lit *= mix(0.6, 1.0, clamp(world.y * 0.9, 0.0, 1.0));
	ALBEDO = mix(lit, c.rgb * 1.1, hot * 0.6 * house);
}
