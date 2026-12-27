// How a painted figure moves inside its own picture, row by row: the soles stay
// where they stood while the body goes on, the knees give, the chest is thrown
// back and the head turns before the hips. The card itself is never flipped in
// one frame, squeezed or shaken. Everything is in shares of the picture, from
// its top left corner.
// x: the body's middle, y: soles, z: hips, w: crown (rows).
uniform vec4 body_frame = vec4(0.5, 1.0, 0.6, 0.0);
// How far the soles have stayed behind the body, to the right of the screen.
uniform float body_slip = 0.0;
// How far the crown is thrown to the right of the screen.
uniform float body_lean = 0.0;
// How far the hips have sunk.
uniform float body_dip = 0.0;
// 0: still looking the other way, 1: turned round.
uniform float body_turn = 1.0;
// A turning body is never thinner than this: it has a depth of its own.
const float BODY_DEPTH = 0.6;

// Which point of the picture belongs to this place on screen. `flipped` is the
// picture's own mirror; the answer is already mirrored.
vec2 body_at(vec2 at, float flipped) {
	float legs = body_frame.y - body_frame.z;
	if (body_dip != 0.0) {
		if (at.y < body_frame.z + body_dip) at.y -= body_dip;
		else at.y = body_frame.y - (body_frame.y - at.y) * legs / max(legs - body_dip, 0.01);
	}
	float down = clamp((at.y - body_frame.z) / max(legs, 0.01), 0.0, 1.0);
	float up = max(0.0, (body_frame.y - at.y) / max(body_frame.y - body_frame.w, 0.01));
	at.x -= body_slip * down + body_lean * up * sqrt(up);
	if (body_turn < 1.0) {
		float middle = flipped > 0.5 ? 1.0 - body_frame.x : body_frame.x;
		// The head is ahead of the feet; the whole body changes sides when it is
		// thinnest, so no row ever looks another way than the one below it.
		float turned = sin(clamp(body_turn + 0.24 * (min(up, 1.0) - 0.5), 0.0, 1.0) * PI);
		at.x = middle + (at.x - middle) / mix(1.0, BODY_DEPTH, turned * turned) * (body_turn < 0.5 ? -1.0 : 1.0);
	}
	if (flipped > 0.5) at.x = 1.0 - at.x;
	return at;
}
