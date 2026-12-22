shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;
// Things in flight, drawn as pixel shapes: 0 flash bolt, 1 suitcase, 2 needle, 3 film reel.
uniform int kind = 0;
uniform float clock = 0.0;
uniform float turned = 0.0;
uniform vec3 light = vec3(0.8);

void fragment() {
	vec2 p = (floor(UV * 24.0) + 0.5) / 24.0 - 0.5;
	vec3 c = vec3(0.0);
	float a = 0.0;
	if (kind == 0) {
		float d = abs(p.x) * 1.0 + abs(p.y) * 1.7;
		a = step(d, 0.44);
		c = mix(vec3(1.7, 0.35, 0.25), vec3(2.0, 1.8, 1.5), step(d, 0.24));
		c = mix(c, vec3(0.4, 1.4, 1.9), turned * step(0.24, d));
	} else if (kind == 1) {
		float spin = floor(clock * 14.0) * 0.785;
		vec2 q = vec2(p.x * cos(spin) - p.y * sin(spin), p.x * sin(spin) + p.y * cos(spin));
		a = step(abs(q.x), 0.4) * step(abs(q.y), 0.28);
		c = vec3(0.42, 0.25, 0.15) * (0.7 + 0.5 * step(q.y, 0.0));
		c = mix(c, vec3(0.75, 0.6, 0.35), step(abs(abs(q.x) - 0.22), 0.04));
		c = mix(c, vec3(0.1, 0.07, 0.05), step(0.34, abs(q.x)) + step(0.23, abs(q.y)));
		c *= light * 1.4;
	} else if (kind == 2) {
		a = step(abs(p.y), 0.05) * step(abs(p.x), 0.46);
		a = max(a, step(abs(p.y), 0.12) * step(abs(p.x + 0.12), 0.2));
		c = mix(vec3(0.7, 0.9, 0.9), vec3(0.3, 1.7, 1.1), step(abs(p.x + 0.12), 0.16) * step(abs(p.y), 0.09));
	} else {
		float d = length(p);
		float ang = atan(p.y, p.x) + clock * 11.0;
		a = step(d, 0.45);
		float hole = step(length(vec2(fract(ang * 0.7958) - 0.5, (d - 0.27) * 5.0)), 0.36);
		a *= 1.0 - hole;
		c = mix(vec3(0.5, 0.52, 0.56), vec3(0.95, 0.85, 0.65), step(0.38, d)) * light * 1.3;
		c = mix(c, vec3(0.4, 1.4, 1.9), turned * step(0.4, d));
	}
	if (a < 0.5) discard;
	ALBEDO = c;
}
