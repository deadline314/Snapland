shader_type canvas_item;
render_mode unshaded;
// Final look of the arena picture: optional soft bottom edge, grade, vignette,
// hit aberration and the letterbox of a finishing blow.
uniform sampler2D view : source_color, filter_linear, repeat_disable;
uniform vec3 shade : source_color = vec3(0.02, 0.06, 0.08);
uniform vec3 sheen : source_color = vec3(1.0, 0.96, 0.9);
uniform float contrast = 1.12;
uniform float saturation = 0.92;
uniform float vignette = 0.55;
uniform float hurt = 0.0;
uniform float drained = 0.0;
uniform float split = 0.0;
uniform float flash = 0.0;
// The gentle flash: only the edge of the picture lights up.
uniform float flash_edge = 0.0;
uniform float bars = 0.0;
uniform bool soft = true;
uniform float grain = 0.03;
uniform float clock = 0.0;

// Integer hash: the usual fract() one tears along cell edges once the shader
// compiler reorders its arithmetic.
float hash21(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p + 0.0005))) * uvec2(1597334677u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334677u;
	n ^= n >> 15u;
	return float(n & 0xffffffu) / 16777215.0;
}

void fragment() {
	vec2 uv = UV;
	vec3 c;
	float low = smoothstep(0.86, 1.0, uv.y);
	float high = 1.0 - smoothstep(0.0, 0.12, uv.y);
	float out_of_focus = max(low, high * 0.7);
	if (soft && out_of_focus > 0.02) {
		vec2 px = TEXTURE_PIXEL_SIZE * out_of_focus * 4.5;
		vec2 res = vec2(0.00078, 0.00139) * out_of_focus * 3.2;
		c = texture(view, uv).rgb * 0.2;
		c += texture(view, uv + vec2(res.x, res.y * 0.4)).rgb * 0.13;
		c += texture(view, uv + vec2(-res.x, -res.y * 0.4)).rgb * 0.13;
		c += texture(view, uv + vec2(res.x * 0.4, -res.y)).rgb * 0.13;
		c += texture(view, uv + vec2(-res.x * 0.4, res.y)).rgb * 0.13;
		c += texture(view, uv + res * 1.6).rgb * 0.07;
		c += texture(view, uv - res * 1.6).rgb * 0.07;
		c += texture(view, uv + vec2(res.x, -res.y) * 1.6).rgb * 0.07;
		c += texture(view, uv + vec2(-res.x, res.y) * 1.6).rgb * 0.07;
	} else if (split > 0.001) {
		vec2 off = (uv - 0.5) * split * 0.02;
		c = vec3(texture(view, uv + off).r, texture(view, uv).g, texture(view, uv - off).b);
	} else {
		c = texture(view, uv).rgb;
	}
	float grey = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(grey), c, saturation * (1.0 - drained * 0.75));
	c = (c - 0.5) * contrast + 0.5;
	c = mix(c + shade * (1.0 - grey) * 0.55, c * sheen, clamp(grey * 1.4, 0.0, 1.0));
	vec2 v = uv - 0.5;
	float dark = smoothstep(0.32, 0.86, length(v * vec2(1.0, 1.08)));
	c *= 1.0 - dark * vignette;
	c = mix(c, vec3(0.55, 0.03, 0.03), hurt * smoothstep(0.4, 0.85, length(v)));
	c += (hash21(floor(uv * vec2(640.0, 360.0)) + fract(clock) * 7.0) - 0.5) * grain;
	vec2 rim = min(uv, 1.0 - uv) * vec2(1.78, 1.0);
	c = mix(c, vec3(1.0, 0.98, 0.94), max(flash, flash_edge * (1.0 - smoothstep(0.0, 0.13, min(rim.x, rim.y)))));
	c *= step(bars, uv.y) * step(uv.y, 1.0 - bars);
	COLOR = vec4(c, 1.0);
}
