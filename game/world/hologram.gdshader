shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
// Projected figure: bright rim, rising scan lines, and a stumble every few
// seconds when the picture tears sideways and turns the wrong colour.

uniform vec4 colour : source_color = vec4(0.45, 0.82, 0.95, 1.0);
uniform vec4 fault_colour : source_color = vec4(1.0, 0.25, 0.2, 1.0);
uniform float energy = 0.9;
uniform float period = 9.0;
uniform float motion = 1.0;

varying float height;
varying float stumble;

float cell_hash(float p) {
	return fract(sin(p * 91.7) * 43758.5453);
}

void vertex() {
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	height = world_position.y;
	stumble = step(period - 0.45, mod(TIME * motion, period));
	float slice = floor(world_position.y * 9.0);
	VERTEX.x += stumble * (cell_hash(slice + floor(TIME * 14.0)) - 0.5) * 0.7;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.7);
	float lines = 0.55 + 0.45 * step(0.45, fract(height * 14.0 - TIME * motion * 0.7));
	float sweep = smoothstep(0.86, 1.0, fract(height * 0.28 - TIME * motion * 0.22));
	vec3 light = mix(colour.rgb, fault_colour.rgb, stumble) * COLOR.rgb;
	ALBEDO = light * energy * (0.22 + rim * 1.25 + sweep * 0.8) * lines;
}
