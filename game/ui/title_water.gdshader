shader_type canvas_item;
// Lays the picture's own reflection on the water in front of the pier, lamps
// included, broken into short ripples.
uniform float shore = 0.8;
uniform float strength = 0.55;
uniform float motion = 1.0;
uniform vec2 cells = vec2(480.0, 270.0);

void fragment() {
	vec4 colour = texture(TEXTURE, UV);
	float below = UV.y - shore;
	if (below > 0.0) {
		vec2 grid = floor(UV * cells);
		float deep = below / (1.0 - shore);
		float t = TIME * motion;
		float ripple = sin(grid.y * 1.9 - t * 2.1 + sin(grid.x * 0.09 + t * 0.6) * 2.0) + 0.6 * sin(grid.y * 0.8 + t * 1.3 + grid.x * 0.05);
		vec2 at = vec2(UV.x + ripple * (0.0009 + deep * 0.0042), shore - below * 1.55 + ripple * 0.002);
		vec3 seen = texture(TEXTURE, clamp(at, vec2(0.001), vec2(0.999))).rgb;
		float gap = 0.72 + 0.28 * step(-0.35, ripple);
		colour.rgb = mix(colour.rgb, seen * 0.92, strength * gap * (1.0 - deep * 0.45));
	}
	COLOR = vec4(colour.rgb, 1.0);
}
