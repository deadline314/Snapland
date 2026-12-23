shader_type canvas_item;
// A die-cut sticker: the picture keeps a white paper edge that follows its shape,
// with a soft shadow under it.
uniform float edge = 5.0;
uniform vec4 paper : source_color = vec4(1.0, 0.995, 0.98, 1.0);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

bool inside(vec2 at) {
	return at.x >= 0.0 && at.y >= 0.0 && at.x <= 1.0 && at.y <= 1.0;
}

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	// The quad may reach past the picture to leave room for the edge.
	if (UV.x < 0.0 || UV.y < 0.0 || UV.x > 1.0 || UV.y > 1.0) own = vec4(0.0);
	// Texture steps per screen pixel, so the edge keeps its width at any size.
	vec2 texel = vec2(length(vec2(dFdx(UV.x), dFdy(UV.x))), length(vec2(dFdx(UV.y), dFdy(UV.y))));
	// Two rings round the point find the paper edge, a third, moved, its shadow.
	float rim = 0.0;
	float shade = 0.0;
	for (int step = 0; step < 12; step++) {
		float angle = 6.2831853 * float(step) / 12.0;
		vec2 away = vec2(cos(angle), sin(angle)) * texel * edge;
		vec2 below = UV - texel * vec2(3.0, 6.0) + away * 1.2;
		if (inside(UV + away)) rim = max(rim, texture(TEXTURE, UV + away).a);
		if (inside(UV + away * 0.5)) rim = max(rim, texture(TEXTURE, UV + away * 0.5).a);
		if (inside(below)) shade = max(shade, texture(TEXTURE, below).a);
	}
	shade *= 0.4;
	vec4 back = mix(vec4(0.03, 0.01, 0.02, shade), paper, step(0.5, rim));
	COLOR = vec4(mix(back.rgb, own.rgb, own.a), max(own.a, back.a)) * tint;
}
