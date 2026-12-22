shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The gait screen: cold light that falls off from the lamp, ruled at every
// quarter stride, with the marks of the camera that reads the shadow.

uniform float lamp_x = -1.2;
// Where the shadow stands, in metres from the middle of the screen.
uniform vec2 shadow_at = vec2(0.8, 0.0);

void fragment() {
	// Legible across both lamps and all world time phases.
	vec2 cell = (floor(UV * vec2(216.0, 130.0)) + 0.5) / vec2(216.0, 130.0);
	vec2 at = cell - vec2(0.5, 0.46);
	at.x -= lamp_x * 0.095;
	float lantern = 1.0 - smoothstep(0.08, 0.62, length(at * vec2(1.0, 1.12)));
	vec3 light = mix(vec3(0.075, 0.095, 0.11), vec3(0.60, 0.70, 0.76), lantern);
	float rule = step(fract(cell.x * 16.0), 0.07) * 0.10 + step(fract(cell.y * 5.0), 0.035) * 0.08;
	light *= 1.0 - rule * 2.2;
	// A box closes on the shadow's outline.
	vec2 metres = (cell - 0.5) * vec2(4.5, -2.72);
	vec2 d = abs(metres - shadow_at);
	vec2 half_size = vec2(0.78, 1.2);
	float rim = step(d.x, half_size.x) * step(d.y, half_size.y) * max(step(half_size.x - 0.05, d.x), step(half_size.y - 0.05, d.y));
	rim *= step(0.62, min(d.x / half_size.x, d.y / half_size.y));
	light = mix(light, vec3(0.95, 0.24, 0.18), rim);
	float weave = 0.98 + 0.02 * step(0.5, fract(UV.y * 130.0));
	ALBEDO = light * weave;
}
