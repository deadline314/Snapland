shader_type spatial;
render_mode unshaded, shadows_disabled;
// A wall of monitors in one draw. Each instance's colour is its phosphor and its
// alpha picks what it shows; INSTANCE_CUSTOM may instead crop a picture from the
// sheet, which then gets the same scan lines, rolling band and torn rows.

uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform float energy = 1.25;
uniform float fault = 0.12;
uniform float motion = 1.0;
// Drifts a cropped picture sideways, for windows with people moving behind them.
uniform float drift = 0.0;

varying vec4 look;
varying vec4 crop;

float cell_hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	look = COLOR;
	crop = INSTANCE_CUSTOM;
}

// A head and shoulders, 1 inside.
float person(vec2 p) {
	float head = step(length((p - vec2(0.0, 0.16)) * vec2(1.0, 0.85)), 0.13);
	float body = step(abs(p.x), 0.24 - max(0.0, p.y + 0.12) * 0.6) * step(p.y, 0.02);
	return max(head, body);
}

// Four corner marks around a box half as wide as `size`.
float bracket(vec2 p, vec2 size) {
	vec2 d = abs(p);
	float edge = max(step(abs(d.x - size.x), 0.018) * step(d.y, size.y), step(abs(d.y - size.y), 0.022) * step(d.x, size.x));
	return edge * step(0.55, max(d.x / size.x + d.y / size.y - 1.0, 0.0) + 0.0001);
}

void fragment() {
	float seed = look.a;
	float t = floor(TIME * motion * 10.0);
	vec3 light;
	float rows = crop.z > 0.0 ? 96.0 : 30.0;
	if (crop.z > 0.0) {
		vec2 uv = UV;
		float torn = step(1.0 - fault * 0.2, cell_hash(vec2(floor(uv.y * 18.0), t + seed * 91.0)));
		uv.x = clamp(uv.x + torn * (cell_hash(vec2(t, uv.y * 7.0)) - 0.5) * 0.12, 0.0, 0.999);
		if (drift > 0.0) { uv.x = fract(uv.x + sin(TIME * motion * 0.11) * drift); }
		light = texture(sheet, crop.xy + uv * crop.zw).rgb * look.rgb;
	} else {
		vec2 grid = vec2(40.0, 30.0);
		vec2 uv = (floor(UV * grid) + 0.5) / grid;
		vec2 p = vec2(uv.x - 0.5, 0.5 - uv.y);
		int kind = int(floor(seed * 4.99));
		float ink = 0.0;
		float ground = 0.10;
		if (kind == 0) {
			// Unreadable rows of a register.
			float row = floor(uv.y * 15.0);
			float shown = floor(row + floor(t * 0.1));
			ink = step(0.45, cell_hash(vec2(floor(uv.x * 20.0), shown))) * step(0.4, fract(uv.y * 15.0));
			ink *= step(uv.x, 0.3 + 0.6 * cell_hash(vec2(shown, 3.0))) * step(0.06, uv.x);
		} else if (kind == 1) {
			// Someone found in frame.
			vec2 at = p - vec2(0.12 * sin(TIME * motion * 0.35 + seed * 40.0), -0.08);
			ink = person(at) * 0.42 + bracket(at - vec2(0.0, 0.02), vec2(0.26, 0.34));
			ground = 0.16;
		} else if (kind == 2) {
			// A voice trace.
			float wave = 0.3 * sin(uv.x * 34.0 + t * 0.7) * cell_hash(vec2(floor(uv.x * 20.0), floor(t * 0.5)));
			ink = step(abs(p.y - wave), 0.05) + 0.3 * step(0.92, fract(uv.x * 5.0));
		} else if (kind == 3) {
			// An empty corridor, drawn in perspective.
			float ring = max(abs(p.x), abs(p.y) * 1.2);
			ground = 0.12 + 0.55 * smoothstep(0.1, 0.5, ring) * step(0.5, fract(0.32 / max(ring, 0.06)));
			ink = step(abs(abs(p.x) - abs(p.y) * 1.2), 0.02) * 0.5;
			ink += step(0.84, uv.x) * step(uv.y, 0.12) * step(0.5, fract(TIME * motion * 0.7 + seed * 9.0));
		} else {
			// No signal.
			ink = cell_hash(vec2(uv.x * 71.0 + t, uv.y * 37.0)) * 0.55;
			ground = 0.04;
		}
		light = look.rgb * (ground + ink * 0.95);
	}
	float band = 0.86 + 0.14 * smoothstep(0.0, 0.2, fract(UV.y - TIME * motion * 0.11 + seed));
	float scan = 0.86 + 0.14 * step(0.5, fract(UV.y * rows));
	float drop = 1.0 - 0.7 * step(1.0 - fault * 0.1, cell_hash(vec2(t, seed * 57.0)));
	ALBEDO = light * energy * band * scan * drop;
}
