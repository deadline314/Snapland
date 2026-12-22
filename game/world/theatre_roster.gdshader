shader_type spatial;
render_mode unshaded, shadows_disabled;
// The absentees' wall: 312 lit pigeonholes, 26 across and 12 down, a photograph
// in every one but the last. That one is lit and swept. When somebody comes
// close the photographs brighten toward them, row by row.

uniform float motion = 1.0;
// 0 nobody near, 1 the walker stands at the wall.
uniform float near = 0.0;
// Where along the wall they stand, 0..1.
uniform float where = 0.5;
uniform vec4 lamp : source_color = vec4(1.0, 0.13, 0.08, 1.0);
const vec2 HOLES = vec2(26.0, 12.0);

#include "res://game/world/theatre_portrait.gdshaderinc"

void fragment() {
	vec2 cell = floor(UV * HOLES);
	vec2 within = (floor(fract(UV * HOLES) * vec2(14.0, 20.0)) + 0.5) / vec2(14.0, 20.0);
	float person = cell.y * HOLES.x + cell.x + 1.0;
	bool frame = within.x < 0.09 || within.x > 0.91 || within.y < 0.06 || within.y > 0.94;
	if (frame) {
		ALBEDO = vec3(0.020, 0.013, 0.014) * (within.y > 0.94 ? 2.2 : 1.0);
	} else if (person > 311.5) {
		// Nothing in it yet but the light.
		float pulse = 0.82 + 0.18 * sin(TIME * motion * 1.7);
		ALBEDO = mix(vec3(1.0, 0.36, 0.24), vec3(1.0, 0.86, 0.80), smoothstep(0.7, 0.2, distance(within, vec2(0.5)))) * pulse * (1.0 + near * 0.6);
	} else {
		float tone = portrait((within - vec2(0.5, 0.52)) * vec2(2.3, -2.3), person, 0.30);
		float strip = step(0.80, within.y);
		tone = mix(tone, 0.06 + 0.5 * step(0.5, number_hash(floor(within.x * 14.0), person)) * step(0.86, within.y), strip);
		float turn = number_hash(person, floor(TIME * motion * 0.5 + number_hash(person, 7.0) * 9.0));
		float glow = 0.52 + 0.20 * step(0.75, turn) - 0.22 * step(0.97, turn);
		float close = near * smoothstep(0.34, 0.05, abs(UV.x - where));
		ALBEDO = lamp.rgb * tone * (glow + close * 0.9) + vec3(0.10, 0.045, 0.04) * tone;
	}
}
