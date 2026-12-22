shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, blend_mix;
// Out-of-focus foreground silhouettes that frame the fight.
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 ink : source_color = vec3(0.01, 0.015, 0.02);
uniform float blur = 3.4;
uniform float strength = 0.94;

void fragment() {
	vec4 c = textureLod(paint, cell.xy + UV * cell.zw, blur);
	ALBEDO = ink + c.rgb * 0.05;
	ALPHA = smoothstep(0.12, 0.8, c.a) * strength;
}
