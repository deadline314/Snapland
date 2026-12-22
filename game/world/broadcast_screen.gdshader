shader_type spatial;
render_mode unshaded, shadows_disabled;
// LED wall: coarse diodes over a live feed, with a target frame that hunts for
// a face. `found` 0 shows the search colour, 1 the calm one.

uniform sampler2D feed : source_color, filter_nearest, repeat_disable;
uniform vec2 diodes = vec2(240.0, 72.0);
uniform float energy = 1.25;
uniform float found = 0.0;
uniform float motion = 1.0;

float frame_line(vec2 p, vec2 half_size, float thickness) {
	vec2 edge = abs(p) - half_size;
	float border = step(max(edge.x, edge.y), 0.0) * step(-thickness, max(edge.x, edge.y));
	// Only the corners are drawn, like a viewfinder.
	return border * step(half_size.x * 0.5, abs(p.x)) * step(half_size.y * 0.5, abs(p.y));
}

void fragment() {
	vec2 cell = floor(UV * diodes);
	vec2 uv = (cell + 0.5) / diodes;
	vec3 picture = texture(feed, uv).rgb;
	picture = pow(picture, vec3(0.88)) * vec3(1.02, 1.0, 0.94);
	float t = TIME * motion;
	vec2 hunt = mix(vec2(sin(t * 0.7) * 0.05, cos(t * 0.53) * 0.04), vec2(0.0), found);
	vec2 p = (uv - vec2(0.5, 0.52) - hunt) * vec2(diodes.x / diodes.y, 1.0);
	float mark = frame_line(p, vec2(0.30, 0.38) * mix(1.0 + sin(t * 2.1) * 0.06, 0.9, found), 0.028);
	vec3 ink = mix(vec3(1.0, 0.24, 0.16), vec3(0.95, 0.86, 0.6), found);
	picture = mix(picture, ink, mark * mix(step(0.35, fract(t * 1.4)), 1.0, found));
	vec2 inside = fract(UV * diodes) - 0.5;
	float diode = 1.0 - smoothstep(0.30, 0.62, length(inside)) * 0.55;
	float roll = 0.93 + 0.07 * smoothstep(0.0, 0.15, fract(UV.y - t * 0.2));
	ALBEDO = picture * energy * diode * roll;
}
