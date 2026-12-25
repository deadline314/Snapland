extends "res://game/ui/cutscene_view.gd"
## The end of the game over the park at night: the player's stickers on the left,
## the names on the right, and the last photograph alone. It is the cover of a film
## (cutscene_player.gd) and hurries it along while a key is held. The first time it
## is seen to the end; after that it can be left.
const Roll := preload("res://game/story/credits_roll.gd")
const Shelf := preload("res://game/ui/picture_shelf.gd")
const FRAME := Vector2(1280, 720)
const FAST := 5.0
const FAST_BUTTONS := [JOY_BUTTON_A]
const LEAVE_BUTTONS := [JOY_BUTTON_B, JOY_BUTTON_START]
## Where three stickers lie: middle, height with its paper, tilt.
const PLACES := [
	[Vector2(212, 372), 508.0, -0.045],
	[Vector2(524, 446), 440.0, 0.038],
	[Vector2(796, 214), 336.0, -0.03],
]
const RIM := 0.034
const FOOT := 0.2
const COMES := 0.6
## A new sticker is solid paper after this share of its way; it lands on the old one.
const SOLID := 0.3
const GOES := 0.5
const AHEAD := 3
const COLUMN_X := 1078.0
const COLUMN_WIDE := 360.0
const COLUMN_EDGE := 74.0
const HAZE := Color(0.02, 0.03, 0.07)
const LAST_SIZE := Vector2(848, 477)
const LAST_FOOT := 92.0
const LEAST_TYPE := 15.0
const UNREADABLE := "照片糊了"

## How much faster than life the film runs; the player reads it.
var pace := 1.0
var roll: Roll
var home := "回到園區"
var _seen := false
var _age := 0.0
var _gone := false
var _refused := 0.0
var _shelf := Shelf.new()


func open(what: Roll, seen: bool, back_to: String) -> void:
	name = "CreditsView"
	roll = what
	_seen = seen
	home = back_to
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _exit_tree() -> void:
	_shelf.close()


## The photograph stands there and nobody has gone on yet.
func waiting() -> bool:
	return not _gone and _age >= roll.seconds


## The film stays on its last picture for as long as this is true.
func holds() -> bool:
	return not _gone


func advance(delta: float) -> void:
	_bars = 0.0
	_age = _as_far_as_read(_age + delta)
	_refused = maxf(0.0, _refused - delta / pace)
	_read_ahead()
	# The keys keep their own time however fast the film runs.
	var held := _pressing
	_pressing = false
	super(delta / pace)
	_pressing = held
	pace = FAST if _pressing and not waiting() else 1.0


## Nothing comes out before its picture has been read, however fast it goes.
func _as_far_as_read(age: float) -> float:
	var next := _latest() + 1
	if next < roll.cards.size() and age >= _comes_at(next) and not _shelf.has(roll.cards[next].frame): return maxf(_age, _comes_at(next) - 0.001)
	var over := Roll.OPENING + roll.rolling + GOES
	return maxf(_age, over - 0.001) if _age < over and age >= over and not _shelf.has(roll.photo) else age


func _read_ahead() -> void:
	var files := PackedStringArray()
	for index in range(maxi(0, _latest() - PLACES.size()), mini(roll.cards.size(), _latest() + 1 + AHEAD)):
		if index > _latest() or _age < _goes_at(index) + GOES: files.append(roll.cards[index].frame)
	if _latest() + AHEAD >= roll.cards.size() - 1: files.append(roll.photo)
	_shelf.want(files)


## The newest sticker that is out; -1 before the first.
func _latest() -> int:
	return mini(roll.cards.size() - 1, floori((_age - Roll.OPENING) / roll.beat)) if _age >= Roll.OPENING else -1


func _comes_at(index: int) -> float:
	return Roll.OPENING + index * roll.beat


## The third one after a sticker lands on top of it; all of them make room for the photograph.
func _goes_at(index: int) -> float:
	var over := Roll.OPENING + roll.rolling
	return minf(over, _comes_at(index + PLACES.size()) + COMES) if index + PLACES.size() < roll.cards.size() else over


func _strength(index: int) -> float:
	if index < 0 or index >= roll.cards.size(): return 0.0
	var comes := clampf((_age - _comes_at(index)) / (COMES * (1.0 if reduced else SOLID)), 0.0, 1.0)
	return comes * (1.0 - clampf((_age - _goes_at(index)) / GOES, 0.0, 1.0))


# --- Keys ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not visible: return
	Prompts.note(event)
	if event is InputEventMouseMotion:
		if event.relative.length() > 4.0: _hint = maxf(_hint, 1.5)
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton): return
	get_viewport().set_input_as_handled()
	if event.is_echo(): return
	if not event.is_pressed():
		_pressing = false
		return
	_hint = HINT
	if _clock < DEAF: return
	if waiting():
		if _hurries(event) or _leaves(event): _gone = true
	elif _hurries(event): _pressing = true
	elif _leaves(event):
		if not _seen: _refused = ARMED
		elif _armed > 0.0: _ask()
		else: _armed = ARMED


func _hurries(event: InputEvent) -> bool:
	if event is InputEventMouseButton: return event.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventJoypadButton: return event.button_index in FAST_BUTTONS
	return event.is_action("interact") or event.is_action("ui_accept")


func _leaves(event: InputEvent) -> bool:
	if event is InputEventMouseButton: return false
	if event is InputEventJoypadButton: return event.button_index in LEAVE_BUTTONS
	return event.is_action("ui_cancel") or event.is_action("pause")


func hint_text() -> String:
	if waiting(): return "按 %s %s" % [Prompts.cap("interact"), home]
	if _armed > 0.0: return "再按一次 %s 就跳過" % Prompts.cap("back")
	if _refused > 0.0: return "第一次要看到最後，按住 %s 可以快轉" % Prompts.cap("interact")
	if _hint <= 0.0 and not _pressing: return ""
	return "按住 %s 可以快轉" % Prompts.cap("interact") + ("，按 %s 可以跳過" % Prompts.cap("back") if _seen else "")


# --- Drawing ------------------------------------------------------------------------

func _draw() -> void:
	if roll == null or size.x < 8.0: return
	var unit := minf(size.x / FRAME.x, size.y / FRAME.y)
	var corner := (size - FRAME * unit) * 0.5
	var over := clampf((_age - Roll.OPENING - roll.rolling) / GOES, 0.0, 1.0)
	_draw_haze(clampf(_age / Roll.OPENING, 0.0, 1.0), over)
	draw_set_transform(corner, 0.0, Vector2.ONE * unit)
	if over < 1.0: _draw_names(unit, 1.0 - over)
	for index in range(_latest() - PLACES.size(), _latest() + 1): _draw_sticker(index, corner, unit)
	if over > 0.0: _draw_last(corner, unit)
	draw_set_transform(Vector2.ZERO)
	if white > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.98, 0.94, white))
	if dark > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.02, 0.03, dark))
	var hint := hint_text()
	if not hint.is_empty(): _draw_hint(hint, Paper.text_scale() / Paper.physical_scale(self), size.y * BAR)


## The park goes a little darker behind the paper, and most of all behind the names.
func _draw_haze(share: float, over: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(HAZE, 0.26 * share))
	var ink := 0.62 * share * (1.0 - over)
	if ink <= 0.0: return
	var left := size.x * 0.58
	var full := size.x * 0.76
	var clear := Color(HAZE, 0.0)
	var deep := Color(HAZE, ink)
	draw_polygon(PackedVector2Array([Vector2(left, 0), Vector2(full, 0), Vector2(full, size.y), Vector2(left, size.y)]), PackedColorArray([clear, deep, deep, clear]))
	draw_rect(Rect2(full, 0, size.x - full, size.y), deep)


func _type(wanted: float, unit: float) -> int:
	return int(maxf(wanted, LEAST_TYPE * Paper.text_scale() / (unit * Paper.physical_scale(self))))


func _draw_sticker(index: int, corner: Vector2, unit: float) -> void:
	var ink := _strength(index)
	if ink <= 0.0: return
	var card: Dictionary = roll.cards[index]
	var place: Array = PLACES[index % PLACES.size()]
	var tall: float = place[1]
	var art := _shelf.picture(card.frame)
	var big := _type(tall * FOOT * 0.36, unit)
	var small := _type(tall * FOOT * 0.27, unit)
	var foot := maxf(tall * FOOT, (big + small) * 1.62)
	var room := Vector2(tall * 0.72, tall * (1.0 - RIM) - foot)
	var shape := art.get_size() if art != null else Vector2(4, 5)
	var picture := shape * minf(room.x / shape.x, room.y / shape.y)
	var rim := tall * RIM
	var paper := Vector2(picture.x + rim * 2.0, picture.y + rim + foot)
	var at: Vector2 = place[0]
	var turn: float = place[2]
	var grown := 1.0
	if not reduced:
		var comes := 1.0 - pow(1.0 - clampf((_age - _comes_at(index)) / COMES, 0.0, 1.0), 3.0)
		var goes := clampf((_age - _goes_at(index)) / GOES, 0.0, 1.0)
		at.y += (1.0 - comes) * 70.0 - goes * goes * 34.0
		turn *= 1.0 + (1.0 - comes) * 2.4
		grown = 1.0 + (1.0 - comes) * 0.07
	draw_set_transform(corner + at * unit, turn, Vector2.ONE * unit * grown)
	var sheet := Rect2(paper * -0.5, paper)
	for ring in 3: draw_rect(Rect2(sheet.position + Vector2(3, 6), sheet.size).grow(ring * 3.0), Color(0.0, 0.0, 0.02, 0.13 * ink))
	draw_rect(sheet, Color(Print.STOCK, ink))
	var frame := Rect2(sheet.position + Vector2(rim, rim), picture)
	if art != null: draw_texture_rect(art, frame, false, Color(1, 1, 1, ink))
	else:
		draw_rect(frame, Color(0.86, 0.83, 0.78, ink))
		if _shelf.has(card.frame): _middle(Paper.font(), UNREADABLE, frame.get_center().y + 8.0, 0.0, frame.size.x, 24, Color(Paper.INK, ink * 0.7))
	var words := ("你印的第 %d 張" if card.number == 1 else "第 %d 張") % card.number
	var middle := frame.end.y + foot * 0.5
	if str(card.where).is_empty():
		_middle(Paper.display_font(), words, middle + big * 0.36, 0.0, picture.x, big, Color(Paper.INK, ink))
		return
	_middle(Paper.display_font(), words, middle - foot * 0.03, 0.0, picture.x, big, Color(Paper.INK, ink))
	_middle(Paper.font(), "在%s印的" % card.where, middle + small * 1.12, 0.0, picture.x, small, Color(Paper.INK, ink * 0.78))


## One line around `x`, smaller when there is no room for it.
func _middle(font: Font, text: String, base: float, x: float, wide: float, type: int, tone: Color) -> void:
	while type > 10 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x > wide: type -= 1
	draw_string(font, Vector2(x - wide * 0.5, base), text, HORIZONTAL_ALIGNMENT_CENTER, wide, type, tone)


## The people first, then the makers: rolling up, or page after page.
func _draw_names(unit: float, ink: float) -> void:
	var since := _age - Roll.OPENING
	if since <= 0.0: return
	var type := _type(27.0, unit)
	var head := _type(24.0, unit)
	var rows := roll.rows()
	if reduced:
		var length := roll.rolling / roll.pages()
		var page := mini(int(since / length), roll.pages() - 1)
		var share := minf(since - page * length, (page + 1) * length - since) / 0.35
		ink *= clampf(share, 0.0, 1.0)
		if page == roll.pages() - 1:
			_draw_makers(FRAME.y * 0.36, type, head, ink)
			return
		var top := FRAME.y * 0.5 - Roll.PAGE_ROWS * Roll.ROW * 0.5
		_line(Roll.HEADING, top - Roll.HEAD * 0.4, head, Color(Paper.TAPES[2], ink), false)
		for row in range(page * Roll.PAGE_ROWS, mini(rows, (page + 1) * Roll.PAGE_ROWS)): _draw_row(row, top + (row % Roll.PAGE_ROWS + 1) * Roll.ROW, type, ink)
		return
	var y := FRAME.y - since * (FRAME.y + roll.column()) / roll.rolling
	if not roll.names.is_empty():
		_line(Roll.HEADING, y + Roll.HEAD * 0.6, head, Color(Paper.TAPES[2], ink), true)
		y += Roll.HEAD
		for row in rows: _draw_row(row, y + (row + 0.7) * Roll.ROW, type, ink, true)
		y += rows * Roll.ROW + Roll.GAP
	_draw_makers(y, type, head, ink, true)


func _draw_row(row: int, base: float, type: int, ink: float, rolling := false) -> void:
	if base < 0.0 or base > FRAME.y + 40.0: return
	var tone := Color(1.0, 0.98, 0.93, ink * (_near_edge(base) if rolling else 1.0))
	var first := row * Roll.COLUMNS
	var many := mini(Roll.COLUMNS, roll.names.size() - first)
	for place in many:
		_middle(Paper.font(), roll.names[first + place], base, COLUMN_X + (place - (many - 1) * 0.5) * COLUMN_WIDE / Roll.COLUMNS, COLUMN_WIDE / Roll.COLUMNS - 10.0, type, tone)


func _draw_makers(y: float, type: int, head: int, ink: float, rolling := false) -> void:
	for pair: Array in Roll.MAKERS:
		_line(pair[0], y + Roll.HEAD * 0.6, head, Color(Paper.TAPES[2], ink), rolling)
		_line(pair[1], y + Roll.HEAD + Roll.ROW * 0.7, type, Color(1.0, 0.98, 0.93, ink), rolling)
		y += Roll.HEAD + Roll.ROW + Roll.GAP * 0.5


func _line(text: String, base: float, type: int, tone: Color, rolling: bool) -> void:
	if base < 0.0 or base > FRAME.y + 40.0: return
	if rolling: tone.a *= _near_edge(base)
	_middle(Paper.display_font(), text, base, COLUMN_X, COLUMN_WIDE, type, tone)


## Names come out of nothing at the bottom and go into nothing at the top.
func _near_edge(base: float) -> float:
	return smoothstep(0.0, COLUMN_EDGE, base - 24.0) * smoothstep(0.0, COLUMN_EDGE, FRAME.y - 40.0 - base)


## The photograph that was just taken, alone in front of the park.
func _draw_last(corner: Vector2, unit: float) -> void:
	var share := clampf((_age - Roll.OPENING - roll.rolling - GOES) / 1.1, 0.0, 1.0)
	if share <= 0.0: return
	var ink := minf(1.0, share * 2.0)
	var rise := 0.0 if reduced else pow(1.0 - share, 3.0)
	var art := _shelf.picture(roll.photo)
	var shape := art.get_size() if art != null else LAST_SIZE
	var picture := shape * minf(LAST_SIZE.x / shape.x, LAST_SIZE.y / shape.y)
	var paper := picture + Vector2(36, 18 + LAST_FOOT)
	draw_set_transform(corner + (FRAME * 0.5 + Vector2(0, rise * 90.0 - 14.0)) * unit, 0.0 if reduced else -0.012 - rise * 0.05, Vector2.ONE * unit * (1.0 + rise * 0.06))
	var sheet := Rect2(paper * -0.5, paper)
	for ring in 4: draw_rect(Rect2(sheet.position + Vector2(4, 9), sheet.size).grow(ring * 4.0), Color(0.0, 0.0, 0.02, 0.12 * ink))
	draw_rect(sheet, Color(Print.STOCK, ink))
	var frame := Rect2(sheet.position + Vector2(18, 18), picture)
	if art != null: draw_texture_rect(art, frame, false, Color(1, 1, 1, ink))
	else:
		draw_rect(frame, Color(0.86, 0.83, 0.78, ink))
		_middle(Paper.font(), UNREADABLE, frame.get_center().y + 10.0, 0.0, frame.size.x, 32, Color(Paper.INK, ink * 0.7))
	_middle(Paper.display_font(), roll.under, frame.end.y + LAST_FOOT * 0.64, 0.0, picture.x, _type(40.0, unit), Color(Paper.INK, ink))
