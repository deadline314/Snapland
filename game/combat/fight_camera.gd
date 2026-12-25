extends Node
## Keeps one picture of a boss fight: the best moment so far. It looks at the
## same arena as the player, a second lens for a single frame, so the screen
## never blinks and nothing that only helps the player is in the picture.
## The picture stays on the graphics card until the fight is won; reading it back
## or writing it down in the middle of a fight would be felt.

const FINISH = preload("res://game/combat/stage/finish.gdshader")
const Quality = preload("res://game/combat/combat_quality.gd")
## Viewfinders and the warnings on the floor are drawn on this layer: they are
## for the player, the camera does not see them.
const HELP_LAYER := 1 << 12
## Sparks, dust and the star of the flash. A shutter leaves them out: the star
## sits right between the two people the picture is about.
const BITS_LAYER := 1 << 13
## Ticks into a finisher. A moment later the boss is only a white shape coming
## apart, so the picture is taken while he still kneels there.
const FINISHER_TICKS := {"evidence": 16, "dismantle": 30}
const SIZE := Vector2i(1280, 720)
const FOV := 25.0
const PITCH := deg_to_rad(20.0)
const NEAREST := 7.0
const FARTHEST := 15.6
## The sticker machine prints a tall piece out of the middle, this wide for its height.
const STICKER := 0.8
## Metres seen from one metre away, top to bottom.
const TALL := 0.4434

## From nothing to the best there is.
enum Moment { NONE, FELLED, LAST_BLOW, SHUTTER, BOSS_SHUTTER, WITNESS, CAUGHT }

var moment := Moment.NONE
## Where the two stand in the picture: a 4:3 piece close around them, in pixels.
var focus := Rect2(160, 0, 960, 720)

var _lens: SubViewport
var _eye: Camera3D
var _print: SubViewport
var _wanted := Moment.NONE
## Finisher the picture waits for, or "".
var _waits := ""
var _at := Vector3.ZERO
var _height := 0.0
var _radius := 0.0


## `view` draws the arena, `skin` is how the screen finishes it.
func build(view: SubViewport, skin: ShaderMaterial, level: String) -> void:
	name = "FightCamera"
	_lens = SubViewport.new()
	_lens.size = SIZE
	_lens.world_3d = view.find_world_3d()
	_lens.msaa_3d = view.msaa_3d
	_lens.handle_input_locally = false
	_lens.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_lens.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_lens.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	add_child(_lens)
	_eye = Camera3D.new()
	_eye.fov = FOV
	_eye.near = 1.0
	_eye.far = 60.0
	_eye.cull_mask &= ~HELP_LAYER
	_lens.add_child(_eye)
	_print = SubViewport.new()
	_print.size = SIZE
	_print.disable_3d = true
	_print.handle_input_locally = false
	_print.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_print)
	# The same colours as the screen, without the flash, the red edges, the black
	# bars and the grain that come and go over it.
	var finish := ShaderMaterial.new()
	finish.shader = FINISH
	for key: String in ["shade", "sheen"]: finish.set_shader_parameter(key, skin.get_shader_parameter(key))
	finish.set_shader_parameter("view", _lens.get_texture())
	finish.set_shader_parameter("soft", bool(Quality.profile(level).soft))
	finish.set_shader_parameter("vignette", 0.35)
	finish.set_shader_parameter("grain", 0.0)
	var sheet := TextureRect.new()
	sheet.texture = _lens.get_texture()
	sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sheet.size = SIZE
	sheet.material = finish
	_print.add_child(sheet)


## One picture behind the closed curtain, so the first real one costs no more
## than the rest.
func rehearse() -> void:
	_frame(Vector3.ZERO, Vector3(1.6, 0, 0), 8.0)
	_take()
	_print.render_target_update_mode = SubViewport.UPDATE_ONCE


## A new try has its own best moment.
func forget() -> void:
	moment = Moment.NONE
	_wanted = Moment.NONE
	_waits = ""


## Looks for something worth a picture; `snap` takes it once this frame's
## fighters stand where they belong.
func watch(events: Array[Dictionary], foes: Array) -> void:
	var frozen: Dictionary = {}
	for event in events:
		if bool(event.get("practice", false)): continue
		var foe := _foe(event, foes)
		match str(event.kind):
			"frozen":
				if frozen.is_empty() or foe.boss: frozen = foe
			"shutter_perfect":
				if not frozen.is_empty(): _want(Moment.BOSS_SHUTTER if frozen.boss else Moment.SHUTTER, frozen)
			"critical":
				if foe.boss: _want(Moment.FELLED, foe)
			"finisher":
				# One he survives only counts when it is a picture of him.
				if not foe.boss: continue
				if event.finisher == "evidence": _want(Moment.CAUGHT if foe.beaten else Moment.WITNESS, foe, "evidence")
				elif foe.beaten: _want(Moment.LAST_BLOW, foe, "dismantle")


func _foe(event: Dictionary, foes: Array) -> Dictionary:
	for foe: Object in foes:
		if foe.id == event.get("id", -1): return {"boss": foe.boss(), "beaten": foe.state == foe.State.CRITICAL, "at": foe.pos, "height": foe.height, "radius": foe.radius}
	return {"boss": false}


func _want(which: Moment, foe: Dictionary, waits := "") -> void:
	if which <= moment or which <= _wanted: return
	_wanted = which
	_waits = waits
	_at = foe.at
	_height = foe.height
	_radius = foe.radius


func snap(hero: Object, half_width: float) -> void:
	if _wanted == Moment.NONE: return
	if not _waits.is_empty():
		if hero.state != hero.State.FINISH:
			# It never came to it; the picture from before stays.
			_wanted = Moment.NONE
			_waits = ""
			return
		if hero.t < int(FINISHER_TICKS[_waits]): return
	moment = _wanted
	_wanted = Moment.NONE
	_waits = ""
	_eye.set_cull_mask_value(14, moment not in [Moment.SHUTTER, Moment.BOSS_SHUTTER])
	_frame(hero.pos, _at, half_width)
	_take()


## Both of them in the picture, with so much room that a sticker cut out of the
## middle still has both.
func _frame(hero: Vector3, foe: Vector3, half_width: float) -> void:
	var left := minf(hero.x - 0.8, foe.x - _radius - 0.3)
	var right := maxf(hero.x + 0.8, foe.x + _radius + 0.3)
	var top := maxf(foe.y + _height, hero.y + 2.0)
	var close := clampf(maxf((right - left) / (TALL * 1.3), (top + 0.7) / TALL), NEAREST, FARTHEST)
	var distance := clampf((right - left) / (TALL * STICKER), close, FARTHEST)
	# Never past the end of the painted room.
	var limit := maxf(0.0, half_width + 1.1 - distance * TALL * SIZE.x / SIZE.y * 0.5)
	var middle := Vector3(clampf((left + right) * 0.5, -limit, limit), top * 0.5, (hero.z + foe.z) * 0.5)
	var piece := Vector2(SIZE.y * 4.0 / 3.0, SIZE.y) * close / distance
	var aside := ((left + right) * 0.5 - middle.x) * SIZE.y / (TALL * distance)
	focus = Rect2(clampf((SIZE.x - piece.x) * 0.5 + aside, 0.0, SIZE.x - piece.x), (SIZE.y - piece.y) * 0.5, piece.x, piece.y)
	_eye.position = middle + Vector3(0, sin(PITCH), cos(PITCH)) * distance
	_eye.rotation = Vector3(-PITCH, 0, 0)


func _take() -> void:
	_lens.render_target_update_mode = SubViewport.UPDATE_ONCE


## The kept picture as an image, or null when there is none.
func develop() -> Image:
	if moment == Moment.NONE: return null
	if DisplayServer.get_name() == "headless": return Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	_print.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var picture := _print.get_texture().get_image() if is_inside_tree() else null
	return picture if picture != null and not picture.is_empty() else null
