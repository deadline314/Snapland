shader_type spatial;
render_mode cull_disabled, depth_draw_never, depth_test_disabled, blend_mix;

// Only the hero's own quad is submitted. The normal lit, depth-tested sprite
// handles visible pixels. The same current pose covers hidden pixels only.
#include "res://game/world/island_billboard.gdshaderinc"

uniform sampler2D current_pose : source_color, filter_nearest, repeat_disable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * island_billboard(MODEL_MATRIX, INV_VIEW_MATRIX);
	MODELVIEW_NORMAL_MATRIX = transpose(inverse(mat3(MODELVIEW_MATRIX)));
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 px = 1.0 / vec2(textureSize(current_pose, 0));
	vec2 sample_uv = px * 0.5 + UV * (1.0 - px);
	vec2 line = max(3.5 * px, fwidth(sample_uv) * 1.08);
	float depth = texture(scene_depth, SCREEN_UV).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		depth = depth * 2.0 - 1.0;
	#endif
	vec4 hit = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	if (hit.z / hit.w <= VERTEX.z + 0.018) {
		discard;
	}
	vec4 ink = texture(current_pose, sample_uv);
	if (ink.a < 0.5) {
		// A slim amber line separates the hidden edge from a busy sign.
		vec2 along = vec2(line.x, 0.0);
		vec2 up = vec2(0.0, line.y);
		float neighbour = max(
			max(texture(current_pose, sample_uv + along).a, texture(current_pose, sample_uv - along).a),
			max(texture(current_pose, sample_uv + up).a, texture(current_pose, sample_uv - up).a));
		if (neighbour < 0.5) discard;
		ALBEDO = vec3(0.65, 0.41, 0.16);
		EMISSION = vec3(0.55, 0.32, 0.12);
		ALPHA = 0.83;
	} else {
		ALBEDO = ink.rgb;
		EMISSION = ink.rgb * 0.20;
		ALPHA = 0.87;
	}
	ROUGHNESS = 0.92;
}
