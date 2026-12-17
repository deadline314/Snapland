// Keep the colour, shadow-safe foreground and original quad in the same plane.
mat4 island_billboard(mat4 model, mat4 camera_inverse) {
	vec3 scale = vec3(length(model[0].xyz), length(model[1].xyz), length(model[2].xyz));
	return mat4(
		vec4(normalize(camera_inverse[0].xyz) * scale.x, 0.0),
		vec4(normalize(camera_inverse[1].xyz) * scale.y, 0.0),
		vec4(normalize(camera_inverse[2].xyz) * scale.z, 0.0),
		vec4(model[3].xyz, 1.0)
	);
}
