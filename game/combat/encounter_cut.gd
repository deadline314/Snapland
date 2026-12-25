extends Control
## The cut between the island and a fight. Going in: shutter, the frame becomes
## a print, the print burns open from the walker outwards. Coming back: the last
## frame of the fight becomes a print and drops out of the way.
## Blocks every key while it plays, so nothing reaches the island underneath.

signal opened
signal closed

const CameraFlash = preload("res://game/ui/camera_flash.gd")
const BURN := preload("res://game/combat/stage/photo_burn.gdshader")
const SNAP := 0.07
const HOLD := 0.27
const BURN_SECONDS := 0.62
## The player may act a little before the last corner has burnt.
const HANDOVER := 0.78
const HOME_SECONDS := 0.5

enum Mode { IDLE, FREEZE, BURNING, HOME }

var mode := Mode.IDLE
var skin := ShaderMaterial.new()
var plate := ColorRect.new()
## Set false by the caller while the arena is still loading: the print holds.
var arena_ready := false
var _time := 0.0
var _told := false
var _quick := false


func _init() -> void:
	name = "EncounterCut"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	skin.shader = BURN
	plate.material = skin
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)
	hide()


func busy() -> bool:
	return mode != Mode.IDLE


func _load_picture(picture: Image) -> void:
	skin.set_shader_parameter("paint", ImageTexture.create_from_image(picture))
	skin.set_shader_parameter("aspect", size.x / maxf(1.0, size.y))


## `at` is the walker on screen, 0..1. `quick` skips the show (setting or reduced motion).
func freeze(picture: Image, at: Vector2, quick: bool) -> void:
	_load_picture(picture)
	skin.set_shader_parameter("centre", at)
	for key: String in ["print", "open", "table_clear"]: skin.set_shader_parameter(key, 0.0)
	skin.set_shader_parameter("size", 1.0)
	skin.set_shader_parameter("shift", Vector2.ZERO)
	skin.set_shader_parameter("tilt", -0.035)
	skin.set_shader_parameter("white", CameraFlash.wash(1.0, quick))
	arena_ready = false
	_quick = quick
	_time = 0.0
	_told = false
	mode = Mode.FREEZE
	show()


func go_home(picture: Image, won: bool, quick: bool) -> void:
	_load_picture(picture)
	skin.set_shader_parameter("open", 0.0)
	skin.set_shader_parameter("white", 0.0)
	skin.set_shader_parameter("tilt", 0.05 if won else -0.09)
	skin.set_shader_parameter("table_clear", 1.0)
	_quick = quick
	_time = 0.0
	mode = Mode.HOME
	show()


func _process(delta: float) -> void:
	if mode == Mode.IDLE: return
	_time += minf(delta, 0.05)
	match mode:
		Mode.FREEZE:
			skin.set_shader_parameter("white", CameraFlash.wash(1.0 - (_time - SNAP) / 0.12, _quick))
			skin.set_shader_parameter("print", 0.0 if _quick else ease(clampf((_time - SNAP) / 0.16, 0.0, 1.0), 0.35))
			if arena_ready and (_quick or _time >= SNAP + HOLD):
				_time = 0.0
				mode = Mode.BURNING
		Mode.BURNING:
			var share := clampf(_time / (0.12 if _quick else BURN_SECONDS), 0.0, 1.0)
			skin.set_shader_parameter("open", share * share * 0.55 + share * 0.45)
			if share >= HANDOVER and not _told:
				_told = true
				opened.emit()
			if share >= 1.0: _rest()
		Mode.HOME:
			var share := clampf(_time / (0.1 if _quick else HOME_SECONDS), 0.0, 1.0)
			skin.set_shader_parameter("print", 1.0 if not _quick else 0.0)
			skin.set_shader_parameter("size", lerpf(1.0, 0.16, ease(share, 2.4)))
			skin.set_shader_parameter("shift", Vector2(-0.42, 0.62) * ease(share, 3.0))
			if share >= 1.0:
				_rest()
				closed.emit()


func _rest() -> void:
	mode = Mode.IDLE
	hide()
	skin.set_shader_parameter("paint", null)


func _input(event: InputEvent) -> void:
	if busy() and not event is InputEventMouseMotion and mode != Mode.BURNING: get_viewport().set_input_as_handled()
