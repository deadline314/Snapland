extends SceneTree

const Avatar := preload("res://game/world/avatar_renderer.gd")
const Hats := preload("res://game/world/tide_hats.gd")
var failures: Array[String] = []


func _initialize() -> void:
	var avatar := Avatar.new()
	var profiles := [
		{},
		{"species":"imp", "hair":"bob", "hair_color":"chestnut"},
		{"species":"elf", "hair":"curly", "hair_color":"silver", "skin":"deep"},
	]
	var drawn := {}
	for direction in Hats.DIRECTIONS:
		var raw := avatar._walk_pose_image(direction, 0)
		var metrics := avatar._walk_source_hair_metrics(direction, 0, raw)
		var eyes: Rect2i = metrics.eyes_bounds
		for hat in Hats.TYPES:
			var gear := {"hat":hat}
			var stamp := Image.create(280, 360, false, Image.FORMAT_RGBA8)
			var worn := avatar.tide_hats.apply(stamp, hat, direction, metrics)
			var label: String = direction + " " + hat
			_check(worn.has_area() and worn == worn.intersection(Rect2i(2, 2, 276, 165)), label + " in frame")
			_check(worn.size.x >= 130 and worn.size.y >= 58, label + " full silhouette")
			_check(not eyes.has_area() or worn.end.y < eyes.position.y, label + " above eyes")
			_check(absi(worn.get_center().x - metrics.source_bounds.get_center().x) <= 1, label + " on the head rather than a hand")
			var footprint := hash(stamp.get_data())
			_check(not drawn.has(footprint), label + " distinct direction")
			drawn[footprint] = true
			var guard := avatar.hair_motion_attachment_guard(direction, 0, "walk", gear)
			for look in profiles:
				var plain := avatar.texture(look, {}, direction, 0, "walk").get_image()
				var dressed := avatar.texture(look, gear, direction, 0, "walk").get_image()
				var body := Rect2i(0, 164, 280, 196)
				_check(plain.get_region(body).get_data() == dressed.get_region(body).get_data(), label + " hands, camera, clothes and boots preserved")
				if eyes.has_area():
					_check(plain.get_region(eyes).get_data() == dressed.get_region(eyes).get_data(), label + " unchanged eyes")
				var overlaps := 0
				var loose := 0
				for y in range(worn.position.y, worn.end.y, 3):
					for x in range(worn.position.x, worn.end.x, 3):
						if stamp.get_pixel(x, y).a == 0.0: continue
						if plain.get_pixel(x, y).a > 0.9: overlaps += 1
						if guard.get_pixel(x, y).a == 0.0: loose += 1
				_check(overlaps >= 85 and loose == 0, label + " attached to scalp and protected from hair movement")
				if look.get("species") == "imp":
					var human: Dictionary = look.duplicate()
					human.species = "human"
					var ordinary := avatar.texture(human, gear, direction, 0, "walk").get_image()
					_check(ordinary.get_region(worn).get_data() != dressed.get_region(worn).get_data(), label + " horns still visible")
	_check(drawn.size() == 24 and avatar.tide_hats._cuts.size() <= Hats.LIMIT, "bounded atlas")
	var invalid := avatar.hair_motion_attachment_guard("unknown", 77, "walk", {"hat":"hat-sailor"})
	_check(not invalid.get_used_rect().has_area(), "missing pose produces an empty guard")
	var fallback := Avatar.new()
	fallback.tide_hats = Hats.new("res://assets/characters/absent.webp")
	for direction in ["front", "front_right"]:
		var first := fallback.texture({}, {}, direction).get_image()
		var old := fallback.texture({}, {"hat":"hat-straw"}, direction).get_image()
		_check(first.get_data() != old.get_data(), direction + " missing atlas uses original cap")
	if failures.is_empty(): print("PASS: 24 directional hats, 72 fitted looks, eye, camera, horn and hair guards, missing atlas fallback")
	quit(int(not failures.is_empty()))


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures.append(detail)
		push_error(detail)
