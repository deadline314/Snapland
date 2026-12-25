extends ColorRect
## The light that slides over a sticker printed on glossy paper. It lies over the
## picture on the screen only: the saved file never has it.

const LIGHT := preload("res://game/photo/foil_sheen.gdshader")
const SECONDS := 1.15
## The rest between two passes while a print is held up close.
const REST := 2.6

## With reduced motion the band stands still across the middle.
var still := false
var _run: Tween


## Lay the light over a TextureRect that keeps its picture whole and centred.
static func over(picture: TextureRect, stands := false) -> ColorRect:
	var sheen: ColorRect = (load("res://game/photo/foil_sheen.gd") as GDScript).new()
	sheen.still = stands
	picture.add_child(sheen)
	var fit := func() -> void:
		if picture.texture == null: return
		var own := picture.texture.get_size()
		var drawn := own * minf(picture.size.x / own.x, picture.size.y / own.y)
		sheen.lay(Rect2((picture.size - drawn) * 0.5, drawn))
	picture.resized.connect(fit)
	fit.call()
	return sheen


func _init() -> void:
	name = "FoilSheen"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = LIGHT
	material = paint


func _ready() -> void:
	_at(0.5 if still else 0.0)
	(material as ShaderMaterial).set_shader_parameter("strength", 0.75 if still else 1.0)


func lay(place: Rect2) -> void:
	position = place.position
	size = place.size
	if place.size.y > 0.0: (material as ShaderMaterial).set_shader_parameter("ratio", place.size.x / place.size.y)


## Once across, or again and again with a rest between.
func play(again := false) -> void:
	if still or not is_inside_tree(): return
	if _run != null: _run.kill()
	_at(0.0)
	_run = create_tween()
	if again: _run.set_loops()
	_run.tween_method(_at, 0.0, 1.0, SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if again: _run.tween_interval(REST)


func glide() -> float:
	return float((material as ShaderMaterial).get_shader_parameter("glide"))


func _at(share: float) -> void:
	(material as ShaderMaterial).set_shader_parameter("glide", share)
