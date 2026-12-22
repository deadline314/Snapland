shader_type spatial;
render_mode diffuse_burley;
// Cardboard people and plastic dummies that turn after the walker. The mesh
// carries its own colours; a vertex alpha near 0.5 takes the instance's clothes
// (INSTANCE_CUSTOM.rgb) and near 0.25 a darker shade of them. INSTANCE_CUSTOM.a
// is this figure's share of `turn`, the furthest angle any of them reaches.

uniform vec3 walker = vec3(0.0, -1000.0, 0.0);
uniform float turn = 1.1;
uniform float reach = 12.0;
// The least light on them, so a face stays a face at night.
uniform float floor_light = 0.05;
uniform float motion = 1.0;

varying vec3 paint;

void vertex() {
	paint = COLOR.rgb;
	if (COLOR.a < 0.9) {
		paint = INSTANCE_CUSTOM.rgb * (COLOR.a < 0.4 ? 0.5 : 1.0);
	}
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec2 away = walker.xz - foot.xz;
	float base = atan(MODEL_MATRIX[2].x, MODEL_MATRIX[2].z);
	float wanted = atan(away.x, away.y) - base;
	wanted = atan(sin(wanted), cos(wanted));
	// Stiff paper: each one gives way at its own distance.
	float near = 1.0 - smoothstep(reach * 0.45, reach * (0.7 + 0.3 * fract(foot.x * 3.7 + foot.z * 1.3)), length(away));
	float angle = clamp(wanted, -turn, turn) * INSTANCE_CUSTOM.a * near;
	mat2 spin = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle)));
	VERTEX.xz = spin * VERTEX.xz;
	NORMAL.xz = spin * NORMAL.xz;
}

void fragment() {
	ALBEDO = paint;
	EMISSION = paint * floor_light;
	ROUGHNESS = 0.88;
	SPECULAR = 0.2;
}
