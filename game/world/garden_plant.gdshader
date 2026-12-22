shader_type spatial;
render_mode cull_disabled;
// Vertex-coloured growth drawn in batches or as one large piece. Each bends about
// its own origin with the shared wind, more the further a vertex is from it, so
// hanging things swing and rooted things sway. Paint with alpha between 0.7 and
// 0.97 is luminous: it glows, brightens as the walker passes and, on a flower,
// opens with `bloom`. An instance alpha of 0.5 kills that light: a dead plant.
// `fold` makes leaves shy away from whoever brushes past.

#include "res://game/world/wind.gdshaderinc"

uniform float flex = 0.12;
uniform float fold = 0.0;
uniform float bloom = 1.0;
uniform float shed = 0.0;
uniform float glow = 0.6;
// How far off the walker is felt.
uniform float notice = 2.6;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;

varying vec3 tint;
varying float light;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float reach = abs(VERTEX.y);
	float phase = root.x * 1.9 + root.z * 2.7;
	float gust = wind_gust(root.xz);
	float sway = (sin(snapland_wind_time * 1.3 + phase) * (0.5 + gust) + gust * 1.4) * flex * reach * reach;
	vec3 local = VERTEX;
	float touched = walker_brush(root.xz, notice);
	if (fold > 0.0) {
		float shy = walker_brush(root.xz, 1.5) * fold;
		local.xz *= 1.0 - 0.62 * shy;
		local.y *= 1.0 - 0.3 * shy;
	}
	float luminous = step(0.7, COLOR.a) * (1.0 - step(0.97, COLOR.a));
	// Flower heads open with `bloom`.
	local.xz *= mix(1.0, mix(0.35, 1.0, bloom), luminous);
	// Lean along the wind in world space, whatever the instance's rotation.
	vec3 lean = (inverse(MODEL_MATRIX) * vec4(WIND_DIRECTION.x, 0.0, WIND_DIRECTION.y, 0.0)).xyz;
	VERTEX = local + lean * sway;
	tint = COLOR.rgb;
	light = luminous * (0.62 + 0.24 * sin(snapland_wind_time * 1.1 + phase * 2.1) + 1.3 * touched + 2.0 * shed);
}

void fragment() {
	// Leaves are single sheets: take the facet's own normal, turned to the camera.
	vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = facet.z < 0.0 ? -facet : facet;
	ALBEDO = tint * mix(1.0, 0.35, min(light, 1.0));
	ROUGHNESS = 0.78;
	SPECULAR = 0.3;
	EMISSION = emission_color.rgb * emission_energy + tint * light * glow;
}
