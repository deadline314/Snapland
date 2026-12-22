shader_type spatial;
render_mode unshaded, shadows_disabled;
// Monitors, shutters of light and dying billboards: scan lines, a rolling band
// and, on `fault`, torn rows and drop-outs. `picture` is optional.

uniform sampler2D picture : source_color, filter_nearest, repeat_disable;
uniform bool has_picture = false;
uniform vec4 colour : source_color = vec4(0.35, 0.85, 0.9, 1.0);
uniform float energy = 1.4;
uniform float fault : hint_range(0.0, 1.0) = 0.2;
uniform float motion = 1.0;
uniform vec2 pixels = vec2(48.0, 32.0);

float cell_hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float t = floor(TIME * motion * 12.0);
	vec2 uv = floor(UV * pixels) / pixels;
	float row = floor(uv.y * pixels.y);
	float tear = step(1.0 - fault * 0.35, cell_hash(vec2(floor(row / 3.0), t)));
	uv.x = fract(uv.x + tear * (cell_hash(vec2(row, t)) - 0.5) * 0.35);
	vec3 light;
	if (has_picture) {
		light = texture(picture, uv).rgb * colour.rgb;
	} else {
		// Unreadable rows of text, the way a terminal looks from across a street.
		float column = floor(uv.x * pixels.x * 0.5);
		float glyph = step(0.42, cell_hash(vec2(column, row + floor(t * 0.12)))) * step(0.5, mod(row, 3.0));
		glyph *= step(column, 4.0 + cell_hash(vec2(row, 3.0)) * pixels.x * 0.45);
		light = colour.rgb * (0.10 + glyph * 0.9);
	}
	float band = smoothstep(0.0, 0.12, fract(UV.y - TIME * motion * 0.13)) * 0.15 + 0.85;
	float scan = 0.82 + 0.18 * step(0.5, fract(UV.y * pixels.y));
	float drop = 1.0 - step(1.0 - fault * 0.12, cell_hash(vec2(t, 5.0))) * 0.75;
	ALBEDO = light * energy * band * scan * drop;
}
