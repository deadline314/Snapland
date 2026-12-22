shader_type spatial;
render_mode unshaded, shadows_disabled;
// The number on the back of a seat, and the lamp behind it. Instance colour:
// red is how brightly it burns, green and blue are the number (hundreds, then
// the rest), so a hall of seats is one draw.

varying vec4 data;

// Three by five pixels for each digit, top row first.
const int SHAPES[10] = {31599, 11415, 29671, 29647, 23497, 31183, 31215, 29257, 31727, 31695};

void vertex() {
	data = COLOR;
}

void fragment() {
	int number = int(data.g * 255.0 + 0.5) * 100 + int(data.b * 255.0 + 0.5);
	vec2 p = floor(UV * vec2(15.0, 9.0));
	float ink = 0.0;
	if (p.x >= 2.0 && p.x < 13.0 && p.y >= 2.0 && p.y < 7.0) {
		int place = int(floor((p.x - 2.0) / 4.0));
		int column = int(mod(p.x - 2.0, 4.0));
		if (column < 3) {
			int digit = place == 0 ? number / 100 : (place == 1 ? (number / 10) % 10 : number % 10);
			int bit = 14 - (int(p.y - 2.0) * 3 + column);
			ink = float((SHAPES[digit] >> bit) & 1);
		}
	}
	vec3 lamp = vec3(1.0, 0.10, 0.06);
	ALBEDO = mix(vec3(0.055, 0.016, 0.015) + lamp * data.r * 0.42, mix(vec3(0.34, 0.12, 0.10), vec3(1.0, 0.72, 0.62), data.r), ink);
}
