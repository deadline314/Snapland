shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Coolant over the whole floor of the vault: black, ankle deep, and holding the
// lamps of the racks that stand in it as long broken streaks. The house clock
// drives it, so it stops when the world is paused.
uniform float clock = 0.0;
uniform float lamps = 0.0;
varying vec2 point;

float cell_hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(8192)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n >> 8u) / 16777216.0;
}

void vertex() {
	point = VERTEX.xz;
}

void fragment() {
	vec2 p = (floor(point * 16.0) + 0.5) / 16.0;
	float ripple = sin(p.y * 5.0 + clock * 0.9 + sin(p.x * 1.3 + clock * 0.3)) * 0.5 + sin(p.y * 11.0 - clock * 1.4 + p.x * 2.0) * 0.25;
	float lane = floor((p.x + ripple * 0.05) / 0.125);
	// Streaks come in runs, one run to a cabinet, and break up across the ripples.
	float run = cell_hash(vec2(lane, floor(p.y / 5.0)));
	float reach = fract(p.y / 5.0);
	float streak = step(0.84, run) * smoothstep(1.0, 0.0, reach) * smoothstep(-0.45, 0.45, ripple);
	streak *= 0.55 + 0.45 * step(0.4, cell_hash(vec2(lane, floor(clock * 1.5 + run * 20.0))));
	float skin = smoothstep(0.45, 0.75, ripple);
	vec3 deep = mix(vec3(0.007, 0.004, 0.005), vec3(0.020, 0.009, 0.010), 0.5 + 0.5 * sin(p.x * 0.4 + p.y * 0.23));
	ALBEDO = deep + vec3(0.032, 0.012, 0.012) * skin + vec3(0.24, 0.013, 0.009) * streak * (0.85 + lamps * 0.15);
}
