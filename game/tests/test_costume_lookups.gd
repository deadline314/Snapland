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


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
