extends Node
## Photographs the island's own districts as backdrops for the fights: at night,
## or with phase=noon as `<region>_day`.
## Arguments after `--`:  region=harbor  pitch=20  back=24  up=3  x=0  z=0  fov=30
## Without region= it walks through every row of SHOTS.

const MAIN_SCENE := preload("res://game/main.tscn")
const DistrictSites = preload("res://game/world/district_sites.gd")
const SIZE := Vector2i(1536, 540)
## Where to stand and look, in the district's own metres.
const SHOTS := {
	"road": {"at": Vector3(7, 0, -116), "pitch": 12.0, "back": 15.0, "up": 2.6},
	"harbor": {"signs": true, "z": -2.0, "pitch": 14.0, "up": 3.2},
	"candy": {"signs": true, "z": -3.0, "pitch": 14.0, "back": 22.0, "up": 3.4},
	"nightmarket": {"signs": true, "z": -3.0, "pitch": 13.0, "up": 3.6},
	"circus": {"z": -7.0, "pitch": 12.0, "back": 17.0, "up": 3.6},
	"toy": {"signs": true, "z": -4.0, "pitch": 14.0, "back": 23.0, "up": 3.4},
	"garden": {"z": -3.0, "pitch": 14.0, "back": 22.0, "up": 3.0},
	"hotel": {"z": -7.0, "pitch": 12.0, "back": 18.0, "up": 2.6},
	"sky": {"x": 6.0, "z": -9.0, "pitch": 10.0, "back": 20.0, "up": 4.0},
	"cinema": {"x": 3.0, "z": -8.0, "pitch": 12.0, "back": 20.0, "up": 4.0},
	"theatre": {"x": -6.0, "z": -3.0, "pitch": 12.0, "back": 17.0, "up": 2.4},
}
var options: Dictionary = {}


func _ready() -> void:
	for word: String in OS.get_cmdline_user_args():
		var pair := word.split("=")
		if pair.size() == 2: options[pair[0]] = pair[1]
	_run.call_deferred()


func _of(shot: Dictionary, key: String, normal: float) -> float:
	return float(options.get(key, shot.get(key, normal)))


## Nobody in the picture, none of the floating names meant for walkers, and
## lettering only where the signs are part of the place.
func _clear_the_set(world: Node3D, signs: bool) -> void:
	for sign: Label3D in world.find_children("*", "Label3D", true, false):
		if not signs or sign.billboard != BaseMaterial3D.BILLBOARD_DISABLED or sign.no_depth_test: sign.hide()
	for record: Dictionary in world.npc_activity._records:
		for value: Variant in record.values():
			if value is Node3D and value is not Camera3D and value != world: value.hide()


func _run() -> void:
	var folder := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	var progress: Node = get_tree().root.get_node("Progress")
	progress.reset_progress()
	progress.intro_seen = true
	progress.prologue_seen = true
	progress.settings.graphics_quality = "high"
	progress.save_progress()
	var main: Node = MAIN_SCENE.instantiate()
	add_child(main)
	for index in range(40): await get_tree().process_frame
	var world: Node3D = main.world
	world.set_time_of_day(str(options.get("phase", "night")))
	main.hud.hide()
	world.player.hide()
	var view := SubViewport.new()
	view.size = SIZE
	view.world_3d = world.get_world_3d()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var lens := Camera3D.new()
	lens.far = 140.0
	view.add_child(lens)
	lens.make_current()
	for region: String in SHOTS:
		if options.has("region") and options.region != region: continue
		var shot: Dictionary = SHOTS[region]
		var aim := Vector3(_of(shot, "x", 0.0), 0, _of(shot, "z", 0.0))
		if not shot.has("at"): aim = DistrictSites.to_world(region, aim)
		if shot.has("at"): aim = shot.at
		else: world.district_host.ensure(region)
		world.player.global_position = Vector3(aim.x, 0.3, aim.z)
		for index in range(50): await get_tree().process_frame
		var pitch := deg_to_rad(_of(shot, "pitch", 20.0))
		lens.fov = _of(shot, "fov", 26.0)
		# The fight's camera sees the lower part of a backdrop, so the place sits low.
		lens.rotation = Vector3(-pitch + deg_to_rad(_of(shot, "tilt", 7.5)), 0, 0)
		lens.position = aim + Vector3(0, sin(pitch), cos(pitch)) * _of(shot, "back", 26.0) + Vector3(0, _of(shot, "up", 2.5), 0)
		_clear_the_set(world, shot.has("signs"))
		for index in range(12): await get_tree().process_frame
		_clear_the_set(world, shot.has("signs"))
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s.png" % [folder, region + ("_day" if options.get("phase", "night") == "noon" else "")])
	main.audio.shutdown()
	await get_tree().process_frame
	get_tree().quit()
