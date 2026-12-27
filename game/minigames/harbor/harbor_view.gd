extends "res://game/minigames/jobs/job_view.gd"
## Painting kit of the twelve harbor games (SG-154): one shared sheet of cut-out
## pieces, one painted backdrop per game, oily water, spray and searchlights.

const SHEET := "res://assets/minigames/harbor/harbor-sheet"
const SCENE := "res://assets/minigames/harbor/%s.webp"
const FOAM := Color("#b9d3d3")
const DEEP := Color("#04090d")
const Stage = preload("res://game/minigames/stage_kit.gd")

static var _cells: Dictionary = {}


func piece(art: String) -> Texture2D:
	if _pieces.has(art): return _pieces[art]
	if _cells.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SHEET + ".json"))
		if parsed is Dictionary: _cells = parsed.get("pieces", {})
	if _cells.has(art):
		var cut := AtlasTexture.new()
		var box: Array = _cells[art]
		cut.atlas = load(SHEET + ".webp")
		cut.region = Rect2(box[0], box[1], box[2], box[3])
		_pieces[art] = cut
		return cut
	var scene := SCENE % art
	if ResourceLoader.exists(scene):
		_pieces[art] = load(scene)
		return _pieces[art]
	return super.piece(art)


## The shared air already darkens the edges of these night pictures; a second
## frame of shade only left stripes.
func vignette(_strength := 0.5) -> void:
	pass


## The harbor's games are played in fine weather since the park turned sunny
## (ART-180); their views still say where rain would fall.
func rain(_area: Rect2, _strength := 0.22, _slant := -0.16, _speed := 1500.0) -> void:
	pass


## Deep water from `left` to the right edge, its painted foam breathing.
func water(left: float, top: float, tint := Color.WHITE) -> void:
	still_water(left, DESIGN.x, top, 5.0, tint, 34.0)


## The same painted sea between two edges. `lap` is how high it breathes, `flow`
## how fast the paint slides, `phase` keeps two rows from moving as one.
func still_water(left: float, right: float, top: float, lap := 5.0, tint := Color.WHITE, flow := 12.0, phase := 0.0) -> void:
	var beat := 0.0 if reduced_motion else now
	Stage.sea(self, "sea_night", left, right, func(x: float) -> float: return top + sin(beat * 1.9 + x * 0.022 + phase) * lap, DESIGN.y, beat * flow, tint)


## One painted picture laid edge to edge, every second copy mirrored, so a
## picture that does not repeat still makes an endless floor.
func pave(art: String, area: Rect2, shift: Vector2, extent := DESIGN, tint := Color.WHITE) -> void:
	var picture := piece(art)
	if picture == null:
		draw_rect(area, DEEP) # flat: shadow
		return
	var first := ((area.position + shift) / extent).floor()
	var last := ((area.end + shift - Vector2.ONE) / extent).floor()
	var texels := picture.get_size() / extent
	for row in range(int(first.y), int(last.y) + 1):
		for column in range(int(first.x), int(last.x) + 1):
			var tile := Rect2(Vector2(column, row) * extent - shift, extent)
			var part := tile.intersection(area)
			if not part.has_area(): continue
			var source := Rect2((part.position - tile.position) * texels, part.size * texels)
			var way := Vector2.ONE
			if posmod(column, 2) == 1:
				source.position.x = picture.get_width() - source.end.x
				way.x = -1.0
			if posmod(row, 2) == 1:
				source.position.y = picture.get_height() - source.end.y
				way.y = -1.0
			draw_texture_rect_region(picture, Rect2(part.position, part.size * way), source, tint)


## Drops thrown up from `at`; `elapsed` counts from the hit.
func spray(at: Vector2, elapsed: float, reach := 120.0, count := 18, tone := FOAM) -> void:
	if reduced_motion or elapsed < 0.0 or elapsed > 0.9: return
	for index in count:
		var key := fposmod(sin(index * 12.99 + 4.1) * 43758.5, 1.0)
		var aim := -PI * (0.12 + 0.76 * fposmod(index * 0.618, 1.0))
		var throw := Vector2.from_angle(aim) * reach * (1.4 + 2.2 * key) * elapsed + Vector2(0, reach * 5.2 * elapsed * elapsed)
		var side := 3.0 + 6.0 * key
		draw_rect(Rect2((at + throw).floor(), Vector2(side, side)), Color(tone, clampf(1.5 - elapsed * 1.9, 0.0, 1.0))) # flat: particle


## A cut-out standing on `feet`, `tall` design pixels high.
func stand(art: String, feet: Vector2, tall: float, lean := 0.0, mirrored := false, tint := Color.WHITE, grow := Vector2.ONE) -> void:
	_cut_out(art, feet, tall, Vector2(0.5, 1.0), lean, mirrored, tint, grow)


## A cut-out turned about its own middle.
func lay(art: String, at: Vector2, tall: float, turn := 0.0, mirrored := false, tint := Color.WHITE, grow := Vector2.ONE) -> void:
	_cut_out(art, at, tall, Vector2(0.5, 0.5), turn, mirrored, tint, grow)


func _cut_out(art: String, at: Vector2, tall: float, hold: Vector2, turn: float, mirrored: bool, tint: Color, grow: Vector2) -> void:
	var picture := piece(art)
	if picture == null: return
	var extent := picture.get_size() * tall / picture.get_height()
	draw_set_transform(at, turn, Vector2(-grow.x if mirrored else grow.x, grow.y))
	draw_texture_rect(picture, Rect2(-extent * hold, extent), false, tint)
	draw_set_transform(Vector2.ZERO)


## A price or a count floating over something.
func tag(at: Vector2, content: String, tone := WARM, font_size := 24, alpha := 1.0) -> void:
	label(at, content, font_size, tone, 1.0, alpha, true, _digits)


## A repeatable 0..1 for thing number `index`.
func chance(index: float) -> float:
	return fposmod(sin(index * 12.9898 + 4.137) * 43758.5453, 1.0)


## The visitor himself, walking: `gone` is the distance covered in pixels.
func walker(feet: Vector2, tall: float, gone: float, way: int, moving := true, startled := false, tint := Color.WHITE) -> void:
	var frame := posmod(int(gone / (tall * 0.075)), Visitor.Steps.KEYS) if moving and not reduced_motion else -1
	var picture := player_art.travel("left" if way < 0 else "right", frame, false, startled)
	if picture == null: return
	var extent := picture.get_size() * tall / picture.get_height()
	draw_texture_rect(picture, Rect2(feet - Vector2(extent.x * 0.5, extent.y), extent), false, tint)


## A beam of light from a lamp to a spot of half-width `spread`.
func beam(lamp: Vector2, spot: Vector2, spread: float, tone: Color, strength: float) -> void:
	var side := (spot - lamp).orthogonal().normalized()
	for layer in 3:
		var wide := spread * (1.0 - layer * 0.28)
		draw_polygon(PackedVector2Array([lamp + side * 3.0, lamp - side * 3.0, spot - side * wide, spot + side * wide]), # flat: glow
				PackedColorArray([Color(tone, strength * 0.5), Color(tone, strength * 0.5), Color(tone, strength * 0.12), Color(tone, strength * 0.12)]))


## 0 while nothing happened, then 0..1 through the comic beat.
func fallen() -> float:
	if not bool(state.get("down", false)): return -1.0
	return clampf(age(float(state.down_at)) / float(state.down_for), 0.0, 1.0)
