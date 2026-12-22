extends RefCounted
## Short feedback beats of the interface, each well under a second and skippable
## with any key (paper_motion shows):
## * `stick`: a new photo leaves the scene for the register count, which lights
##   when it is filed. Several queue up a beat apart.
## * `celebrate`: the medal is stamped down and square sparks scatter, more of
##   them for a better medal.
## * `flop`: no medal; the empty slot and the retry key are knocked sideways.
## With reduced motion or without a display, nothing is added to the tree and
## every callback runs at once, so the final state shows immediately. Nothing
## here creates textures: prints reuse the photo already on screen.

const Kit = preload("res://game/ui/collage_kit.gd")
const PaperMotion = preload("res://game/ui/paper_motion.gd")
const Pixels = preload("res://game/minigames/arcade/arcade_pixels.gd")

const STICK_SECONDS := 0.34
const STICK_GAP := 0.1
## More prints than this at once are filed together as one beat.
const STICK_QUEUE := 3
const CONFETTI_SECONDS := 0.5
const SLAM_SECONDS := 0.1
const DROOP_SECONDS := 0.2
## Sparks by medal tier (none, bronze, silver, gold).
const PIECES: Array[int] = [0, 8, 14, 24]


## Send a print from `from` (a global rect: the photo it copies) to `target`,
## then call `landed`. `layer` holds the print on its way.
static func stick(layer: Control, photo: Texture2D, from: Rect2, target: Control, landed := Callable()) -> void:
	var flying := int(layer.get_meta(&"collage_stickers", 0)) if is_instance_valid(layer) else 0
	if not PaperMotion.enabled() or not is_instance_valid(target) or not target.is_inside_tree() or not layer.is_inside_tree() or flying >= STICK_QUEUE:
		_land(target, landed)
		return
	layer.set_meta(&"collage_stickers", flying + 1)
	var sticker := Sticker.new()
	sticker.name = "CollageSticker"
	sticker.photo = photo
	sticker.from = Rect2(from.position + Vector2(flying * 10.0, flying * 6.0), from.size)
	sticker.to = target.get_global_rect().get_center()
	layer.add_child(sticker)
	var tween := PaperMotion.show_tween(sticker, &"collage_flight")
	if flying > 0:
		tween.tween_interval(STICK_GAP * flying)
	tween.tween_property(sticker, "flight", 1.0, STICK_SECONDS).from(0.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		if is_instance_valid(layer):
			layer.set_meta(&"collage_stickers", maxi(0, int(layer.get_meta(&"collage_stickers", 1)) - 1))
		_land(target, landed)
		sticker.queue_free())


static func _land(target: Control, landed: Callable) -> void:
	if is_instance_valid(target):
		PaperMotion.flash(target, PaperMotion.GAIN_TINT)
	if landed.is_valid():
		landed.call()


## Stamp `medal` (an arcade_medal) down and scatter sparks from it by `tier`.
static func celebrate(anchor: Control, tier: int, medal: Control = null) -> void:
	tier = clampi(tier, 0, 3)
	if not PaperMotion.enabled() or not is_instance_valid(anchor) or not anchor.is_inside_tree() or tier == 0:
		return
	var delay := 0.0
	if is_instance_valid(medal) and "slam" in medal:
		delay = SLAM_SECONDS
		var slam := PaperMotion.show_tween(medal, &"collage_slam")
		slam.tween_property(medal, "slam", 0.0, SLAM_SECONDS).from(0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		slam.tween_callback(func() -> void:
			PaperMotion.swing(medal, &"thud", 0.6, 0.14)
			PaperMotion.ease_property(medal, &"ink", 0.0, 0.3, 0.0, Tween.TRANS_LINEAR, 1.0))
	var burst := Confetti.new()
	burst.name = "CollageConfetti"
	burst.tier = tier
	burst.position = anchor.get_global_transform().affine_inverse() * medal.get_global_rect().get_center() if is_instance_valid(medal) else anchor.size * 0.5
	anchor.add_child(burst)
	var tween := PaperMotion.show_tween(burst, &"collage_confetti")
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_property(burst, "age", 1.0, CONFETTI_SECONDS).from(0.0)
	tween.tween_callback(burst.queue_free)


## A round without a medal: the empty slot hangs crooked and the retry key is
## knocked once.
static func flop(headline: Control, again: Control, medal: Control = null) -> void:
	if not PaperMotion.enabled():
		return
	if is_instance_valid(medal) and medal.is_inside_tree():
		PaperMotion.show_tween(medal, &"collage_flop").tween_property(medal, "droop", 12.0, DROOP_SECONDS).from(0.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for knocked: Control in [headline, again]:
		if is_instance_valid(knocked) and knocked.is_inside_tree():
			PaperMotion.swing(knocked, &"wiggle", 6.0, 0.24)


## Sparks at `age` (0 burst .. 1 gone) for `tier`, around `origin` on `canvas`.
## Positions come from the age alone, so a view driven by its own clock can
## draw the same burst without any nodes.
static func draw_confetti(canvas: CanvasItem, origin: Vector2, age: float, tier: int, salt := 0) -> void:
	tier = clampi(tier, 0, 3)
	if age <= 0.0 or age >= 1.0 or tier == 0:
		return
	var reach := 1.0 - pow(1.0 - age, 3.0)
	for index in PIECES[tier]:
		var angle := TAU * (index + Pixels.noise(index, 1, salt) * 0.7) / PIECES[tier]
		var travel := (70.0 + Pixels.noise(index, 2, salt) * 130.0) * reach
		var at := origin + Vector2.from_angle(angle) * (30.0 + travel)
		var side := 6.0 if index % 3 == 0 else 4.0
		# Sparks blink out one by one instead of fading.
		if age > 0.45 + Pixels.noise(index, 3, salt) * 0.5:
			continue
		canvas.draw_rect(Rect2(at.snapped(Vector2(2, 2)), Vector2(side, side)), Kit.RIM if index % 4 != 0 else Kit.Paper.PAPER)


class Confetti extends Control:
	const Life = preload("res://game/ui/collage_life.gd")

	var tier := 1
	var age := 0.0:
		set(value):
			age = value
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 5

	func _draw() -> void:
		Life.draw_confetti(self, Vector2.ZERO, age, tier, 11)


## A print on its way to the register, drawn in global coordinates.
class Sticker extends Control:
	const Life = preload("res://game/ui/collage_life.gd")

	var photo: Texture2D
	var from := Rect2()
	var to := Vector2.ZERO
	var flight := 0.0:
		set(value):
			flight = value
			queue_redraw()

	func _init() -> void:
		top_level = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		z_index = 10

	func _draw() -> void:
		var full := from.size.limit_length(220.0)
		var body := full.lerp(full * (48.0 / maxf(full.x, 1.0)), flight)
		var face := Rect2(from.get_center().lerp(to, flight) - body * 0.5, body)
		var frame := face.grow(maxf(3.0, body.x * 0.04))
		draw_rect(frame, Kit.CREAM)
		Kit.Paper.Board.punch(get_canvas_item(), frame)
		if photo != null:
			draw_texture_rect(photo, face, false)
		else:
			draw_rect(face, Kit.Paper.DEEP_TEAL)
			Kit.glyph(self, "album", face.get_center(), Kit.Paper.TEAL, maxf(2.0, roundf(body.x / 40.0)))
