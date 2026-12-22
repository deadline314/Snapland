shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, cull_disabled, shadows_disabled;
// Strips of negatives hung up to dry: sprocket holes, a frame every few
// centimetres, somebody in every frame, light and dark the wrong way round.
// They hang from UV.y = 0, stir in the draught and swing away from the walker.
// Instance colour red is the strip's number.

uniform float motion = 1.0;
uniform vec3 walker = vec3(0.0, -1000.0, 0.0);
uniform vec4 lamp : source_color = vec4(1.0, 0.16, 0.09, 1.0);

#include "res://game/world/theatre_portrait.gdshaderinc"

varying float number;

void vertex() {
	number = floor(COLOR.r * 255.0 + 0.5);
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float loose = UV.y * UV.y;
	float stir = sin(TIME * motion * 1.1 + number * 1.7) * 0.05 + sin(TIME * motion * 2.3 + number) * 0.02;
	vec2 away = at.xz - walker.xz;
	float push = smoothstep(1.5, 0.2, length(away)) * step(abs(at.y - walker.y - 1.2), 2.5);
	vec2 swing = vec2(stir, stir * 0.6) + normalize(away + vec2(0.001)) * push * 0.34;
	vec4 moved = vec4(at + vec3(swing.x, length(swing) * 0.25, swing.y) * loose, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * moved).xyz;
}

void fragment() {
	vec2 grain = vec2(12.0, 120.0);
	vec2 uv = (floor(UV * grain) + 0.5) / grain;
	float edge = abs(uv.x - 0.5);
	float hole = fract(uv.y * 40.0);
	if (edge > 0.36 && edge < 0.45 && hole > 0.4) { discard; }
	float frame = floor(uv.y * 8.0);
	float within = fract(uv.y * 8.0);
	float tone = 0.05;
	if (edge < 0.34 && within > 0.07 && within < 0.93) {
		tone = 1.0 - portrait(vec2((uv.x - 0.5) * 3.0, 1.0 - within * 2.0), number * 8.0 + frame, 0.75);
	}
	ALBEDO = vec3(0.05, 0.035, 0.035) + vec3(0.10, 0.05, 0.05) * tone;
	EMISSION = lamp.rgb * tone * 0.55;
	ROUGHNESS = 0.4;
}
