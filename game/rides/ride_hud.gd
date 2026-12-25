extends Control
## What the screen shows during a ride: the strip of four prints filling up, the
## countdown to the next flash, and the four poses on the direction keys.
const CameraFlash = preload("res://game/ui/camera_flash.gd")
const Paper := preload("res://game/ui/paper_ui.gd")
const Keys := preload("res://game/ui/input_prompts.gd")
const Poses := preload("res://game/photo/pose_book.gd")
const KEYS := [["cheer", Vector2(0, -1)], ["wave", Vector2(-1, 0)], ["camera", Vector2(1, 0)], ["duck", Vector2(0, 1)]]
const CELL := Vector2(112, 140)
const INK := Color("#1b1a1d")
const CREAM := Color("#f6efdf")
## The next cell while it shows what the camera sees, and how long a fresh print
## stays that large.
const LIVE := Vector2(232, 290)
const STAY := 0.9
const GROW := 0.26

var title := ""
var tint := Color("#ffc46b")
var left := INF
var pose := ""
var prints: Array = []
var _flash := 0.0
var _pop := 0.0
var _age := 0.0
var _dolls: Dictionary = {}
var _live: Texture2D
var _live_row := -1
var _grown: Array[float] = []
## Words under the four dolls: with the keyboard, with a pad.
var asks := ["閃光前按方向鍵擺姿勢", "閃光前推左搖桿擺姿勢"]
var leaves := ["Esc 下車", "Menu 下車"]


func _init() -> void:
	name = "RideHud"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func begin(row: Dictionary, count: int) -> void:
	title = str(row.name)
	tint = row.tint
	prints.resize(count)
	_grown.resize(count)
	_grown.fill(0.0)
	for index in count: prints[index] = {}
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for pair: Array in KEYS: _dolls[pair[0]] = Poses.texture(pair[0], _save().appearance, _save().equipped)


## Looked up by path: the park also runs in tools that have no autoload names.
func _save() -> Node:
	return get_node("/root/Progress")


func tick(seconds: float, held: String) -> void:
	left = seconds
	pose = held


## The cell `row` shows `picture` as it changes; -1 when nobody is about to flash.
func preview(row: int, picture: Texture2D) -> void:
	_live_row = row
	_live = picture


func posed(id: String) -> void:
	pose = id
	_pop = 1.0


func flash(shot: int) -> void:
	_flash = 1.0
	prints[shot] = {"age": 0.0}


func develop(shot: int, picture: Texture2D, haunted: bool) -> void:
	prints[shot] = {"picture": picture, "age": 0.0, "guest": haunted}


func _process(delta: float) -> void:
	_age += delta
	_flash = maxf(0.0, _flash - delta * 2.6)
	_pop = maxf(0.0, _pop - delta * 4.0)
	for row: Dictionary in prints:
		if row.has("age"): row.age += delta
	for index in _grown.size():
		var fresh: bool = _live_row < 0 and _grown[index] > 0.0 and float(prints[index].get("age", INF)) < STAY
		var wanted := 1.0 if index == _live_row or fresh else 0.0
		_grown[index] = wanted if _calm() else move_toward(_grown[index], wanted, delta / GROW)
	queue_redraw()


func _draw() -> void:
	var font := Paper.font()
	var enter := 1.0 - pow(1.0 - clampf(_age / 0.5, 0.0, 1.0), 3.0)
	_strip(font, enter)
	for index in _grown.size():
		if _grown[index] > 0.0: _held_up(index, enter)
	_poses(font, enter)
	if left <= 3.2: _countdown(font)
	CameraFlash.draw(self, Rect2(Vector2.ZERO, size), _flash * _flash, bool(_save().settings.get("reduced_motion", false)))


## The print, hanging at the right edge and swaying a little.
func _strip(font: Font, enter: float) -> void:
	var tall := _tall()
	draw_set_transform_matrix(_hangs(enter))
	var sheet := Rect2(0, 0, CELL.x + 24.0, tall)
	draw_rect(sheet.grow(2).abs(), Color(0, 0, 0, 0.0))
	draw_rect(Rect2(sheet.position + Vector2(5, 8), sheet.size), Color(0, 0, 0, 0.4))
	draw_rect(sheet, CREAM)
	for index in prints.size():
		var cell := Rect2(Vector2(12, 12 + index * (CELL.y + 10.0)), CELL)
		draw_rect(cell, INK)
		var row: Dictionary = prints[index]
		if row.has("picture"):
			draw_texture_rect(row.picture, cell, false)
			# It comes up out of white, like a print does.
			draw_rect(cell, Color(CREAM, clampf(1.0 - row.age / 0.9, 0.0, 1.0)))
		elif row.has("age"): draw_rect(cell, CREAM)
		else: draw_string(font, cell.position + Vector2(0, cell.size.y * 0.5 + 12), str(index + 1), HORIZONTAL_ALIGNMENT_CENTER, cell.size.x, 34, Color(CREAM, 0.22))
	draw_string(font, Vector2(0, tall - 16), title, HORIZONTAL_ALIGNMENT_CENTER, sheet.size.x, 22, Color("#7a2f3f"))
	draw_set_transform(Vector2.ZERO)


func _tall() -> float:
	return CELL.y * prints.size() + 10.0 * (prints.size() - 1) + 24.0 + 40.0


func _hangs(enter: float) -> Transform2D:
	var scaled := minf(1.0, (size.y - 60.0) / _tall())
	return Transform2D(deg_to_rad(1.6 + sin(_age * 0.9) * 0.4), Vector2.ONE * scaled, 0.0, Vector2(size.x - (CELL.x + 24.0) * scaled * enter - 30.0 * enter, 24.0))


## Where cell `index` is while it is `share` of the way out of the strip.
func held_place(index: int, share: float, enter := 1.0) -> Transform2D:
	var strip := _hangs(enter)
	var cell := strip * Vector2(12.0 + CELL.x * 0.5, 12.0 + index * (CELL.y + 10.0) + CELL.y * 0.5)
	var out := Vector2(strip.origin.x - 46.0 - LIVE.x * 0.5, clampf(cell.y, LIVE.y * 0.5 + 30.0, size.y - LIVE.y * 0.5 - 44.0))
	var ease := smoothstep(0.0, 1.0, share)
	var small := CELL.x * strip.get_scale().x / LIVE.x
	return Transform2D(lerpf(strip.get_rotation(), deg_to_rad(-1.4), ease), Vector2.ONE * lerpf(small, 1.0, ease), 0.0, cell.lerp(out, ease))


## The next print large, first as the camera sees it, then as it came out.
func _held_up(index: int, enter: float) -> void:
	draw_set_transform_matrix(held_place(index, _grown[index], enter))
	var picture := Rect2(LIVE * -0.5, LIVE)
	draw_rect(Rect2(picture.position + Vector2(-5, -3), LIVE + Vector2(24, 26)), Color(0, 0, 0, 0.38))
	draw_rect(picture.grow(12.0), CREAM)
	var row: Dictionary = prints[index]
	if row.has("picture"):
		draw_texture_rect(row.picture, picture, false)
		draw_rect(picture, Color(CREAM, clampf(1.0 - row.age / 0.6, 0.0, 1.0)))
	elif row.has("age"): draw_rect(picture, CREAM)
	else:
		draw_rect(picture, INK)
		if _live != null: draw_texture_rect(_live, picture, false)
		# The small red lamp of a camera that is looking.
		var lamp := picture.position + Vector2(18, 18)
		draw_circle(lamp, 8.0, Color(0, 0, 0, 0.45), true, -1.0, true)
		draw_circle(lamp, 5.5, Color("#ff4a3d", 1.0 if _calm() else 0.7 + 0.3 * sin(_age * 7.0)), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


func _calm() -> bool:
	return bool(_save().settings.get("reduced_motion", false))


## Four little die-cut dolls round a pad: what each key makes you do.
func _poses(font: Font, enter: float) -> void:
	var middle := Vector2(150, size.y - 176 + (1.0 - enter) * 320.0)
	for pair: Array in KEYS:
		var id: String = pair[0]
		var at: Vector2 = middle + (pair[1] as Vector2) * Vector2(84, 74)
		var on := id == pose
		var ready := left <= 2.2 and pose in ["", "plain"]
		var big := 1.0 + (0.22 * _pop + 0.14 if on else 0.0) + (0.04 * sin(_age * 9.0) if ready else 0.0)
		var round := 40.0 * big
		draw_circle(at + Vector2(2, 5), round, Color(0, 0, 0, 0.42))
		draw_circle(at, round, Color.WHITE if on or ready else Color("#b9b4aa"))
		draw_circle(at, round - 5.0, tint if on else Color("#2b3a44") if ready else Color("#232b30"))
		var doll: Texture2D = _dolls.get(id)
		if doll != null:
			# Head and shoulders are enough to tell the poses apart.
			var source := Rect2(doll.get_width() * 0.12, doll.get_height() * 0.06, doll.get_width() * 0.76, doll.get_width() * 0.76)
			draw_texture_rect_region(doll, Rect2(at - Vector2(round, round) * 0.86, Vector2(round, round) * 1.72), source, Color.WHITE if on or ready else Color(0.62, 0.66, 0.7))
	for pair: Array in KEYS:
		var tip: Vector2 = middle + (pair[1] as Vector2) * 20.0
		var side := (pair[1] as Vector2).orthogonal() * 7.0
		draw_colored_polygon(PackedVector2Array([tip + (pair[1] as Vector2) * 10.0, tip + side, tip - side]), Color(1, 1, 1, 0.75))
	var hint: String = Keys.pick(asks[0], asks[1]) if pose in ["", "plain"] else str(Poses.POSES[pose][0]) + "！"
	_shadowed(font, Vector2(40, size.y - 24 + (1.0 - enter) * 60.0), hint, 21, CREAM)
	_shadowed(font, Vector2(260, size.y - 24 + (1.0 - enter) * 60.0), Keys.pick(leaves[0], leaves[1]), 17, Color(CREAM, 0.7))


func _countdown(font: Font) -> void:
	var at := Vector2(size.x * 0.5 - 40.0, 96)
	var whole := ceili(left)
	var part := 1.0 - (whole - left)
	draw_circle(at + Vector2(0, 5), 52.0, Color(0, 0, 0, 0.4))
	draw_circle(at, 52.0, Color.WHITE)
	draw_circle(at, 45.0, Color("#c93b4a"))
	draw_arc(at, 48.5, -PI * 0.5, -PI * 0.5 + TAU * part, 40, tint, 7.0, true)
	var tall := roundi(50.0 + 16.0 * part)
	draw_string(font, at + Vector2(-60, tall * 0.36), str(whole), HORIZONTAL_ALIGNMENT_CENTER, 120, tall, Color.WHITE)


func _shadowed(font: Font, at: Vector2, words: String, points: int, color: Color) -> void:
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 7, Color(0, 0, 0, 0.72))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)
