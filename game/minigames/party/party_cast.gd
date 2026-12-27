extends RefCounted
## The four people of a party: a colour, a mark, a name and a look each, so that
## nobody has to remember who is who. They wear the park's own dressed figures
## (arcade_guest.gd). The first seat may be the player's own hero: a copy of what the
## save says, so nothing here can change the wardrobe.

const Guest = preload("res://game/minigames/arcade/arcade_guest.gd")
const Renderer = preload("res://game/world/avatar_renderer.gd")
const Stamps = preload("res://game/photo/stamp_book.gd")
const Poses = preload("res://game/photo/pose_book.gd")
const Paper = preload("res://game/ui/paper_ui.gd")

const WHO := [
	{"name": "愛心", "mark": 0, "tint": Color("#ff5f8a"), "deep": Color("#8f1f3a"),
		"look": {"skin": "warm", "species": "human", "gender": "female", "hair": "bob", "hair_color": "chestnut", "face": "smiling"}, "worn": {"outfit": "outfit-coral", "hat": "hat-none"}},
	{"name": "星星", "mark": 1, "tint": Color("#ffc53d"), "deep": Color("#7a4e08"),
		"look": {"skin": "bronze", "species": "human", "gender": "male", "hair": "curly", "hair_color": "ink", "face": "confident"}, "worn": {"outfit": "outfit-gold", "hat": "hat-none"}},
	{"name": "海浪", "mark": 20, "tint": Color("#38c6d9"), "deep": Color("#0d5a68"),
		"look": {"skin": "cool", "species": "elf", "gender": "neutral", "hair": "windswept", "hair_color": "silver", "face": "curious"}, "worn": {"outfit": "outfit-tide", "hat": "hat-none"}},
	{"name": "幽靈", "mark": 54, "tint": Color("#a58bff"), "deep": Color("#3d2c86"),
		"look": {"skin": "olive", "species": "imp", "gender": "neutral", "hair": "windswept", "hair_color": "ink", "face": "smiling"}, "worn": {"outfit": "outfit-navy", "hat": "hat-none"}},
]
## Under the middle of the boots, in pixels of a figure.
const FEET := Guest.FEET * Guest.PIXELS
const SHEET := Vector2(Guest.SIZE * Guest.PIXELS)
## The middle of the face, up from the feet.
const FACE := Vector2(0, -98)
const SOOT := Color(0.42, 0.37, 0.4)

## Pictures a game made for these four, for as long as they are here.
var keep: Dictionary = {}
## The first seat looks like the hero of the save.
var has_hero := false
var _guests: Array[Guest] = []
var _renderer := Renderer.new()
## What everybody wears: [look, worn].
var _dressed: Array[Array] = []
var _photos: Dictionary = {}
var _todo: Array[Callable] = []


func _init() -> void:
	for seat in WHO.size():
		_guests.append(Guest.new())
		_dressed.append([])
		_dress(seat, WHO[seat].look, WHO[seat].worn)


func _dress(seat: int, look: Dictionary, worn: Dictionary) -> void:
	_dressed[seat] = [look.duplicate(), worn.duplicate()]
	_guests[seat].dress(look, worn, _renderer)


## The first seat plays as the hero. Whoever wears the same coat gets the one that is
## free now, so that two people never look alike.
func invite_hero(look: Dictionary, worn: Dictionary) -> void:
	if look.is_empty() or worn.is_empty(): return
	has_hero = true
	_dress(0, look, worn)
	for seat in range(1, WHO.size()):
		if WHO[seat].worn.outfit == worn.get("outfit"): _dress(seat, WHO[seat].look, WHO[0].worn)


static func tint(seat: int) -> Color: return WHO[seat].tint
static func deep(seat: int) -> Color: return WHO[seat].deep
static func title(seat: int) -> String: return WHO[seat].name


static func names(seats: Array) -> String:
	var all := seats.map(func(seat: int) -> String: return title(seat))
	return all[0] if all.size() == 1 else "、".join(all.slice(0, -1)) + "和" + all[-1] if not all.is_empty() else ""


func pose(seat: int, which := &"idle", mood := "plain") -> Texture2D:
	return _guests[seat].pose(which, true, mood)


## A whole picture from the photo studio, for what the small cards cannot do: "sit",
## for one. Draw it with `stand_photo`.
func photo(seat: int, which: String) -> Texture2D:
	var key := "%d %s" % [seat, which]
	if not _photos.has(key): _photos[key] = Poses.texture(which, _dressed[seat][0], _dressed[seat][1], _renderer)
	return _photos[key]


## `distance` and `unit` in screen pixels; a unit is one pixel of the figure's sheet.
func walk(seat: int, distance: float, scale: float, still: bool, left := false, startled := false) -> Texture2D:
	var frame := -1 if still else Guest.Steps.exposure(distance, Guest.STRIDE * Guest.PIXELS * scale)
	return _guests[seat].travel("left" if left else "right", frame, false, startled)


## Drawing a figure for the first time takes a while: do it a few a frame while
## people are still sitting down, not in the middle of a game.
func prepare(seats: Array[int]) -> void:
	_todo.clear()
	for seat in seats:
		_todo.append(photo.bind(seat, "sit"))
	for seat in seats:
		for mood: String in ["plain", "shocked", "tongue", "sorry", "stinky", "soaked", "blink"]: _todo.append(pose.bind(seat, &"idle", mood))
		for which: StringName in [&"up", &"left", &"right", &"nose"]:
			for mood: String in ["plain", "shocked", "tongue"]: _todo.append(pose.bind(seat, which, mood))
	for frame in range(-1, Guest.Steps.KEYS):
		for seat in seats:
			_todo.append(_guests[seat].travel.bind("right", frame, false, false))
			_todo.append(_guests[seat].travel.bind("left", frame, false, false))


func prepare_step(budget_msec := 12) -> bool:
	var from := Time.get_ticks_msec()
	while not _todo.is_empty() and Time.get_ticks_msec() - from < budget_msec: _todo.pop_front().call()
	return _todo.is_empty()


## A figure with its boots at `feet`. `turn` leans it round the boots, or round
## its middle when `spin` is given.
static func stand(canvas: CanvasItem, texture: Texture2D, feet: Vector2, scale: float, turn := 0.0, squash := Vector2.ONE, tone := Color.WHITE, spin := false) -> void:
	if texture == null: return
	var middle := Vector2(0, -80.0 * scale) if spin else Vector2.ZERO
	canvas.draw_set_transform(feet + middle, turn, squash * scale)
	canvas.draw_texture_rect(texture, Rect2(-FEET - middle / scale, SHEET), false, tone)
	canvas.draw_set_transform(Vector2.ZERO)


## The same for a picture of `photo`: boots at `feet`, as big as a card at `scale`.
static func stand_photo(canvas: CanvasItem, texture: Texture2D, feet: Vector2, scale: float, tone := Color.WHITE) -> void:
	if texture == null: return
	var extent := texture.get_size() * 0.5 * scale
	canvas.draw_texture_rect(texture, Rect2(feet - Vector2(extent.x * 0.5, Renderer.FEET_BASELINE * 0.5 * scale), extent), false, tone)


## The sitting picture on the bare ground: the shins point at us, so the boots come
## right after the lap.
static func sit_down(canvas: CanvasItem, texture: Texture2D, feet: Vector2, scale: float) -> void:
	if texture == null: return
	const LAP := 268.0
	const BOOTS := 298.0
	var zoom := 0.5 * scale
	var wide := texture.get_width()
	var down := texture.get_height() - BOOTS
	var top := feet - Vector2(wide * 0.5, Renderer.FEET_BASELINE - BOOTS + LAP) * zoom
	canvas.draw_texture_rect_region(texture, Rect2(top, Vector2(wide, LAP) * zoom), Rect2(0, 0, wide, LAP))
	canvas.draw_texture_rect_region(texture, Rect2(top + Vector2(0, LAP * zoom), Vector2(wide, down) * zoom), Rect2(0, BOOTS, wide, down))


static func mark(canvas: CanvasItem, seat: int, at: Vector2, extent: float, turn := 0.0) -> void:
	Stamps.draw_stamp(canvas, WHO[seat].mark, at, extent, turn)
