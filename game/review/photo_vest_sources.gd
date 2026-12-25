extends SceneTree
## Writes the bare pictures that tools/art/author_photo_vest.py puts the long vest
## on, at the size they were drawn, and the finished poses, into SNAPLAND_VEST_DIR.
const Poses := preload("res://game/photo/pose_book.gd")
const Avatar := preload("res://game/world/avatar_renderer.gd")
const FigureScale := preload("res://game/world/figure_scale.gd")
const PORTRAITS := ["wave", "photograph", "interact"]


func _init() -> void:
	var out := OS.get_environment("SNAPLAND_VEST_DIR")
	if out.is_empty():
		push_error("Set SNAPLAND_VEST_DIR")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	for pose: String in Poses.POSES:
		Poses.texture(pose, {}, {"outfit": "outfit-rainvest"}).get_image().save_png(out.path_join(pose + "-vest.png"))
	var doll := Avatar.new()
	for action: String in PORTRAITS: doll.texture({}, {"outfit": "outfit-rainvest"}, "front_left", 0, action).get_image().save_png(out.path_join("portrait-%s-vest.png" % action))
	# A layer lies on the picture before it is brought to the size of the others.
	FigureScale.use_table({})
	Poses._renderer = null
	doll = Avatar.new()
	for pose: String in Poses.POSES: Poses.texture(pose, {}, {}).get_image().save_png(out.path_join(pose + ".png"))
	for action: String in PORTRAITS: doll.texture({}, {}, "front_left", 0, action).get_image().save_png(out.path_join("portrait-%s.png" % action))
	quit()
