shader_type canvas_item;
render_mode unshaded;
// The light on glossy paper: one slanted band that slides over the print. White in
// the middle, the colours of a soap film to both sides, so it shows on pale paper
// and on dark pictures alike. Outside the band the print is left as it is.

// Where the band is: 0 before the left edge, 1 past the right one.
uniform float glide = 0.0;
uniform float strength = 1.0;
// Width over height of the print.
uniform float ratio = 0.8;

void fragment() {
	vec2 at = vec2(UV.x * ratio, UV.y);
	// Leans like the faint stripes that are printed on the paper itself.
	float gap = at.x - at.y * 0.27 - mix(-0.8, 1.35, glide);
	float band = smoothstep(0.46, 0.04, abs(gap));
	float core = smoothstep(0.07, 0.0, abs(gap)) + 0.5 * smoothstep(0.022, 0.0, abs(gap - 0.13));
	vec3 film = 0.5 + 0.5 * cos(TAU * (gap * 1.9 + at.y * 0.3 + vec3(0.0, 0.33, 0.67)));
	film = mix(film, vec3(1.0), 0.28);
	// The fine lines pressed into such paper.
	float lines = 0.86 + 0.14 * sin((at.x + at.y * 0.55) * 260.0);
	COLOR = vec4(mix(film, vec3(1.0), clamp(core, 0.0, 1.0)), clamp(band * 0.42 * lines + core * 0.4, 0.0, 0.85) * strength);
}
