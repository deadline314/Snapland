// Opaque architecture may shade the immediate backdrop or reveal the
// walker. Shadow passes and surfaces behind the player keep the full shape.
uniform float occlusion_cutaway_enabled = 0.0;
uniform vec2 occlusion_viewport_size_px = vec2(1280.0, 720.0);
uniform vec2 occlusion_body_center_px = vec2(640.0, 360.0);
uniform float occlusion_body_radius_px = 50.0;
uniform float occlusion_player_view_depth = 0.0;
uniform float occlusion_cutaway_weight = 0.0;
uniform float occlusion_edge_feather_px = 2.5;
uniform bool foreground_actor = false;

float stable_screen_noise(vec2 pixel) {
	return fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
}

float building_shade(bool shadow_pass, float fragment_depth, vec2 screen_uv, vec2 fragment_px) {
	if (shadow_pass || occlusion_cutaway_enabled < 0.5 || occlusion_cutaway_weight < 0.0001
			|| fragment_depth >= occlusion_player_view_depth - 0.025) {
		return 1.0;
	}
	float radius = occlusion_body_radius_px * smoothstep(0.0, 1.0, occlusion_cutaway_weight);
	float separation = distance(screen_uv * occlusion_viewport_size_px, occlusion_body_center_px);
	if (foreground_actor) {
		return mix(0.52, 1.0, smoothstep(radius * 0.25, max(0.001, radius), separation));
	}
	float edge = max(occlusion_edge_feather_px, 0.001);
	float coverage = 1.0 - smoothstep(radius - edge, radius + edge, separation);
	return coverage > stable_screen_noise(fragment_px) ? -1.0 : 1.0;
}
