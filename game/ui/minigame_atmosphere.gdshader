shader_type canvas_item;
// One pass over every minigame picture: a grade per region, drifting light
// shafts, dark edges and the feedback glow. `clock` is advanced by the owner so
// pausing or reduced motion freezes the picture. It reads the finished canvas
// once; nothing above it (the HUD) is touched.

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 shadow_tint : source_color = vec4(0.14, 0.22, 0.31, 1.0);
uniform vec4 light_tint : source_color = vec4(1.0, 0.94, 0.82, 1.0);
uniform float keep_color : hint_range(0.0, 1.4) = 0.6;
uniform float exposure : hint_range(0.3, 1.4) = 0.95;
uniform float contrast : hint_range(0.8, 1.6) = 1.15;
// How far the darkest tones turn into the shadow tint, how much the darker half
// is lifted, and the colour of the hour (white at noon).
uniform float cast : hint_range(0.0, 1.0) = 0.42;
uniform float lift : hint_range(0.0, 1.0) = 0.0;
uniform vec4 hour : source_color = vec4(1.0);
uniform vec4 shaft_color : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float shaft_strength : hint_range(0.0, 0.3) = 0.07;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.4;
uniform vec4 flash_color : source_color = vec4(1.0, 0.82, 0.4, 1.0);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float split : hint_range(0.0, 1.0) = 0.0;
uniform float alarm : hint_range(0.0, 1.0) = 0.0;
uniform float dim : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;
uniform float aspect = 1.7778;

const vec3 LUMA = vec3(0.299, 0.587, 0.114);
const vec3 ALARM_RED = vec3(0.86, 0.07, 0.11);

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float soft_noise(float x) {
	float cell = floor(x);
	float blend = fract(x);
	blend = blend * blend * (3.0 - 2.0 * blend);
	return mix(hash(cell), hash(cell + 1.0), blend);
}

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * vec2(aspect, 1.0);
	float distance_out = length(centered);

	// A miss tears the colours apart towards the edges for a few frames.
	vec2 tear = normalize(centered + vec2(0.0001)) * split * (0.002 + 0.006 * distance_out);
	vec3 color = texture(screen, SCREEN_UV).rgb;
	if (split > 0.001) {
		color.r = texture(screen, SCREEN_UV + tear).r;
		color.b = texture(screen, SCREEN_UV - tear).b;
	}

	// Paper whites and pastels lose their colour first; strong hues stay, so a
	// red wire never turns into a green one.
	color += lift * color * (1.0 - color) * (1.0 - color) * 2.2;
	float light = dot(color, LUMA);
	float chroma = max(color.r, max(color.g, color.b)) - min(color.r, min(color.g, color.b));
	float hold = mix(keep_color, 1.0, smoothstep(0.34, 0.72, chroma));
	color = max(mix(vec3(light), color, hold), vec3(0.0)) * exposure;
	// A soft shoulder: sunlit paint gets brighter, never plain white.
	color = mix(color, vec3(1.18) - vec3(0.36) * exp(-(color - 0.82) / 0.36), step(vec3(0.82), color));

	// Contrast about a low pivot: lamps keep their punch, corners go black.
	color = clamp((color - 0.4) * contrast + 0.4 - 0.035 * (contrast - 1.0) * 4.0, 0.0, 1.0);
	float tone = dot(color, LUMA);
	vec3 cold = shadow_tint.rgb * (0.35 + 1.3 * tone);
	color = mix(mix(color, cold, cast), color, smoothstep(0.0, 0.5, tone));
	color *= mix(vec3(1.0), light_tint.rgb, smoothstep(0.45, 1.0, tone)) * hour.rgb;

	// Shafts are bands along one diagonal; two noise octaves sliding in
	// opposite directions keep them from reading as a moving stripe pattern.
	float band = UV.x * 1.35 + UV.y * 0.55;
	float shafts = soft_noise(band * 5.0 + clock * 0.05) * soft_noise(band * 11.0 - clock * 0.08);
	shafts = smoothstep(0.3, 0.8, shafts) * (1.0 - UV.y * 0.85);
	color += shaft_color.rgb * shafts * shaft_strength;

	color *= 1.0 - smoothstep(0.42, 1.08, distance_out) * vignette_strength;
	color *= mix(1.0, 0.16 + 0.84 * (1.0 - smoothstep(0.1, 0.52, length(centered * vec2(0.8, 1.0)))), dim);
	// Film grain on two-pixel cells, twelve times a second.
	color += (grain(floor(FRAGCOORD.xy * 0.5) + floor(clock * 12.0) * 7.0) - 0.5) * 0.028;

	// Glow and alarm hug the frame so they never wash over the play area.
	float edge = smoothstep(0.66, 1.12, distance_out);
	color = mix(color, flash_color.rgb, edge * flash_amount * 0.85);
	color = mix(color, ALARM_RED, smoothstep(0.55, 1.1, distance_out) * alarm);
	COLOR = vec4(color, 1.0);
}
