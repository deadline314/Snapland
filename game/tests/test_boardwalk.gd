extends SceneTree
## Check visible pixels after actual skin, accessories, camera and cloth passes.
const Avatar = preload("res://game/world/avatar_renderer.gd")
const Step = preload("res://game/world/boardwalk_steps.gd")
const World = preload("res://game/world/park_world.gd")
const Guard = preload("res://game/core/test_save_guard.gd")
var failures := 0


func _initialize() -> void:
	if not Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir()).is_empty():
		quit(2)
		return
	var actor := Avatar.new()
	actor.island_steps = Step.new()
	if actor.island_steps.sheet == null:
		push_error("boardwalk outfit unavailable")
		quit(1)
		return
	_check(Step.exposure(NAN, 0.0) == 0 and Step.exposure(-0.01, 1.0) == 15 and Step.exposure(1.0, 1.0) == 0, "phase limits")
	var different := 0
	var strides := World.load_walk_strides(World.WALK_STRIDE_CALIBRATION_PATH)
	for view: String in Step.VIEWS:
		var idle_rect := _visible_bounds(actor.texture({}, {}, view, 0, "idle").get_image())
		var seen := {}
		var plant_x: Array[float] = []
		var drawings := {}
		for exposure in 16:
			var frame := exposure / 2
			var source := Step.source_frame(view, exposure)
			drawings[source] = true
			var hold := source == Step.HOLD
			var raw := 0 if hold else source
			var action := "idle" if hold else "walk"
			var base := actor.texture({}, {}, view, raw, action)
			var result := actor.texture({}, {}, view, frame, "walk", exposure)
			var pose := result.get_image()
			var key := "%s/%d" % [view, exposure]
			_check(result != base and result == actor.texture({}, {}, view, frame, "walk", exposure), "separate cached source " + key)
			var top := Rect2i(0, 0, 280, 262)
			_check(pose.get_region(top).get_data() == base.get_image().get_region(top).get_data(), "rigid face, hands and camera " + key)
			_check_seams(pose, base.get_image(), view, source, key)
			if view == "front":
				if exposure in [4, 12]:
					_check(hold, "both hands on the camera during transfer " + key)
				else:
					var right_thrust := source in [2, 3, 6, 7]
					_check(not hold and right_thrust == (exposure < 4 or exposure > 12), "opposite arm leads " + key)
			elif view == "back" and exposure in [0, 1, 8, 9]:
				_check(source in ([5, 6] if exposure < 8 else [0, 4]), "opposite fist passes pack " + key)
			var lower := pose.get_region(Rect2i(0, 262, 280, 98))
			var rect := lower.get_used_rect()
			_check(rect.end.y <= 86 and rect.end.y > 60 and rect.position.x > 0 and rect.end.x < 280, "boot clearance " + key)
			_check(_attached(lower), "joined clothing and shoes " + key)
			seen[hash(lower.get_data())] = true
			var offset := Step.balance(view, exposure)
			var bounds := _visible_bounds(pose)
			_check(absi(bounds.size.y - idle_rect.size.y) <= 16, "visible height changes with weight only " + key)
			_check(absf(bounds.end.y - offset.y - idle_rect.end.y) <= 10.0, "standing and walking share the ground " + key)
			_check(actor.island_steps.fits(view, source, actor.original_garment_pose(action, view, raw)), "verified complete drawing " + key)
			var planting: bool = (view == "right" and exposure in [1,2,3,4,5,6]) or (view == "left" and exposure in [9,10,11,12,13,14])
			if planting:
				var sign_x := 1 if view == "right" else -1
				var motion := sign_x * float(strides[view]) * (360 / 2.4) / 16.0
				plant_x.append(_sole_x(lower, rect) + offset.x + motion * exposure)
			if view in ["front", "back"] and exposure in [1, 9]:
				var left := _sole_x(lower, rect) < 140
				# Facing away swaps left/right and puts the trailing foot nearest us.
				_check(left == (exposure == 1), "alternating legs " + key)
				# Measure the far shoe independently of the opaque body or the nearer sole.
				var far_x := 140 if left else 62
				var boot := _visible_bounds(pose.get_region(Rect2i(far_x, 300, 78, 26)))
				_check(boot.size.x >= 36, "far boot keeps its width " + key)
		_check(drawings.size() == Step.source_count(view), "all registered drawings used " + view)
		different += seen.size()
		_check(seen.size() == 16, "two distinct steps in " + view)
		if not plant_x.is_empty():
			var slip := float(plant_x.max()) - float(plant_x.min())
			print("Review ",view," side contact error ", snappedf(slip,0.01)," px")
			_check(slip < 1.0, "projected sole slips less than one source pixel during support " + view)
		_check(actor.cached_texture_count() <= Avatar.CACHE_LIMIT, "bounded cache across directions")
	_check_clothing(actor)
	var first := Step.source_frame("front", 0)
	var reference := actor.texture({}, {}, "front", first, "walk")
	var dressed := actor.texture({}, {}, "front", 0, "walk", 0)
	_check(reference != dressed, "primed with a valid costume")
	var mismatch := Step.new()
	mismatch._sources.front[first] = mismatch._sources.back[0]
	actor.island_steps = mismatch
	_check(actor.texture({}, {}, "front", 0, "walk", 0) == reference, "replaced art cannot reuse previous feet")
	actor.island_steps = Step.new("res://missing-boot-art.png")
	_check(actor.texture({}, {}, "right", 0, "walk", 0) == actor.texture({}, {}, "right", 0, "walk"), "missing art gives a full source pose")
	if failures == 0 and different == 128:
		print("PASS: 128 grounded boardwalk poses, alternate contacts, independent skin and coat, fallback")
	quit(0 if failures == 0 else 1)


func _check_seams(pose: Image, base: Image, view: String, frame: int, key: String) -> void:
	# Original hands are beside the waistband on these low swings.
	var tip := Rect2i()
	if view == "front" and frame in [2, 3, 6, 7]: tip = Rect2i(72, 262, 22, 13)
	if view == "front_right" and frame in [4, 7]: tip = Rect2i(77, 262, 18, 10)
	if view == "front_left" and frame in [3, 7]: tip = Rect2i(187, 262, 18, 10)
	if tip.has_area():
		_check(pose.get_region(tip).get_data() == base.get_region(tip).get_data(), "complete hand " + key)
	# The upper six-pixel strip and waistband must be solid, even when the
	# crown of a raised boot or a foreshortened knee passes under a cuff.
	# Original shaded cloth includes coverage 252–254 at the upper edge.
	var waist := pose.get_region(Rect2i(126, 262, 28, 10)).get_data()
	for at in range(3, waist.size(), 4):
		if waist[at] < 250:
			_check(false, "trouser seam " + key)
			break


func _check_clothing(actor: RefCounted) -> void:
	var outfit := {"hat":"hat-sailor", "outfit":"outfit-rainvest"}
	for view in Step.VIEWS:
		var look := {"skin":"deep","hair":"curly","species":"human"}
		var base: Image = actor.texture(look, {"hat":"hat-sailor","outfit":"outfit-tide"}, view, 2, "walk", 4).get_image().duplicate()
		var worn: Image = actor.texture(look, outfit, view, 2, "walk", 4).get_image()
		var source := Step.source_frame(view, 4)
		var layer: Image = actor.garment_overlays.layer_for("idle", view, 0) if source == Step.HOLD else actor.garment_overlays.layer_for("walk", view, source)
		_check(layer != null, "verified coat " + view)
		if layer == null: continue
		base.blend_rect(layer, Rect2i(0, 0, 280, 360), Vector2i.ZERO)
		var count := 0
		for y in range(262, 314, 2):
			for x in range(46, 234, 2):
				if layer.get_pixel(x, y).a < 0.5: continue
				_check(worn.get_pixel(x, y) == base.get_pixel(x, y), "coat above gaiters " + view)
				count += 1
		_check(count > 12, "visible coat hem " + view)
	var bare := Image.create(280, 360, false, Image.FORMAT_RGBA8)
	var deep := bare.duplicate()
	actor.island_steps.draw_pose(bare, "front", 1, Avatar.SKIN_COLORS.warm)
	actor.island_steps.draw_pose(deep, "front", 1, Avatar.SKIN_COLORS.deep)
	_check(bare.get_data() != deep.get_data(), "skin ownership preserved")
	var bottom := Rect2i(0, 314, 280, 40)
	_check(bare.get_region(bottom).get_data() == deep.get_region(bottom).get_data(), "boot highlights never use skin colors")


func _visible_bounds(pose: Image) -> Rect2i:
	# A handful of near-transparent fringe pixels in the original standing
	# artwork reach the edge of its canvas. Use the same coverage as the
	# sole measurement, not the edge of the PNG padding.
	var pixels := pose.get_data()
	for a in range(3, pixels.size(), 4):
		if pixels[a] < 128: pixels[a] = 0
	var coverage := Image.create_from_data(pose.get_width(), pose.get_height(), false, Image.FORMAT_RGBA8, pixels)
	return coverage.get_used_rect()


func _sole_x(lower: Image, rect: Rect2i) -> float:
	var total := 0
	var count := 0
	for y in range(rect.end.y - 3, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if lower.get_pixel(x, y).a >= 0.5:
				total += x
				count += 1
	return float(total) / maxi(1, count)


func _attached(lower: Image) -> bool:
	# Flood from the entire waistband, independently of per-view joint data.
	var pixels := lower.get_data()
	var width := lower.get_width()
	var open := PackedInt32Array()
	var remain := 0
	for i in range(3, pixels.size(), 4):
		if pixels[i] < 128: continue
		if i < width * 4:
			open.append(i)
			pixels[i] = 0
		else:
			remain += 1
	var step := width * 4
	var n := 0
	while n < open.size():
		var i := open[n]
		n += 1
		for p in [i - step, i - 4, i + 4, i + step]:
			if p < 0 or p >= pixels.size() or pixels[p] < 128: continue
			pixels[p] = 0
			open.append(p)
			remain -= 1
	return remain == 0


func _check(ok: bool, context: String) -> void:
	if ok: return
	failures += 1
	if failures <= 12: push_error("Boardwalk " + context)
