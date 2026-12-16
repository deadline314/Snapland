shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform float clock = 0.0;
uniform float lamps = 0.0;
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
}

void fragment() {
	// A quantized reflection over the mineral pool. No screen texture or
	// additional viewport. The house clock stops when the world is paused.
	vec2 p = floor(point * 22.0) / 22.0;
	float wave = sin(p.y * 4.0 + p.x * 0.6 + clock * 0.6) * 0.18;
	float caustic = sin(p.y * 6.5 + wave * 6.0 - clock * 0.4 + sin(p.x * 1.7)) * 0.5 + 0.5;
	float bands = sin(p.x * 0.8 + wave + sin(p.y * 0.7) * 0.5) * 0.5 + 0.5;
	float light = smoothstep(0.72, 1.0, bands) * step(0.89, caustic);
	vec3 deep = mix(vec3(0.015, 0.010, 0.063), vec3(0.028, 0.062, 0.135), bands);
	vec3 surface = deep + vec3(0.029, 0.015, 0.050) * step(0.64, caustic);
	ALBEDO = surface * (1.0 - lamps * 0.16) + vec3(0.044, 0.16, 0.17) * light;
}
