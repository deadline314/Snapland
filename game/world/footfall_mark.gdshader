shader_type spatial;
render_mode diffuse_lambert, specular_disabled, depth_draw_never, shadows_disabled, blend_mix;
// Prints and ripples on the ground. INSTANCE_CUSTOM: birth, kind, life, strength.
uniform float now = 0.0;
varying flat vec4 mark;
varying flat float age;

void vertex() {
	mark = INSTANCE_CUSTOM;
	age = (now - mark.x) / max(mark.z, 0.001);
	// A spent mark folds to a point instead of costing fill.
	if (age < 0.0 || age >= 1.0) { VERTEX = vec3(0.0); }
	else if (mark.y > 0.5) { VERTEX.xz *= 0.35 + 0.65 * sqrt(age); }
}

void fragment() {
	if (mark.y > 0.5) {
		vec2 cell = (floor(UV * 26.0) + 0.5) / 26.0 - 0.5;
		float edge = abs(length(cell) - 0.42);
		if (edge > 0.05) { discard; }
		ALBEDO = vec3(0.72, 0.84, 0.88);
		ALPHA = mark.w * (1.0 - age) * 0.75;
	} else {
		// Sole and heel with a gap at the arch, on the same pixel grid as the hero.
		vec2 cell = (floor(UV * vec2(6.0, 11.0)) + 0.5) / vec2(6.0, 11.0) - 0.5;
		float sole = length(vec2(cell.x / 0.5, (cell.y - 0.15) / 0.36));
		float heel = length(vec2(cell.x / 0.42, (cell.y + 0.36) / 0.17));
		if (min(sole, heel) > 1.0) { discard; }
		ALBEDO = vec3(0.0);
		ALPHA = mark.w * (1.0 - smoothstep(0.35, 1.0, age));
	}
}
