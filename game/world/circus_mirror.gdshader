shader_type spatial;
render_mode cull_disabled;
// One-way mirror glass. Each fragment follows the camera ray off the glass: it
// fades from the floor in front of the mirror up into the dark, and where it
// crosses the walker it shows the walker's own sprite, boxed by the recognition
// marks of the camera behind the pane. UV is the position on the glass (0..1), and the
// vertex colour bends the reflection: r stretches it sideways, g stretches it in
// height, b is how strongly that changes across the glass (all centred on 0.5).
// A vertex alpha of 0 is the pane that answers late: it shows where the walker
// stood a moment ago. With motion at 0 the marks hold still.

uniform sampler2D walker_sprite : source_color, filter_nearest, repeat_disable;
uniform vec3 walker = vec3(0.0, -1000.0, 0.0);
uniform sampler2D late_sprite : source_color, filter_nearest, repeat_disable;
uniform vec3 late_walker = vec3(0.0, -1000.0, 0.0);
// World size of the sprite canvas, then how far down the canvas the feet are (0..1).
uniform vec3 walker_canvas = vec3(2.4, 2.4, 0.9);
uniform vec4 sky_high : source_color = vec4(0.13, 0.17, 0.21, 1.0);
uniform vec4 sky_low : source_color = vec4(0.22, 0.27, 0.31, 1.0);
uniform vec4 floor_light : source_color = vec4(0.44, 0.52, 0.57, 1.0);
uniform vec4 floor_dark : source_color = vec4(0.17, 0.21, 0.24, 1.0);
uniform vec4 mark : source_color = vec4(0.89, 0.95, 1.0, 1.0);
uniform float floor_y = 0.2;
uniform float glow = 0.0;
uniform float motion = 1.0;

varying vec3 world_position;
varying vec3 world_normal;
varying vec4 bend;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	bend = COLOR;
}

// Corner marks of a box around the middle of `p`, 0..1 across the box.
float corners(vec2 p, float thick) {
	vec2 d = abs(p - 0.5) * 2.0;
	float rim = step(max(d.x, d.y), 1.0) * step(1.0 - thick, max(d.x, d.y));
	return rim * step(0.62, min(d.x, d.y));
}

void fragment() {
	// The follow camera is orthogonal, so every fragment shares one view direction.
	vec3 view = -normalize(INV_VIEW_MATRIX[2].xyz);
	vec3 normal = normalize(world_normal);
	if (dot(normal, view) > 0.0) {
		normal = -normal;
	}
	bool late = bend.a < 0.5;
	vec3 shown = late ? late_walker : walker;
	vec3 ray = reflect(view, normal);
	vec3 seen = mix(sky_low.rgb, sky_high.rgb, UV.y);
	if (ray.y < -0.02) {
		float reach = (world_position.y - floor_y) / -ray.y;
		vec3 paving = mix(floor_dark.rgb, floor_light.rgb, smoothstep(0.0, 2.6, reach));
		seen = mix(paving, seen, smoothstep(1.4, 4.4, reach));
	}
	// The lit room behind the pane shows through a little where nobody stands.
	float behind = smoothstep(0.32, 0.0, abs(UV.x - 0.5)) * smoothstep(0.25, 0.5, UV.y) * (1.0 - smoothstep(0.62, 0.8, UV.y));
	seen += vec3(0.05, 0.065, 0.075) * behind;
	// Whoever is on duty in there stands with their back to the lamp, and leans
	// aside when someone comes up to the glass.
	float near = smoothstep(5.0, 2.2, distance(shown.xz, world_position.xz));
	vec2 body = vec2(UV.x - 0.5 - near * 0.2 * sign(bend.r - 0.45), UV.y);
	float person = step(length((body - vec2(0.0, 0.62)) * vec2(1.0, 1.25)), 0.085);
	person = max(person, step(abs(body.x), 0.17 * smoothstep(0.55, 0.42, body.y)) * step(body.y, 0.55));
	vec3 lamp_room = vec3(0.34, 0.42, 0.47) * smoothstep(0.62, 0.05, length(UV - vec2(0.5, 0.7)));
	seen = mix(seen, mix(lamp_room, vec3(0.035, 0.045, 0.055), person), 0.42 * (1.0 - near * 0.5));
	float marks = 0.0;
	vec2 heading = normalize(ray.xz + vec2(0.0001, 0.0));
	float along = dot(shown.xz - world_position.xz, heading) / max(length(ray.xz), 0.001);
	if (along > 0.0 && along < 9.0) {
		// The ray's fall is flattened, so a walker a few steps away still lands inside the glass.
		vec3 hit = world_position + ray * along * vec3(1.0, 0.3, 1.0);
		float lens = 1.0 + (bend.b - 0.5) * 1.6 * cos((UV.x - 0.5) * 6.2832);
		float wide = (0.35 + bend.r * 1.3) * lens;
		float tall = (0.35 + bend.g * 1.3) / lens;
		float across = dot(hit.xz - shown.xz, vec2(-heading.y, heading.x)) / wide;
		float up = (hit.y - shown.y) / tall;
		vec2 sprite_uv = vec2(0.5 - across / walker_canvas.x, walker_canvas.z - up / walker_canvas.y);
		if (sprite_uv.x > 0.0 && sprite_uv.x < 1.0 && sprite_uv.y > 0.0 && sprite_uv.y < 1.0) {
			vec4 figure = late ? texture(late_sprite, sprite_uv) : texture(walker_sprite, sprite_uv);
			seen = mix(seen, figure.rgb * vec3(0.72, 0.82, 0.92), step(0.5, figure.a));
		}
		// The box hunts by a pixel or two, the way a detector does.
		vec2 jitter = vec2(sin(TIME * motion * 5.0), cos(TIME * motion * 3.7)) * 0.006;
		vec2 box = (sprite_uv + jitter - vec2(0.27, 0.02)) / vec2(0.46, 0.46);
		marks = corners(floor(box * 34.0) / 34.0, 0.09);
	}
	// A slow scan line and a darker rim.
	float scan = smoothstep(0.975, 1.0, 1.0 - abs(fract(UV.y - TIME * motion * 0.16) - 0.5));
	vec2 rim = min(UV, 1.0 - UV);
	seen *= 0.62 + 0.38 * smoothstep(0.0, 0.14, min(rim.x, rim.y));
	float slant = UV.x + UV.y * 0.55;
	seen += vec3(0.05, 0.06, 0.07) * step(0.86, fract(slant * 1.3)) * step(fract(slant * 1.3), 0.95);
	ALBEDO = seen;
	EMISSION = seen * (0.18 + glow) + mark.rgb * (marks * 0.85 + scan * 0.10);
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
}
