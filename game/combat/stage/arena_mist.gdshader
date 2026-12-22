shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
// A drifting fog card or a light shaft; both are one soft quad.
uniform vec3 color : source_color = vec3(0.4, 0.55, 0.6);
uniform float strength = 0.2;
uniform bool shaft = false;
uniform float clock = 0.0;
uniform float house = 1.0;

varying vec3 world;

// Integer hash: the usual fract() one tears along cell edges once the shader
// compiler reorders its arithmetic.
float hash21(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p + 0.0005))) * uvec2(1597334677u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334677u;
	n ^= n >> 15u;
	return float(n & 0xffffffu) / 16777215.0;
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = color;
	if (shaft) {
		// Three hard-edged blades of light inside one soft body.
		float spread = mix(0.1, 0.46, UV.y);
		float x = (UV.x - 0.5) / spread;
		float a = (1.0 - smoothstep(0.82, 1.0, abs(x))) * 0.42;
		a += (1.0 - smoothstep(0.12, 0.2, abs(x + 0.45))) * 0.34 + (1.0 - smoothstep(0.2, 0.28, abs(x - 0.35))) * 0.24;
		a *= smoothstep(0.0, 0.05, UV.y) * (1.0 - smoothstep(0.3, 0.98, UV.y));
		a *= 0.7 + 0.3 * noise2(vec2(world.x * 1.6 + clock * 0.12, world.y * 0.4 - clock * 0.05));
		ALPHA = a * strength * house;
	} else {
		float n = noise2(vec2(world.x * 0.32 + clock * 0.09, world.y * 0.8)) * 0.65 + noise2(vec2(world.x * 0.8 - clock * 0.14, world.y * 1.7 + clock * 0.03)) * 0.35;
		float edge = smoothstep(0.0, 0.3, UV.y) * (1.0 - smoothstep(0.6, 1.0, UV.y)) * smoothstep(0.0, 0.12, UV.x) * (1.0 - smoothstep(0.88, 1.0, UV.x));
		ALPHA = smoothstep(0.25, 0.85, n) * edge * strength * mix(0.5, 1.0, house);
	}
}
