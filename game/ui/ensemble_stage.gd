extends Control
## A clean 16:9 group portrait. The mounted control owns its casts and
## their prepared poses. Drawing never composites a new outfit.
const Paper := preload("res://game/ui/paper_ui.gd")
const Art := preload("res://game/ui/district_art.gd")
const CREW := "res://assets/characters/after-hours.webp"
const PROPS := "res://assets/ui/after-hours-props.webp"
const Cast = preload("res://game/world/cast_proportions.gd")
const PLAYER_HEIGHT := 263.0
const FRAME := Vector2(1280, 720)
const INK := Color("#261934")
const TRIM := Color("#ffce72")
const CREAM := Color("#ffedba")
# Individual anchors keep hats, shoe soles and the director's outstretched
# glove within their own frame. All three rows use the same art source.
const DIRECTOR := [Rect2(68,0,166,260), Rect2(298,0,222,260), Rect2(578,0,218,260)]
const BAKER := [Rect2(50,273,190,283), Rect2(309,273,208,283), Rect2(589,273,180,283)]
const LULU := [Rect2(56,560,188,276), Rect2(317,560,189,276), Rect2(581,560,196,276)]
const CAMERA := Rect2(347,9,163,273)
var art: Texture2D
var crew: Texture2D
var props: Texture2D
var visitors := {}


func prepare_cast(world: Node3D) -> void:
	crew = Art.open(CREW)
	props = Art.open(PROPS)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var actor = world.avatar_renderer
	visitors.hero = actor.texture(Progress.appearance, Progress.equipped, "front", 0, "idle")
	visitors.wave = actor.texture(Progress.appearance, Progress.equipped, "front", 2, "wave")
	for role: String in ["ticket","announcer","imp"]:
		visitors[role] = world.story_pose(role, "idle")
		visitors[role + "_greet"] = world.story_pose(role, "greet")
	visitors.reach = world.story_pose("imp", "interact")
	set_process(false)


func _prop(rect: Rect2, x: float, y: float, height: float, shadow: bool) -> void:
	if props == null: return
	if shadow: _shadow(x, y, height * 0.6)
	var w := height * rect.size.x / rect.size.y
	draw_texture_rect_region(props, Rect2(x - w * 0.5, y - height, w, height), rect)


func _actor(texture: Texture2D, x: float, base: float, height: float, feet := 0.974) -> void:
	if texture == null: return
	_person(texture, Rect2(Vector2.ZERO, texture.get_size()), x, base, height, feet)


func _person(texture: Texture2D, from: Rect2, x: float, base: float, height: float, feet := 0.985) -> void:
	if texture == null: return
	var w := height * from.size.x / from.size.y
	_shadow(x, base, w * 0.44)
	var rect := Rect2(roundf(x - w * 0.5), roundf(base - height * feet), roundf(w), height)
	draw_texture_rect_region(texture, rect, from)


func _shadow(x: float, y: float, radius: float) -> void:
	draw_set_transform(Vector2(x, y) * size / FRAME, 0, size / FRAME * Vector2(1.0, 0.18))
	for ring in 4:
		draw_circle(Vector2.ZERO, radius * (1.0 - ring * 0.14), Color(0.18,0.06,0.15,0.14))
	draw_set_transform(Vector2.ZERO, 0.0, size / FRAME)
