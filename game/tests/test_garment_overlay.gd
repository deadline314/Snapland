extends SceneTree
const Avatar = preload("res://game/world/avatar_renderer.gd")
const Overlays = preload("res://game/world/garment_overlay_library.gd")
const FigureScale = preload("res://game/world/figure_scale.gd")
var failures := 0
func check(value: bool, message: String) -> void:
	if not value: push_error(message); failures+=1
func _initialize() -> void:
	var save := OS.get_environment("SNAPLAND_SAVE_PATH")
	if not save.is_absolute_path(): quit(2);return
	var avatar = Avatar.new()
	check(avatar.garment_overlays.ready(avatar),"Complete garment family rejected: "+str(avatar.garment_overlays.diagnostics))
	if failures>0: quit(1);return
	var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Overlays.MANIFEST_PATH))
	var poses := 0
	# Garment cels are drawn over the pose as authored. A pose that is fitted to
	# the standing figure is fitted after it is dressed, so its expected picture
	# is the dressed original put through the same fit.
	var fits: Dictionary = FigureScale.table()
	var drawn = Avatar.new()
	for row in parsed.frames:
		var fit: Dictionary = {} if row.action in ["idle","walk"] else FigureScale.entry("traveller",avatar.figure_source(row.action,row.direction,avatar.has_authored_action(row.action,row.direction)))
		var original: Image = avatar.texture(Avatar.DEFAULT_APPEARANCE,{"outfit":"outfit-tide"},row.direction,int(row.frame),row.action).get_image()
		var expected := original.duplicate()
		if not fit.is_empty():
			# `drawn` only ever renders with the fit set aside.
			FigureScale.use_table({})
			expected = drawn.texture(Avatar.DEFAULT_APPEARANCE,{"outfit":"outfit-tide"},row.direction,int(row.frame),row.action).get_image().duplicate()
			FigureScale.use_table(fits)
			check(FigureScale.refit(expected,fit,int(row.frame)).get_data()==original.get_data(),"Fitted original differs from the shown pose: %s/%s/%d"%[row.action,row.direction,row.frame])
		var layer := Image.new()
		check(layer.load_png_from_buffer(FileAccess.get_file_as_bytes(row.path))==OK,"Cannot decode garment")
		expected.blend_rect(layer,Rect2i(0,0,280,360),Vector2i.ZERO)
		if not fit.is_empty(): expected = FigureScale.refit(expected,fit,int(row.frame))
		var dressed: Image = avatar.texture(Avatar.DEFAULT_APPEARANCE,{"outfit":Overlays.OUTFIT},row.direction,int(row.frame),row.action).get_image()
		check(dressed.get_data()==expected.get_data(),"Garment integration changed original composition: %s/%s/%d"%[row.action,row.direction,row.frame])
		check(dressed.get_data()!=original.get_data(),"Missing garment at "+str(row))
		poses+=1
	# A missing cel rejects the whole family even when asking for another cel.
	var parent := save.get_base_dir()
	DirAccess.make_dir_recursive_absolute(parent)
	parsed.frames.pop_back()
	var incomplete := parent.path_join("missing-cel.json")
	var f := FileAccess.open(incomplete,FileAccess.WRITE);f.store_string(JSON.stringify(parsed));f.close()
	var fallback = Avatar.new();fallback.garment_overlays=Overlays.new(incomplete)
	check(not fallback.garment_overlays.ready(fallback),"Missing last cel enabled the first cel")
	for direction in Avatar.WALK_DIRECTIONS:
		var base: Image=fallback.texture(Avatar.DEFAULT_APPEARANCE,{"outfit":"outfit-tide"},direction,0,"walk").get_image()
		var missing: Image=fallback.texture(Avatar.DEFAULT_APPEARANCE,{"outfit":Overlays.OUTFIT},direction,0,"walk").get_image()
		check(base.get_data()==missing.get_data(),"Incomplete family partially equipped")
	# Reject identity changes, a changed original, changed PNG and duplicate key
	# before exposing any material. None may borrow a neighboring cel.
	for kind in ["source", "legacy_source", "png", "shared_png_hash", "shared_png_path", "duplicate", "frame"]:
		var bad: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Overlays.MANIFEST_PATH))
		match kind:
			"source":bad.frames[0].source_pixel_sha256="0".repeat(64)
			"legacy_source":
				var requests: Array = bad.frames.filter(func(row: Dictionary) -> bool: return row.action == "celebrate" and row.source_kind == "runtime_fallback")
				requests.back().source_pixel_sha256 = "0".repeat(64)
			"png":bad.frames[0].png_sha256="0".repeat(64)
			"shared_png_hash":bad.frames.back().png_sha256=bad.frames[0].png_sha256
			"shared_png_path":bad.frames.back().path=bad.frames[0].path
			"duplicate":bad.frames[1]=bad.frames[0].duplicate(true)
			"frame":bad.frames[0].frame=true
		var path:=parent.path_join(kind+".json")
		var file:=FileAccess.open(path,FileAccess.WRITE);file.store_string(JSON.stringify(bad));file.close()
		var rejected=Overlays.new(path)
		check(not rejected.ready(avatar),"Unsafe family accepted: "+kind)
	_check_every_pose(avatar, parent)
	if failures==0: print("PASS: garment overlay preserves 216 original compositions; missing last cel falls back across all eight directions")
	quit(1 if failures else 0)


## Whatever the player does, and in every pose of the sticker machine, what they wear is there.
func _check_every_pose(avatar: RefCounted, parent: String) -> void:
	const Poses := preload("res://game/photo/pose_book.gd")
	const Clothes := preload("res://game/core/wardrobe_catalog.gd")
	for action: String in Avatar.ACTIONS + ["idle", "walk"]:
		for direction: String in Avatar.WALK_DIRECTIONS:
			var bare: Image = avatar.texture({}, {}, direction, 0, action).get_image()
			check(avatar.texture({}, {"outfit": Overlays.OUTFIT}, direction, 0, action).get_image().get_data() != bare.get_data(), "The vest is gone in %s/%s" % [action, direction])
	for pose: String in Poses.POSES:
		var plain: Image = Poses.texture(pose, {}, {}).get_image()
		for item: Dictionary in Clothes.ITEMS:
			var worn: Image = Poses.texture(pose, {}, {item.slot: item.id}).get_image()
			if item.id in ["outfit-tide", "hat-none"]: continue
			check(worn.get_data() != plain.get_data(), "%s is not to be seen in the pose %s" % [item.id, pose])
		var vest: Image = Poses.texture(pose, {}, {"outfit": Overlays.OUTFIT}).get_image()
		var yellow := 0
		# What a sticker shows: everything above the belt.
		for y in range(140, 250):
			for x in vest.get_width():
				var tone := vest.get_pixel(x, y)
				if tone.a > 0.5 and tone.r > 0.75 and tone.g > 0.45 and tone.b < 0.4 and tone.r - tone.b > 0.45: yellow += 1
		check(yellow > 220, "The vest is hardly seen on a sticker: %s, %d" % [pose, yellow])
	var bad: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Overlays.MANIFEST_PATH))
	bad.photos.wave.png_sha256 = "0".repeat(64)
	var path := parent.path_join("photo.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(bad))
	file.close()
	check(not Overlays.new(path).ready(avatar), "Unsafe family accepted: photo")
