extends Control
## The slip a side job is offered on: a page of the album with the picture of the
## job taped in, its three pay lines and the medals already earned. Mounted inside the
## ordinary menu panel, like the ticket of an other-space show.
const Paper = preload("res://game/ui/paper_ui.gd")
const Prompts := preload("res://game/ui/input_prompts.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const SideJobs = preload("res://game/core/side_jobs.gd")
const MEDALS: Array[Color] = [Color("#b0703f"), Color("#8d979c"), Color("#d8a02c")]
const PAY: Array[String] = ["銅牌會給底片", "銀牌會留紀錄", "金牌會給零件"]

var job: Dictionary = {}
var medal := 0
var best := 0
var _picture: Texture2D


## Builds the page; returns the start button.
static func mount(body: VBoxContainer, row: Dictionary, progress: Node, play: Callable) -> Button:
	var board := new()
	board.name = "JobBoard"
	board.job = row
	board.medal = SideJobs.medal_of(progress, str(row.id))
	board.best = int(progress.field_records.get(str(row.id), {}).get("best", 0))
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(board)
	_copy(body, str(row.goal))
	_copy(body, str(row.instructions), 18)
	var pixel := 1.0 / Paper.physical_scale(body)
	# The stamped paper edges reach past their buttons; keep them off the text.
	var margin := MarginContainer.new()
	for side: String in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, ceili(26 * pixel))
	margin.add_theme_constant_override("margin_top", ceili(16 * pixel))
	body.add_child(margin)
	var doors := HBoxContainer.new()
	doors.add_theme_constant_override("separation", ceili(34 * pixel))
	margin.add_child(doors)
	var start := Paper.button("接這份工作", play.bind(str(row.id), false), doors)
	start.name = "JobStart"
	var assist := Paper.button("放慢一點做", play.bind(str(row.id), true), doors)
	assist.name = "JobStartAssisted"
	assist.tooltip_text = "目標會慢一點，酬勞一樣給"
	for button: Button in [start, assist]: button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Collage.dress(start, "stamp", 5, "star", Paper.GOLD, -0.25)
	Collage.dress(assist, "stamp", 6, "", Paper.TEAL, 0.18)
	return start


static func _copy(parent: Control, text: String, point := 21) -> void:
	var line := Paper.label("", point)
	Prompts.tell(line, text)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(line)


func _ready() -> void:
	var path := "res://assets/minigames/jobs/%s.png" % str(job.get("cover", ""))
	_picture = load(path) as Texture2D if ResourceLoader.exists(path) else null
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var scale_factor := Paper.physical_scale(self)
	custom_minimum_size.y = clampf(get_viewport_rect().size.y * scale_factor * 0.3, 130.0, 240.0) / scale_factor
	queue_redraw()


func _draw() -> void:
	if size.x < 64 or size.y < 16: return
	var unit := size.y / 240.0
	draw_rect(Rect2(Vector2.ZERO, size), Paper.DEEP)
	Paper.Board.grain(get_canvas_item(), Rect2(Vector2.ZERO, size))
	var split := size.x * 0.56
	if _picture != null:
		var frame := Rect2(8 * unit, 8 * unit, split - 16 * unit, size.y - 16 * unit)
		Paper.Board.lift(get_canvas_item(), frame, 6.0 * unit)
		draw_rect(frame, Paper.TICKET)
		frame = frame.grow(-8.0 * unit)
		var source := _picture.get_size()
		# Fill the window; crop whichever way the picture is too long.
		var part := Vector2(source.x, source.x * frame.size.y / frame.size.x)
		if part.y > source.y: part = Vector2(source.y * frame.size.x / frame.size.y, source.y)
		draw_texture_rect_region(_picture, frame, Rect2((source - part) * 0.5, part), Color(1.15, 1.15, 1.15))
		var strip := Vector2(74, 20) * unit
		draw_set_transform(Vector2(frame.get_center().x, frame.position.y - 6.0 * unit), -0.05)
		draw_rect(Rect2(-strip * 0.5, strip), Color(Paper.TAPES[1], 0.88))
		draw_set_transform(Vector2.ZERO)
	var face := Paper.font()
	var left := split + 14 * unit
	var room := size.x - left - 12 * unit
	for index in 3:
		var row := 48.0 * unit + index * 58.0 * unit
		var done := medal > index
		draw_circle(Vector2(left + 16 * unit, row), 15 * unit, MEDALS[index] if done else Paper.FRAME)
		draw_arc(Vector2(left + 16 * unit, row), 15 * unit, 0, TAU, 24, MEDALS[index], 2.5 * unit)
		if done: draw_polyline(PackedVector2Array([Vector2(left + 9 * unit, row), Vector2(left + 14 * unit, row + 6 * unit), Vector2(left + 24 * unit, row - 7 * unit)]), Paper.ON_ACCENT, 4.0 * unit)
		var point := maxi(10, floori(minf(22 * unit, (room - 42 * unit) / 8.5)))
		draw_string(face, Vector2(left + 42 * unit, row + 8 * unit), PAY[index], HORIZONTAL_ALIGNMENT_LEFT, room - 42 * unit, point, Paper.INK if not done else Paper.TEAL)
	draw_string(face, Vector2(left, size.y - 18 * unit), "最高 %d 分" % best if best > 0 else "你還沒做過", HORIZONTAL_ALIGNMENT_LEFT, room, maxi(10, floori(20 * unit)), Paper.GOLD)
