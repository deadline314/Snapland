shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled, depth_draw_never;
// Falling water of the plaza fountain. COLOR.r is the part (0 jet, 1/3 plume,
// 2/3 foam on the pool), COLOR.g its own phase; UV runs along the fall.
#include "res://game/world/wind.gdshaderinc"
uniform float motion = 1.0;
varying flat float part;
varying flat float phase;
varying float eager;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	part = floor(COLOR.r * 3.0 + 0.5);
	phase = COLOR.g;
	vec3 middle = MODEL_MATRIX[3].xyz;
	// Somebody at the rim makes it play up.
	eager = walker_brush(middle.xz, 5.2) * motion;
	float t = TIME * motion;
	float pulse = 0.5 + 0.5 * sin(t * 2.1 + phase * 6.28);
	if (part < 0.5) {
		VERTEX.y += sin(UV.y * 3.14159) * (0.05 + pulse * 0.06 + eager * 0.3);
		VERTEX.xz *= 1.0 + sin(UV.y * 1.57) * (pulse * 0.03);
	} else if (part < 1.5) {
		VERTEX.y += sin(UV.y * 3.14159) * (pulse * 0.16 + eager * 0.55);
	}
	VERTEX.xz += WIND_DIRECTION * wind_gust(middle.xz) * motion * 0.12 * UV.y * step(part, 1.5);
}

void fragment() {
	float t = TIME * motion;
	vec3 deep = vec3(0.16, 0.50, 0.58);
	vec3 bright = vec3(0.78, 0.94, 0.95);
	if (part > 1.5) {
		vec2 cell = (floor(UV * 14.0) + 0.5) / 14.0 - 0.5;
		float ring = length(cell) * 2.0;
		float beat = fract(t * 1.1 + phase);
		float foam = step(abs(ring - beat), 0.13) * (1.0 - beat) + step(ring, 0.36) * step(0.42, grain(floor(UV * 14.0) + floor(t * 9.0)));
		if (foam < 0.12) { discard; }
		ALBEDO = bright;
		ALPHA = clamp(foam, 0.0, 0.85);
	} else {
		// Strands of uneven width run down the fall and break up toward its end.
		vec2 cell = floor(vec2(UV.x * 5.0, UV.y * 15.0 - t * (part < 0.5 ? 11.0 : 8.0) + phase * 9.0));
		float strand = grain(vec2(cell.x + phase * 31.0, cell.y));
		float edge = abs(UV.x - 0.5) * 2.0;
		float body = 1.0 - edge * (0.55 + 0.35 * UV.y);
		if (strand > body + 0.32 - UV.y * 0.34) { discard; }
		float shine = step(0.62, strand + (1.0 - edge) * 0.35);
		ALBEDO = mix(deep, bright, 0.35 + shine * 0.55);
		EMISSION = bright * shine * 0.05;
		ALPHA = 0.88 - UV.y * 0.18;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
