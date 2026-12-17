extends SceneTree
## Run with -- <source sheets folder>. The recipe registers whole paintings.
## No cropping or substitution of individual limbs; one scale throughout.
const Poses = preload("res://game/world/thief_costume.gd")
const RECIPE := "res://tools/island_avatar/masquerade.json"
const BLOCK := Vector2i(362, 362)
const SCALE := 0.5


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RECIPE))
	if args.size() != 1 or recipe.is_empty():
		push_error("Provide the folder containing the three original sheets.")
		quit(2)
		return
	var sheets := {}
	for key: String in recipe.sources:
		var source: Dictionary = recipe.sources[key]
		var path := args[0].path_join(source.file)
		if FileAccess.get_sha256(path) != source.sha256:
			push_error("Unexpected drawing for " + key)
			quit(1)
			return
		sheets[key] = Image.load_from_file(path)
	var size := Poses.CELL * Poses.SHEET
	var result := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for index in recipe.poses.size():
		var cel: Array = recipe.poses[index]
		var original: Image = sheets.thiefCast if index < Poses.RUN else sheets.thiefSprint
		var origin := Vector2i(int(cel[0]) % 6, int(cel[0]) / 6) * BLOCK
		var figure := original.get_region(Rect2i(origin, BLOCK))
		var target := Vector2i(Poses.CELL.x / 2 - roundi(cel[1] * SCALE), Poses.SOLE - roundi(cel[2] * SCALE))
		_resize(figure, BLOCK / 2)
		var page := Image.create(Poses.CELL.x, Poses.CELL.y, false, Image.FORMAT_RGBA8)
		page.blit_rect(figure, Rect2i(Vector2i.ZERO, figure.get_size()), target)
		var bounds := page.get_used_rect()
		if not Rect2i(Vector2i.ONE * 2, Poses.CELL - Vector2i.ONE * 4).encloses(bounds):
			push_error("Shoe or accessory at cell edge %d" % index)
			quit(1)
			return
		result.blit_rect(page, Rect2i(Vector2i.ZERO, Poses.CELL), Poses.rect(index).position)
	for i in 4:
		_place_prop(result, sheets.thiefProps, recipe.smoke[i], Poses.PUFF + i, true)
		_place_prop(result, sheets.thiefProps, recipe.icons[i], Poses.ITEM + i, false)
	if not Poses.valid_page(result) or result.save_webp(Poses.PATH, true, 0.974) != OK:
		push_error("Incomplete or unwritable sheet")
		quit(1)
		return
	print("Packed ", result.get_size(), " with 16 poses, 4 smoke drawings and 4 stolen props")
	quit()


func _place_prop(page: Image, source: Image, spec: Array, index: int, smoke: bool) -> void:
	var region := Rect2i(spec[0], 448 if smoke else 0, spec[1] - spec[0], 439 if smoke else 448)
	var drawing := source.get_region(region)
	_trim_halo(drawing)
	drawing = drawing.get_region(drawing.get_used_rect())
	var ratio: float = spec[2] / maxf(drawing.get_width(), drawing.get_height())
	var size := Vector2i((Vector2(drawing.get_size()) * ratio).round())
	_resize(drawing, size)
	var target := Poses.rect(index).position + (Poses.CELL - size) / 2
	if smoke: target.y += 11
	page.blit_rect(drawing, Rect2i(Vector2i.ZERO, size), target)


func _resize(art: Image, size: Vector2i) -> void:
	art.fix_alpha_edges()
	art.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	_trim_halo(art)
	art.fix_alpha_edges()


func _trim_halo(art: Image) -> void:
	art.convert(Image.FORMAT_RGBA8)
	var data := art.get_data()
	for i in range(3, data.size(), 4):
		if data[i] < 38: data[i] = 0
	art.set_data(art.get_width(), art.get_height(), false, Image.FORMAT_RGBA8, data)
