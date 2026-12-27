shader_type spatial;
render_mode unshaded, shadows_disabled;
// The far painting. It is defocused by reading a smaller mip, which gives the
// tilt-shift depth of field for free on every quality level.
#include "res://game/combat/stage/arena_light.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform float blur = 1.1;
uniform float level = 1.2;
uniform vec3 haze : source_color = vec3(0.1, 0.18, 0.22);
uniform float haze_amount = 0.35;
uniform float flicker = 1.0;
// How far lamps in the painting outshine the rest; a daylight sky must not.
uniform float glare = 0.7;
uniform vec3 hue : source_color = vec3(1.0);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = textureLod(paint, UV, blur).rgb;
	float hot = smoothstep(0.55, 0.95, max(c.r, max(c.g, c.b)));
	c *= level * hue * mix(1.0, 1.0 + glare * flicker, hot);
	c = mix(c, haze, haze_amount * smoothstep(0.35, 1.0, UV.y) + haze_amount * 0.15);
	ALBEDO = c * mix(0.16, 1.0, house) + burst_light(world) * 0.25;
}
