shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Chroma blue: matte, even, and lit from the front by its own lamps so a key can
// be pulled from it. `folds` 1 gives hanging cloth its soft vertical creases;
// floors keep the scuffs of everyone who walked where they should not.

uniform vec4 blue : source_color = vec4(0.10, 0.27, 0.86, 1.0);
uniform float lamps = 0.3;
uniform float folds = 0.0;

varying vec3 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = floor(at.xz * 24.0) / 24.0;
	vec3 paint = blue.rgb;
	float scuff = smoothstep(0.62, 0.78, soft(p * 1.7) * 0.6 + soft(p * 6.0) * 0.4);
	paint = mix(paint, paint * 0.62 + vec3(0.05), scuff * 0.6 * (1.0 - folds * 0.5));
	float crease = 0.5 + 0.5 * sin(at.x * 4.3 + sin(at.x * 1.7) * 1.2);
	paint *= 1.0 - folds * 0.13 * crease;
	ALBEDO = paint;
	EMISSION = paint * lamps;
	ROUGHNESS = 1.0;
}
