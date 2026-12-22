shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Painted blocks behind the market. The picture is pulled to the market's own
// palette: everything sinks to indigo, whatever is lit burns magenta or cyan.

uniform sampler2D skyline_texture : source_color, filter_nearest, repeat_disable;
uniform vec4 haze : source_color = vec4(0.15, 0.15, 0.27, 1.0);
uniform vec4 neon_hot : source_color = vec4(1.0, 0.14, 0.52, 1.0);
// 0 shows the picture as painted, 1 takes only its shapes and its lights.
uniform float grade = 0.0;

void fragment() {
	vec3 paint = texture(skyline_texture, UV).rgb;
	float grey = dot(paint, vec3(0.3, 0.59, 0.11));
	float heat = paint.r - paint.b;
	vec3 night = mix(vec3(0.010, 0.012, 0.026), vec3(0.085, 0.080, 0.150), smoothstep(0.0, 0.30, grey));
	night += neon_hot.rgb * smoothstep(0.18, 0.60, heat) * 0.42 + vec3(0.10, 0.42, 0.48) * smoothstep(0.10, 0.42, paint.g - paint.r) * 0.7;
	vec3 skyline = mix(paint, night, grade);
	float side_fade = smoothstep(0.0, 0.13, min(UV.x, 1.0 - UV.x));
	float coverage = side_fade * smoothstep(0.0, 0.19, UV.y) * (1.0 - smoothstep(0.63, 1.0, UV.y));
	ALBEDO = mix(haze.rgb, skyline, 0.82 + coverage * 0.18);
	ALPHA = coverage;
}
