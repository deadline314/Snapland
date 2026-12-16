extends "res://game/minigames/arcade/theatre_view.gd"
## Cast order follows the park route. Only load this sheet for acts featuring
## the musicians. Draw cells directly, with no pixel copies or new viewports.
const BAND := "res://assets/minigames/backdrops/house-band.webp"
const COLORS := [
	Color("#d35151"), Color("#446cc8"), Color("#d86f9e"), Color("#d46627"), Color("#9564ac"),
	Color("#dfa32f"), Color("#639c42"), Color("#918ea9"), Color("#94b5df"), Color("#4baca9")]
const PARKS := ["迎賓", "碼頭", "糖果", "夜市", "馬戲", "玩具", "溫室", "旅館", "雲端", "影城"]
var _sheet: Texture2D


func _ready() -> void:
	super()
	if ResourceLoader.exists(BAND):
		_sheet = load(BAND)


func musician(index: int, foot: Vector2, size_px: float, tint := Color.WHITE) -> void:
	var cell := Vector2(size_px, size_px)
	ground_shadow(foot, cell * Vector2(0.39, 0.056))
	if not _sheet:
		bead(foot - Vector2(0, size_px * 0.42), cell * 0.36, COLORS[index])
		label(foot - Vector2(0, size_px * 0.42), PARKS[index], 21)
		return
	var unit := _sheet.get_size() / Vector2(5, 2)
	var src := Rect2((Vector2(index % 5, int(index / 5.0)) * unit).round(), unit.floor())
	var dest := Rect2((foot - cell * Vector2(0.5, 0.973)).round(), cell)
	draw_texture_rect_region(_sheet, dest, src, tint)
