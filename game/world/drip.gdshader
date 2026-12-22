shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// Drops falling from a leak. One instance is one leak: its colour alpha holds
// the fall in metres (x 0.1), its place sets the rhythm. Reduced motion hides
// the drop inside the lip it falls from.

uniform vec4 tone : source_color = vec4(0.62, 0.74, 0.76, 1.0);
uniform float motion = 1.0;

varying float fade;

void vertex() {
	vec3 lip = MODEL_MATRIX[3].xyz;
	float seed = fract(sin(dot(lip.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float clock = fract(TIME * motion * (0.55 + seed * 0.5) + seed);
	// Hangs, then falls.
	float fall = clamp((clock - 0.45) / 0.55, 0.0, 1.0);
	float metres = COLOR.a * 10.0;
	float drop = fall * fall * metres;
	VERTEX *= vec3(1.0, mix(0.5, 1.6, fall), 1.0);
	VERTEX.y -= drop / max(length(MODEL_MATRIX[1].xyz), 0.001);
	fade = motion;
}

void fragment() {
	ALBEDO = tone.rgb;
	ALPHA = tone.a * 0.75 * fade;
}
