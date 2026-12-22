shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
// Greenhouse glazing nobody has washed in two years: soot, algae creeping up
// from the sill, leaves pressed flat from the other side, cracks, and panes
// that are only teeth in a frame. `clarity` 0 is the thick back wall, 1 the thin
// roof and side panes. UV2.x flags the overhead panes that fade with the roof.

#include "res://game/world/wind.gdshaderinc"

uniform vec4 glass_light : source_color = vec4(0.36, 0.50, 0.44, 1.0);
uniform vec4 glass_dark : source_color = vec4(0.05, 0.10, 0.08, 1.0);
uniform vec4 accent : source_color = vec4(0.302, 1.0, 0.722, 1.0);
uniform float glow = 0.4;
uniform float roof_opacity : hint_range(0.0, 1.0) = 1.0;
uniform float clarity : hint_range(0.0, 1.0) = 0.0;

varying vec3 local_position;
varying float pane_seed;

void vertex() {
	local_position = VERTEX;
	pane_seed = COLOR.r;
}

void fragment() {
	// One pane is far wider than a texel, so cut everything on the shared grain.
	vec2 at = vec2(local_position.x + local_position.z, local_position.y);
	vec2 grain = floor(at * 24.0) / 24.0;
	float soot = wind_noise(grain * 1.7 + pane_seed * 40.0) * 0.6 + wind_noise(vec2(grain.x * 6.0, grain.y * 0.7)) * 0.4;
	float algae = smoothstep(0.30, 0.62, UV.y - 0.30 + 0.34 * wind_noise(grain * 2.4 + 7.0));
	float leaf = wind_noise(grain * vec2(1.5, 0.85) + 60.0);
	float pressed = step(0.60, leaf) * step(0.35, UV.y + 0.35 * wind_hash(vec2(pane_seed, 3.0)));
	float rib = pressed * (1.0 - step(0.035, abs(leaf - 0.69)));
	float shine = UV.x * 0.8 - UV.y + pane_seed;
	float reflection = step(0.18, fract(shine)) * (1.0 - step(0.30, fract(shine)));
	vec3 tone = mix(glass_light.rgb, glass_dark.rgb, clamp(soot * 0.75 + algae * 0.5, 0.0, 1.0));
	tone = mix(tone, vec3(0.010, 0.030, 0.018), pressed * 0.85);
	tone += glass_light.rgb * reflection * 0.30;
	tone += accent.rgb * glow * (algae * 0.16 + rib * 0.55);
	float alpha = mix(0.62 + 0.30 * algae + 0.2 * pressed, 0.10 + 0.20 * soot + 0.36 * algae + 0.30 * pressed + 0.12 * reflection, clarity);
	// A quarter of the panes took a hit. The hole keeps its teeth.
	vec2 hit = UV - vec2(0.3 + 0.4 * wind_hash(vec2(pane_seed, 1.0)), 0.25 + 0.4 * wind_hash(vec2(pane_seed, 2.0)));
	float angle = atan(hit.y, hit.x) / 6.2831853 + 0.5;
	float tooth = angle * 13.0;
	float edge = mix(wind_hash(vec2(floor(tooth), pane_seed)), wind_hash(vec2(mod(floor(tooth) + 1.0, 13.0), pane_seed)), abs(fract(tooth) * 2.0 - 1.0));
	float struck = step(0.74, pane_seed);
	float hole = struck * (1.0 - step(0.16 + 0.34 * edge, length(hit)));
	float crack = struck * (1.0 - step(0.035, abs(fract(tooth) - 0.5) * length(hit) * 0.5)) * (1.0 - step(0.62, length(hit)));
	tone += glass_light.rgb * crack * 0.9;
	alpha = max(alpha, crack * 0.6) * (1.0 - hole);
	ALBEDO = tone;
	ALPHA = clamp(alpha, 0.0, 0.96) * mix(1.0, roof_opacity, UV2.x);
}
