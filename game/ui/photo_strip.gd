extends Control
## The one thing every minigame shares: the round is a strip of four pictures, and
## somebody who was struck off the list is in it. The better the round goes, the
## clearer they get; whoever is back already keeps the player company in the frames.
## design/08-photo-park/one-strip.md. Only a picture: the session tells it everything.
const CameraFlash = preload("res://game/ui/camera_flash.gd")
const Homecomers := preload("res://game/world/homecomers.gd")
const Paper := preload("res://game/ui/paper_ui.gd")

const SLOTS := 4
const FRAME := Vector2(45, 62)
const GAP := 4.0
const EDGE := 7.0
const SIZE := Vector2(FRAME.x * SLOTS + GAP * (SLOTS - 1) + EDGE * 2.0, FRAME.y + 20.0)
const CELLS := ["look", "walk", "own", "pose"]
## Screen pixels for one of the figure's own; whole numbers keep it crisp.
const PAPER_FACE := Color("#e9dfc8")
const PAPER_EDGE := Color("#8e7f63")
const EMPTY := Color("#1b2228")
const LIT := Color("#39505a")
const NOBODY := Color("#39454d")
const HIT_SECONDS := 0.55
const FLASH_SECONDS := 0.5

var who := ""
## Back already: they play along instead of being looked for.
var home := false
var reduced_motion := false
## 0..4: how much of the strip shows them.
var fill := 0.0
var frame := 0
## 0..1 of the running frame that is over.
var share := 0.0
## An open-ended run: rolls left, or -1 for an ordinary round.
var films := -1
var kept := 0
var _cells: Dictionary = {}
var _age := 0.0
var _hit := 9.0
var _shock := 9.0
var _flashed := 9.0
var _shown := 0.0
var _taken: Array[bool] = []


func _init() -> void:
	name = "PhotoStrip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = SIZE


## Whose strip this is; "" leaves the frames to nobody.
func open(id: String, is_home: bool) -> void:
	who = id
	home = is_home
	_cells.clear()
	for cell: String in CELLS + ["pass"]:
		var made := Homecomers.portrait(id, cell) if not id.is_empty() else []
		if not made.is_empty(): _cells[cell] = made
	restart()


func restart() -> void:
	fill = 0.0
	_shown = 0.0
	frame = 0
	share = 0.0
	kept = 0
	_taken.clear()
	_hit = 9.0
	_shock = 9.0
	_flashed = 9.0
	queue_redraw()


func scored() -> void:
	_hit = 0.0


func missed() -> void:
	_shock = 0.0


## The flash at the end of a frame. `good` is false when a roll went to waste.
func snap(good := true) -> void:
	_taken.append(good)
	_flashed = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	_age += delta
	_hit += delta
	_shock += delta
	_flashed += delta
	_shown = fill if reduced_motion else lerpf(_shown, fill, 1.0 - exp(-delta * 7.0))
	queue_redraw()


func _draw() -> void:
	var tilt := 0.0
	if not reduced_motion and _flashed < 0.3: tilt = sin(_flashed * 40.0) * 0.012 * (1.0 - _flashed / 0.3)
	draw_set_transform(Vector2.ZERO, tilt)
	draw_rect(Rect2(Vector2(3, 4), SIZE), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(Vector2.ZERO, SIZE), PAPER_FACE)
	draw_rect(Rect2(Vector2(0, SIZE.y - 3), Vector2(SIZE.x, 3)), PAPER_EDGE)
	for hole in 12:
		draw_rect(Rect2(EDGE + 3.0 + hole * 16.2, 2.0, 7, 3), PAPER_EDGE)
	var running := frame % SLOTS
	for slot in SLOTS:
		var window := Rect2(Vector2(EDGE + slot * (FRAME.x + GAP), 7.0), FRAME)
		_window(window, slot, running)
	_foot(running)
	draw_set_transform(Vector2.ZERO)


func _window(window: Rect2, slot: int, running: int) -> void:
	var now := slot == running
	draw_rect(window, LIT if now else EMPTY)
	draw_rect(Rect2(window.position + Vector2(0, FRAME.y - 10), Vector2(FRAME.x, 10)), Color(0, 0, 0, 0.28))
	var seen := 1.0 if home else clampf(_shown - slot, 0.0, 1.0)
	if not _cells.is_empty(): _figure(window, slot, now, seen)
	if now:
		draw_rect(window.grow(1.0), Paper.GOLD, false, 2.0)
		if _flashed < FLASH_SECONDS: CameraFlash.draw(self, window, 0.5 * (1.0 - _flashed / FLASH_SECONDS), reduced_motion)
	var before := (running + SLOTS - 1) % SLOTS
	if slot == before and not _taken.is_empty() and _flashed < FLASH_SECONDS:
		var white := 1.0 - _flashed / FLASH_SECONDS
		CameraFlash.draw(self, window.grow(3.0 * white), white, reduced_motion)
	# A roll that went to waste is struck out.
	var index := _taken.size() - 1 - posmod(running - 1 - slot, SLOTS)
	if index >= 0 and index < _taken.size() and not _taken[index] and not now:
		for corner: Array in [[window.position, window.end], [Vector2(window.end.x, window.position.y), Vector2(window.position.x, window.end.y)]]:
			draw_line(corner[0], corner[1], Color(Paper.CORAL, 0.85), 3.0)


## Head and chest, big enough to know the face. Before they are clear they are a
## dark shape that gains its colours from the feet up.
func _figure(window: Rect2, slot: int, now: bool, seen: float) -> void:
	var cell: String = CELLS[slot]
	if home and now:
		cell = "pose" if _hit < HIT_SECONDS else ("pass" if _shock < HIT_SECONDS else "look")
	var made: Array = _cells.get(cell, _cells.get("look", []))
	if made.is_empty(): return
	var area: Rect2 = made[1]
	var scale := 0.36
	var wide := FRAME.x / scale
	var tall := FRAME.y / scale
	# The picture is cut round the head; the pose stays in the middle.
	var left := clampf(area.position.x + float(made[2]) - wide * 0.5, area.position.x, maxf(area.position.x, area.end.x - wide))
	var source := Rect2(left, area.position.y, minf(wide, area.size.x), minf(tall, area.size.y))
	var spot := Rect2(window.position + Vector2((FRAME.x - source.size.x * scale) * 0.5, 4.0), Vector2(source.size.x * scale, minf(source.size.y * scale, FRAME.y - 4.0)))
	source.size.y = spot.size.y / scale
	if now and not reduced_motion: spot.position.y += roundf(sin(_age * 5.0) * 0.8)
	if seen < 1.0: draw_texture_rect_region(made[0], spot, source, Color(0.1, 0.13, 0.15, 0.85))
	if seen <= 0.0: return
	var from := 1.0 - seen
	draw_texture_rect_region(made[0], Rect2(spot.position + Vector2(0, spot.size.y * from), Vector2(spot.size.x, spot.size.y * seen)), Rect2(source.position + Vector2(0, source.size.y * from), Vector2(source.size.x, source.size.y * seen)))


func _foot(running: int) -> void:
	var y := FRAME.y + 10.0
	if films < 0:
		var from := EDGE + running * (FRAME.x + GAP)
		draw_rect(Rect2(from, y, FRAME.x, 3), Color(PAPER_EDGE, 0.5))
		draw_rect(Rect2(from, y, FRAME.x * clampf(share, 0.0, 1.0), 3), Paper.CORAL)
		return
	# Rolls that are left, drawn as little canisters.
	for index in 3:
		var at := Vector2(EDGE + index * 15.0, y - 1.0)
		var there := index < films
		draw_rect(Rect2(at + Vector2(2, 0), Vector2(5, 2)), INK if there else Color(INK, 0.25))
		draw_rect(Rect2(at + Vector2(0, 2), Vector2(9, 7)), INK if there else Color(INK, 0.25))
		if there: draw_rect(Rect2(at + Vector2(0, 4), Vector2(9, 3)), Paper.GOLD)
	var bar := Rect2(EDGE + 50.0, y + 2.0, SIZE.x - EDGE * 2.0 - 50.0, 4)
	draw_rect(bar, Color(PAPER_EDGE, 0.5))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(share, 0.0, 1.0), 4)), Paper.CORAL)

const INK := Color("#2a2620")
