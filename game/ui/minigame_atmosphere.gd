extends Control
## The shared air of every minigame, old or new: one grade per region, drifting
## motes, light shafts and soft edges. Outside it is a sunny day (ART-179); only
## the market, the hotel, the theatre and the side jobs keep a cold, dark room.
##
## It sits between the game picture and the HUD and needs nothing from the
## individual game. The grade re-lights whatever the game drew, so a hundred
## separately painted stages read as rooms of the same park, and strong colours
## (the ones a player must tell apart) keep their strength. Feedback lives in minigame_feel.gd; this layer
## only paints the glow it is told to.

const PaperMotion = preload("res://game/ui/paper_motion.gd")
const AIR_SHADER := preload("res://game/ui/minigame_atmosphere.gdshader")

## Every zone's stages are painted in their own light by now, so the grade only binds
## them together; a strong one turned them nearly black.
## Per-zone air: grade (shadow and light tints, how much grey keeps its colour,
## exposure, contrast), motes and shafts. Unknown zones use "welcome". One accent
## per region (art-bible).
const THEMES := {
	"welcome": {"sunny": true, "shadow": Color("#2c4a78"), "light": Color("#fffaf0"), "keep": 1.1, "exposure": 1.02, "contrast": 1.02, "mote": Color("#fff2c8"), "shaft": Color("#fff0c4"), "drift": Vector2(10.0, -5.0), "count": 18},
	"harbor": {"sunny": true, "shadow": Color("#1c4c74"), "light": Color("#fffaf0"), "keep": 1.12, "exposure": 1.04, "contrast": 1.02, "mote": Color("#f2fbff"), "shaft": Color("#fff0c4"), "drift": Vector2(-20.0, -6.0), "count": 18},
	"candy": {"sunny": true, "shadow": Color("#5a3468"), "light": Color("#fff8f6"), "keep": 1.1, "exposure": 1.04, "contrast": 1.02, "mote": Color("#ffd0e2"), "shaft": Color("#ffe6ee"), "drift": Vector2(4.0, -16.0), "count": 24},
	"nightmarket": {"shadow": Color("#161233"), "light": Color("#ffd2ea"), "keep": 0.56, "exposure": 0.84, "contrast": 1.28, "mote": Color("#ff62c0"), "shaft": Color("#ff3fae"), "drift": Vector2(-30.0, 130.0), "count": 32},
	"circus": {"sunny": true, "shadow": Color("#4a3560"), "light": Color("#fffaf2"), "keep": 1.1, "exposure": 1.06, "contrast": 1.02, "mote": Color("#fff2d8"), "shaft": Color("#fff2d8"), "drift": Vector2(-5.0, 8.0), "count": 18},
	"toy": {"sunny": true, "shadow": Color("#3c4668"), "light": Color("#fffaee"), "keep": 1.1, "exposure": 1.06, "contrast": 1.02, "mote": Color("#ffe9b0"), "shaft": Color("#ffeec0"), "drift": Vector2(8.0, -34.0), "count": 22},
	"garden": {"sunny": true, "shadow": Color("#1c5a50"), "light": Color("#fcfff0"), "keep": 1.1, "exposure": 1.06, "contrast": 1.02, "mote": Color("#e4ffd0"), "shaft": Color("#fbffd4"), "drift": Vector2(-5.0, -10.0), "count": 26},
	"hotel": {"shadow": Color("#1a2b2c"), "light": Color("#e2fff8"), "keep": 0.9, "exposure": 1.2, "contrast": 1.02, "mote": Color("#d7efe8"), "shaft": Color("#c6fff0"), "drift": Vector2(3.0, 6.0), "count": 14},
	"sky": {"sunny": true, "shadow": Color("#34588c"), "light": Color("#fffaf0"), "keep": 1.12, "exposure": 1.04, "contrast": 1.02, "mote": Color("#ffffff"), "shaft": Color("#fff0c8"), "drift": Vector2(34.0, -3.0), "count": 18},
	"cinema": {"sunny": true, "shadow": Color("#2c3a70"), "light": Color("#fffaf0"), "keep": 1.04, "exposure": 1.08, "contrast": 1.02, "mote": Color("#ffe9bc"), "shaft": Color("#ffe6b4"), "drift": Vector2(-4.0, -6.0), "count": 16},
	"theatre": {"shadow": Color("#22090d"), "light": Color("#ffc9b8"), "keep": 0.8, "exposure": 1.08, "contrast": 1.08, "mote": Color("#ff6a55"), "shaft": Color("#ff3b30"), "drift": Vector2(-3.0, -8.0), "count": 14},
	"island": {"shadow": Color("#0f1b26"), "light": Color("#fff4e4"), "keep": 0.9, "exposure": 1.0, "contrast": 1.04, "mote": Color("#c7d8dc"), "shaft": Color("#9fc4c9"), "drift": Vector2(-18.0, 40.0), "count": 16},
	# The rebuilt night market paintings are dark already; this keeps their neon and adds rain.
	"blackmarket": {"shadow": Color("#191436"), "light": Color("#ffe3f2"), "keep": 0.94, "exposure": 1.22, "contrast": 1.02, "mote": Color("#ff8fd0"), "shaft": Color("#ff3fae"), "drift": Vector2(-30.0, 130.0), "count": 20},
	# Side jobs are painted dark and cold already, so the air only adds dust and light.
	"job": {"shadow": Color("#1c2f3c"), "light": Color("#fff1dc"), "keep": 0.95, "exposure": 1.3, "contrast": 1.0, "mote": Color("#c7d8dc"), "shaft": Color("#8fb8c4"), "drift": Vector2(-9.0, 12.0), "count": 14},
}
## Light by time of day: [shaft strength, vignette strength, mote alpha].
const PHASE_LIGHT := {
	"dawn": [0.07, 0.42, 0.5],
	"noon": [0.08, 0.38, 0.45],
	"dusk": [0.09, 0.46, 0.55],
	"night": [0.05, 0.52, 0.75],
}
## Out in the sun: how far shadows take the tint, how much the darker half is
## lifted, and what is left of the dark edges. The rest keep the first column's.
const ROOM := {"cast": 0.42, "lift": 0.0, "edge": 1.0}
const SUN := {"cast": 0.16, "lift": 0.35, "edge": 0.35}
## The hour on a sunny district's games. The plaza's twelve colour their own sky.
const SUN_HOURS := {"dawn": Color("#fff0e4"), "noon": Color.WHITE, "dusk": Color("#ffdcc0"), "night": Color("#8494d4")}
const MAX_MOTES := 32

var _air: ColorRect
var _material: ShaderMaterial
var _theme: Dictionary = THEMES["welcome"]
var _mote_alpha := 0.45
var _clock := 0.0
var _flash := 0.0
var _split := 0.0
var _alarm := 0.0
var _dim := 0.0
var _frozen := false
var _reduced_motion := false


func _init() -> void:
	name = "MinigameAtmosphere"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_air = ColorRect.new()
	_air.name = "Air"
	_air.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = ShaderMaterial.new()
	_material.shader = AIR_SHADER
	_air.material = _material
	add_child(_air)
	resized.connect(_sync_aspect)


## Theme the air for a zone ("welcome", "harbor", …) and a time phase.
func configure(zone: String, phase: String, reduced_motion: bool) -> void:
	_theme = THEMES.get(zone, THEMES["welcome"])
	var light: Array = PHASE_LIGHT.get(phase, PHASE_LIGHT["noon"])
	_mote_alpha = float(light[2])
	_reduced_motion = reduced_motion
	_material.set_shader_parameter("shaft_color", _theme["shaft"])
	_material.set_shader_parameter("shaft_strength", float(light[0]))
	var sunny := bool(_theme.get("sunny", false))
	var place: Dictionary = SUN if sunny else ROOM
	_material.set_shader_parameter("vignette_strength", float(light[1]) * float(place["edge"]))
	_material.set_shader_parameter("cast", float(place["cast"]))
	_material.set_shader_parameter("lift", float(place["lift"]))
	_material.set_shader_parameter("hour", SUN_HOURS.get(phase, Color.WHITE) if sunny and zone != "welcome" else Color.WHITE)
	_material.set_shader_parameter("shadow_tint", _theme["shadow"])
	_material.set_shader_parameter("light_tint", _theme["light"])
	_material.set_shader_parameter("keep_color", float(_theme["keep"]))
	_material.set_shader_parameter("exposure", float(_theme["exposure"]))
	_material.set_shader_parameter("contrast", float(_theme["contrast"]))
	reset()


## Clear the running glow (new round, retry).
func reset() -> void:
	show_feedback(Color.WHITE, 0.0, 0.0, 0.0)
	set_dim(0.0)
	_sync_aspect()
	queue_redraw()


## Freeze while the round is paused or over.
func set_frozen(value: bool) -> void:
	_frozen = value


## The glow, colour tearing and last-seconds alarm that minigame_feel.gd wants
## on the picture this frame.
func show_feedback(color: Color, flash: float, split: float, alarm: float) -> void:
	if flash == _flash and split == _split and alarm == _alarm: return
	_flash = flash
	_split = split
	_alarm = alarm
	_material.set_shader_parameter("flash_color", color)
	_material.set_shader_parameter("flash_amount", flash)
	_material.set_shader_parameter("split", split)
	_material.set_shader_parameter("alarm", alarm)


## Take the lights down (0 full, 1 nearly out) without hiding the middle.
func set_dim(amount: float) -> void:
	if amount == _dim: return
	_dim = amount
	_material.set_shader_parameter("dim", amount)


func _sync_aspect() -> void:
	_material.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))


func _process(delta: float) -> void:
	if _frozen or _reduced_motion or not PaperMotion.enabled(): return
	_clock += clampf(delta, 0.0, 0.1)
	_material.set_shader_parameter("clock", _clock)
	queue_redraw()


func _draw() -> void:
	if not PaperMotion.has_display():
		return
	var mote_color: Color = _theme["mote"]
	var drift: Vector2 = _theme["drift"]
	var count := mini(int(_theme["count"]), MAX_MOTES)
	var area := size
	if area.x < 1.0 or area.y < 1.0:
		return
	for index in count:
		var key := float(index) * 12.9898
		var start := Vector2(fposmod(sin(key) * 43758.5453, 1.0), fposmod(sin(key * 1.7) * 24634.6345, 1.0)) * area
		var wobble := Vector2(sin(_clock * 0.7 + key), cos(_clock * 0.5 + key * 1.3)) * 9.0
		var point := (start + drift * _clock + wobble).posmodv(area)
		var twinkle := 0.55 + 0.45 * sin(_clock * 1.6 + key * 2.1)
		var side := 2.0 + float(index % 3)
		# Fast air is rain and ash: it draws as short streaks along its fall.
		var length := maxf(side, absf(drift.y) * 0.16)
		draw_rect(Rect2(point.floor(), Vector2(2.0 if length > side else side, length)), Color(mote_color, _mote_alpha * twinkle * (0.34 if length > side else 0.6)))
