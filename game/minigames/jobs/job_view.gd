extends "res://game/minigames/arcade/arcade_view.gd"
## Shared painting kit of the side jobs (SG-152) and the painted regions:
## pictures drawn two design pixels per texel, fighters borrowed from the combat
## sheets, lamps that add light, and rain. Views stay pure functions of the
## driver state. A region keeps its pictures elsewhere by setting `art_path`
## in its own _init().

const Sheets = preload("res://game/combat/stage/sprite_sheets.gd")
const GRAIN := 2.0
const NIGHT := Color("#070b12")
const STEEL := Color("#8da3ad")
const COLD := Color("#8fdce6")
const WARM := Color("#f3b453")
const RED := Color("#ff4f43")
const RAIN := 46

var art_path := "res://assets/minigames/jobs/%s.png"
var _pieces: Dictionary[String, Texture2D] = {}
var _drops: PackedVector2Array = []
var _glow: Texture2D


func _ready() -> void:
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.35, Color(1, 1, 1, 0.42))
	var disc := GradientTexture2D.new()
	disc.gradient = ramp
	disc.width = 64
	disc.height = 64
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(1.0, 0.5)
	_glow = disc
	_drops.resize(RAIN * 2)
	_set_the_stage()


## Load pieces and backdrops here; runs once.
func _set_the_stage() -> void:
	pass


## A picture by its short name in this region, or by its full path.
func piece(art: String) -> Texture2D:
	if not _pieces.has(art):
		var path := art if art.begins_with("res://") else art_path % art
		var picture := load(path) as Texture2D if ResourceLoader.exists(path) else null
		if picture == null: push_warning("Minigame picture %s is missing." % path)
		_pieces[art] = picture
	return _pieces[art]


## The whole canvas painted with one backdrop.
func scenery(art: String, tint := Color.WHITE, shift := Vector2.ZERO) -> void:
	var picture := piece(art)
	if picture == null: draw_rect(Rect2(Vector2.ZERO, DESIGN), NIGHT)
	else: draw_texture_rect(picture, Rect2(shift, DESIGN), false, tint)


## A figure standing on `feet`; `lean` turns it about its feet.
func figure(art: String, feet: Vector2, grow := Vector2.ONE, tint := Color.WHITE, lean := 0.0, mirrored := false) -> void:
	var picture := piece(art)
	if picture == null: return
	var extent := picture.get_size() * GRAIN
	draw_set_transform(feet, lean, Vector2(-grow.x if mirrored else grow.x, grow.y))
	draw_texture_rect(picture, Rect2(Vector2(-extent.x * 0.5, -extent.y), extent), false, tint)
	draw_set_transform(Vector2.ZERO)


## A piece centred on `at`.
func prop(art: String, at: Vector2, grow := Vector2.ONE, tint := Color.WHITE, turn := 0.0) -> void:
	var picture := piece(art)
	if picture == null: return
	var extent := picture.get_size() * GRAIN
	draw_set_transform(at, turn, grow)
	draw_texture_rect(picture, Rect2(extent * -0.5, extent), false, tint)
	draw_set_transform(Vector2.ZERO)


## A fighter from assets/combat standing on `feet`: pose names are in its JSON.
## `share` runs 0..1 through the pose; `grow` 1 is 96 design pixels a metre.
func actor(id: String, pose: String, share: float, feet: Vector2, grow := 1.0, mirrored := false, tint := Color.WHITE, turn := 0.0) -> void:
	var sheet := Sheets.sheet(id)
	if sheet.texture == null: return
	var frame := sheet.at(pose, clampf(share, 0.0, 0.9999))
	var cell := Vector2(sheet.cell)
	var source := Rect2(Vector2(frame % sheet.columns, int(float(frame) / sheet.columns)) * cell, cell)
	var flip := -1.0 if mirrored != (sheet.faces < 0) else 1.0
	draw_set_transform(feet, turn, Vector2(grow * flip, grow))
	draw_texture_rect_region(sheet.texture, Rect2(-sheet.feet, cell), source, tint)
	draw_set_transform(Vector2.ZERO)


## 0..1 again and again, `rate` times a second; held at 0 when motion is reduced.
func loop(rate: float, offset := 0.0) -> float:
	return 0.0 if reduced_motion else fposmod(now * rate + offset, 1.0)


## Soft pool of light.
func glow(at: Vector2, radius: Vector2, tone: Color, strength: float) -> void:
	draw_texture_rect(_glow, Rect2(at - radius, radius * 2.0), false, Color(tone, clampf(strength, 0.0, 1.0)))


## Slanting rain over `area`; still when motion is reduced.
func rain(area: Rect2, strength := 0.22, slant := -0.16, speed := 1500.0) -> void:
	var clock := 0.0 if reduced_motion else now
	for index in RAIN:
		var seed_x := fposmod(index * 0.61803, 1.0)
		var fall := fposmod(index * 0.3819 + clock * speed / area.size.y * (0.75 + 0.5 * seed_x), 1.0)
		var at := area.position + Vector2(fposmod(seed_x + index * 0.137 + floorf(clock + index) * 0.31, 1.0), fall) * area.size
		var length := 22.0 + 26.0 * seed_x
		_drops[index * 2] = at
		_drops[index * 2 + 1] = at + Vector2(slant * length, length)
	draw_multiline(_drops, Color(0.7, 0.86, 0.95, strength), 2.0)


## A dark steel plate with a hairline and corner screws, for machine faces.
func steel_plate(rect: Rect2, face := Color("#1a232a"), edge := Color("#3b4a53")) -> void:
	draw_rect(Rect2(rect.position + Vector2(6, 8), rect.size), Color(0, 0, 0, 0.45))
	draw_rect(rect, face)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 4)), edge.lightened(0.25))
	draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 6), Vector2(rect.size.x, 6)), face.darkened(0.5))
	draw_rect(rect, edge, false, 2.0)


## The player's own character, `tall` design pixels high, standing on `feet`.
func traveller(pose_name: StringName, feet: Vector2, tall: float, mood := "", tint := Color.WHITE) -> void:
	var picture := player_art.pose(pose_name, true, mood)
	if picture == null: return
	var extent := picture.get_size() * tall / picture.get_height()
	draw_texture_rect(picture, Rect2(feet - Vector2(extent.x * 0.5, extent.y), extent), false, tint)


## Seconds since a stamped moment, mapped to 1..0 over `seconds`.
func fade(stamp: float, seconds: float) -> float:
	return clampf(1.0 - age(stamp) / seconds, 0.0, 1.0) if age(stamp) >= 0.0 else 0.0


func jitter(amount: float, rate := 47.0) -> Vector2:
	return Vector2.ZERO if reduced_motion else Vector2(sin(now * rate), cos(now * rate * 1.3)) * amount
