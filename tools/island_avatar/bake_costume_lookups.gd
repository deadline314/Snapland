extends SceneTree
## Run after a change to the registered cels, material masks or hair sheets:
## godot --headless --path . --script res://tools/island_avatar/bake_costume_lookups.gd
const Avatar := preload("res://game/world/avatar_renderer.gd")
const Lookups := preload("res://game/world/avatar_lookups.gd")
var _entries := {}
var _sizes := {}


func _initialize() -> void:
	var renderer := Avatar.new()
	renderer.lookups.writer = _record
	for direction in Avatar.WALK_DIRECTIONS:
		for style in ["bob", "curly"]:
			renderer._cached_hair_cut(style, direction, Avatar.HAIR_COLORS.ink)
		for frame in renderer.walk_frame_count(direction):
			renderer.texture({}, {}, direction, frame, "walk")
		var rows: Dictionary = renderer.animation_library.manifest.outfit_required_poses.traveller
		for action in ["idle", "settle", "depart", "pivot"]:
			for frame in int(rows.get(action, {}).get(direction, 0)):
				renderer.texture({}, {}, direction, frame, action)
	renderer.lookups.writer = Callable()
	var json := JSON.stringify({"version":Lookups.VERSION, "entries":_entries}, "\t", true)
	print("Compiled ", _entries.size(), " records, encoded bytes ", _sizes, " total ", json.length())
	if not _sizes.has("head") or not _sizes.has("dye") or json.length() + 1 > Lookups.LIMIT:
		push_error("Costume lookup output missing or too large")
		quit(1)
		return
	var path := Lookups.PATH
	var output := FileAccess.open(path, FileAccess.WRITE)
	if output == null:
		quit(1)
		return
	output.store_line(json)
	output.close()
	print("PASS: saved costume lookups")
	quit(0)


func _record(key: String, value: Dictionary) -> void:
	if _entries.has(key): return
	var raw := var_to_bytes(value)
	if raw.is_empty() or raw.size() > Lookups.LIMIT:
		push_error("Oversized costume record: " + key)
		return
	var compressed := raw.compress(Lookups.CODEC)
	var text := Marshalls.raw_to_base64(compressed)
	_entries[key] = [raw.size(), Lookups.checksum(key, raw.size(), text), text]
	var family := key.get_slice("/", 0)
	_sizes[family] = int(_sizes.get(family, 0)) + text.length()
