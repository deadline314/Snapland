extends RefCounted
## One wardrobe snapshot per arcade view. Keep the island's camera, hands,
## jacket, hairline, bag and boots together. Six source pixels are one arcade
## unit. An extra three units either side and twelve above allow a brim and
## horns without scaling down a taller costume or moving a gameplay anchor.
const Stride = preload("res://game/minigames/visitor_stride.gd")
const Renderer = preload("res://game/world/avatar_renderer.gd")
const Steps = preload("res://game/world/boardwalk_steps.gd")
const Original = preload("res://game/minigames/arcade/arcade_hero.gd")
const Gestures = preload("res://game/minigames/arcade/arcade_gestures.gd")
const SIZE := Vector2i(48, 60)
const PADDING := Vector2(3, 12)
const FEET := Original.FEET + PADDING
const STAMP := FEET - Vector2.ONE # PixelProps includes a one-unit outline
const PIXELS := 3
const SOURCE_SCALE := 6.0
const STRIDE := Stride.SOURCE_STRIDE / SOURCE_SCALE
const POSES := [&"idle", &"left", &"right", &"up", &"nose"]
const MOODS := ["plain", "shocked", "tongue", "sorry", "stinky", "soaked", "blink"]
## Room for every pose with every mood.
const CACHE_LIMIT := 72
## Keys of walking frames start here, above every pose with every mood.
const WALKS := 256
var skin: Color = Renderer.SKIN_COLORS.warm
var hair: Color = Renderer.HAIR_COLORS.ink
var _artist: Renderer
var _appearance := {}
var _equipped := {}
var _bodies := {}
var _frames := {}
var _order: Array[int] = []
var _missing := false
var _gestures: Gestures
var _crown_line := -1.0


func dress(appearance: Dictionary, equipped: Dictionary, source: Renderer = null) -> void:
	if source == _artist and _appearance == appearance and _equipped == equipped: return
	_artist = source
	_appearance = appearance.duplicate()
	_equipped = equipped.duplicate()
	_bodies.clear()
	_frames.clear()
	_order.clear()
	_crown_line = -1.0
	_missing = false
	_gestures = null
	hair = Renderer.HAIR_COLORS.get(str(_appearance.get("hair_color", "")), Renderer.HAIR_COLORS.ink)
	skin = Renderer.SKIN_COLORS.get(str(_appearance.get("skin", "")), Renderer.SKIN_COLORS.warm)


static func hand(pose_name: StringName, side: int = 1) -> Vector2:
	return Gestures.grip(pose_name, side) / PIXELS - FEET


## The top of a wet hat, not the edge of the transparent card, determines
## where passengers ride and how much of the head is above water.
func crown() -> float:
	if _crown_line >= 0.0: return FEET.y - _crown_line
	if not _bodies.has(true): pose(&"idle", true)
	var portrait: Image = _bodies.get(true)
	_crown_line = PADDING.y
	if portrait != null:
		for y in 70:
			for x in range(12, SIZE.x * PIXELS - 12, 2):
				if portrait.get_pixel(x, y).a >= 0.5:
					_crown_line = float(y) / PIXELS
					return FEET.y - _crown_line
	return FEET.y - _crown_line


func face_region() -> Rect2:
	var height := crown() - 25.0
	var width := minf(48, height * 1.2)
	return Rect2((SIZE.x - width) * 0.5, FEET.y - crown(), width, height)


## A special role like the bandsman has its own uniform. Isolate it from the
## visitor but return the same padded coordinates so a cue never shifts.
func pose(which: StringName, front: bool, mood := "plain", role := "") -> Texture2D:
	var pose_id := maxi(0, POSES.find(which))
	var mood_id := maxi(0, MOODS.find(mood))
	var costume := "drummer" if role == "drummer" else ""
	var key := pose_id + POSES.size() * (mood_id + MOODS.size() * (int(front) + 2 * int(not costume.is_empty())))
	if _frames.has(key): return _frames[key]
	which = POSES[pose_id]
	mood = MOODS[mood_id]
	if not costume.is_empty(): return _legacy(key, Original.texture(which, front, mood, costume))
	if not _bodies.has(front):
		_bodies[front] = _render("front" if front else "back", -1)
	var rest: Image = _bodies[front]
	if rest == null: return _legacy(key, Original.texture(which, front, mood))
	if _gestures == null: _gestures = Gestures.new(skin, str(_equipped.get("outfit", "")))
	var art := rest.duplicate() as Image
	_gestures.perform(art, which, front, mood)
	return _store(key, art)


## Shadow and performer use the same exposure, even when the film rewinds.
func walk(distance: float, unit: float, still: bool, mood := "plain") -> Texture2D:
	var frame := -1 if still else Steps.exposure(distance, STRIDE * unit)
	return travel("right", frame, false, mood == "shocked")


func travel(view: String, frame: int, carry := false, startled := false) -> Texture2D:
	var direction := Steps.VIEWS.find(view)
	if direction < 0: return pose(&"idle", true)
	if frame < -1 or frame >= Steps.KEYS: frame = -1
	carry = carry and view in ["left", "right"]
	var variant := int(startled) + 2 * int(carry)
	var key := WALKS + frame + 1 + (Steps.KEYS + 1) * (direction + Steps.VIEWS.size() * variant)
	if _frames.has(key): return _frames[key]
	var art := _render(view, frame)
	if art == null:
		var sprite := Original.texture(&"up", true) if carry else Original.walk(maxi(0, frame) / 2, "shocked" if startled else "plain")
		return _legacy(key, sprite, view == "left")
	if carry:
		if _gestures == null: _gestures = Gestures.new(skin, str(_equipped.get("outfit", "")))
		art = _gestures.carry(art, -1 if view == "left" else 1)
	if startled: Gestures.startled_profile(art)
	return _store(key, art)


func _render(view: String, frame: int) -> Image:
	if _missing: return null
	if _artist == null: _artist = Renderer.new()
	var texture := Stride.drawing(_artist, _appearance, _equipped, view, frame)
	if texture == null or texture.get_size() != Vector2(Renderer.CANVAS_SIZE):
		return _fallback()
	var source := texture.get_image()
	if source == null or source.get_size() != Renderer.CANVAS_SIZE: return _fallback()
	var shift := Steps.balance(view, frame) if frame >= 0 else Vector2.ZERO
	var card := Image.create_empty(SIZE.x * PIXELS, SIZE.y * PIXELS, false, Image.FORMAT_RGBA8)
	var registration := Vector2(0.5 * Renderer.CANVAS_SIZE.x, Renderer.FEET_BASELINE)
	var corner := (FEET * PIXELS - (registration - shift) * 0.5).round()
	# The headless backend may return the cached image itself. Never resize
	# the island original or crop to the changing alpha bounds of a frame.
	source = source.duplicate() as Image
	source.resize(Renderer.CANVAS_SIZE.x / 2, Renderer.CANVAS_SIZE.y / 2, Image.INTERPOLATE_BILINEAR)
	card.blit_rect(source, Rect2i(Vector2i.ZERO, source.get_size()), Vector2i(corner))
	return card


func _fallback() -> Image:
	_missing = true
	push_warning("Arcade: no registered island portrait, using the small performer for this round.")
	return null


func _legacy(key: int, original: Texture2D, mirror := false) -> Texture2D:
	var board := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	board.blit_rect(original.get_image(), Rect2i(Vector2i.ZERO, original.get_size()), Vector2i(PADDING))
	if mirror: board.flip_x()
	return _store(key, board)


func _store(key: int, card: Image) -> ImageTexture:
	var texture := ImageTexture.create_from_image(card)
	texture.set_size_override(SIZE)
	if _order.size() == CACHE_LIMIT: _frames.erase(_order.pop_front())
	_order.append(key)
	_frames[key] = texture
	return texture
