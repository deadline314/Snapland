shader_type spatial;
render_mode unshaded, shadows_disabled;
// Set pieces: painted material projected from world space, so builders only
// place shapes. Vertex colour tints; its alpha is how much the part glows.
#include "res://game/combat/stage/arena_light.gdshaderinc"

uniform sampler2D paint : source_color, filter_nearest_mipmap, repeat_enable;
uniform float metres = 3.0;
uniform float gloom = 1.0;
uniform float clock = 0.0;

varying vec3 world;
varying vec3 out_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(out_normal);
	vec2 uv = n.y > 0.7 ? world.xz : (n.x > n.z ? world.zy : world.xy);
	vec3 c = texture(paint, uv / metres).rgb * COLOR.rgb * 1.5;
	// Rust and damp climb from the floor.
	c *= mix(0.55, 1.0, clamp(world.y * 0.55, 0.0, 1.0));
	vec3 lit = c * (arena_light(world, normalize(out_normal)) + ambient_high * 0.6 * max(out_normal.z, 0.0));
	ALBEDO = mix(lit * gloom, COLOR.rgb * 1.6, step(0.5, 1.0 - COLOR.a) * house);
}
