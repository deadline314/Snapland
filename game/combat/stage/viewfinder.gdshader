shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, blend_mix;
// Camera marks around a foe: corner brackets that close in during the shutter's
// window, or the white border of the photograph he has just become.
uniform float share = 0.0;
uniform bool border = false;
uniform vec2 metres = vec2(2.0);
uniform vec3 ink : source_color = vec3(1.0);
uniform float strength = 1.0;

void fragment() {
	vec2 p = floor(UV * metres * 48.0) / 48.0;
	vec2 e = min(p, metres - p);
	float a = 0.0;
	if (border) {
		float bottom = metres.y - p.y;
		a = max(step(min(e.x, p.y), 0.07), step(bottom, 0.26));
		ALBEDO = vec3(0.93, 0.93, 0.88);
	} else {
		float inset = (1.0 - share) * 0.0 + 0.02;
		float arm = 0.32;
		float edge = min(e.x, e.y);
		a = step(inset, edge) * step(edge, inset + 0.06) * step(max(e.x, e.y), arm);
		ALBEDO = ink * 1.5;
	}
	ALPHA = a * strength;
}
