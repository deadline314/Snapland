shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Everything a district rule paints on the floor or in the air, one quad each.
// UV2-free: `metres` turns UV into metres so patterns keep their size.
uniform int kind = 0; // 0 spot, 1 syrup, 2 belt, 3 bloom ring, 4 beam, 5 wind
uniform vec2 metres = vec2(2.0);
uniform float state = 1.0;
uniform float hot = 0.0;
uniform float clock = 0.0;
uniform vec3 tone : source_color = vec3(1.0, 0.85, 0.6);
uniform vec3 alarm : source_color = vec3(1.0, 0.12, 0.08);

float hash21(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p + 0.0005))) * uvec2(1597334677u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334677u;
	n ^= n >> 15u;
	return float(n & 0xffffffu) / 16777215.0;
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = floor((UV - 0.5) * metres * 28.0) / 28.0;
	vec3 c = tone;
	float a = 0.0;
	if (kind == 0) {
		float d = length(p) / (metres.x * 0.5);
		c = mix(tone, alarm, step(d, hot) * step(0.02, hot));
		a = (smoothstep(1.0, 0.94, d) * 0.3 + smoothstep(0.9, 0.96, d) * smoothstep(1.0, 0.97, d) * 0.55 + step(d, hot) * 0.2) * state;
	} else if (kind == 1) {
		float d = length(p) / (metres.x * 0.5);
		float edge = 0.78 + 0.2 * noise2(p * 1.6 + 3.0) + 0.05 * noise2(p * 6.0);
		float inside = step(d, edge * state) * step(0.02, state);
		float gleam = step(0.72, noise2(p * vec2(1.4, 3.6) + vec2(clock * 0.14, 0.0)));
		float rim = step(edge * state - 0.05, d);
		c = mix(tone * 0.42, tone * 1.25, gleam * 0.55);
		c = mix(c, tone * 1.7, rim * 0.8);
		a = inside * 0.86;
	} else if (kind == 2) {
		float run = p.x - clock * state * 1.05;
		float chevron = step(fract(run * 0.625 + abs(p.y) * 0.5 * sign(state)), 0.16);
		float slat = step(fract(run * 2.5), 0.07);
		float side = step(metres.y * 0.5 - 0.07, abs(p.y));
		c = mix(vec3(0.02, 0.022, 0.024), tone, max(chevron * 0.75, side * 0.5));
		a = max(max(0.42, slat * 0.75), max(chevron * 0.7, side));
	} else if (kind == 3) {
		float d = length(p) / (metres.x * 0.5);
		float ripple = smoothstep(0.86, 0.96, fract(d * 2.0 - clock * 0.7));
		float line = smoothstep(0.94, 0.965, d) * step(d, 1.0) * step(0.35, fract(atan(p.y, p.x) * 3.82 + clock * 0.2));
		a = step(d, 1.0) * state * (0.16 + 0.22 * ripple) + line * hot * 0.5;
	} else if (kind == 4) {
		float y = 1.0 - UV.y;
		float half_wide = mix(0.5, 0.05, y);
		float x = abs(UV.x - 0.5) / half_wide;
		c = mix(tone, alarm, step(0.99, hot));
		a = smoothstep(1.0, 0.55, x) * mix(0.17, 0.05, y) * state;
	} else {
		float row = floor(UV.y * 34.0);
		float seed = hash21(vec2(row, 4.0));
		float run = UV.x * metres.x * 0.16 * sign(state) - clock * (1.3 + seed * 1.5) + seed * 9.0;
		float beat = fract(run);
		float lit = step(0.62, seed) * smoothstep(0.55, 0.98, beat) * step(beat, 0.985);
		a = lit * 0.32 * abs(state) * step(0.42, fract(UV.y * 34.0)) * step(fract(UV.y * 34.0), 0.58);
	}
	if (a < 0.004) discard;
	ALBEDO = c;
	ALPHA = a;
}
