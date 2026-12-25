extends Control
## The name of the game as two strips of four sticker pictures: SNAP and LAND.
## Each picture flashes, comes up, and then gets its letter written on it with the
## sticker machine's pen. A new part of the day takes all eight again.
const CameraFlash = preload("res://game/ui/camera_flash.gd")
const Paper := preload("res://game/ui/paper_ui.gd")
const PaperMotion := preload("res://game/ui/paper_motion.gd")
const Stamps := preload("res://game/photo/stamp_book.gd")
const Poses := preload("res://game/photo/pose_book.gd")

const WORDS := ["SNAP", "LAND"]
const CELL := Vector2(108, 118)
const GAP := 7.0
const EDGE := 10.0
const FOOT := 24.0
const STRIP := Vector2(CELL.x * 4.0 + GAP * 3.0 + EDGE * 2.0, CELL.y + EDGE + FOOT)
const PHOTO_PAPER := Color("#fffaf2")
const INK := Color("#2c1330")
const DATE := Color("#ff7a2f")
## Pen strokes in 0..1 of a picture. The second value rounds the corners off.
const LETTERS := {
	"S": [[[Vector2(.79, .21), Vector2(.63, .09), Vector2(.42, .08), Vector2(.25, .18), Vector2(.25, .34), Vector2(.42, .46), Vector2(.62, .54), Vector2(.77, .67), Vector2(.74, .84), Vector2(.56, .93), Vector2(.35, .92), Vector2(.18, .80)], true]],
	"N": [[[Vector2(.19, .92), Vector2(.21, .09), Vector2(.77, .91), Vector2(.80, .08)], false]],
	"A": [[[Vector2(.14, .93), Vector2(.49, .08), Vector2(.86, .92)], false], [[Vector2(.29, .65), Vector2(.73, .64)], false]],
	"P": [[[Vector2(.25, .93), Vector2(.23, .10)], false], [[Vector2(.23, .10), Vector2(.52, .07), Vector2(.76, .17), Vector2(.79, .34), Vector2(.64, .50), Vector2(.25, .54)], true]],
	"L": [[[Vector2(.27, .08), Vector2(.24, .90), Vector2(.80, .89)], false]],
	"D": [[[Vector2(.23, .92), Vector2(.22, .09)], false], [[Vector2(.22, .09), Vector2(.52, .11), Vector2(.77, .30), Vector2(.81, .54), Vector2(.69, .78), Vector2(.47, .90), Vector2(.23, .92)], true]],
}
## What stands in the eight pictures at each part of the day: backdrop, a pose of
## the player ("@") or one of the machine's odd guests, and the pen's colour.
const DAY := {
	"dawn": [["sky", "@wave", 0], ["garden", "gull", 1], ["welcome", "@camera", 2], ["candy", "duck", 0], ["harbor", "fish", 1], ["sky", "@shy", 0], ["garden", "cat", 3], ["toy", "robot", 2]],
	"noon": [["harbor", "gull", 1], ["candy", "@cheer", 0], ["toy", "robot", 2], ["sky", "cat", 3], ["garden", "@wave", 1], ["circus", "duck", 0], ["harbor", "octopus", 2], ["candy", "@camera", 3]],
	"dusk": [["welcome", "@camera", 0], ["circus", "cat", 1], ["cinema", "@shy", 2], ["harbor", "gull", 0], ["candy", "octopus", 1], ["welcome", "@cheer", 2], ["hotel", "ghost", 0], ["circus", "duck", 3]],
	"night": [["nightmarket", "cat", 0], ["theatre", "@camera", 1], ["hotel", "ghost", 2], ["cinema", "@cheer", 3], ["nightmarket", "octopus", 1], ["cinema", "robot", 0], ["theatre", "@wave", 2], ["hotel", "fish", 3]],
}
const PENS := {
	"dawn": [Color("#ff6f9c"), Color("#2fb5c0"), Color("#ff9a3d"), Color("#58b85a")],
	"noon": [Color("#ff4f8b"), Color("#1fa8e0"), Color("#ffb01f"), Color("#4fbf4a")],
	"dusk": [Color("#ff5a4f"), Color("#ffb02e"), Color("#d6489c"), Color("#7a5fd0")],
	"night": [Color("#ff4fc0"), Color("#36d6f0"), Color("#ffd23f"), Color("#8f7bff")],
}
const FLASH := 0.34
const WRITE := 0.42
const APART := 0.15
const RETAKE_EVERY := 5.5

var phase := "noon"
var date := "":
	set(value):
		if date == value: return
		date = value
		queue_redraw()
## One row of eight for low windows.
var flat := false:
	set(value):
		flat = value
		queue_redraw()
var _age: Array[float] = []
var _twist: Array[int] = []
var _coming := ""
var _clock := 0.0
var _boil := -1
var _retake := RETAKE_EVERY + 4.0
var _last := -1
var _paths: Dictionary = {}


func _init() -> void:
	name = "TitleName"
	mouse_filter = MOUSE_FILTER_IGNORE
	for index in 8:
		_age.append(99.0)
		_twist.append(0)
	for letter: String in LETTERS:
		var rows: Array = []
		for stroke: Array in LETTERS[letter]: rows.append(_smooth(stroke[0]) if stroke[1] else PackedVector2Array(stroke[0]))
		_paths[letter] = rows


## Extent before `scale`.
func extent() -> Vector2:
	return Vector2(STRIP.x * 2.0 + 16.0, STRIP.y + 14.0) if flat else Vector2(STRIP.x + 40.0, STRIP.y * 2.0 + 14.0)


## Empty paper first, then picture after picture from `delay` seconds on.
func open(part: String, delay := 0.0) -> void:
	phase = part
	_coming = ""
	for index in 8: _age[index] = -delay - index * APART if PaperMotion.enabled() else 99.0
	queue_redraw()


## Another part of the day: every picture is taken again, one after the other.
func turn_to(part: String) -> void:
	if part == phase or part == _coming: return
	if not PaperMotion.enabled():
		phase = part
		queue_redraw()
		return
	_coming = part
	for index in 8: _age[index] = -index * APART * 1.6 - 0.01


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not PaperMotion.enabled(): return
	_clock += delta
	var busy := false
	for index in 8:
		_age[index] += delta
		if _age[index] < FLASH + WRITE + 0.3: busy = true
	if not _coming.is_empty() and _age[7] > FLASH * 0.3:
		phase = _coming
		_coming = ""
	_retake -= delta
	if _retake <= 0.0 and not busy:
		_retake = RETAKE_EVERY
		var pick := (_last + 3 + randi() % 4) % 8
		_last = pick
		_twist[pick] += 1
		_age[pick] = 0.0
		busy = true
	# The pen lines tremble a little, a few times a second.
	var step := int(_clock * 5.0)
	if busy or step != _boil:
		_boil = step
		queue_redraw()


static func _smooth(points: Array) -> PackedVector2Array:
	var made := PackedVector2Array()
	for index in points.size() - 1:
		var a: Vector2 = points[maxi(0, index - 1)]
		var b: Vector2 = points[index]
		var c: Vector2 = points[index + 1]
		var d: Vector2 = points[mini(points.size() - 1, index + 2)]
		for step in 5: made.append(b.cubic_interpolate(c, a, d, step / 5.0))
	made.append(points[-1])
	return made


func _draw() -> void:
	for word in 2:
		var at := Vector2(word * (STRIP.x + 16.0), 6.0 + word * 4.0) if flat else Vector2(4.0 + word * 30.0, 8.0 + word * (STRIP.y + 1.0))
		var lean := (-0.012 if word == 0 else 0.01) if flat else (-0.026 if word == 0 else 0.018)
		_strip(word, Transform2D(lean, at))


func _strip(word: int, place: Transform2D) -> void:
	draw_set_transform_matrix(place * Transform2D(0.0, Vector2(5, 8)))
	draw_rect(Rect2(Vector2.ZERO, STRIP), Color(0.03, 0.02, 0.08, 0.36))
	draw_set_transform_matrix(place)
	draw_rect(Rect2(Vector2.ZERO, STRIP), PHOTO_PAPER)
	draw_rect(Rect2(Vector2(0, STRIP.y - 3.0), Vector2(STRIP.x, 3.0)), Color("#d9cdbb"))
	for slot in 4: _picture(word * 4 + slot, Vector2(EDGE + slot * (CELL.x + GAP), EDGE), WORDS[word][slot], place)
	draw_set_transform_matrix(place)
	var font := Paper.display_font()
	var low := STRIP.y - 7.0
	if word == 0: draw_string(font, Vector2(EDGE + 2.0, low), "把不見的人，一張一張拍回來。", HORIZONTAL_ALIGNMENT_LEFT, STRIP.x - EDGE * 2.0, 14, Color("#7b5a63"))
	else: draw_string(font, Vector2(EDGE, low), date, HORIZONTAL_ALIGNMENT_RIGHT, STRIP.x - EDGE * 2.0 - 2.0, 14, DATE)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _picture(index: int, at: Vector2, letter: String, place: Transform2D) -> void:
	var window := Rect2(at, CELL)
	var age := _age[index]
	draw_rect(window, Color("#241a2c"))
	var part := phase
	if not _coming.is_empty() and age >= 0.0: part = _coming
	# Waiting for its turn: the old picture if there is one, else the empty booth.
	var fresh := age < 0.0 and _coming.is_empty()
	if fresh:
		var curtain := Stamps.art("extra_cover")
		if curtain != null: _cropped(curtain, Rect2(window.position, Vector2(CELL.x, CELL.x * 1.25)), window, Color(0.62, 0.6, 0.66))
		return
	var row: Array = DAY[part][index]
	var twist := _twist[index]
	# A picture comes up out of the dark after its flash.
	var shown := clampf((age - 0.05) / FLASH, 0.0, 1.0) if age >= 0.0 else 1.0
	var tone := Color.WHITE.lerp(Color("#5a3b30"), 1.0 - shown)
	var cloth := Stamps.art("bg_" + str(row[0]))
	if cloth != null: _cropped(cloth, Rect2(window.position - Vector2(0, 8), Vector2(CELL.x, CELL.x * 1.25)), window, tone)
	_guest(str(row[1]), twist, window, tone)
	var written := clampf((age - FLASH) / WRITE, 0.0, 1.0) if age >= 0.0 else 1.0
	_letter(letter, index, window, PENS[part][int(row[2])], written)
	if age >= 0.0 and age < 0.3: CameraFlash.draw(self, window, 1.0 - age / 0.3)
	draw_set_transform_matrix(place)
	draw_rect(window, Color(0.17, 0.08, 0.16, 0.5), false, 1.5)


## Whoever got into the picture: left and right in turn, always behind the letter.
func _guest(who: String, twist: int, window: Rect2, tone: Color) -> void:
	var right := twist % 2 == 0
	if who.begins_with("@"):
		var pose: String = who.substr(1) if twist == 0 else Poses.STUDIO[(twist + who.length()) % Poses.STUDIO.size()]
		var doll := Poses.texture(pose, Progress.appearance, Progress.equipped)
		if doll == null: return
		var tall := 158.0
		var wide := tall * doll.get_width() / doll.get_height()
		_cropped(doll, Rect2(window.position + Vector2(CELL.x * (0.64 if right else 0.36) - wide * 0.5, 14.0), Vector2(wide, tall)), window, tone)
		return
	var art := Stamps.art("extra_" + who)
	if art == null: return
	var grown := art.get_size() * (76.0 / maxf(art.get_width(), art.get_height()))
	_cropped(art, Rect2(window.position + Vector2((CELL.x - grown.x - 2.0) if right else 2.0, CELL.y - grown.y * 0.92), grown), window, tone)


## Draws `art` into `spot`, cut off at the edges of `window`.
func _cropped(art: Texture2D, spot: Rect2, window: Rect2, tone: Color) -> void:
	var seen := spot.intersection(window)
	if seen.size.x <= 0.0 or seen.size.y <= 0.0: return
	var grain := art.get_size() / spot.size
	draw_texture_rect_region(art, seen, Rect2((seen.position - spot.position) * grain, seen.size * grain), tone)


func _letter(letter: String, index: int, window: Rect2, pen: Color, written: float) -> void:
	if written <= 0.0: return
	var strokes: Array = _paths[letter]
	var whole := 0.0
	for stroke: PackedVector2Array in strokes: whole += _length(stroke)
	var made: Array[PackedVector2Array] = []
	var left := whole * written
	for stroke: PackedVector2Array in strokes:
		if left <= 0.0: break
		var line := PackedVector2Array()
		for step in stroke.size():
			var spot := stroke[step]
			if step > 0:
				var reach := stroke[step - 1].distance_to(spot)
				if reach > left:
					spot = stroke[step - 1].lerp(spot, left / reach)
					left = 0.0
				else: left -= reach
			var shake := Vector2(sin(step * 7.1 + _boil * 2.3 + index), cos(step * 5.3 + _boil * 1.7 + index)) * 0.55
			line.append(window.position + Vector2(5, 6) + spot * (CELL - Vector2(10, 12)) + shake)
			if left <= 0.0: break
		made.append(line)
	for pass_index in 4:
		var tone: Color = [INK, Color.WHITE, pen, pen.lerp(Color.WHITE, 0.55)][pass_index]
		var width: float = [29.0, 24.0, 15.0, 3.5][pass_index]
		for line in made:
			var moved := line if pass_index < 3 else _shifted(line, Vector2(-2.6, -2.8))
			# Piece by piece, with a disc on every joint: a pen has no sharp corners.
			for step in range(1, moved.size()): draw_line(moved[step - 1], moved[step], tone, width, true)
			for spot in moved: draw_circle(spot, width * 0.5, tone, true, -1.0, true)


static func _shifted(line: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * line


static func _length(line: PackedVector2Array) -> float:
	var total := 0.0
	for step in range(1, line.size()): total += line[step - 1].distance_to(line[step])
	return total
