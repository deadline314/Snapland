shader_type spatial;
render_mode unshaded, shadows_disabled;
// A developing tray from above: a finger of red-lit liquid and two sheets of
// paper in it. They are blank until somebody leans over; then the faces come up.

uniform float motion = 1.0;
// 0 blank paper, 1 fully developed.
uniform float develop = 0.0;
uniform float tray = 0.0;
uniform vec4 lamp : source_color = vec4(1.0, 0.20, 0.12, 1.0);

#include "res://game/world/theatre_portrait.gdshaderinc"

void fragment() {
	vec2 uv = (floor(UV * vec2(40.0, 28.0)) + 0.5) / vec2(40.0, 28.0);
	float t = TIME * motion;
	float swell = sin(uv.x * 9.0 + t * 1.3 + tray) + sin(uv.y * 13.0 - t * 0.9 + uv.x * 4.0);
	vec3 colour = vec3(0.055, 0.010, 0.010) + vec3(0.20, 0.022, 0.016) * smoothstep(1.2, 1.9, swell);
	for (int sheet = 0; sheet < 2; sheet++) {
		float side = float(sheet) * 2.0 - 1.0;
		vec2 at = uv - vec2(0.5 + side * 0.22, 0.5 + 0.02 * sin(t * 0.8 + side + tray));
		float lean = side * 0.12 + 0.1 * sin(tray * 5.0);
		at = mat2(vec2(cos(lean), sin(lean)), vec2(-sin(lean), cos(lean))) * at;
		vec2 half_size = vec2(0.155, 0.37);
		if (abs(at.x) < half_size.x && abs(at.y) < half_size.y) {
			float tone = 0.86;
			vec2 inner = at / (half_size - vec2(0.02, 0.03));
			if (abs(inner.x) < 1.0 && abs(inner.y) < 1.0) {
				float seen = portrait(vec2(inner.x, -inner.y) * 1.15, 200.0 + tray * 2.0 + float(sheet), 0.7);
				tone = mix(tone, seen, smoothstep(0.0, 1.0, develop * 1.6 - (1.0 - seen) * 0.2 - 0.25 * number_hash(floor(at.x * 60.0), floor(at.y * 40.0))));
			}
			colour = lamp.rgb * tone * 0.62 + vec3(0.02);
		}
	}
	ALBEDO = colour;
}
