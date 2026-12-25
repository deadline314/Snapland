shader_type spatial;
// The basin inside the drowned port: black water carrying oil, scum along every
// quay, drifting litter and the disc of the searchlight. Rectangles are packed
// as centre x, centre z, half x, half z in the port's own metres.
#include "res://game/world/sea_motion.gdshaderinc"
#include "res://game/world/decay.gdshaderinc"

uniform vec4 deep : source_color = vec4(0.050, 0.085, 0.090, 1.0);
uniform vec4 murk : source_color = vec4(0.150, 0.190, 0.155, 1.0);
uniform vec4 scum : source_color = vec4(0.46, 0.44, 0.36, 1.0);
uniform vec4 sky_color : source_color = vec4(0.1, 0.13, 0.14, 1.0);
// The evening sky lying on the water: orange on the crests, rose in between.
uniform float sunset = 0.0;
uniform float land_rects[32];
uniform int land_count = 0;
uniform float shoal_rects[32];
uniform int shoal_count = 0;
uniform float foam_rings[72];
uniform int ring_count = 0;
uniform vec2 origin = vec2(0.0);
uniform float tide = 0.0;
uniform float motion = 1.0;
// Searchlight pool: x, z, radius, strength.
uniform vec4 searchlight = vec4(0.0, 0.0, 2.0, 0.0);

varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - origin;
}

float outside(vec2 p, vec2 center, vec2 half_size) {
	return length(max(abs(p - center) - half_size, vec2(0.0)));
}

void fragment() {
	vec2 p = floor(ground * 12.0) / 12.0;
	float t = TIME * motion;
	float shore = 100.0;
	for (int i = 0; i < land_count; i++) {
		shore = min(shore, outside(p, vec2(land_rects[i * 4], land_rects[i * 4 + 1]), vec2(land_rects[i * 4 + 2], land_rects[i * 4 + 3])));
	}
	float shoal = 0.0;
	for (int i = 0; i < shoal_count; i++) {
		shoal = max(shoal, 1.0 - smoothstep(-0.2, 1.6, outside(p, vec2(shoal_rects[i * 4], shoal_rects[i * 4 + 1]), vec2(shoal_rects[i * 4 + 2], shoal_rects[i * 4 + 3]))));
	}
	float ring = 100.0;
	for (int i = 0; i < ring_count; i++) {
		ring = min(ring, distance(p, vec2(foam_rings[i * 3], foam_rings[i * 3 + 1])) - foam_rings[i * 3 + 2]);
	}
	float swell = sea_swell(p, t);
	float murky = clamp((1.0 - smoothstep(0.0, 2.6, shore)) * 0.55 + shoal * 0.8, 0.0, 1.0);
	vec3 tone = mix(deep.rgb, murk.rgb, murky);

	// Oil lies in long tongues that the swell pulls about; bands of thin colour.
	vec2 drift = p + vec2(swell * 0.35 + t * 0.03, sin(p.x * 0.5 + t * 0.12) * 0.4);
	float tongue = texture(snapland_grime, drift * vec2(0.030, 0.055)).g * 0.65 + texture(snapland_grime, drift * 0.11 + 0.3).a * 0.40;
	float film = smoothstep(0.50, 0.66, tongue);
	float rim = film * (1.0 - smoothstep(0.66, 0.82, tongue));
	vec3 bands = 0.5 + 0.5 * cos(6.283 * (tongue * 7.0 + vec3(0.02, 0.30, 0.62)));
	tone = mix(tone, tone * 0.45, film);
	tone += bands * rim * vec3(0.090, 0.062, 0.070);

	// Scum and litter that collect against the walls and hulls.
	vec4 dirt = texture(snapland_grime, p * 0.27 + vec2(t * 0.004, 0.0));
	float lap = 0.16 + 0.10 * sin(t * 0.8 + p.x * 0.9 + p.y * 0.7) + dirt.g * 0.30;
	float edge = max(1.0 - smoothstep(lap * 0.5, lap, shore), (1.0 - smoothstep(0.05, 0.24, ring)) * step(ring, 0.5));
	edge *= step(0.42, dirt.g + dirt.r * 0.4);
	tone = mix(tone, scum.rgb * (0.55 + dirt.g * 0.5), clamp(edge, 0.0, 1.0) * 0.62);
	vec2 cell = floor(p * 1.7 + vec2(floor(t * 0.4) * 0.0833, 0.0));
	float seed = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 inside = fract(p * 1.7) - 0.5;
	float litter = step(0.955, seed) * step(abs(inside.x), 0.13 + fract(seed * 91.0) * 0.12) * step(abs(inside.y), 0.09);
	tone = mix(tone, mix(vec3(0.30, 0.28, 0.23), vec3(0.17, 0.10, 0.06), step(0.5, fract(seed * 37.0))), litter);

	float ripples = sea_ripples(p, t);
	float glints = sea_glints(p, t);
	tone += vec3(0.10, 0.12, 0.115) * (ripples * 0.55 + glints * 0.5 + max(swell, 0.0) * 0.10);
	// The searchlight finds every ripple.
	float pool = 1.0 - smoothstep(0.55, 1.0, distance(p, searchlight.xy) / searchlight.z);
	float dapple = 0.55 + 0.45 * step(0.45, fract(sin(floor(p.y * 5.0 + swell * 2.0) * 12.9898 + floor(p.x * 1.6) * 4.1) * 43758.5453));
	// Long bands drawn out across the swell, broken up by the ripples.
	float band = texture(snapland_grime, vec2(p.x * 0.018 + t * 0.002, p.y * 0.085 + swell * 0.03)).g;
	float lit = smoothstep(0.60, 0.98, band + ripples * 0.16 + swell * 0.05) * (1.0 - murky * 0.6);
	vec3 evening = mix(vec3(0.012, 0.004, 0.010), vec3(0.215, 0.056, 0.004), lit) + vec3(0.42, 0.17, 0.06) * glints * 0.4;
	ALBEDO = tone;
	EMISSION = sunset * evening + sky_color.rgb * (0.022 + film * 0.035) + vec3(0.95, 0.88, 0.70) * pool * dapple * searchlight.w * 0.34;
	ROUGHNESS = mix(0.52, 0.34, film);
	SPECULAR = 0.38;
}
