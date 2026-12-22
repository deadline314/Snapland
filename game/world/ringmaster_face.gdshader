shader_type spatial;
render_mode unshaded, shadows_disabled;
// The ringmaster's face: a round one-way mirror with a lens behind it. It shows
// whoever stands in the ring, head and shoulders, the way the camera sees them.
// `lock` runs 0 to 1 as the camera settles on a walker; at 0 there is only the
// lens. The mesh is a disc whose UV runs 0..1 across.

uniform sampler2D walker_sprite : source_color, filter_nearest, repeat_disable;
uniform float lock = 0.0;
uniform float motion = 1.0;
uniform float daylight = 0.0;
// Head and shoulders on the walker's sheet: x, y, width, height.
uniform vec4 portrait = vec4(0.27, 0.27, 0.46, 0.36);

void fragment() {
	vec2 cell = (floor(UV * 56.0) + 0.5) / 56.0;
	vec2 p = cell - 0.5;
	float r = length(p) * 2.0;
	vec3 seen = mix(vec3(0.045, 0.06, 0.07), vec3(0.13, 0.17, 0.20), clamp(0.6 - p.y, 0.0, 1.0));
	// The pane is silvered: a pale sheen slides over its upper left.
	seen += vec3(0.16, 0.19, 0.21) * smoothstep(0.34, 0.0, length(p - vec2(-0.2, -0.24)));
	vec4 figure = texture(walker_sprite, portrait.xy + (cell - vec2(0.0, 0.04)) * portrait.zw);
	seen = mix(seen, figure.rgb * vec3(0.62, 0.76, 0.86) + 0.03, step(0.5, figure.a) * lock);
	// The lens, a white point with two rings, fades as it finds someone.
	float lens = step(r, 0.13) + step(abs(r - 0.30), 0.03) * 0.5 + step(abs(r - 0.52), 0.02) * 0.25;
	float blink = 0.8 + 0.2 * step(0.5, fract(TIME * motion * 0.8));
	seen += vec3(0.86, 0.94, 1.0) * lens * blink * (1.0 - lock * 0.94);
	// Recognition marks close in from the rim.
	vec2 d = abs(p - vec2(0.0, -0.06));
	float size = mix(0.48, 0.27, lock);
	float rim = step(max(d.x, d.y), size) * step(size - 0.03, max(d.x, d.y)) * step(size * 0.55, min(d.x, d.y));
	seen += vec3(0.86, 0.94, 1.0) * rim * smoothstep(0.05, 0.4, lock);
	float scan = step(abs(fract(UV.y - TIME * motion * 0.22) - 0.5), 0.012);
	seen += vec3(0.10, 0.13, 0.15) * scan;
	// Hairline crack across one side.
	float crack = step(abs((p.x - 0.18) - (p.y + 0.1) * 0.55 - 0.03 * sin(p.y * 40.0)), 0.006) * step(-0.36, p.y) * step(p.y, 0.16);
	seen = mix(seen, vec3(0.5, 0.56, 0.6), crack * 0.7);
	seen *= 1.0 - 0.6 * smoothstep(0.82, 1.0, r);
	ALBEDO = seen * (1.7 + daylight * 0.25);
}
