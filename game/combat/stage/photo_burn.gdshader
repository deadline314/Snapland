shader_type canvas_item;
render_mode unshaded;
// The last moment on the island as a print: it loses its colour, gains a white
// border, then burns away from `centre` and lets the arena through.
uniform sampler2D paint : filter_linear, repeat_disable;
uniform vec2 centre = vec2(0.5);
uniform float aspect = 1.777;
uniform float print = 0.0;
uniform float open = 0.0;
uniform float white = 0.0;
uniform float tilt = 0.0;
uniform vec3 back : source_color = vec3(0.01, 0.015, 0.02);
// Position and size of the print while it flies home; 1 = fills the screen.
uniform float size = 1.0;
uniform vec2 shift = vec2(0.0);
// Shows what lies behind the print instead of the dark table.
uniform float table_clear = 0.0;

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
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - 0.5 - shift) * vec2(aspect, 1.0);
	float a = tilt * print;
	p = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)) / (size * mix(1.0, 0.86, print));
	vec2 uv = p / vec2(aspect, 1.0) + 0.5;
	vec3 c = texture(paint, clamp(uv, 0.0, 1.0)).rgb;
	float grey = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 mono = mix(vec3(0.03, 0.045, 0.055), vec3(0.95, 0.96, 0.92), smoothstep(0.03, 0.82, grey));
	c = mix(c, mono, print);
	vec2 e = min(uv, 1.0 - uv) * vec2(aspect, 1.0);
	float inside = step(0.0, min(e.x, e.y));
	float rim = print * 0.022;
	float paper = inside * step(min(e.x, e.y), rim);
	c = mix(c, vec3(0.93, 0.92, 0.87), paper);
	float alpha = mix(1.0 - table_clear, 1.0, inside);
	c = mix(back, c, inside);
	c = mix(c, vec3(1.0, 0.99, 0.96), white);
	// Burning: char, ember, nothing.
	if (open > 0.0) {
		vec2 at = floor(UV * vec2(aspect, 1.0) * 240.0) / 240.0;
		float d = distance(at, centre * vec2(aspect, 1.0));
		float edge = noise2(at * 9.0) * 0.16 + noise2(at * 31.0) * 0.06;
		float burnt = open * (aspect + 0.45) - d - edge;
		c = mix(c, c * 0.12, smoothstep(-0.12, -0.015, burnt));
		c = mix(c, vec3(1.0, 0.42, 0.1) * (1.1 + 0.5 * noise2(at * 60.0)), step(-0.02, burnt));
		c = mix(c, vec3(1.0, 0.9, 0.6), step(-0.007, burnt));
		alpha *= step(burnt, 0.0);
	}
	COLOR = vec4(c, alpha);
}
