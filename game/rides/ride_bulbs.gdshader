shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Every bulb of a ride as one batch of camera-facing discs with a soft halo.
// INSTANCE_CUSTOM: x place in the chase, y 1 when this bulb died years ago,
// z size in metres. `power` 0..1 brings the dead ones back and starts the chase; at 0 the
// power is cut and none of them burns.
uniform float power = 0.4;
uniform float motion = 1.0;
uniform float night = 1.0;
uniform float chase = 1.6;
// 0 is a park without power: not one of them is on.
uniform float lit = 1.0;

varying vec3 light;

void vertex() {
	vec3 centre = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float size = INSTANCE_CUSTOM.z * 1.55;
	VERTEX = centre + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	VERTEX = (VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// A little toward the camera, so a bulb is never cut in half by its own rail.
	VERTEX.z += 0.12;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	float alive = max(1.0 - INSTANCE_CUSTOM.y, smoothstep(0.55, 0.95, power)) * smoothstep(0.0, 0.12, power);
	float wave = 0.5 + 0.5 * sin((INSTANCE_CUSTOM.x - TIME * chase * motion) * 6.28318);
	float run = mix(0.62, 0.35 + 0.9 * wave * wave, smoothstep(0.5, 1.0, power));
	float faulty = step(0.93, fract(INSTANCE_CUSTOM.x * 7.13)) * (1.0 - smoothstep(0.6, 0.9, power));
	float buzz = 1.0 - faulty * step(0.6, fract(sin(floor(TIME * motion * 9.0) * 12.98 + INSTANCE_CUSTOM.x * 51.0) * 43758.5));
	light = COLOR.rgb * alive * run * buzz * mix(0.55, 1.0, night) * mix(0.7, 1.25, power) * lit;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float core = smoothstep(0.17, 0.08, r);
	float halo = pow(max(1.0 - r, 0.0), 2.6);
	ALBEDO = mix(light, vec3(dot(light, vec3(0.45))) + light * 0.6, core) * (core * 1.6 + halo * 0.62);
	ALPHA = clamp(core + halo, 0.0, 1.0);
}
