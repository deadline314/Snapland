extends Control
## What the outside sees of the staff photograph: the broadcast is still on, more
## and more people are watching, and they write what comes to their mind. The people
## of the park talk about these comments afterwards (first_park_story.json), so the
## words here and there belong together.
signal posted
const Paper := preload("res://game/ui/paper_ui.gd")
const FRAME := Vector2(1280, 720)
const COMMENTS := [
	"你們的電話一直在響耶。",
	"右邊那個穿披風的是誰？",
	"紅色那隻好可愛！",
	"請問門票一張多少錢？",
	"你們那邊停車方便嗎？",
	"我也想去，現在還有船嗎？",
]
const FIRST := 0.7
const EVERY := 1.25
const KEPT := 4
const ARRIVING := 0.28
## People watching: from just under forty thousand, fast at first and then slower.
const WATCHING := 39418
const RUSH := 4300.0
const RUSH_SECONDS := 6.0
const LATE := 1500.0
const LATE_SECONDS := 90.0
const COUNT_EVERY := 0.22
## Long enough for everything that is going to happen.
const SETTLED := 600.0
const TYPE := 27
const LEAST_TYPE := 15.0
const EDGE := 26.0
const PLATE := Color(0.05, 0.04, 0.09, 0.74)

var watching := WATCHING
var shown := 0
var _clock := 0.0
var _wait := 0.0
var _plate := StyleBoxFlat.new()
var _tag := StyleBoxFlat.new()


func _init() -> void:
	name = "LiveView"
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_plate.bg_color = PLATE
	_tag.bg_color = Paper.GOLD
	hide()
	set_process(false)


## The picture goes out. Asked for again it simply goes on.
func open() -> void:
	if visible: return
	_clock = 0.0
	_wait = 0.0
	shown = 0
	watching = WATCHING
	show()
	if Paper.reduced_motion():
		_clock = SETTLED
		shown = COMMENTS.size()
		watching = crowd(SETTLED)
	set_process(not Paper.reduced_motion())
	queue_redraw()


func close() -> void:
	hide()
	set_process(false)


static func crowd(seconds: float) -> int:
	return WATCHING + int(RUSH * (1.0 - exp(-seconds / RUSH_SECONDS)) + LATE * (1.0 - exp(-seconds / LATE_SECONDS)))


func _process(delta: float) -> void:
	_clock += minf(delta, 0.1)
	_wait -= minf(delta, 0.1)
	if _wait <= 0.0:
		_wait = COUNT_EVERY
		watching = crowd(_clock)
	var due := clampi(int((_clock - FIRST) / EVERY) + 1, 0, COMMENTS.size()) if _clock >= FIRST else 0
	if due > shown:
		shown = due
		posted.emit()
	queue_redraw()


static func grouped(number: int) -> String:
	return "%d,%03d" % [number / 1000, number % 1000]


func _draw() -> void:
	if size.x < 8.0: return
	var unit := size.x / FRAME.x
	var type := int(clampf(LEAST_TYPE / (unit * Paper.physical_scale(self)), TYPE, 46.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
	var font := Paper.font()
	var tall := type * 1.62
	for box: StyleBoxFlat in [_plate, _tag]: box.set_corner_radius_all(int(type * 0.42))
	var top := Rect2(EDGE, EDGE, _wide(font, "直播中", type) + type * 1.0, tall)
	var words := "%s 人在看" % grouped(watching)
	draw_style_box(_plate, Rect2(top.position, Vector2(top.size.x + _wide(font, "00,000 人在看", type) + type * 1.3, tall)))
	draw_style_box(_tag, top)
	_write(font, top.position + Vector2(type * 0.5, 0), "直播中", type, Paper.ON_ACCENT)
	_write(font, Vector2(top.end.x + type * 0.6, top.position.y), words, type, Color.WHITE)
	# The newest line is at the bottom and pushes the others up.
	var fresh := 1.0 if shown == 0 else clampf((_clock - FIRST - EVERY * (shown - 1)) / ARRIVING, 0.0, 1.0)
	fresh = 1.0 - pow(1.0 - fresh, 2.0)
	var step := tall + 8.0
	for back in mini(shown, KEPT + 1):
		var y := FRAME.y - EDGE - tall - step * (back - (1.0 - fresh) * minf(back, 1.0)) + (step * (1.0 - fresh) if back == 0 else 0.0)
		if back > 1: y = FRAME.y - EDGE - tall - step * (back - 1.0 + fresh)
		var ink := fresh if back == 0 else (1.0 - fresh if back == KEPT else 1.0)
		if ink <= 0.0: continue
		var text: String = COMMENTS[shown - 1 - back]
		_plate.bg_color = Color(PLATE, PLATE.a * ink)
		draw_style_box(_plate, Rect2(EDGE, y, _wide(font, text, type) + type * 1.1, tall))
		_write(font, Vector2(EDGE + type * 0.55, y), text, type, Color(1, 1, 1, ink))
	_plate.bg_color = PLATE


func _wide(font: Font, text: String, type: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x


func _write(font: Font, at: Vector2, text: String, type: int, tone: Color) -> void:
	var middle := type * 0.81 + (font.get_ascent(type) - font.get_descent(type)) * 0.5
	draw_string(font, at + Vector2(0, middle), text, HORIZONTAL_ALIGNMENT_LEFT, -1, type, tone)
