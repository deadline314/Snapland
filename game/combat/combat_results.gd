extends Control
## What the fight was worth. Reads top to bottom in two seconds: the letter, the
## three numbers behind it, what went into the bag, and what the bag is now
## close to buying.

signal leave
signal again
## The player asked for half damage from here on.
signal eased(on: bool)

const Paper = preload("res://game/ui/paper_ui.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const Switch = preload("res://game/ui/on_off_switch.gd")
const Modules = preload("res://game/combat/data/modules.gd")
const Contracts = preload("res://game/combat/data/contracts.gd")
const ResultShot = preload("res://game/combat/result_shot.gd")
## Lines under the numbers of the result.
const NOTES := 4
const BossStanding = preload("res://game/combat/boss_standing.gd")
const INK := Paper.INK
const DIM := Paper.TEAL
const PARTS := Color("#a4530f")
const FILM := Color("#1d6a80")
const RANK_TONES := {"S": Color("#ffd35a"), "A": Color("#ff8a4a"), "B": Color("#7fd0d8"), "C": Color("#9aa6a6")}
const COUNT_SECONDS := 0.7

var outcome: Dictionary = {}
var report: Dictionary = {}
var ledger: Dictionary = {}
var calm := false
## A won boss fight leaves a picture: {picture, caption, page, kept}. Without one
## the letter stands alone. Set before build().
var shot: Dictionary = {}
## A lost boss fight shows how close it was: {boss, left, phase, before, farther}.
## Set before build().
var standing: Dictionary = {}
var _age := 0.0
## The dimmed fight and the album page, under the words this control draws.
var _page: Control
var _bar: HBoxContainer
var _ease: CheckButton
var _photo: ResultShot
var _standing: BossStanding


func _init() -> void:
	name = "CombatResults"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


## `may_retry` shows the second button (rematches, contracts and lost fights).
func build(result: Dictionary, gained: Dictionary, saved: Dictionary, title: String, may_retry: bool, may_ease := false) -> void:
	outcome = result
	report = gained
	ledger = saved
	set_meta("title", title)
	_page = Control.new()
	_page.name = "ResultsPage"
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.show_behind_parent = true
	_page.draw.connect(_draw_page)
	add_child(_page)
	if not shot.is_empty():
		_photo = ResultShot.new()
		add_child(_photo)
		_photo.show_picture(shot.picture, shot.focus, str(shot.caption), str(result.rank))
	if not standing.is_empty():
		_standing = BossStanding.new()
		add_child(_standing)
		_standing.show_standing(standing)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 14)
	add_child(_bar)
	var go := Paper.button("回到島上", func() -> void: leave.emit(), _bar)
	go.custom_minimum_size.x = 190
	if may_retry:
		var retry := Paper.button("再打一次", func() -> void: again.emit(), _bar)
		retry.custom_minimum_size.x = 190
		if not result.cleared: go = retry
	if may_ease:
		_ease = Switch.new()
		_ease.name = "HalfDamage"
		_ease.text = "受傷減半"
		_ease.tooltip_text = "不影響評價和零件"
		_ease.custom_minimum_size = Vector2(232, 44)
		_ease.toggled.connect(func(on: bool) -> void: eased.emit(on))
		add_child(_ease)
	resized.connect(_place)
	_place()
	go.grab_focus.call_deferred()


func _place() -> void:
	var unit := size.y / 720.0
	_page.scale = Vector2.ONE * unit
	_page.queue_redraw()
	_place_photo()
	_place_standing()
	_bar.scale = Vector2.ONE * unit
	_bar.position = Vector2(size.x * 0.5 + 6.0 * unit, 560.0 * unit)
	if _ease != null:
		_ease.scale = _bar.scale
		_ease.position = Vector2(size.x * 0.5 - 336.0 * unit, 412.0 * unit)
		# Clear of the bar, and of the card of somebody found a moment ago.
		if _standing != null: _ease.position = Vector2(size.x * 0.5 - 266.0 * unit, 572.0 * unit)


## In the middle of what the page leaves free on the left, smaller where that is narrow.
func _place_photo() -> void:
	if _photo == null or size.y < 2.0: return
	var unit := size.y / 720.0
	var free := size.x / unit * 0.5 - 60.0
	_photo.scale = Vector2.ONE * unit * minf(1.0, (free - 40.0) / (ResultShot.PRINT.x + 24.0))
	_photo.position = Vector2(free * 0.5 - (1.0 - _slide()) * 160.0, 356.0) * unit
	_photo.modulate.a = _slide()
	_photo.pressed = 1.0 if calm else clampf((_age - 0.34) / 0.14, 0.0, 1.0)


func _place_standing() -> void:
	if _standing == null or size.y < 2.0: return
	var unit := size.y / 720.0
	var free := size.x / unit * 0.5 - 60.0
	_standing.scale = Vector2.ONE * unit * minf(1.0, (free - 30.0) / BossStanding.WIDE)
	_standing.position = Vector2(free * 0.5 - (1.0 - _slide()) * 160.0, 372.0) * unit
	_standing.modulate.a = _slide()
	_standing.drain(1.0 if calm else ease(clampf((_age - 0.25) / COUNT_SECONDS, 0.0, 1.0), 0.4))


func _process(delta: float) -> void:
	_age += delta
	if _age < 1.0:
		_place_photo()
		_place_standing()
	if _age < 3.0: queue_redraw()
	if _age < 0.3 and _page != null: _page.queue_redraw()


func _slide() -> float:
	return 1.0 if calm else ease(clampf(_age / 0.22, 0.0, 1.0), 0.3)


func _card(area: Vector2) -> Rect2:
	return Rect2(area.x * 0.5 - 60.0 + (1.0 - _slide()) * 300.0, 96, 560, 528)


func _draw_page() -> void:
	if size.y < 2.0: return
	var area := size * 720.0 / size.y
	_page.draw_rect(Rect2(Vector2.ZERO, area), Color(0.01, 0.02, 0.03, 0.55 * _slide()))
	Collage.page(_page, _card(area))


func _draw() -> void:
	if size.y < 2.0 or outcome.is_empty(): return
	var unit := size.y / 720.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
	var area := size / unit
	var card := _card(area)
	var x := card.position.x + 34.0
	_words(Vector2(x, 146), str(get_meta("title")), 26, INK, true)
	if _photo != null or _standing != null: pass
	elif outcome.cleared: _draw_rank(Vector2(area.x * 0.5 - 250.0, 340), str(outcome.rank))
	else: _words(Vector2(area.x * 0.5 - 330.0, 370), "斷線", 92, Color("#ff4a36"), true)
	var y := 200.0
	for row: Array in _numbers():
		_words(Vector2(x, y), str(row[0]), 19, DIM)
		_words(Vector2(x + 180, y), str(row[1]), 24, row[2])
		y += 36.0
	draw_rect(Rect2(x, y - 14, 492, 1), Color(INK, 0.2))
	y += 24.0
	var share := 1.0 if calm else clampf((_age - 0.25) / COUNT_SECONDS, 0.0, 1.0)
	_words(Vector2(x, y), "零件", 19, DIM)
	_words(Vector2(x + 180, y), "+%d" % int(round(int(report.get("parts", 0)) * share)), 28, PARTS)
	_words(Vector2(x + 290, y), "共 %d" % int(ledger.get("parts", 0)), 18, DIM)
	y += 38.0
	_words(Vector2(x, y), "底片", 19, DIM)
	_words(Vector2(x + 180, y), "+%d" % int(round(int(report.get("film", 0)) * share)), 28, FILM)
	_words(Vector2(x + 290, y), "共 %d" % int(ledger.get("film", 0)), 18, DIM)
	y += 40.0
	var notes := _notes()
	for note: Array in notes:
		_words(Vector2(x, y), str(note[0]), 18, note[1])
		y += 27.0 if notes.size() < NOTES else 25.0
	_draw_goal(Vector2(x, 512))


func _numbers() -> Array:
	var hits := int(outcome.get("hits_taken", 0))
	return [
		["時間", "%d.%d 秒" % [int(outcome.seconds), int(fmod(outcome.seconds, 1.0) * 10.0)], INK],
		["最長連段", str(int(outcome.max_combo)), INK],
		["被打到", "%d 次" % hits if hits > 0 else "0", INK if hits > 0 else Paper.GOLD],
	]


func _notes() -> Array:
	var notes: Array = []
	if int(outcome.get("dropped_parts", 0)) > 0: notes.append(["有 %d 個零件掉在原地，回去就撿得到。" % int(outcome.dropped_parts), PARTS])
	if not str(report.get("contract", "")).is_empty(): notes.append(["懸賞完成：%s" % Contracts.TABLE[report.contract].name, Paper.GOLD])
	elif report.get("new_best", false): notes.append(["你破紀錄了", Paper.GOLD])
	elif report.get("first", false): notes.append(["你第一次打贏這裡", Paper.GOLD])
	# Time to read about whoever came back, which there was not in the fight.
	var names: Array = outcome.get("names", [])
	var room := NOTES - notes.size() - (0 if shot.is_empty() else 1)
	if names.size() == 1 or names.size() <= room:
		for person: Dictionary in names: notes.append(["%s　%s" % [person.name, person.line], INK])
	elif not names.is_empty():
		for person: Dictionary in names.slice(0, room - 1): notes.append(["%s　%s" % [person.name, person.line], INK])
		var others := names.size() - maxi(0, room - 1)
		notes.append([("還有 %d 個人也回來了，拍貼本的「名冊」都看得到。" if room > 1 else "你救回 %d 個人，拍貼本的「名冊」都看得到。") % others, INK])
	if shot.get("kept", false): notes.append(["照片收進拍貼本了，在%s那一頁。" % shot.page, FILM])
	elif not shot.is_empty(): notes.append(["照片沒有存到。你再打贏一次，就會重新拍一張。", Paper.CORAL])
	return notes.slice(0, NOTES)


## The hook: what the next few parts turn into.
func _draw_goal(at: Vector2) -> void:
	var goal: Dictionary = report.get("next", {})
	if goal.is_empty(): return
	var row: Dictionary = Modules.TABLE[goal.id]
	var short := int(goal.parts) + int(goal.film)
	var full := maxi(1, int(row.parts) + int(row.film))
	if short == 0:
		_words(at, "可以買「%s」了，去廣場西邊的員工宿舍" % row.name, 20, Paper.GOLD)
	else:
		var lack := PackedStringArray()
		if int(goal.parts) > 0: lack.append("零件 %d" % int(goal.parts))
		if int(goal.film) > 0: lack.append("底片 %d" % int(goal.film))
		_words(at, "還差%s，就能買「%s」" % ["、".join(lack), row.name], 20, INK)
	draw_rect(Rect2(at + Vector2(0, 14), Vector2(492, 8)), Paper.OUTLINE)
	draw_rect(Rect2(at + Vector2(0, 14), Vector2(492.0 * (1.0 - float(short) / full), 8)), Paper.GOLD if short == 0 else PARTS)


func _draw_rank(at: Vector2, rank: String) -> void:
	var t := 1.0 if calm else clampf((_age - 0.12) / 0.16, 0.0, 1.0)
	if t <= 0.0: return
	var tone: Color = RANK_TONES.get(rank, INK)
	var extent := int(lerpf(420.0, 250.0, ease(t, 0.25)))
	var font := Paper.numeral_font()
	var wide := font.get_string_size(rank, HORIZONTAL_ALIGNMENT_LEFT, -1, extent).x
	draw_string_outline(font, at + Vector2(-wide * 0.5, extent * 0.36), rank, HORIZONTAL_ALIGNMENT_LEFT, -1, extent, 22, Color(0.01, 0.02, 0.03, t))
	draw_string(font, at + Vector2(-wide * 0.5, extent * 0.36), rank, HORIZONTAL_ALIGNMENT_LEFT, -1, extent, Color(tone, t))
	_words(at + Vector2(-46, 150), "評價", 22, Color(Paper.ON_ACCENT, t))


func _words(at: Vector2, text: String, extent: int, tone: Color, title := false) -> void:
	draw_string(Paper.display_font() if title else Paper.font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, extent, tone)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave.emit()
