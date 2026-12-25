extends Control
## Teaches by one line at a time, once, at the moment it is useful.
##
## Call `teach("fight")` when something first becomes possible and
## `done("fight")` when the player has done it. Seen lines are kept in the save,
## so both calls are cheap and safe to repeat every frame. Any code can reach the
## one on screen without a reference through `Coach.say(id)` / `Coach.learned(id)`.
## Lines live in coach_lessons.gd.

const Paper = preload("res://game/ui/paper_ui.gd")
const PaperMotion = preload("res://game/ui/paper_motion.gd")
const Lessons = preload("res://game/ui/coach_lessons.gd")
const Prompts = preload("res://game/ui/input_prompts.gd")
const FONT_SIZE := 20
## A line stays up long enough to be read even if the player is quick.
const LEAST_SECONDS := 1.2
## Air between the line and a prompt it stands on, in design pixels.
const CLEARANCE := 10.0

## Coaches in the tree, newest last: a fight may bring its own on its own layer.
static var _live: Array[WeakRef] = []

## Gap between the line and the bottom of the screen, in design pixels. A fight
## or a menu with its own bottom row can raise it.
var lift := 112.0:
	set(value):
		lift = value
		queue_redraw()
## Where the line was last drawn. Empty while there is none.
var plate := Rect2()
var current := ""
var _left := 0.0
var _shown_for := 0.0
var _learned := false
var _waiting: Array[String] = []
## Seen this session even if the save could not be written.
var _seen := {}
## Prompts that share the bottom of the screen with the line.
var _neighbours: Array[Control] = []
var _wipe := 1.0:
	set(value):
		_wipe = value
		queue_redraw()


func _init() -> void:
	name = "Coach"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_live.append(weakref(self))


## The newest coach in the tree, or null.
static func live() -> Control:
	while not _live.is_empty():
		var coach := _live[-1].get_ref() as Control
		if is_instance_valid(coach) and coach.is_inside_tree() and not coach.is_queued_for_deletion(): return coach
		_live.pop_back()
	return null


static func say(id: String) -> bool:
	var coach := live()
	return coach != null and coach.teach(id)


static func learned(id: String) -> void:
	var coach := live()
	if coach != null: coach.done(id)


## Show lesson `id` if the player has not had it. One line at a time: a second
## one waits its turn. True when the line is on screen or queued by this call.
func teach(id: String, force := false) -> bool:
	if not Lessons.has(id):
		push_warning("Unknown coach lesson: " + id)
		return false
	if id == current or _waiting.has(id) or (seen(id) and not force): return false
	if current.is_empty(): _show(id)
	else: _waiting.append(id)
	return true


## The player just did it: put the line away and never show it again.
func done(id: String) -> void:
	_waiting.erase(id)
	if id == current: _learned = true
	elif not seen(id): _keep(id)


func seen(id: String) -> bool:
	return _seen.has(id) or Progress.has_seen_lesson(id)


## Take everything off screen without marking it (a cut scene, a menu).
func hush() -> void:
	current = ""
	_waiting.clear()
	queue_redraw()


## Stand above `prompt` whenever it is on screen instead of covering it.
func keep_above(prompt: Control) -> void:
	if _neighbours.has(prompt): return
	_neighbours.append(prompt)
	prompt.item_rect_changed.connect(queue_redraw)
	prompt.visibility_changed.connect(queue_redraw)
	prompt.tree_exiting.connect(_neighbours.erase.bind(prompt))


## Where the bottom edge of the line goes: `lift` over the bottom of the screen,
## or higher when a neighbour reaches into that place.
func _floor(factor: float) -> float:
	var edge := size.y - lift / factor
	for prompt: Control in _neighbours:
		if prompt.is_visible_in_tree():
			edge = minf(edge, prompt.get_global_rect().position.y - global_position.y - CLEARANCE / factor)
	return edge


func words() -> String:
	return str(Lessons.get_lesson(current).get("text", "")) if not current.is_empty() else ""


func _show(id: String) -> void:
	current = id
	_left = float(Lessons.get_lesson(id).get("hold", 10.0))
	_shown_for = 0.0
	_learned = false
	PaperMotion.ease_property(self, &"_wipe", 1.0, 0.12, 0.0, Tween.TRANS_LINEAR, 0.0)
	queue_redraw()


func _keep(id: String) -> void:
	_seen[id] = true
	Progress.mark_lesson_seen(id)


func _process(delta: float) -> void:
	if current.is_empty() or not is_visible_in_tree(): return
	_shown_for += delta
	_left -= delta
	if (_learned and _shown_for >= LEAST_SECONDS) or _left <= 0.0:
		_keep(current)
		current = ""
		queue_redraw()
		if not _waiting.is_empty(): _show(_waiting.pop_front())


func _draw() -> void:
	plate = Rect2()
	if current.is_empty(): return
	var factor := Paper.physical_scale(self)
	var unit := Paper.text_scale() / factor
	var font := Paper.font()
	var type := ceili(FONT_SIZE * unit)
	var lesson := Lessons.get_lesson(current)
	var text := str(lesson.get("text", ""))
	var pad := roundf(12.0 * unit)
	var tall := roundf(44.0 * unit)
	var widths: Array[float] = []
	var total := pad * 2.0 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x
	for action: String in lesson.get("caps", []):
		widths.append(roundf(font.get_string_size(Prompts.cap(action), HORIZONTAL_ALIGNMENT_LEFT, -1, type).x + pad * 1.4))
		total += widths[-1] + pad * 0.8
	plate = Rect2(roundf((size.x - total) * 0.5), roundf(_floor(factor) - tall), roundf(total * _wipe), tall)
	Paper.Board.lift(get_canvas_item(), plate, 6.0)
	draw_rect(plate, Paper.FRAME)
	Paper.Board.grain(get_canvas_item(), plate)
	draw_rect(Rect2(plate.position.x, plate.end.y - Paper.Board.hair, plate.size.x, Paper.Board.hair), Paper.WOOD)
	if _wipe < 1.0: return
	var baseline := roundf(plate.position.y + (tall + font.get_ascent(type) - font.get_descent(type)) * 0.5)
	var x := plate.position.x + pad
	for index in widths.size():
		draw_rect(Rect2(x, plate.position.y + roundf(tall * 0.16), widths[index], roundf(tall * 0.68)), Paper.GOLD)
		var cap := Prompts.cap(str(lesson.caps[index]))
		draw_string(font, Vector2(roundf(x + pad * 0.7), baseline), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, type, Paper.ON_ACCENT)
		x += widths[index] + pad * 0.8
	draw_string(font, Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, type, Paper.PAPER)
