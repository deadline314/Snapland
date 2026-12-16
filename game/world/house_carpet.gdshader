shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Jacquard diamonds on a garnet pile. Use local space so tier edges
// meet across the whole width regardless of the district transform.
varying vec3 pos;

void vertex() {
	pos = VERTEX;
}

void fragment() {
	vec2 p = pos.xz * vec2(23.0, 4.0);
	vec2 tile = abs(fract(p) - vec2(0.5));
	float d = tile.x + tile.y;
	float thread = step(0.36, d) * (1.0 - step(0.43, d));
	float stitch = 1.0 - step(0.075, d);
	vec3 wine = mix(vec3(0.115, 0.018, 0.046), vec3(0.23, 0.022, 0.069), 1.0 - d);
	vec3 pile = mix(wine, vec3(0.36, 0.054, 0.083), thread * 0.5);
	ALBEDO = mix(pile, vec3(0.68, 0.26, 0.115), stitch * 0.55);
	ROUGHNESS = 1.0;
}
