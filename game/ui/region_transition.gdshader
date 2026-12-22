shader_type canvas_item;
// Roller shutter: slats close over the view from both ends, one step at a time.
// `plain_fade` swaps it for a flat fade when motion is reduced.

uniform float closed : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ink : source_color = vec4(0.03, 0.04, 0.055, 1.0);
uniform vec4 accent : source_color = vec4(0.95, 0.7, 0.32, 1.0);
uniform float aspect = 1.7778;
uniform bool plain_fade = false;

const float SLATS = 12.0;

void fragment() {
	if (plain_fade) {
		COLOR = vec4(ink.rgb, closed);
	} else {
		float edge = floor(closed * SLATS + 0.001) / SLATS;
		// 0 at the top and bottom of the screen, 1 on the middle line.
		float inward = 1.0 - abs(UV.y - 0.5) * 2.0;
		float cover = step(inward, edge) * step(0.001, closed);
		float slat = fract(inward * SLATS);
		vec3 tone = ink.rgb * (0.82 + 0.3 * step(0.12, slat));
		// The lip of the last slat stays lit until the shutter meets.
		float lip = step(edge - 0.12 / SLATS, inward) * (1.0 - step(0.999, closed));
		COLOR = vec4(mix(tone, accent.rgb, lip * 0.9), cover);
	}
}
