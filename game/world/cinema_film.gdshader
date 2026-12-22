shader_type spatial;
render_mode unshaded, cull_back;
// Master output of the studio that makes the park's livestream. Four tapes: the
// plaza on a sunny noon, the same tape with its splice showing, colour bars, and
// one night seven years ago. Boxes mark the people on file; the one place in
// frame where someone is not on file is blotted out. `leader` runs the countdown
// while a tape is changed; `alone` answers a viewer in front of the screen.
// With motion at 0 one frame holds.

uniform sampler2D feeds : source_color, filter_nearest, repeat_disable;
uniform float motion = 1.0;
uniform int reel = 0;
uniform float brightness = 0.7;
uniform float leader = 0.0;
uniform float alone = 0.0;

const vec2 GRID = vec2(240.0, 106.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Row 0 noon, 1 the blackout, 2 the set, from the top of the strip.
vec3 tape(vec2 uv, float row) {
	uv = clamp(uv, vec2(0.002), vec2(0.998));
	return texture(feeds, vec2(uv.x, (uv.y + row) / 3.0)).rgb;
}

// Corner marks round a figure standing at `at`, in screen shares.
float bracket(vec2 uv, vec2 at, vec2 size) {
	vec2 d = abs(uv - at) / size;
	vec2 pixel = vec2(1.6) / GRID / size;
	float rim = step(max(d.x, d.y), 1.0) * max(step(1.0 - pixel.x, d.x), step(1.0 - pixel.y, d.y));
	return rim * step(0.5, min(d.x, d.y));
}

vec3 plaza(vec2 uv, float t, float fault) {
	// A hand-held drift, so nobody asks why the camera never moves.
	vec2 at = (uv - 0.5) * 0.94 + 0.5 + vec2(sin(t * 0.21) * 0.018, sin(t * 0.17 + 1.0) * 0.014);
	vec2 hole = vec2(0.5, 0.505);
	vec2 off = (at - hole) * vec2(2.264, 1.0);
	float blot = step(max(abs(off.x) * 1.35, abs(off.y)), 0.125);
	if (blot > 0.5) { at = (floor(at * vec2(48.0, 21.0)) + 0.5) / vec2(48.0, 21.0) + (hash(vec2(floor(t * 6.0), floor(at.y * 21.0))) - 0.5) * 0.02; }
	vec3 seen = tape(at, 0.0);
	if (blot > 0.5) { seen = mix(seen, vec3(dot(seen, vec3(0.33))), 0.7) * 0.9; }
	vec3 filed = vec3(1.0, 0.88, 0.5);
	float known = bracket(at, vec2(0.31, 0.745), vec2(0.034, 0.115)) + bracket(at, vec2(0.645, 0.40), vec2(0.034, 0.115)) + bracket(at, vec2(0.41, 0.295), vec2(0.03, 0.075));
	seen = mix(seen, filed, min(known, 1.0));
	float missing = bracket(uv, vec2(0.5) + (hole - 0.5 - vec2(sin(t * 0.21) * 0.018, sin(t * 0.17 + 1.0) * 0.014)) / 0.94, vec2(0.05, 0.145));
	seen = mix(seen, vec3(1.0, 0.24, 0.17), missing * step(0.4, fract(t * 1.3)));
	if (fault > 0.0) {
		// The splice: a bar rolls through and the picture jumps back.
		float beat = fract(t * 0.16);
		float torn = step(0.86, beat);
		seen = mix(seen, tape(vec2(at.x + 0.22 * hash(vec2(floor(uv.y * 24.0), floor(t * 12.0))), at.y), 2.0), torn);
		float roll = smoothstep(0.06, 0.0, abs(uv.y - fract(beat * 3.0)));
		seen += vec3(0.35) * roll * step(0.7, beat);
	}
	return seen;
}

vec3 bars(vec2 uv, float t) {
	vec3 tones[7] = { vec3(0.75), vec3(0.75, 0.75, 0.06), vec3(0.06, 0.72, 0.74), vec3(0.08, 0.70, 0.12), vec3(0.72, 0.08, 0.70), vec3(0.72, 0.09, 0.08), vec3(0.09, 0.12, 0.72) };
	vec3 seen = tones[int(clamp(floor(uv.x * 7.0), 0.0, 6.0))];
	if (uv.y > 0.72) { seen = vec3(step(0.5, uv.x) * floor(uv.x * 10.0) / 10.0); }
	float ring = abs(length((uv - vec2(0.5, 0.42)) * vec2(2.264, 1.0)) - 0.24);
	seen = mix(seen, vec3(0.92), step(ring, 0.008));
	return seen * 0.72;
}

vec3 blackout(vec2 uv, float t) {
	vec3 seen = tape(uv, 1.0);
	// One lamp still swings, and the frames between are missing.
	float held = floor(t * 3.0);
	seen *= 0.75 + 0.35 * hash(vec2(held, 2.0));
	float torn = step(0.9, hash(vec2(floor(uv.y * 40.0), held)));
	return seen + vec3(0.02, 0.10, 0.03) * torn;
}

void fragment() {
	vec2 uv = (floor(UV * GRID) + 0.5) / GRID;
	float t = TIME * motion;
	vec3 col;
	if (reel == 1) { col = plaza(uv, t, 1.0); }
	else if (reel == 2) { col = bars(uv, t); }
	else if (reel == 3) { col = blackout(uv, t); }
	else { col = plaza(uv, t, 0.0); }
	// Someone is standing in front of the wall: it looks for them and finds no one.
	float searching = bracket(uv, vec2(0.5 + 0.34 * sin(t * 0.9), 0.5 + 0.12 * cos(t * 1.4)), vec2(0.09, 0.24));
	col = mix(col, vec3(1.0, 0.24, 0.17), searching * alone);
	if (leader > 0.0) {
		vec2 c = (uv - 0.5) * vec2(GRID.x / GRID.y, 1.0);
		float sweep = fract(atan(c.x, -c.y) / 6.2832 + 0.5 - t * 1.5);
		float rings = step(abs(length(c) - 0.3), 0.012) + step(abs(length(c) - 0.42), 0.008) + step(min(abs(c.x), abs(c.y)), 0.004);
		vec3 lead = vec3(0.30, 0.32, 0.34) - vec3(0.10) * step(sweep, 0.5) + vec3(0.45) * min(rings, 1.0);
		col = mix(col, lead, leader);
	}
	// Diodes, a rolling band and cabinet seams every few modules.
	vec2 inside = fract(UV * GRID) - 0.5;
	float diode = 1.0 - smoothstep(0.32, 0.66, length(inside)) * 0.35;
	float roll = 0.94 + 0.06 * smoothstep(0.0, 0.2, fract(UV.y - t * 0.15));
	vec2 seam = min(fract(UV * vec2(10.0, 4.0)), 1.0 - fract(UV * vec2(10.0, 4.0))) / vec2(10.0, 4.0);
	float joint = 1.0 - 0.35 * step(min(seam.x * 2.264, seam.y), 0.0022);
	ALBEDO = pow(col, vec3(0.92)) * brightness * diode * roll * joint;
}
