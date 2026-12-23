extends RefCounted
## The painted backdrop the 雲端遊樂場 (sky park) games share, with rags of smog
## drifting over it; `cloud_puff()` is a lit cloud those games stand things on.

const StageSets = preload("res://game/minigames/arcade/stage_sets.gd")
const Pixels = preload("res://game/minigames/arcade/arcade_pixels.gd")
const Props = preload("res://game/ui/pixel_props.gd")
const PAINTED := preload("res://assets/minigames/kit/skypark.webp")
const Stage = preload("res://game/minigames/stage_kit.gd")
const TEXEL := 4.0
const SKY_MID := Color("#8fa3b4")
const CLOUD := Color("#9296a4")
const CLOUD_SHADE := Color("#4b4e60")


## A painted cloud `size` texels across; games use it for platforms, puffs and
## splashes so every sky game's clouds match.
static func cloud_puff(size: Vector2i, salt := 0) -> ImageTexture:
	return Pixels.cached("sky-puff|%d|%d|%d" % [size.x, size.y, salt % 2], func() -> Image: return _cloud(size, salt % 2 == 1))


## Lay the backdrop on `canvas` with its living sky; `now` is the driver clock.
static func draw(canvas: CanvasItem, now: float, reduced_motion: bool) -> void:
	if StageSets.draw(canvas, now, reduced_motion): return
	canvas.draw_texture_rect(PAINTED, Rect2(0, 0, 1280, 720), false)
	# Rags of smog drifting across the upper sky.
	for drift in 3:
		var x := fposmod(40.0 + drift * 110.0 + (0.0 if reduced_motion else now * (6.0 + drift * 3.0)), 360.0) - 40.0
		Props.stamp(canvas, cloud_puff(Vector2i(26 - drift * 4, 10 - drift), 10 + drift), Vector2(x, 14.0 + drift * 16.0) * TEXEL, TEXEL, Color(1, 1, 1, 0.55))


static func _cloud(size: Vector2i, mirrored: bool) -> Image:
	var picture := Stage.piece("cloud_bank" if size.x > size.y * 1.9 else "cloud_small")
	var image := picture.get_image() if picture != null else null
	if image == null or image.is_empty(): return Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.convert(Image.FORMAT_RGBA8)
	image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	if mirrored: image.flip_x()
	return image
