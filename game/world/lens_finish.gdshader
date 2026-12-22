shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled, cull_disabled;
// The one full-screen pass: depth of field around the walker, the region's
// colour grade, vignette and a trace of grain. It sits on a quad in front of the
// lens, below every label and the HUD.
//
// The blur reads the screen texture's own mip chain, so its cost does not grow
// with its radius. `blur` 0 skips the depth read and every extra sample.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;

uniform float focus_depth = 29.4;
// Metres in front of and behind the walker that stay sharp, and how fast it softens.
uniform float sharp_range = 5.0;
uniform float blur_ramp = 13.0;
uniform float blur = 1.0;
uniform vec3 shadow_tint : source_color = vec3(0.10, 0.17, 0.21);
uniform vec3 light_tint : source_color = vec3(1.0, 0.98, 0.94);
uniform float tint_strength = 0.3;
uniform float contrast = 1.08;
uniform float vignette = 0.3;
uniform float grain = 0.02;

void vertex() {
	// Covers the view whatever the lens; just past the near plane.
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

vec3 soft_screen(vec2 uv, float amount, vec2 texel) {
	float lod = amount * 2.1;
	vec2 reach = texel * (1.0 + amount * 3.4);
	vec3 sum = textureLod(screen, uv, lod).rgb * 2.0;
	sum += textureLod(screen, uv + reach * vec2(0.92, 0.38), lod).rgb;
	sum += textureLod(screen, uv + reach * vec2(-0.38, 0.92), lod).rgb;
	sum += textureLod(screen, uv + reach * vec2(-0.92, -0.38), lod).rgb;
	sum += textureLod(screen, uv + reach * vec2(0.38, -0.92), lod).rgb;
	return sum / 6.0;
}

void fragment() {
	vec3 colour;
	if (blur > 0.0) {
		float raw = textureLod(depth_map, SCREEN_UV, 0.0).r;
		vec4 hit = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
		float depth = -hit.z / hit.w;
		float away = max(0.0, abs(depth - focus_depth) - sharp_range) / blur_ramp;
		// Tilt-shift: the frame's top and bottom soften even on level ground.
		float tilt = smoothstep(0.30, 0.52, abs(SCREEN_UV.y - 0.52)) * 0.55;
		float amount = clamp(max(away, tilt), 0.0, 1.0) * blur;
		colour = amount < 0.04 ? textureLod(screen, SCREEN_UV, 0.0).rgb : soft_screen(SCREEN_UV, amount, 1.0 / VIEWPORT_SIZE);
	} else {
		colour = textureLod(screen, SCREEN_UV, 0.0).rgb;
	}
	float light = dot(colour, vec3(0.2126, 0.7152, 0.0722));
	float lit = smoothstep(0.02, 0.45, light);
	// Split tone: shade falls toward the region's cold tint, light toward its own.
	// The tint sets the hue of the shade, never its brightness.
	vec3 cold = shadow_tint / max(dot(shadow_tint, vec3(0.2126, 0.7152, 0.0722)), 0.004) * light;
	vec3 toned = mix(mix(cold, vec3(light), 0.25) + shadow_tint * 0.05, colour * light_tint, lit);
	colour = mix(colour, toned, tint_strength);
	// Contrast around a dark pivot, as a curve, so shade deepens without clipping.
	colour *= pow(max(dot(colour, vec3(0.2126, 0.7152, 0.0722)), 0.0008) / 0.12, contrast - 1.0);
	vec2 edge = (SCREEN_UV - 0.5) * vec2(1.05, 1.0);
	colour *= 1.0 - vignette * smoothstep(0.12, 0.62, dot(edge, edge) * 1.7);
	float speck = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy * 0.5) + floor(TIME * 12.0) * 3.7, vec2(0.06711056, 0.00583715))));
	colour *= 1.0 + (speck - 0.5) * grain;
	ALBEDO = colour;
}
