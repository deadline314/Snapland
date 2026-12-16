shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D atlas : source_color, filter_linear, repeat_disable;
uniform bool underground = false;
uniform float lamps : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 paint = texture(atlas, UV);
	ALPHA = paint.a;
	ALPHA_SCISSOR_THRESHOLD = 0.48;
	float warm = smoothstep(0.62, 0.99, paint.r) * smoothstep(0.31, 0.75, paint.g);
	float crystal = smoothstep(0.38, 0.98, paint.b) * (1.0 - paint.r);
	vec3 tint = mix(vec3(1.0), vec3(0.72, 0.80, 1.0), lamps);
	ALBEDO = paint.rgb * 0.59;
	float base = underground ? 0.54 : mix(0.40, 0.22, lamps);
	EMISSION = paint.rgb * (tint * base + (warm + crystal * 0.58) * (0.27 + lamps * 0.80));
	ROUGHNESS = 1.0;
}
