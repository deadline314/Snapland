extends "res://game/minigames/jobs/job_view.gd"
## Painting kit of the night market games: the region's own sprite atlas, the
## animated figures of the fights, wet ground and neon on top of the side jobs' kit.

const MARKET := "res://assets/minigames/nightmarket/%s.webp"
const ATLAS := "res://assets/minigames/nightmarket/sprites.json"
const FIGURES := "res://assets/combat/%s.webp"
const Stage = preload("res://game/minigames/stage_kit.gd")
const PINK := Color("#ff3fae")
const CYAN := Color("#5fe3f0")
const NIGHT_BLUE := Color("#0b0d18")

static var _regions: Dictionary = {}
var _sheets: Dictionary[String, Dictionary] = {}


func piece(art: String) -> Texture2D:
	if _pieces.has(art): return _pieces[art]
	if _regions.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ATLAS))
		_regions = parsed if parsed is Dictionary else {"_missing": []}
	if _regions.has(art):
		var cell: Array = _regions[art]
		var cut := AtlasTexture.new()
		cut.atlas = load(MARKET % "sprites")
		cut.region = Rect2(cell[0], cell[1], cell[2], cell[3])
		_pieces[art] = cut
	elif ResourceLoader.exists(MARKET % art): _pieces[art] = load(MARKET % art)
	else: return super.piece(art)
	return _pieces[art]


## A backdrop laid at `rect`; mirrored copies fill whatever it leaves bare.
func spread(art: String, rect: Rect2, tint := Color.WHITE) -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), NIGHT_BLUE) # flat: shadow
	var picture := piece(art)
	if picture == null: return
	for x in range(-1, 2):
		for y in range(-1, 2):
			var place := Rect2(rect.position + rect.size * Vector2(x, y), rect.size)
			if not place.intersects(Rect2(Vector2.ZERO, DESIGN)): continue
			draw_set_transform(place.get_center(), 0.0, Vector2(-1 if x != 0 else 1, -1 if y != 0 else 1))
			draw_texture_rect(picture, Rect2(rect.size * -0.5, rect.size), false, tint)
	draw_set_transform(Vector2.ZERO)


## A piece drawn `tall` design pixels high, standing on `feet`.
func stand(art: String, feet: Vector2, tall: float, mirrored := false, tint := Color.WHITE, lean := 0.0, grow := Vector2.ONE) -> void:
	var picture := piece(art)
	if picture == null: return
	var extent := picture.get_size() * tall / picture.get_height()
	draw_set_transform(feet, lean, Vector2(-grow.x if mirrored else grow.x, grow.y))
	draw_texture_rect(picture, Rect2(Vector2(-extent.x * 0.5, -extent.y), extent), false, tint)
	draw_set_transform(Vector2.ZERO)


## A piece centred on `at`, `wide` design pixels across.
func lay(art: String, at: Vector2, wide: float, turn := 0.0, tint := Color.WHITE, grow := Vector2.ONE) -> void:
	var picture := piece(art)
	if picture == null: return
	var extent := picture.get_size() * wide / picture.get_width()
	draw_set_transform(at, turn, grow)
	draw_texture_rect(picture, Rect2(extent * -0.5, extent), false, tint)
	draw_set_transform(Vector2.ZERO)


## One frame of a fight figure on its feet. `beat` counts frames of `pose`.
func fighter(id: String, pose: String, beat: float, feet: Vector2, grow := 1.0, mirrored := false, tint := Color.WHITE, lean := 0.0) -> void:
	if not _sheets.has(id):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIGURES.replace("webp", "json") % id))
		var row: Dictionary = parsed if parsed is Dictionary else {}
		if not row.is_empty(): row.art = load(FIGURES % id)
		_sheets[id] = row
	var sheet := _sheets[id]
	if sheet.is_empty(): return
	var frames: Array = sheet.poses[pose]
	var frame := int(frames[posmod(int(beat), frames.size())])
	var cell := Vector2(sheet.cell[0], sheet.cell[1])
	var columns := int(sheet.columns)
	var source := Rect2(Vector2(frame % columns, frame / columns) * cell, cell)
	draw_set_transform(feet, lean, Vector2(-grow if mirrored else grow, grow))
	draw_texture_rect_region(sheet.art, Rect2(-Vector2(sheet.feet[0], sheet.feet[1]), cell), source, tint)
	draw_set_transform(Vector2.ZERO)


## The player on foot. `distance` is how far he has walked, -1 while he stands;
## with `carry` his hands hold the thing drawn at the returned spot.
func walker(view: String, distance: float, feet: Vector2, tall: float, carry := false, tint := Color.WHITE, startled := false) -> Vector2:
	var frame := -1 if distance < 0.0 else Visitor.Steps.exposure(distance, tall * 1.5)
	var picture := player_art.travel(view, frame, carry, startled)
	if picture != null:
		var extent := picture.get_size() * tall / picture.get_height()
		draw_texture_rect(picture, Rect2(feet - Vector2(extent.x * 0.5, extent.y), extent), false, tint)
	var ahead := 0.17 if view == "right" else (-0.17 if view == "left" else 0.0)
	return feet + Vector2(ahead, -0.42) * tall


## A glowing tube with its halo.
func tube(from: Vector2, to: Vector2, tone := PINK, width := 5.0, lit := 1.0) -> void:
	draw_line(from, to, Color(tone, 0.16 * lit), width * 4.5) # flat: glow
	draw_line(from, to, Color(tone, 0.3 * lit), width * 2.4) # flat: glow
	draw_line(from, to, tone.lerp(Color.WHITE, 0.55 * lit).darkened(0.55 * (1.0 - lit)), width) # flat: glow


## Lettering of a lit sign.
func neon_text(at: Vector2, content: String, font_size: int, tone := PINK, lit := 1.0) -> void:
	glow(at, Vector2(label_width(content, font_size) * 0.8 + 30.0, font_size * 1.3), tone, 0.34 * lit)
	label(at, content, font_size, tone.lerp(Color.WHITE, 0.62 * lit), 1.0, 0.25 + 0.75 * lit, true, _display)


## Rings where drops hit the ground inside `area`.
func puddle_rings(area: Rect2, count := 14, strength := 0.3) -> void:
	if reduced_motion: return
	for index in count:
		var beat := now * 1.4 + index * 0.37
		var turn := floorf(beat)
		var part := beat - turn
		var at := area.position + area.size * Vector2(fposmod(sin(index * 12.9 + turn * 78.2) * 43758.5, 1.0), fposmod(sin(index * 39.3 + turn * 11.1) * 24634.6, 1.0))
		draw_set_transform(at, 0.0, Vector2(1.0, 0.42))
		draw_arc(Vector2.ZERO, 4.0 + 20.0 * part, 0.0, TAU, 16, Color(0.75, 0.85, 0.95, strength * (1.0 - part)), 2.0) # flat: particle
	draw_set_transform(Vector2.ZERO)


## Drops thrown up from `at`; `elapsed` counts from the splash.
func splash(at: Vector2, elapsed: float, force := 1.0, tone := Color("#b9d5e6"), count := 16) -> void:
	if elapsed < 0.0 or elapsed > 0.8 or reduced_motion: return
	for index in count:
		var key := float(index) * 5.13
		var aim := Vector2.from_angle(-PI * (0.12 + 0.76 * fposmod(sin(key) * 431.3, 1.0)))
		var speed := (150.0 + 260.0 * fposmod(sin(key * 2.7) * 91.7, 1.0)) * force
		var spot := at + aim * speed * elapsed + Vector2(0, 620.0 * elapsed * elapsed)
		var side := 4.0 + index % 4 * 2.0
		draw_rect(Rect2(spot - Vector2.ONE * side * 0.5, Vector2.ONE * side), Color(tone, 1.0 - elapsed / 0.8)) # flat: particle


## 0..1 through the comic pause, or -1 when there is none.
func dazed() -> float:
	return 1.0 - float(state.stunned) / maxf(0.01, float(state.stun_span)) if float(state.stunned) > 0.0 else -1.0


## The painted ladle with its bowl over `bowl` and its handle towards `grip`.
func _draw_spoon(bowl: Vector2, grip: Vector2, tint := Color.WHITE) -> void:
	var picture := Stage.piece("ladle")
	if picture == null: return
	var long := bowl.distance_to(grip) * 1.22
	var tall := long * picture.region.size.y / picture.region.size.x
	draw_set_transform(bowl, (grip - bowl).angle())
	draw_texture_rect(picture, Rect2(long * -0.12, tall * -0.5, long, tall), false, tint)
	draw_set_transform(Vector2.ZERO)
