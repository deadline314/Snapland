shader_type spatial;
render_mode diffuse_burley;
// Lit glass of the giant mascot's one working eye: a tungsten core behind a
// fibrous iris, crazed near the rim, with the slow beat of a failing ballast.
// UV is not used; the glass is a flattened ball, so its own X and Z are the face.
uniform vec3 lamp : source_color = vec3(1.0, 0.77, 0.19);
uniform float energy = 1.6;
uniform float radius = 0.62;
uniform float motion = 1.0;
varying vec2 face;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void vertex() {
	face = VERTEX.xz / radius;
}

void fragment() {
	float out_from = length(face);
	float around = atan(face.y, face.x) * 9.5493;
	// Steps of a few centimetres keep the pixel grain of the walls beside it.
	float ring = floor(out_from * 12.0) / 12.0;
	float fibre = mix(0.62, 1.0, hash(vec2(floor(around), floor(out_from * 5.0))));
	float iris = smoothstep(0.86, 0.5, ring);
	float beat = 1.0 - 0.14 * motion * step(0.86, sin(TIME * 2.3) * sin(TIME * 5.9 + 1.0));
	float crack = step(0.94, hash(floor(face * 9.0) + 3.0)) * step(0.45, out_from);
	vec3 glow = mix(lamp * 0.28, lamp, iris) * fibre * (1.0 - 0.6 * crack);
	ALBEDO = mix(vec3(0.32, 0.27, 0.18), lamp * 0.3, iris);
	EMISSION = glow * energy * beat;
	ROUGHNESS = 0.2;
	SPECULAR = 0.5;
}
