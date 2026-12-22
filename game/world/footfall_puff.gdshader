shader_type spatial;
render_mode skip_vertex_transform, diffuse_lambert, specular_disabled, depth_draw_never, shadows_disabled, blend_mix, cull_disabled;
// Dust and droplets as camera-facing cards. The instance basis is not a rotation:
// its x length is the card's size and its z column is the drift in metres a second.
// INSTANCE_CUSTOM: birth, kind (0 dust, 1 droplet), life, seed.
uniform float now = 0.0;
uniform float gravity = 7.5;
varying flat vec4 puff;
varying flat float age;
varying flat vec3 tint;

void vertex() {
	puff = INSTANCE_CUSTOM;
	tint = COLOR.rgb;
	float seconds = now - puff.x;
	age = seconds / max(puff.z, 0.001);
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 drift = MODEL_MATRIX[2].xyz;
	vec3 centre = MODEL_MATRIX[3].xyz;
	if (puff.y > 0.5) {
		centre += drift * seconds - vec3(0.0, 0.5 * gravity * seconds * seconds, 0.0);
	} else {
		centre += drift * (1.0 - exp(-seconds * 3.0)) + vec3(0.0, 0.16 * sqrt(max(age, 0.0)), 0.0);
		size *= 0.6 + 0.9 * sqrt(max(age, 0.0));
	}
	if (age < 0.0 || age >= 1.0) { size = 0.0; }
	vec3 at = centre + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	// Lit like the ground it came from, whichever way the card turns.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void fragment() {
	if (puff.y > 0.5) {
		ALBEDO = tint;
		ALPHA = 0.85 * (1.0 - age * age);
	} else {
		vec2 cell = (floor(UV * 9.0) + 0.5) / 9.0;
		float ragged = fract(sin(dot(floor(UV * 9.0) + puff.w * 61.0, vec2(12.9898, 78.233))) * 43758.5453);
		// The cloud wears away pixel by pixel instead of fading like smoke.
		if (length(cell - 0.5) > 0.5 - ragged * 0.12 || ragged < age * 0.9) { discard; }
		ALBEDO = tint * mix(1.0, 0.72, cell.y);
		ALPHA = 0.5 * (1.0 - age);
	}
}
