extends SceneTree
## Compare acceleration and the independent reference path on the same build.
const Avatar = preload("res://game/world/avatar_renderer.gd")
const Dyes = preload("res://game/world/avatar_dyes.gd")
const Lookups = preload("res://game/world/avatar_lookups.gd")
var failures := 0


func _initialize() -> void:
	var fast := Avatar.new()
	var slow := Avatar.new()
	slow.lookups.enabled = false
	fast.island_steps = Avatar.BoardwalkSteps.new()
	slow.island_steps = Avatar.BoardwalkSteps.new()
	var looks := [
		{},
		{"skin":"bronze", "hair":"bob", "hair_color":"chestnut"},
		{"species":"elf", "skin":"deep", "hair":"curly", "hair_color":"silver"},
		{"species":"imp", "hair_color":"chestnut"},
	]
	var dress := {"hat":"hat-sailor", "outfit":"outfit-coral"}
	var elapsed := 0
	for index in Avatar.WALK_DIRECTIONS.size():
		var direction: String = Avatar.WALK_DIRECTIONS[index]
		for scale in looks.size():
			var appearance: Dictionary = looks[scale]
			var frame := (index + scale * 3) % 8
			var exposure := frame * 2 + index % 2
			var start := Time.get_ticks_usec()
			var a := fast.texture(appearance, dress, direction, frame, "walk", exposure)
			elapsed += Time.get_ticks_usec() - start
			var b := slow.texture(appearance, dress, direction, frame, "walk", exposure)
			_check(a.get_image().get_data() == b.get_image().get_data(), "pixel disagreement on " + direction + " look " + str(scale))
			_check(fast.texture(appearance, dress, direction, frame, "walk", exposure) == a, "a repeat reuses its texture")
	_check(fast.lookups.hits >= 56 and slow.lookups.hits == 0, "the two paths use distinct sources")
	_check(fast._parts.size() <= 16 and fast._crowns.size() <= 16 and fast._dyes._ramps.size() <= Dyes.LIMIT, "bounded accessory and shade caches")
	_check_material_boundaries(fast)
	var source := fast._walk_pose_image("left", 4)
	source.set_pixel(10, 10, Color.MAGENTA)
	var before := fast.lookups.hits
	fast._apply_palette(source, {}, "outfit-coral", "left", false)
	_check(fast.lookups.hits == before and source.get_pixel(10, 10) == Color.MAGENTA, "changed source rejected")
	var original := source.get_data()
	for malformed in [PackedInt32Array([-1, 5]), PackedInt32Array([5, 6, 4, 7]), PackedInt32Array([1]), PackedInt32Array([0, 200000])]:
		var plan := {"coat":malformed, "skin":PackedInt32Array([0, 20])}
		_check(not fast._dyes.apply(source, plan, Color.WHITE, Color.BLACK) and original == source.get_data(), "bad spans cannot partly tint the wearer")
	if failures == 0:
		print("PASS: costume lookups match raw source, 32 poses and safe fallback (", fast.lookups.hits, " hits, ", elapsed, " us)")
	quit(int(failures != 0))


## Independent witnesses from the standing and walking drawings. These
## assertions compare rendered pixels, never the spans produced by the bake.
func _check_material_boundaries(actor: RefCounted) -> void:
	var gold := {"outfit":"outfit-gold"}
	for direction: String in Avatar.WALK_DIRECTIONS:
		for i in range(-1, 8):
			var action := "idle" if i < 0 else "walk"
			var frame := maxi(i, 0)
			var base: Image = actor.texture({}, gold, direction, frame, action).get_image()
			var deep: Image = actor.texture({"skin":"deep"}, gold, direction, frame, action).get_image()
			var label := "%s %s %d" % [direction, action, frame]
			_check(_equal_crop(base, deep, Rect2i(40, 315, 200, 35)), "boot highlights retain their leather " + label)
			if direction == "back":
				_check(_equal_crop(base, deep, Rect2i(117, 214, 44, 33)), "backpack hardware keeps its colour " + label)
			if i == -1 and direction == "front":
				_check(_equal_crop(base, deep, Rect2i(119, 254, 42, 21)), "the shorts stay cream")
				_check(_equal_crop(base, deep, Rect2i(168, 117, 5, 7)), "the forelock keeps its light stripe")
				_check(not _equal_crop(base, deep, Rect2i(108, 218, 15, 18)), "fingers change with skin")
				_check(not _equal_crop(base, deep, Rect2i(122, 286, 8, 7)), "ankles change with skin")
			if direction in ["front_right", "front_left", "back_left", "back_right"]:
				var turquoise := 0
				for y in range(193, 271):
					for x in range(110, 171):
						var ink := deep.get_pixel(x, y)
						if ink.a > 0.5 and ink.b > 0.32 and ink.g > 0.25 and ink.r < ink.g * 0.45 and ink.b > ink.g * 0.7:
							turquoise += 1
				_check(turquoise < 12, "no rectangular turquoise cut through the sleeve " + label + " " + str(turquoise))


func _equal_crop(a: Image, b: Image, rect: Rect2i) -> bool:
	return a.get_region(rect).get_data() == b.get_region(rect).get_data()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
