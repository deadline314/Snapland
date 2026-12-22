// The arena's whole light rig in one function, shared by floor, set, sprites and
// fog. One hard key light (a tilted pool cut by a gobo), two coloured practicals
// and the camera flash. Engine lights would cost a pass each; this costs a few
// instructions and every surface agrees on where the light is.
uniform vec3 ambient_low : source_color = vec3(0.05, 0.07, 0.09);
uniform vec3 ambient_high : source_color = vec3(0.12, 0.16, 0.2);
uniform vec3 key_color : source_color = vec3(1.0, 0.8, 0.55);
uniform float key_power = 1.0;
// Unit vector the key light travels along.
uniform vec3 key_dir = vec3(0.45, -0.8, 0.4);
// Centre x/z and radius of the lit pool.
uniform vec4 key_pool = vec4(0.0, 0.0, 7.0, 1.6);
uniform int gobo = 0;
uniform float gobo_turn = 0.0;
uniform vec4 lamp_a = vec4(-6.0, 3.0, -3.0, 6.0);
uniform vec3 lamp_a_color : source_color = vec3(0.0);
uniform vec4 lamp_b = vec4(6.0, 3.0, -3.0, 6.0);
uniform vec3 lamp_b_color : source_color = vec3(0.0);
uniform float lamp_power = 1.0;
// Camera flash: position, reach; strength fades in script.
uniform vec4 burst_at = vec4(0.0, 1.0, 0.0, 6.0);
uniform vec3 burst_color = vec3(0.0);
// 1 = normal, 0 = lights out.
uniform float house = 1.0;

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

// Where the key ray through `p` meets the floor.
vec2 key_ground(vec3 p) {
	return p.xz + key_dir.xz * (p.y / max(-key_dir.y, 0.05));
}

float gobo_mask(vec2 g) {
	if (gobo == 1) { // truss: hard slats
		float slat = abs(fract(g.x * 0.42 + g.y * 0.16) - 0.5) * 2.0;
		return smoothstep(0.2, 0.3, slat);
	}
	if (gobo == 2) { // slow ventilator
		vec2 c = g - key_pool.xy;
		float a = atan(c.y * key_pool.w, c.x) + gobo_turn;
		float blade = abs(fract(a * 0.6366) - 0.5) * 2.0;
		return mix(1.0, smoothstep(0.3, 0.42, blade), smoothstep(0.3, 1.2, length(c)));
	}
	if (gobo == 3) { // leaves and broken panes
		float n = noise2(g * 1.3 + 7.0) * 0.65 + noise2(g * 3.1) * 0.35;
		return smoothstep(0.38, 0.5, n);
	}
	if (gobo == 4) { // window crosses
		vec2 w = abs(fract(g * vec2(0.36, 0.5)) - 0.5);
		return step(0.06, min(w.x, w.y) * 1.0) * step(max(w.x, w.y), 0.46);
	}
	return 1.0;
}

float key_mask(vec3 p) {
	vec2 g = key_ground(p);
	float far = length((g - key_pool.xy) * vec2(1.0, key_pool.w));
	return (1.0 - smoothstep(key_pool.z * 0.72, key_pool.z, far)) * gobo_mask(g);
}

vec3 lamp_light(vec3 p, vec3 n, vec4 lamp, vec3 color) {
	vec3 to = lamp.xyz - p;
	float d = length(to);
	float fall = clamp(1.0 - d / lamp.w, 0.0, 1.0);
	return color * fall * fall * (0.35 + 0.65 * clamp(dot(n, to / max(d, 0.01)), 0.0, 1.0));
}

vec3 burst_light(vec3 p) {
	float fall = clamp(1.0 - length(p - burst_at.xyz) / burst_at.w, 0.0, 1.0);
	return burst_color * fall;
}

vec3 arena_light(vec3 p, vec3 n) {
	vec3 light = mix(ambient_low, ambient_high, clamp(n.y * 0.5 + 0.5, 0.0, 1.0));
	light += key_color * key_power * key_mask(p) * clamp(dot(n, -key_dir), 0.0, 1.0);
	light += lamp_light(p, n, lamp_a, lamp_a_color) * lamp_power;
	light += lamp_light(p, n, lamp_b, lamp_b_color) * lamp_power;
	return light * house + burst_light(p);
}

// Standing water: 0 dry, 1 open puddle. `wet` is the arena's rain level.
float puddle_at(vec2 g, float wet) {
	float n = noise2(g * vec2(0.55, 0.95) + 3.7) * 0.6 + noise2(g * vec2(1.3, 2.3) - 1.9) * 0.28 + noise2(g * 5.0) * 0.12;
	return smoothstep(0.0, 0.07, n - (1.0 - wet * 0.62));
}
