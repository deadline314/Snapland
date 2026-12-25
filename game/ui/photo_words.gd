extends Control
## What is written across a round's photo: a few big crooked words next to the
## player, as if somebody took a marker to it. They are only ever in the photo; the
## screen shows its usual slip (minigame_hud.gd), which photos leave out.
##
## Nothing gets here by itself. A line has to be handed over on purpose, so a new
## hint can never end up in somebody's picture.

const PhotoSheet = preload("res://game/ui/photo_sheet.gd")
const FontProfiles = preload("res://game/ui/font_profiles.gd")
const DESIGN := Vector2(1280, 720)
const TYPE := 46
const LEAN := -0.11
## As long as the slip stays on the screen.
const SECONDS := 1.2
const RIM := Color("#1d1420")
## Clear of the edge, and of what a sticker cuts away around the middle.
const ROOM := Rect2(150, 90, 980, 540)

var words := ""
var tone := Color.WHITE
var age := 99.0
## Where the words stand, in design coordinates; asked for again while they last,
## because the player runs on.
var place := Callable()
var _font: Font


func _init() -> void:
	name = "PhotoWords"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_layer = PhotoSheet.PHOTO_ONLY


func _ready() -> void:
	PhotoSheet.hide_from_screen(self)
	_font = FontProfiles.role_font("display")


func write(line: String, color: Color) -> void:
	words = line
	tone = color
	age = 0.0 if not line.is_empty() else 99.0
	queue_redraw()


func showing() -> bool:
	return not words.is_empty() and age <= SECONDS


func _process(delta: float) -> void:
	if words.is_empty(): return
	age += delta
	if age > SECONDS: words = ""
	queue_redraw()


## The box the words fill, straight, around the place they were given.
func box() -> Rect2:
	var extent := _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, TYPE)
	var spot: Vector2 = place.call() if place.is_valid() else DESIGN * 0.5
	var half := Vector2(extent.x * 0.5 + 8.0, TYPE * 0.6 + extent.x * 0.5 * absf(sin(LEAN)))
	spot = spot.clamp(ROOM.position + half, ROOM.end - half)
	return Rect2(spot - half, half * 2.0)


func _draw() -> void:
	if not showing() or _font == null: return
	var factor := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	if factor <= 0.0: return
	var middle := box().get_center()
	var wide := _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, TYPE).x
	draw_set_transform((size - DESIGN * factor) * 0.5 + middle * factor, LEAN, Vector2.ONE * factor)
	var base := Vector2(-wide * 0.5, TYPE * 0.36)
	draw_string_outline(_font, base + Vector2(2, 4), words, HORIZONTAL_ALIGNMENT_LEFT, -1, TYPE, 18, RIM)
	draw_string(_font, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, TYPE, tone)
