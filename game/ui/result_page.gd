extends Container
## The album page after a minigame: the pictures of the round are pasted in as large
## as the page allows, and the score, the medal and the notes stand beside them.
## The words are measured first, so a small window or large text makes the pictures
## give way instead of letting anything overlap.
const Paper := preload("res://game/ui/paper_ui.gd")
const Collage := preload("res://game/ui/collage_kit.gd")

const SHAPE := 16.0 / 9.0
## White paper round a picture, and the page left between two prints.
const RIM := 7.0
const GAP := 16.0
## Tape sticks out above the first row; the last keeps off the keys.
const HEAD := 12.0
const FOOT := 6.0
const COLUMN := 22.0
## The words never get less than this (window pixels), nor the pictures less than
## this share of the page.
const WORDS := 210.0
const LEAST := 0.5
const STEP := 10.0
const SMALLEST := 0.65
const MEDAL := Vector2(112, 172)
const SMALL_MEDAL := Vector2(84, 129)

## A picture was pressed: it wants to be seen close up.
signal photo_chosen(index: int)

## The final score: it counts up on the page and must not move the pictures.
var score_text := ""
var board: Prints
var words := VBoxContainer.new()


func _init() -> void:
	name = "ResultColumns"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.name = "ResultScoreDetail"
	words.add_theme_constant_override("separation", 8)
	add_child(words)


## Paste in the pictures of the round; a null leaves its place empty.
func paste(pictures: Array) -> void:
	board = Prints.new()
	board.name = "ResultPhotoFrames"
	add_child(board)
	for index in pictures.size():
		var print_ := TextureRect.new()
		print_.name = "ResultPhoto%d" % index
		print_.texture = pictures[index]
		print_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		print_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		print_.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		print_.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board.add_child(print_)
		if pictures[index] != null:
			_make_pressable(print_, index)
			continue
		var note := Paper.label("第 %d 格 · 沒有拍到" % (index + 1), 16, Paper.TEAL)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		note.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		print_.add_child(note)


## The whole picture is the key; the paper round it lights up when it is reached.
func _make_pressable(print_: TextureRect, index: int) -> void:
	var press := TextureButton.new()
	press.name = "ResultPhotoOpen%d" % index
	press.tooltip_text = "按下去可以把這張照片放大來看"
	press.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	press.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	press.pressed.connect(photo_chosen.emit.bind(index))
	for change: Signal in [press.focus_entered, press.focus_exited, press.mouse_entered, press.mouse_exited]: change.connect(board.queue_redraw)
	print_.add_child(press)


## Back from the close-up: the keys are on the picture that was just looked at.
func return_to(index: int) -> void:
	var press := board.find_child("ResultPhotoOpen%d" % index, true, false) as Control
	if press != null and press.is_visible_in_tree(): press.grab_focus.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN: _lay_out()


func _lay_out() -> void:
	var medal := words.find_child("ArcadeResultMedal", true, false) as Control
	if medal != null:
		var extent := MEDAL if size.y * Paper.physical_scale(self) > 400.0 else SMALL_MEDAL
		if medal.custom_minimum_size != extent: medal.custom_minimum_size = extent
	if board == null:
		fit_child_in_rect(words, Rect2(Vector2.ZERO, size))
		return
	var wide := split()
	var room := Vector2(size.x - wide - COLUMN, size.y)
	# Every note at once in a small window with large text: the words shrink last.
	var fit := 1.0
	while fit > SMALLEST and height_of(words, room.x / fit) > room.y / fit: fit -= 0.05
	fit_child_in_rect(board, Rect2(0.0, 0.0, wide, size.y))
	fit_child_in_rect(words, Rect2(Vector2(wide + COLUMN, 0.0), room / fit))
	words.scale = Vector2.ONE * fit


## How much of the width goes to the pictures: all they can use, less whatever the
## words need to stand on this page from top to bottom.
func split() -> float:
	var least := size.x * LEAST
	var most := size.x - COLUMN - maxf(WORDS / Paper.physical_scale(self), _score_width())
	var wide := maxf(least, board.useful_width(Vector2(most, size.y)))
	while wide > least and height_of(words, size.x - wide - COLUMN) > size.y: wide = maxf(least, wide - STEP)
	return floorf(wide)


## The medal and the whole score on one line.
func _score_width() -> float:
	var score := words.find_child("ArcadeResultScore", true, false) as Label
	var medal := words.find_child("ArcadeResultMedal", true, false) as Control
	if score == null or medal == null: return 0.0
	return medal.custom_minimum_size.x + 24.0 + ceilf(score.get_theme_font("font").get_string_size(score_text, HORIZONTAL_ALIGNMENT_LEFT, -1, score.get_theme_font_size("font_size")).x)


## The height `control` takes at `width`. Wrapped labels only know theirs after they
## have been laid out, which is too late to choose the width.
static func height_of(control: Control, width: float) -> float:
	if control.has_meta("page_entries"): return _pages_height(control, width)
	if control is Label:
		if control.autowrap_mode == TextServer.AUTOWRAP_OFF: return control.get_combined_minimum_size().y
		return maxf(control.custom_minimum_size.y, _text_height(control, control.text, width))
	if control is VBoxContainer:
		var tall := 0.0
		var rows := 0
		for child in control.get_children():
			if not (child is Control) or not child.visible: continue
			tall += height_of(child, width)
			rows += 1
		return maxf(control.custom_minimum_size.y, tall + maxi(0, rows - 1) * control.get_theme_constant("separation"))
	if control is HBoxContainer:
		var room := width
		var flexible := 0
		var cells := 0
		for child in control.get_children():
			if not (child is Control) or not child.visible: continue
			cells += 1
			if child.size_flags_horizontal & Control.SIZE_EXPAND: flexible += 1
			else: room -= child.get_combined_minimum_size().x
		room -= maxi(0, cells - 1) * control.get_theme_constant("separation")
		var tall := 0.0
		for child in control.get_children():
			if not (child is Control) or not child.visible: continue
			var share: float = room / maxi(1, flexible) if child.size_flags_horizontal & Control.SIZE_EXPAND else child.get_combined_minimum_size().x
			tall = maxf(tall, height_of(child, share))
		return maxf(control.custom_minimum_size.y, tall)
	return control.get_combined_minimum_size().y


## The tallest page of a paged list, so that turning it never moves the pictures.
static func _pages_height(pager: Control, width: float) -> float:
	var view := pager.find_child("PageContent", true, false) as VBoxContainer
	var sample := view.get_child(0) as Label if view != null and view.get_child_count() > 0 else null
	if sample == null: return pager.get_combined_minimum_size().y
	var entries: Array = pager.get_meta("page_entries")
	var capacity: int = pager.get_meta("page_capacity")
	var gap: float = view.get_theme_constant("separation")
	var tallest := 0.0
	for first in range(0, entries.size(), capacity):
		var tall := -gap
		for row in range(first, mini(first + capacity, entries.size())): tall += gap + _text_height(sample, row_text(entries[row]), width)
		tallest = maxf(tallest, tall)
	var navigation: Control = pager.get_meta("page_navigation")
	if entries.size() > capacity: tallest += pager.get_theme_constant("separation") + navigation.get_combined_minimum_size().y
	return tallest


static func _text_height(label: Label, text: String, width: float) -> float:
	var font := label.get_theme_font("font")
	var extent := label.get_theme_font_size("font_size")
	var face := label.get_theme_stylebox("normal").get_minimum_size()
	var tall := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, maxf(1.0, width - face.x), extent, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y
	var lines := maxi(1, roundi(tall / font.get_height(extent)))
	return tall + (lines - 1) * label.get_theme_constant("line_spacing") + face.y + 1.0


## Up to seven keys share one line: in a small window their letters give way a
## little, never below 14 window pixels; the keys stay as tall as a finger needs.
static func fit_keys(footer: Control, width: float, scale_factor: float) -> void:
	var gap := 10
	footer.add_theme_constant_override("separation", gap)
	for attempt in 24:
		var wide := -float(gap)
		for key: Control in footer.get_children(): wide += key.get_combined_minimum_size().x + gap
		if wide <= width: return
		gap = 6
		footer.add_theme_constant_override("separation", gap)
		for key: Control in footer.get_children():
			var letters := key.get_theme_font_size("font_size") - 1
			if key is Button and letters * scale_factor >= 14.0: key.add_theme_font_size_override("font_size", letters)


## One line of the score breakdown.
static func row_text(row: Dictionary) -> String:
	var text := str(row.get("label", "得分"))
	if bool(row.get("progress_only", false)): return text + "  ·  %d 次" % int(row.get("count", 0))
	return text if bool(row.get("empty", false)) else text + "  ·  %d 分" % int(row.get("amount", 0))


## The prints themselves, in whichever grid makes them largest.
class Prints extends Container:
	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN: return
		var count := get_child_count()
		var grid := _grid(size, count)
		var cell := _cell(size, grid)
		var step := cell + Vector2.ONE * (RIM * 2.0 + GAP)
		var used := Vector2(grid) * step - Vector2(GAP, GAP)
		var top := HEAD + maxf(0.0, (size.y - HEAD - FOOT - used.y) * 0.5)
		for index in count:
			var row := index / grid.x
			# A short last row stands in the middle.
			var across := mini(grid.x, count - row * grid.x)
			var left := (size.x - across * step.x + GAP) * 0.5
			fit_child_in_rect(get_child(index), Rect2((Vector2(left, top) + Vector2(index % grid.x, row) * step + Vector2(RIM, RIM)).round(), cell.floor()))
		queue_redraw()

	## How much of `room` the pictures fill at their largest; the rest is spare.
	func useful_width(room: Vector2) -> float:
		var grid := _grid(room, get_child_count())
		return ceilf(grid.x * (_cell(room, grid).x + RIM * 2.0 + GAP) - GAP)

	static func _cell(room: Vector2, grid: Vector2i) -> Vector2:
		var most := (room - Vector2(0.0, HEAD + FOOT) + Vector2(GAP, GAP)) / Vector2(grid) - Vector2.ONE * (GAP + RIM * 2.0)
		var wide := maxf(16.0, minf(most.x, most.y * SHAPE))
		return Vector2(wide, wide / SHAPE)

	static func _grid(room: Vector2, count: int) -> Vector2i:
		var best := Vector2i(1, maxi(1, count))
		for columns in range(2, count + 1):
			var grid := Vector2i(columns, ceili(float(count) / columns))
			if _cell(room, grid).x > _cell(room, best).x: best = grid
		return best

	func _draw() -> void:
		for index in get_child_count():
			var print_ := get_child(index) as TextureRect
			var paper := Rect2(print_.position, print_.size).grow(RIM)
			if print_.texture == null:
				# Four pencilled corners: this place is still waiting for its picture.
				Collage.dashes(self, paper, Paper.WOOD)
				Paper.Board.ticks(get_canvas_item(), paper.grow(-RIM), Paper.OUTLINE, 12.0)
				continue
			var press := print_.get_child(0) as BaseButton
			var reached := press.has_focus() or press.is_hovered()
			Paper.Board.lift(get_canvas_item(), paper, 12.0 if reached else 6.0)
			draw_rect(paper, Paper.KEY_LIT if reached else Paper.TICKET)
			if press.has_focus(): Paper.Board.ring(get_canvas_item(), paper.grow(3.0), Paper.GOLD)
			var tilt := -0.05 if index % 2 == 0 else 0.04
			Collage.tape(self, Vector2(paper.get_center().x, paper.position.y - 1.0), clampf(paper.size.x * 0.22, 54.0, 96.0), tilt, Paper.TAPES[index % Paper.TAPES.size()])
