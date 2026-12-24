extends Control
## The three small photo corners on the island: a painted corner with the player
## standing in it. Only the lens in the flower, the shadow on the board and the
## borrowed standee move.

const Paper = preload("res://game/ui/paper_ui.gd")
const EDGE := 10.0
const Poses = preload("res://game/photo/pose_book.gd")
const CharacterAnimationLibrary = preload("res://game/world/character_animation_library.gd")
const ART := {
	"flower": "res://assets/ui/photo/stage_flower.webp",
	"shadow": "res://assets/ui/photo/stage_shadow.webp",
	"bench": "res://assets/ui/photo/stage_bench.webp",
}
## Where things are in the paintings, as shares of the whole picture.
const FEET := {"flower": Vector2(0.3, 0.93), "shadow": Vector2(0.2, 0.9), "bench": Vector2(0.27, 0.93)}
const EYE := Vector2(0.692, 0.376)
const BOARD := Rect2(0.55, 0.19, 0.35, 0.36)
## The borrowed standee, by the free end of the bench.
const SEAT := Vector2(0.47, 0.84)
## How far off the light may be and still count, as main checks it.
const NEAR := 15.0

var kind := "bench"
var offset := 0.0
var pose := 0
var borrowed := false
var flower_face := 0
var reduced_motion := false
var clock := 0.0
var background: StyleBoxFlat

var _art: Texture2D
var _standee: Texture2D
var _glow: GradientTexture2D
var _drawn: Array = []


func _ready() -> void:
	custom_minimum_size = Vector2(0, 142)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	clip_contents = true
	background = StyleBoxFlat.new()
	background.bg_color = Color("#0b0e11")
	background.shadow_size = 0
	if ResourceLoader.exists(ART.get(kind, "")): _art = load(ART[kind])
	if kind == "bench": _standee = CharacterAnimationLibrary.new().texture("imp", "idle", "front", 0, {})
	_glow = GradientTexture2D.new()
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.gradient = Gradient.new()
	_glow.gradient.set_color(0, Color.WHITE)
	_glow.gradient.set_color(1, Color(1, 1, 1, 0))
	resized.connect(queue_redraw)


func _process(delta: float) -> void:
	if not reduced_motion: clock += delta
	var now := [kind, offset, pose, borrowed, flower_face, snappedf(clock, 0.05)]
	if now != _drawn:
		_drawn = now
		queue_redraw()


## The pose the player strikes for what was picked.
func _hero_pose() -> String:
	match kind:
		"flower": return ["plain", "shy", "caught"][clampi(flower_face, 0, 2)]
		"bench": return "cheer" if borrowed and pose == 1 else "camera" if borrowed else "plain"
	return "wave" if absf(offset) <= NEAR else "plain"


## The painting laid over the whole control, cropped where the shape differs.
func _picture() -> Rect2:
	var art := _art.get_size() if _art != null else Vector2(1152, 736)
	var fit := art * maxf(size.x / art.x, size.y / art.y)
	return Rect2((size - fit) * 0.5, fit)


func _draw() -> void:
	draw_style_box(background, Rect2(Vector2.ZERO, size))
	var area := _picture()
	if _art != null: draw_texture_rect(_art, area, false)
	var hero := Poses.texture(_hero_pose(), Progress.appearance, Progress.equipped)
	match kind:
		"flower": _draw_eye(area)
		"shadow": _draw_shadow(area, hero)
		"bench":
			if borrowed and _standee != null: _stand(_standee, area, SEAT, 0.42)
	_stand(hero, area, FEET.get(kind, Vector2(0.27, 0.9)), 0.6)
	# The white edge of a print, like every other photo in the album.
	draw_rect(Rect2(Vector2.ZERO, size).grow(-EDGE * 0.5), Paper.TICKET, false, EDGE)


## A figure on its feet at `at`, `tall` of the picture high.
func _stand(figure: Texture2D, area: Rect2, at: Vector2, tall: float, tone := Color.WHITE) -> void:
	if figure == null: return
	var used := Rect2(figure.get_image().get_used_rect()) if not _used.has(figure) else _used[figure] as Rect2
	_used[figure] = used
	var high := area.size.y * tall
	var drawn := Vector2(high * used.size.x / used.size.y, high)
	draw_texture_rect_region(figure, Rect2(area.position + area.size * at - Vector2(drawn.x * 0.5, drawn.y), drawn), used, tone)


var _used: Dictionary = {}


## The lens watches, and brightens once there is a face worth taking.
func _draw_eye(area: Rect2) -> void:
	var beat := 0.55 + 0.45 * sin(clock * (5.0 if flower_face > 0 else 1.6))
	var reach := area.size.y * (0.13 if flower_face > 0 else 0.08)
	draw_texture_rect(_glow, Rect2(area.position + area.size * EYE - Vector2.ONE * reach, Vector2.ONE * reach * 2.0), false, Color(1.0, 0.25, 0.18, 0.3 + 0.4 * beat))


## The player's own shadow slides over the board as the lamp turns; the pencilled
## place on the board is where it belongs.
func _draw_shadow(area: Rect2, hero: Texture2D) -> void:
	var board := Rect2(area.position + area.size * BOARD.position, area.size * BOARD.size)
	var there := absf(offset) <= NEAR
	var goal := Rect2(board.position + board.size * Vector2(0.36, 0.08), board.size * Vector2(0.28, 0.88))
	var line := Color("#f3b453") if there else Color(0.12, 0.08, 0.06, 0.6)
	for edge: Array in [[goal.position, Vector2(goal.end.x, goal.position.y)], [Vector2(goal.end.x, goal.position.y), goal.end], [goal.end, Vector2(goal.position.x, goal.end.y)], [Vector2(goal.position.x, goal.end.y), goal.position]]:
		draw_dashed_line(edge[0], edge[1], line, 3.0, 9.0)
	var foot := (goal.get_center().x + offset / 120.0 * board.size.x * 0.4 - area.position.x) / area.size.x
	_stand(hero, area, Vector2(foot, BOARD.end.y - 0.015), BOARD.size.y * 0.84, Color(0.03, 0.02, 0.05, 0.62))
