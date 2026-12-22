shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The light of the wheel's top cabin where it lands on the deck: a tall window
// with its glazing bars, and in it the shadow of whoever is up there. They keep
// still until somebody stands in the light, then one arm goes up and waves.

uniform float motion = 1.0;
uniform vec4 colour : source_color = vec4(1.0, 0.46, 0.10, 1.0);
uniform float energy = 0.5;
// 0 nobody near, 1 the walker stands in the light.
uniform float noticed = 0.0;
// Swings with the wheel.
uniform float sway = 0.0;

float limb(vec2 p, vec2 a, vec2 b, float radius) {
	vec2 along = b - a;
	float share = clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0);
	return distance(p, a + along * share) - radius;
}

void fragment() {
	vec2 uv = (floor(UV * vec2(44.0, 60.0)) + 0.5) / vec2(44.0, 60.0);
	vec2 p = uv * vec2(2.2, 3.0) - vec2(1.1, 1.5);
	p.x += sway * (1.5 - p.y) * 0.4;
	vec2 pane = abs(p) - vec2(0.86, 1.25);
	float light = smoothstep(0.16, -0.03, max(pane.x, pane.y));
	light *= smoothstep(0.03, 0.07, abs(p.x)) * 0.8 + 0.2;
	light *= smoothstep(0.03, 0.07, abs(p.y + 0.55)) * 0.8 + 0.2;
	// Head down the light, shoulders toward the wheel.
	float lift = noticed * (0.75 + 0.35 * sin(TIME * 5.0 * motion));
	float figure = min(length(p - vec2(-0.12, 0.05)) - 0.2, limb(p, vec2(-0.12, 0.5), vec2(-0.12, 1.4), 0.27));
	vec2 elbow = vec2(0.22, 0.62) + vec2(0.12, -0.32) * noticed;
	figure = min(figure, limb(p, vec2(0.05, 0.45), elbow, 0.075));
	figure = min(figure, limb(p, elbow, elbow + mix(vec2(-0.05, 0.4), vec2(0.28 * sin(lift * 2.2), -0.4), noticed), 0.06));
	light *= smoothstep(-0.02, 0.05, figure) * 0.88 + 0.12;
	ALBEDO = colour.rgb * light * energy;
}
