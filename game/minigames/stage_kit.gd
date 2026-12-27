extends RefCounted
## Painted parts every minigame scene may borrow (ART-126): water with a real
## surface, and strips - rails, ropes, piles, walkways, kerbs - laid along a line.
## Use these where draw_rect or draw_line would leave a single-colour bar.
## All pictures live on one sheet: tools/art/pack_kit.py.

const SHEET := "res://assets/minigames/kit/kit-sheet"
## Design pixels per painted pixel, the grain of the 640 x 360 backdrops.
const GRAIN := 2.0
## Width of one slice of water; narrow enough that a swell looks round.
const SLICE := 8.0
## Where the sky meets the sea in the painted bay, as a share of its height.
const BAY_HORIZON := 0.4505

static var _boxes: Dictionary = {}
static var _cuts: Dictionary = {}
## A drawn picture must outlive the frame that shows it: the canvas keeps no hold.
static var _paints: Dictionary = {}


static func piece(part: String) -> AtlasTexture:
	if _cuts.has(part): return _cuts[part]
	if _boxes.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SHEET + ".json"))
		if parsed is Dictionary: _boxes = parsed.get("pieces", {})
	if not _boxes.has(part):
		push_error("Stage kit has no piece named " + part)
		return null
	var box: Array = _boxes[part]
	var cut := AtlasTexture.new()
	cut.atlas = load(SHEET + ".webp")
	cut.region = Rect2(box[0], box[1], box[2], box[3])
	_cuts[part] = cut
	return cut


## A painted strip repeated from `from` to `to`, `tall` design pixels thick (0 keeps
## the painted size). Every second copy is mirrored, so no seam shows. `shift` slides
## the paint along the line, for ropes that run and belts that move.
static func strip(canvas: CanvasItem, part: String, from: Vector2, to: Vector2, tall := 0.0, shift := 0.0, tint := Color.WHITE) -> void:
	var picture := piece(part)
	var length := from.distance_to(to)
	if picture == null or length < 0.5: return
	var size := picture.region.size
	var high := size.y * GRAIN if tall <= 0.0 else tall
	var copy := size.x * high / size.y
	canvas.draw_set_transform(from, (to - from).angle())
	var x := -fposmod(shift, copy * 2.0)
	var flipped := false
	while x < length:
		var left := maxf(x, 0.0)
		var right := minf(x + copy, length)
		if right > left:
			var part_from := (left - x) / copy
			var part_wide := (right - left) / copy
			var start := (1.0 - part_from - part_wide) if flipped else part_from
			var source := Rect2(picture.region.position + Vector2(start * size.x, 0), Vector2(part_wide * size.x, size.y))
			canvas.draw_texture_rect_region(picture.atlas, Rect2(left, -high * 0.5, (right - left) * (-1.0 if flipped else 1.0), high), source, tint)
		x += copy
		flipped = not flipped
	canvas.draw_set_transform(Vector2.ZERO)


## Liquid cut open from the side. `surface` gives the height of the water at x; the
## painted foam follows it and the paint below darkens with depth down to `bottom`.
## `drift` is how far the paint has slid along with the current.
static func sea(canvas: CanvasItem, part: String, left: float, right: float, surface: Callable, bottom: float, drift := 0.0, tint := Color.WHITE) -> void:
	var picture := piece(part)
	if picture == null: return
	var box := picture.region
	var x := left
	while x < right:
		var wide := minf(SLICE, right - x)
		var top: float = roundf(float(surface.call(x + wide * 0.5)) / GRAIN) * GRAIN
		if top < bottom:
			# There and back again across the picture: no seam either way.
			var along := fposmod((x - drift) / GRAIN, box.size.x * 2.0)
			var texels := wide / GRAIN
			var back := along >= box.size.x
			if back: along = box.size.x * 2.0 - along - texels
			# A negative size mirrors the copy in place.
			var across := Rect2(x, top, -wide if back else wide, 0)
			var deep := minf((bottom - top) / GRAIN, box.size.y)
			var source := Rect2(box.position + Vector2(clampf(floorf(along), 0.0, box.size.x - texels), 0), Vector2(texels, deep))
			canvas.draw_texture_rect_region(picture.atlas, Rect2(across.position, Vector2(across.size.x, deep * GRAIN)), source, tint)
			# Deeper than the picture is tall: its foot comes back up once, then the
			# last rows carry on down.
			var again := minf((bottom - top) / GRAIN - deep, floorf(box.size.y * 0.6))
			if again > 0.0:
				canvas.draw_texture_rect_region(picture.atlas, Rect2(across.position + Vector2(0, deep * GRAIN), Vector2(across.size.x, -again * GRAIN)),
						Rect2(source.position + Vector2(0, box.size.y - again), Vector2(texels, again)), tint)
				deep += again
			var rest := bottom - top - deep * GRAIN
			if rest > 0.0:
				canvas.draw_texture_rect_region(picture.atlas, Rect2(across.position + Vector2(0, deep * GRAIN), Vector2(across.size.x, rest)),
						Rect2(source.position + Vector2(0, box.size.y - 2.0), Vector2(texels, 2.0)), tint)
		x += wide


## A painted part standing on `feet`, `tall` design pixels high (0 keeps its size).
static func stand(canvas: CanvasItem, part: String, feet: Vector2, tall := 0.0, mirrored := false, tint := Color.WHITE) -> void:
	_place(canvas, part, feet, tall, Vector2(0.5, 1.0), 0.0, mirrored, tint)


## A painted part centred on `at`, turned by `turn`.
static func lay(canvas: CanvasItem, part: String, at: Vector2, tall := 0.0, turn := 0.0, mirrored := false, tint := Color.WHITE) -> void:
	_place(canvas, part, at, tall, Vector2(0.5, 0.5), turn, mirrored, tint)


static func _place(canvas: CanvasItem, part: String, at: Vector2, tall: float, hold: Vector2, turn: float, mirrored: bool, tint: Color) -> void:
	var picture := piece(part)
	if picture == null: return
	var size := picture.region.size
	var extent := size * (GRAIN if tall <= 0.0 else tall / size.y)
	canvas.draw_set_transform(at, turn, Vector2(-1.0 if mirrored else 1.0, 1.0))
	canvas.draw_texture_rect(picture, Rect2(-extent * hold, extent), false, tint)
	canvas.draw_set_transform(Vector2.ZERO)


## An upright part - a pole, a post, a bar - stretched from its foot at `from` to its
## top at `to`, `wide` design pixels across (0 keeps the painted proportions).
static func span(canvas: CanvasItem, part: String, from: Vector2, to: Vector2, wide := 0.0, tint := Color.WHITE) -> void:
	var picture := piece(part)
	var long := from.distance_to(to)
	if picture == null or long < 0.5: return
	var across := wide if wide > 0.0 else long * picture.region.size.x / picture.region.size.y
	canvas.draw_set_transform(from, (to - from).angle() + PI / 2.0)
	canvas.draw_texture_rect(picture, Rect2(across * -0.5, -long, across, long), false, tint)
	canvas.draw_set_transform(Vector2.ZERO)


## A strip bent along `points`: a sagging chain, a cable over two masts.
static func trail(canvas: CanvasItem, part: String, points: PackedVector2Array, tall := 0.0, shift := 0.0, tint := Color.WHITE) -> void:
	var gone := shift
	for index in points.size() - 1:
		strip(canvas, part, points[index], points[index + 1], tall, gone, tint)
		gone += points[index].distance_to(points[index + 1])


## A four-cornered patch of a painted part, for cloth that sags and floors that
## recede. `corners` run clockwise from the top left; `from` and `to` are the share
## of the picture's width that the patch shows.
static func patch(canvas: CanvasItem, part: String, corners: PackedVector2Array, from := 0.0, to := 1.0, tint := Color.WHITE) -> void:
	var picture := piece(part)
	if picture == null: return
	var sheet := picture.atlas.get_size()
	var box := Rect2((picture.region.position + Vector2(0.5, 0.5)) / sheet, (picture.region.size - Vector2.ONE) / sheet)
	var left := box.position.x + box.size.x * from
	var right := box.position.x + box.size.x * to
	canvas.draw_polygon(corners, PackedColorArray([tint, tint, tint, tint]),
			PackedVector2Array([Vector2(left, box.position.y), Vector2(right, box.position.y), Vector2(right, box.end.y), Vector2(left, box.end.y)]), picture.atlas)


## A painted part filling `rect` exactly.
static func fill(canvas: CanvasItem, part: String, rect: Rect2, tint := Color.WHITE) -> void:
	var picture := piece(part)
	if picture != null: canvas.draw_texture_rect(picture, rect, false, tint)


## The light on cut-out pieces, which are painted for dusk.
const HOURS := {"dawn": Color(1.12, 1.02, 1.0), "noon": Color(1.28, 1.26, 1.2), "dusk": Color.WHITE, "night": Color(0.46, 0.55, 0.76)}


static func hour(phase: String) -> Color:
	return HOURS.get(phase, Color.WHITE)


## Whole painted backdrops are a sunny noon (ART-179); the other hours tint them.
const SKIES := {"dawn": Color(1.0, 0.9, 0.86), "noon": Color.WHITE, "dusk": Color(1.0, 0.78, 0.66), "night": Color(0.36, 0.44, 0.74)}


static func sky(phase: String) -> Color:
	return SKIES.get(phase, Color.WHITE)


static func painted(called: String) -> Texture2D:
	if not _paints.has(called): _paints[called] = load("res://assets/minigames/kit/%s.webp" % called)
	return _paints[called]


## A painted backdrop filling `rect`. `from` and `to` are the share of the
## picture's height that is shown.
static func backdrop(canvas: CanvasItem, painting: String, rect: Rect2, phase := "dusk", from := 0.0, to := 1.0) -> void:
	var paint := painted(painting)
	var whole := paint.get_size()
	canvas.draw_texture_rect_region(paint, rect, Rect2(0, whole.y * from, whole.x, whole.y * (to - from)), sky(phase))


## A painted backdrop hung behind a small 3D set, filling an orthogonal `camera`
## `far` metres away. Tint the returned material with `sky()`.
static func behind(camera: Camera3D, painting: String, far: float) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	paint.disable_fog = true
	paint.albedo_texture = painted(painting)
	var quad := QuadMesh.new()
	quad.size = Vector2(camera.size * 16.0 / 9.0, camera.size)
	var sheet := MeshInstance3D.new()
	sheet.name = "PaintedBackdrop"
	sheet.mesh = quad
	sheet.material_override = paint
	sheet.position = Vector3(0.0, 0.0, -far)
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(sheet)
	return paint


## The open bay: painted sky above `horizon`, painted sea below it.
static func bay(canvas: CanvasItem, rect: Rect2, horizon: float, phase := "dusk") -> void:
	backdrop(canvas, "bay", Rect2(rect.position, Vector2(rect.size.x, horizon - rect.position.y)), phase, 0.0, BAY_HORIZON)
	backdrop(canvas, "bay", Rect2(rect.position.x, horizon, rect.size.x, rect.end.y - horizon), phase, BAY_HORIZON, 1.0)
