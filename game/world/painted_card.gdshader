shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// One painted cut-out standing in the set: a wreck across the bay, a poster on
// a wall, people under an awning. It takes the region's light like everything
// else; bright paint can burn by itself (lit windows, tubes, screens).

uniform sampler2D art : source_color, filter_nearest_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
// Share of the paint that shows without any light, so dark hours keep its shape.
uniform float fill = 0.12;
// Paint brighter than `lit_from` burns with this energy.
uniform float lit_energy = 0.0;
uniform float lit_from = 0.55;
uniform float level = 1.0;
// Metres a moored or hanging card sways at its top edge.
uniform float sway = 0.0;
uniform float motion = 1.0;

void vertex() {
	if (sway > 0.0) {
		vec3 anchor = MODEL_MATRIX[3].xyz;
		VERTEX.x += sin(TIME * motion * 0.9 + anchor.x) * sway * (1.0 - UV.y);
	}
}

void fragment() {
	vec4 paint = texture(art, UV);
	ALPHA = paint.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 tone = paint.rgb * tint.rgb;
	float bright = max(paint.r, max(paint.g, paint.b));
	float burn = smoothstep(lit_from, lit_from + 0.3, bright) * lit_energy * level;
	ALBEDO = tone;
	EMISSION = tone * (fill + burn);
	ROUGHNESS = 1.0;
}
