shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Cardboard, canvas and painted plywood cut to shape. The picture is on the
// front; the back is bare board. Instances of a picture_batch carry their crop in
// INSTANCE_CUSTOM. `front_lamps` is light that only
// ever falls on the painted side, the way a set is lit.

uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform vec4 board : source_color = vec4(0.28, 0.21, 0.15, 1.0);
uniform vec4 front_lamps : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float lamps = 0.12;
uniform float motion = 1.0;

varying vec4 paint;

void vertex() {
	paint = COLOR;
	if (INSTANCE_CUSTOM.z > 0.0) {
		UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;
	}
}

void fragment() {
	vec4 art = texture(sheet, UV);
	ALPHA = art.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float grain = 0.86 + 0.14 * step(0.5, fract(UV.y * 190.0));
	vec3 seen = FRONT_FACING ? art.rgb * paint.rgb : board.rgb * grain;
	ALBEDO = seen * 0.82;
	EMISSION = FRONT_FACING ? seen * front_lamps.rgb * lamps : seen * 0.03;
	ROUGHNESS = 1.0;
}
