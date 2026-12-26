extends RefCounted
## The painted sky behind the pictures of a ride. The park is seen from above and never
## shows its sky; a photo does. One sheet hangs on the photo's lens, always behind
## everything, and is drawn for no other camera.

const Paint := preload("res://game/rides/photo_sky.gdshader")
const Clock := preload("res://game/ui/title_clock.gd")
const ColdAir := preload("res://game/world/cold_air.gd")
## Which hour of the title's sky (title_clock.gd) a part of the day looks like.
const HOURS := {"dawn": 5.9, "noon": 11.0, "dusk": 17.7, "night": 21.5}
## How much of the district's own air is mixed in.
const OWN := 0.2
## A photo is lit up for the people in it; the sky keeps its colour all the same.
const HELD := 0.72


## The colours for one district at one hour.
static func colours(zone: String, phase: String) -> Dictionary:
	var air := ColdAir.air(zone, phase)
	var own: Color = air.sky
	var haze: Color = air.fog
	if zone in ColdAir.GLOOMY:
		# Rain or sickness in the air: heavy clouds, only a little lighter than the sky.
		var dark := own.v < 0.25
		return {"top": own.darkened(0.25), "low": haze, "cloud": haze.lightened(0.16 if dark else 0.34), "shade": own.lerp(haze, 0.4), "stars": 0.25 if dark else 0.0, "cover": 0.95}
	var row := Clock.sky(HOURS.get(phase, 11.0))
	var top := (row.top as Color).lerp(own, OWN)
	var low := (row.low as Color).lerp(haze, OWN)
	var cloud: Color = row.cloud
	var under := top.lerp(low, 0.45).lerp(cloud, 0.3)
	if phase == "night": cloud = cloud.lightened(0.25)
	elif phase in ["dawn", "dusk"]:
		# Low sun: a bright edge towards it and a violet belly, or they drown in the sky.
		under = top.lerp(cloud, 0.6)
		cloud = (row.glow as Color).lightened(0.35)
	return {"top": top, "low": low, "cloud": cloud, "shade": under, "stars": row.stars, "cover": 0.86}


static func sheet(zone: String, phase: String, seed_value: int) -> MeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = Paint
	var row := colours(zone, phase)
	for key: String in row:
		var value: Variant = row[key]
		if value is Color:
			var light: Color = value.srgb_to_linear()
			value = Vector3(light.r, light.g, light.b) * HELD
		paint.set_shader_parameter(key, value)
	paint.set_shader_parameter("seed", float(seed_value))
	# Low sun: lit from the side rather than from above.
	if phase in ["dawn", "dusk"]: paint.set_shader_parameter("light", Vector2(0.9 if phase == "dawn" else -0.9, 0.43))
	var made := MeshInstance3D.new()
	made.name = "PhotoSky"
	var cloth := QuadMesh.new()
	made.mesh = cloth
	made.material_override = paint
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Drawn over the whole picture; this only keeps it in front of the lens.
	made.position.z = -120.0
	made.custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
	return made
