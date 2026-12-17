extends SceneTree
## Author-time layout of complete transparent drawings. Each source row has
## ONE scale. The recipe gives explicit head/sole registration for each cel.
## Run with -- <directory of original sheets>. No authoring files at runtime.
const Cast = preload("res://game/world/cast_proportions.gd")
const Patrol = preload("res://game/world/patrol_poses.gd")
const RECIPE := "res://tools/island_avatar/patrol.json"
var _sheets := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RECIPE))
	if args.size() != 1 or recipe.is_empty():
		push_error("Provide the folder with the original patrol sheets.")
		quit(2)
		return
	for role: String in recipe.cast:
		var atlas := _pack(role, recipe, args[0])
		if atlas == null:
			push_error("Could not pack both directions for " + role)
			quit(1)
			return
		var path := Patrol.DIRECTORY.path_join(role + "-patrol.webp")
		if atlas.save_webp(path, true, 0.97) != OK:
			push_error("Cannot write " + path)
			quit(1)
			return
		print("Packed ", role, " ", atlas.get_size())
		_sheets.clear()
	quit()


func _pack(role: String, recipe: Dictionary, folder: String) -> Image:
	var size := Cast.CANVAS * Vector2i(Patrol.COLUMNS, Patrol.SIDES.size())
	var result := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for row in Patrol.SIDES.size():
		var cels: Array = recipe.cast[role][Patrol.SIDES[row]]
		if cels.size() != Patrol.COLUMNS: return null
		for col in cels.size():
			var cel: Array = cels[col]
			var name: String = cel[0]
			var spec: Dictionary = recipe.sources[name]
			if not _sheets.has(name):
				var path := folder.path_join(spec.file)
				if FileAccess.get_sha256(path) != spec.sha256:
					push_error("Check the registration for " + name)
					return null
				_sheets[name] = Image.load_from_file(path)
			var pixels := _place(_sheets[name], spec, cel)
			if role == "announcer": _knit_socks(pixels)
			if not Patrol.accepts(pixels, role):
				push_error("%s row %d cel %d invalid edges %s" % [role, row, col, pixels.get_used_rect()])
				return null
			result.blit_rect(pixels, Rect2i(Vector2i.ZERO, Cast.CANVAS), Vector2i(col,row) * Cast.CANVAS)
	return result


func _place(source: Image, spec: Dictionary, cel: Array) -> Image:
	var index := int(cel[1])
	var head_x := int(cel[2])
	var sole := int(cel[3])
	var target_x := int(cel[4])
	var grid_step := Vector2(source.get_size()) / Vector2(6, 2)
	var corner := grid_step * Vector2(index % 6, index / 6)
	var origin := Vector2i(corner.round())
	var rect := Rect2i(origin, Vector2i((corner + grid_step).round()) - origin)
	var body := source.get_region(rect)
	var scale: float = spec.scale[index / 6]
	body.fix_alpha_edges()
	body.resize(roundi(rect.size.x * scale), roundi(rect.size.y * scale), Image.INTERPOLATE_LANCZOS)
	var destination := Vector2i(target_x - roundi(head_x * scale), Cast.SOLE - roundi(sole * scale))
	var canvas := Image.create(Cast.CANVAS.x, Cast.CANVAS.y, false, Image.FORMAT_RGBA8)
	canvas.blit_rect(body, Rect2i(Vector2i.ZERO, body.get_size()), destination)
	# Suppress only soft compression halos below the material's alpha cutout.
	var data := canvas.get_data()
	for i in range(3, data.size(), 4):
		if data[i] < 38: data[i] = 0
	canvas.set_data(Cast.CANVAS.x, Cast.CANVAS.y, false, Image.FORMAT_RGBA8, data)
	canvas.fix_alpha_edges()
	return canvas


## Match the costume worn by the front cels. Only the salmon calf fabric
## between the hem and the boot receives the teal dye (no moving cutouts).
func _knit_socks(cel: Image) -> void:
	for y in range(369, 419):
		for x in range(66, 255):
			var color := cel.get_pixel(x, y)
			if color.a < 0.5 or color.r < 0.39 or color.g < 0.26 * color.r: continue
			if color.b < color.r * 0.30 or color.b > color.r * 0.81 or color.g > 0.9 * color.r: continue
			var shade := clampf((color.g + color.r) * 0.62, 0.45, 1.2)
			cel.set_pixel(x, y, Color(0.025 * shade, 0.30 * shade, 0.385 * shade, color.a))
