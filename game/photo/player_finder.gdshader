shader_type canvas_item;
// Shows where the player's own figure is drawn, but only on the small map the round
// camera looks at. On the screen, and in photos, this changes nothing.
uniform vec2 figure = vec2(48.0, 60.0);
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	if (SCREEN_PIXEL_SIZE.x > 0.004) {
		vec2 card = 1.0 / TEXTURE_PIXEL_SIZE;
		bool player = all(lessThan(abs(card - figure), vec2(0.5)));
		// A shadow uses the same drawing in near black.
		bool lit = max(tint.r, max(tint.g, tint.b)) > 0.3;
		COLOR = vec4(player && lit ? 1.0 : 0.0, dot(COLOR.rgb, vec3(0.3, 0.6, 0.1)), 0.0, COLOR.a);
	}
}
