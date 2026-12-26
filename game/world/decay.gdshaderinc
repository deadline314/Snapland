// Where the park stopped being maintained. Every opaque surface asks this file
// how worn it is, so paving, walls and timber break down on the same line.
// Grime channels: r cracks and scratches, g stains and damp, b rust, a roughness.
global uniform sampler2D snapland_grime : repeat_enable, filter_linear_mipmap;
// xy: centre of the maintained ground, z: where wear begins, w: where it is full.
global uniform vec4 snapland_upkeep;

const vec3 RUST = vec3(0.235, 0.085, 0.035);
const vec3 DAMP = vec3(0.045, 0.055, 0.055);

// How much of the wear shows. The park is worn and still a sunny day out; a
// gloomy district asks for more through its own `wear` (see ColdKit).
const float WEAR_SHOWN = 0.3;

float decay_at(vec2 ground) {
	return smoothstep(snapland_upkeep.z, snapland_upkeep.w, distance(ground, snapland_upkeep.xy));
}

// 1 where water stands. The shore is a hard edge: a roughness halfway between
// wet and dry catches the sun as a white outline round every puddle.
float standing_water(float hollow, float worn) {
	return step(0.65, hollow * worn);
}

// A puddle has a damp bank outside its edge and darkens toward the middle, so it
// reads as water lying in a hollow and not as a stain cut out of the ground.
vec3 puddled(vec3 bed, float hollow, float worn) {
	float level = hollow * worn;
	bed *= 1.0 - 0.34 * smoothstep(0.52, 0.65, level);
	vec3 water = mix(bed * 0.72, vec3(0.030, 0.042, 0.047), smoothstep(0.65, 0.92, level) * 0.8);
	return mix(bed, water, standing_water(hollow, worn));
}

vec2 decay_plane(vec3 position, vec3 normal) {
	vec3 facing = abs(normal);
	if (facing.y >= facing.x && facing.y >= facing.z) { return position.xz; }
	return facing.x >= facing.z ? position.zy : position.xy;
}

// Lays wear over a painted colour. Tops collect damp, walls run with rust.
// `rusting` is how much of the surface is iron: 1 for plate, near 0 for stone,
// which only shows a run where something bolted to it bled.
void apply_decay_on(inout vec3 albedo, inout float roughness, inout float specular, vec3 position, vec3 normal, float strength, float rusting) {
	float worn = decay_at(position.xz) * strength * WEAR_SHOWN;
	if (worn <= 0.01) { return; }
	vec2 plane = decay_plane(position, normal);
	vec4 near = texture(snapland_grime, plane * 0.21);
	vec4 broad = texture(snapland_grime, plane * 0.057 + vec2(0.37, 0.11));
	float top = step(0.7, normal.y);
	float grey = dot(albedo, vec3(0.3, 0.59, 0.11));
	// Seven years of sun and salt: the paint loses its colour first.
	albedo = mix(albedo, vec3(grey) * vec3(0.94, 1.0, 1.02), worn * 0.36);
	float damp = smoothstep(0.42, 0.78, broad.g * 0.65 + near.g * 0.45);
	albedo = mix(albedo, albedo * 0.42 + DAMP * 0.35, damp * worn * 0.85);
	float rust = smoothstep(0.64, 0.92, near.b * 0.7 + broad.b * 0.5) * mix(1.0, 0.35, top) * rusting;
	albedo = mix(albedo, RUST * (0.7 + near.g * 0.9), rust * worn * 0.8);
	albedo *= 1.0 - near.r * worn * 0.62;
	// Standing water on level ground.
	float level_ground = step(0.985, normal.y);
	float pool = level_ground * standing_water(broad.a, worn);
	roughness = mix(roughness, 0.12, pool);
	specular = mix(specular, 0.42, pool);
	albedo = mix(albedo, puddled(albedo, broad.a, worn), level_ground);
}

void apply_decay(inout vec3 albedo, inout float roughness, inout float specular, vec3 position, vec3 normal, float strength) {
	apply_decay_on(albedo, roughness, specular, position, normal, strength, 1.0);
}
