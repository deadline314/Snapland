extends RefCounted
## One scene-scoped set of full-body cels. The same two feet, outfit, head
## and accessories are drawn together. No per-tick resampling or tint pass.
const Cast = preload("res://game/world/cast_proportions.gd")
const COSTUMED := &"patrol_costumed"
const DIRECTORY := "res://assets/characters"
const STEPS := 8
const COLUMNS := 1 + STEPS
const SIDES := ["right", "left"]
const ACTIONS := ["depart", "walk", "settle"]
const SPEED := {"imp": 0.6, "ticket": 1.0, "announcer": 0.9}
const REACH := {"ticket": 1.2, "announcer": 1.2, "imp": 0.6}

var _pages: Dictionary = {}
var _directory: String


func _init(directory := DIRECTORY) -> void:
	_directory = directory


func prepare(role: String) -> bool:
	if not REACH.has(role):
		return false
	# Cache a failed page too. A missing file must not retry at every footfall.
	if not _pages.has(role):
		_pages[role] = _load_page(role)
		if _pages[role].is_empty():
			push_warning("Missing or damaged %s patrol sheet. Using the original complete poses." % role)
	return not _pages[role].is_empty()


func clip(role: String, action: String, direction: String, original: Dictionary) -> Dictionary:
	if action not in ACTIONS or direction not in SIDES or not original.get("available", false):
		return original
	var source: Array = original.get("frames", [])
	if source.is_empty() or not prepare(role):
		return original
	var poses: Array = _pages[role][direction]
	var frames: Array = []
	# The last raised foot leads into the first heel strike. Returning through
	# a passing pose keeps the foot under the body when the route stops.
	match action:
		"depart": frames = [source.front(), poses[0], poses[STEPS]]
		"walk": frames = poses.slice(1)
		"settle": frames = [poses[2 if role == "ticket" else 3], poses[0], source.back()]
	var result := {
		"available": true, "patrol": true, "frames": frames,
		"loop": action == "walk", "fps": float(STEPS) * SPEED[role] / REACH[role] if action == "walk" else 10.0,
	}
	if action == "settle":
		result["return_direction"] = "front"
	return result


func clear() -> void:
	_pages.clear()


func _load_page(role: String) -> Dictionary:
	var path := _directory.path_join(role + "-patrol.webp")
	if not ResourceLoader.exists(path):
		return {}
	var asset := load(path) as Texture2D
	if asset == null or asset.get_size() != Vector2(Cast.CANVAS * Vector2i(COLUMNS, SIDES.size())):
		return {}
	var sheet := asset.get_image()
	if sheet == null or sheet.is_empty() or (sheet.is_compressed() and sheet.decompress() != OK):
		return {}
	var page := {}
	for row in SIDES.size():
		var poses: Array[Dictionary] = []
		for col in COLUMNS:
			var rect := Rect2i(Vector2i(col, row) * Cast.CANVAS, Cast.CANVAS)
			var pixels := sheet.get_region(rect)
			if not accepts(pixels, role):
				return {}
			var pose := ImageTexture.create_from_image(pixels)
			pose.set_meta(COSTUMED, true)
			poses.append({"texture": pose})
		page[SIDES[row]] = poses
	return page


static func accepts(pixels: Image, role: String) -> bool:
	if pixels == null or not Cast.STANDING.has(role) or pixels.get_size() != Cast.CANVAS:
		return false
	var bounds := pixels.get_used_rect()
	return bounds.position.x > 0 and bounds.end.x < Cast.CANVAS.x and bounds.size.x >= 110 \
		and absi(bounds.end.y - 1 - Cast.SOLE) <= 4 \
		and absi(bounds.size.y - int(Cast.STANDING[role])) <= 16
