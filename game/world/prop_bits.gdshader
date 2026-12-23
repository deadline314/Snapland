shader_type spatial;
render_mode skip_vertex_transform, diffuse_lambert, specular_disabled, depth_draw_never, shadows_disabled, blend_mix, cull_disabled;
// What comes loose when somebody brushes past a prop, as camera-facing cards.
// The instance basis is not a rotation: its x length is the card's size and its
// z column is the drift in metres a second.
// INSTANCE_CUSTOM: birth, kind (0 dust, 1 drop, 2 leaf, 3 spark, 4 paper,
// 5 moth) plus the height over the floor in sixteenths, life, seed.
uniform float now = 0.0;
varying flat vec4 bit;
varying flat float kind;
varying flat float age;
varying flat vec3 tint;
varying flat float turned;

void vertex() {
	bit = INSTANCE_CUSTOM;
	kind = floor(bit.y);
	tint = COLOR.rgb;
	float seconds = now - bit.x;
	age = seconds / max(bit.z, 0.001);
	float over_floor = fract(bit.y) * 16.0;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 drift = MODEL_MATRIX[2].xyz;
	vec3 centre = MODEL_MATRIX[3].xyz;
	float floor_y = centre.y - over_floor + 0.05;
	turned = 0.0;
	vec2 card = VERTEX.xy;
	if (kind == 0.0) {
		centre += drift * (1.0 - exp(-seconds * 3.0)) + vec3(0.0, 0.16 * sqrt(max(age, 0.0)), 0.0);
		size *= 0.6 + 0.9 * sqrt(max(age, 0.0));
	} else if (kind == 1.0 || kind == 3.0) {
		centre += drift * seconds - vec3(0.0, 3.75 * seconds * seconds, 0.0);
	} else if (kind == 5.0) {
		// Moths wind around the lamp they were startled from.
		float ring = seconds * (3.0 + bit.w * 2.5) + bit.w * 40.0;
		centre += drift * seconds + vec3(cos(ring) * 0.34, sin(ring * 1.7) * 0.16, sin(ring) * 0.2);
		card.x *= 0.45 + 0.55 * abs(sin(seconds * 24.0 + bit.w * 9.0));
	} else {
		// Leaves and paper rock from side to side on the way down, then lie still.
		float fall = 0.62 + bit.w * 0.4;
		float height = centre.y + drift.y * (1.0 - exp(-seconds * 2.4)) - fall * seconds;
		float landed = step(height, floor_y);
		float swing = sin(seconds * (3.4 + bit.w * 2.0) + bit.w * 30.0) * (1.0 - landed);
		centre.xz += drift.xz * min(seconds, 1.6) + vec2(swing * 0.16, 0.0);
		centre.y = max(height, floor_y);
		turned = swing * 0.9 + bit.w * 6.28;
		card.y *= mix(0.45 + 0.55 * abs(cos(seconds * 4.2 + bit.w * 11.0)), 0.5, landed);
		mat2 spin = mat2(vec2(cos(turned), sin(turned)), vec2(-sin(turned), cos(turned)));
		card = spin * card;
	}
	if (age < 0.0 || age >= 1.0) { size = 0.0; }
	vec3 at = centre + (INV_VIEW_MATRIX[0].xyz * card.x + INV_VIEW_MATRIX[1].xyz * card.y) * size;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void fragment() {
	// Everything is drawn on an eight by eight grid, the grain of the painted props.
	vec2 cell = (floor(UV * 8.0) + 0.5) / 8.0 - 0.5;
	float leaving = 1.0 - smoothstep(0.75, 1.0, age);
	ALBEDO = tint;
	ALPHA = 1.0;
	if (kind == 0.0) {
		float ragged = fract(sin(dot(floor(UV * 8.0) + bit.w * 61.0, vec2(12.9898, 78.233))) * 43758.5453);
		if (length(cell) > 0.5 - ragged * 0.12 || ragged < age * 0.9) { discard; }
		ALBEDO = tint * mix(1.0, 0.72, UV.y);
		ALPHA = 0.5 * (1.0 - age);
	} else if (kind == 1.0) {
		if (length(cell) > 0.45) { discard; }
		ALPHA = 0.85 * (1.0 - age * age);
	} else if (kind == 2.0) {
		// Pointed at both ends, a darker rib, a lit half.
		float width = 0.34 * (1.0 - pow(abs(cell.y) * 2.0, 1.6));
		if (abs(cell.x) > width) { discard; }
		ALBEDO = tint * (abs(cell.x) < 0.07 ? 0.62 : (cell.x < 0.0 ? 1.12 : 0.84));
		ALPHA = leaving;
	} else if (kind == 4.0) {
		if (abs(cell.x) > 0.32) { discard; }
		ALBEDO = tint * (abs(cell.x) > 0.24 || abs(cell.y) > 0.4 ? 0.8 : 1.0);
		ALPHA = leaving;
	} else {
		if (abs(cell.x) + abs(cell.y) > 0.5) { discard; }
		EMISSION = tint * (kind == 3.0 ? 2.2 : 0.9) * (1.0 - age);
		ALPHA = kind == 5.0 ? min(1.0, sin(min(age, 1.0) * 3.14159) * 1.6) : 1.0 - age;
	}
}
