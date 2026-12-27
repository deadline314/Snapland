extends Control
## Everything a party sees between the games, in the glass of the pink sticker
## machine: who sits where, the towers of points, the group photograph and the
## winner's stamp. Pictures only: it reads the crew, the points and the booth, and
## the screen decides what happens. Drawn on the machine's own 1344 x 756 stage.

const CameraFlash = preload("res://game/ui/camera_flash.gd")
const Machine = preload("res://game/photo/sticker_machine.gd")
const Stamps = preload("res://game/photo/stamp_book.gd")
const Cast = preload("res://game/minigames/party/party_cast.gd")
const Crew = preload("res://game/minigames/party/party_crew.gd")
const Hands = preload("res://game/minigames/party/party_hands.gd")
const Booth = preload("res://game/minigames/party/party_booth.gd")
const Tally = preload("res://game/minigames/party/party_tally.gd")
const Sheet = preload("res://game/minigames/party/group_sheet.gd")
const Caption = preload("res://game/ui/caption_style.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const Props = preload("res://game/ui/pixel_props.gd")
const STAGE := Machine.STAGE
const MAIN := Machine.MAIN
const SIDE := Machine.SIDE
const HINT := Machine.HINT
const MILK := Machine.MILK
const DIM := Machine.DIM
const INK := Machine.INK
const CROWN := Sheet.CROWN
## The big picture in the middle of the glass.
const LOOK := Rect2(MAIN.position + Vector2(251, 5), Vector2(326, 407.5))
const FLOOR := 448.0
const STEP := 20.0
## How high the towers of several winners may be: their names stand above the crowns.
const TIE_ROOM := 77.0
## How big people stand on their towers.
const FIGURE := 1.05
const HALL := "res://assets/minigames/backdrops/sets/circus-yard.webp"
const GAIN_AT := 0.7
const GAIN_EVERY := 0.28


## Lies over the pictures: falling stamps, captions, the flash.
class Over extends Control:
	var view: Control
	func _init() -> void:
		size = STAGE
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void: view.paint_over(self)


## lobby, score, booth, keep, done
var mode := "lobby"
var crew: Crew
var cast: Cast
var still := false
var clock := 0.0
var age := 0.0
## The line on the cream plate under the glass.
var hint := ""
var news := "":
	set(value):
		news = value
		_news_at = age
## score: standings so far, the points of the last game, and whether it was the last one.
var tally: Tally
var gained: Array = []
var final := false
var number := 1
var pressed: Dictionary = {}
var booth: Booth
var sheet: Sheet
## keep: old stickers to choose from, and which.
var old_prints: Array = []
var chosen := 0
var closing_line := ""

## Sounds that belong to the pictures, taken by the screen.
var cues: Array[String] = []

var _news_at := -9.0
var _counted := 0
var _flash := 0.0
var _shake := 0.0
var _seen_shots := 0
var _seen_hits := 0
var _seats: Array[Sheet.Picture] = []
var _look: Sheet.Picture
var _over: Over
## Behind the towers; only here while they are.
var _hall: Texture2D


func _init() -> void:
	size = STAGE
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR


func setup(who: Crew, figures: Cast, calm: bool) -> void:
	crew = who
	cast = figures
	still = calm


func _ready() -> void:
	for seat in Crew.SEATS:
		var picture := Sheet.Picture.new()
		picture.cast = cast
		var spot := seat_rect(seat)
		picture.position = spot.position
		picture.scale = spot.size / Sheet.SHEET
		add_child(picture)
		_seats.append(picture)
	_look = Sheet.Picture.new()
	_look.cast = cast
	_look.tags = true
	add_child(_look)
	_over = Over.new()
	_over.view = self
	add_child(_over)
	show_mode("lobby")


func show_mode(next: String) -> void:
	mode = next
	clock = 0.0
	_counted = 0
	pressed.clear()
	for picture in _seats: picture.visible = next == "lobby"
	_look.hide()
	_hall = load(HALL) if next == "score" else null
	if is_instance_valid(sheet): sheet.visible = next in ["booth", "done"]


## A new sheet for a new group; the old one goes with it.
func start_booth(state: Booth) -> void:
	booth = state
	if is_instance_valid(sheet): sheet.queue_free()
	sheet = Sheet.new()
	sheet.cast = cast
	sheet.crowned = booth.winners
	_seen_shots = 0
	_seen_hits = 0
	add_child(sheet)
	move_child(_over, -1)
	show_mode("booth")


static func seat_rect(seat: int) -> Rect2:
	return Rect2(MAIN.position + Vector2(17 + seat * 203, 58), Vector2(184, 230))


func _process(delta: float) -> void:
	age += delta
	clock += delta
	_flash = maxf(0.0, _flash - delta * 2.6)
	_shake = maxf(0.0, _shake - delta * 5.0)
	if mode == "lobby": _fill_seats()
	elif mode == "booth" and booth != null: _follow_booth()
	elif mode == "done": _place(sheet, _slide_out())
	elif mode == "score": _count_points()
	queue_redraw()
	_over.queue_redraw()


func _place(piece: Control, area: Rect2) -> void:
	if not is_instance_valid(piece): return
	piece.scale = area.size / Sheet.SHEET
	piece.position = area.position


## Somebody in the seat, or the curtain.
func _fill_seats() -> void:
	for seat in Crew.SEATS:
		var here := crew.is_human(seat)
		var pose := 0
		if here: pose = 1 if crew.rows[seat].ready else 0
		var want := {"backdrop": ["candy", "circus", "harbor", "nightmarket"][seat], "pose": pose, "seat": seat} if here else {}
		if _seats[seat].get_meta(&"want", 1) is Dictionary and _seats[seat].get_meta(&"want") == want: continue
		_seats[seat].set_meta(&"want", want)
		_seats[seat].shot = {} if want.is_empty() else {"backdrop": want.backdrop, "people": [{"seat": seat, "pose": pose}], "extra": ""}
		_seats[seat].queue_redraw()


func _follow_booth() -> void:
	var shooting := booth.phase == "shoot" and not booth.finished_shooting()
	_look.visible = booth.phase == "shoot"
	if booth.shots.size() != _seen_shots:
		_seen_shots = booth.shots.size()
		_flash = 1.0
		sheet.shots = booth.shots
		sheet.refresh()
	if _look.visible:
		_look.shot = booth.preview()
		_look.tags = shooting and not booth.looking()
		_place(_look, LOOK)
		_look.queue_redraw()
		_place(sheet, Rect2(SIDE.position + Vector2(8, 88), Vector2(196, 245)))
		return
	var hits: int = booth.slams()[0]
	if booth.phase == "slam" and hits != _seen_hits:
		_shake = 1.0
	_seen_hits = hits
	if sheet.hits != hits or sheet.pranks.size() != booth.pranks.size():
		sheet.pranks = booth.pranks
		sheet.hits = hits
		sheet.refresh()
	var kick := Vector2.ZERO if still else Vector2(sin(age * 90.0), cos(age * 70.0)) * 7.0 * _shake
	_place(sheet, Rect2(LOOK.position + kick, LOOK.size))


## The print comes out of the slot and up to the glass.
func _slide_out() -> Rect2:
	var share := 1.0 if still else smoothstep(0.15, 1.0, clock)
	var from := Rect2(Machine.SLOT.position + Vector2(8, 10), Vector2(56, 70))
	return Rect2(from.position.lerp(LOOK.position, share), from.size.lerp(LOOK.size, share))


# --- Picture --------------------------------------------------------------------

func _draw() -> void:
	var body := Stamps.art("machine")
	if body != null: draw_texture_rect_region(body, Rect2(Vector2.ZERO, STAGE), Machine.CABINET)
	_glass(MAIN)
	_glass(SIDE)
	match mode:
		"lobby": _draw_lobby()
		"score": _draw_score()
		"booth": _draw_booth()
		"keep": _draw_keep()
		"done": _draw_done()
	if not hint.is_empty(): _fit(hint, HINT.position + Vector2(8, 49), 23, INK, HINT.size.x - 16)


## Flat: glow
func _glass(area: Rect2) -> void:
	Props.bands(self, area, Machine.GLASS, Color("#17323f"))


## Above the pictures.
func paint_over(canvas: Control) -> void:
	if mode == "booth" and booth != null: _paint_booth(canvas)
	if mode == "lobby": _paint_lobby(canvas)
	if not news.is_empty() and age - _news_at < 2.8:
		var wide := Paper.font().get_string_size(news, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 48.0
		var area := Rect2(MAIN.get_center().x - wide * 0.5, MAIN.end.y - 54, wide, 42)
		_card(canvas, area, Paper.TICKET, INK)
		_say(canvas, news, area.position + Vector2(0, 30), 24, INK, wide, HORIZONTAL_ALIGNMENT_CENTER)
	if _flash > 0.0: _paint_flash(canvas)


## Flat: glow
func _paint_flash(canvas: Control) -> void:
	CameraFlash.draw(canvas, MAIN, _flash * _flash, still)


## Flat: mark
func _card(canvas: CanvasItem, area: Rect2, paper: Color, edge: Color) -> void:
	canvas.draw_rect(Rect2(area.position + Vector2(3, 5), area.size), Color(0.05, 0.0, 0.05, 0.4))
	canvas.draw_rect(area, paper)
	canvas.draw_rect(area, edge, false, 3.0)


func _say(canvas: CanvasItem, text: String, at: Vector2, points: int, tone: Color, wide := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	canvas.draw_string(Paper.font(), at, text, align, wide, points, tone)


## One centred line, made smaller until it fits.
func _fit(text: String, at: Vector2, points: int, tone: Color, wide: float, canvas: CanvasItem = self) -> void:
	while points > 13 and Paper.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > wide: points -= 1
	_say(canvas, text, at, points, tone, wide, HORIZONTAL_ALIGNMENT_CENTER)


## Flat: mark
func _key(canvas: CanvasItem, letter: String, middle: Vector2, points := 20) -> void:
	var wide := maxf(34.0, Paper.font().get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + 20.0)
	var area := Rect2(middle - Vector2(wide * 0.5, 17), Vector2(wide, 34))
	canvas.draw_rect(Rect2(area.position + Vector2(0, 5), area.size), Color("#1a0f16"))
	canvas.draw_rect(area, Color("#1a0f16"))
	canvas.draw_rect(area.grow(-3), Paper.TICKET)
	_say(canvas, letter, area.position + Vector2(0, 17 + points * 0.36), points, INK, wide, HORIZONTAL_ALIGNMENT_CENTER)


# --- Who is playing ----------------------------------------------------------------

func _draw_lobby() -> void:
	_say(self, "一起玩", MAIN.position + Vector2(20, 40), 30, MILK)
	_say(self, "玩三個小遊戲，最後大家一起拍一組四格合照。", MAIN.position + Vector2(130, 38), 20, DIM)
	_say(self, "一共幾個人", SIDE.position + Vector2(0, 46), 22, MILK, SIDE.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_say(self, str(crew.wanted), SIDE.position + Vector2(0, 138), 84, MILK, SIDE.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_say(self, "按上下可以改人數", SIDE.position + Vector2(0, 176), 18, DIM, SIDE.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var robots := crew.wanted - crew.humans().size()
	var art := Stamps.art("extra_robot")
	if robots <= 0 or crew.humans().is_empty(): return
	if art != null:
		var bob := 0.0 if still else 5.0 * absf(sin(age * 4.0))
		draw_texture_rect(art, Rect2(SIDE.position + Vector2(40, 208 - bob), Vector2(132, 132) * Vector2(1.0, float(art.get_height()) / art.get_width())), false)
	_say(self, "有 %d 個位子電腦來玩" % robots, SIDE.position + Vector2(0, 400), 18, MILK, SIDE.size.x, HORIZONTAL_ALIGNMENT_CENTER)


## Flat: mark
func _paint_lobby(canvas: Control) -> void:
	var here := crew.humans()
	var free: Array = [Hands.LEFT, Hands.RIGHT, Hands.PAD].filter(func(kind: String) -> bool: return kind == Hands.PAD or crew.seat_of(kind) < 0)
	var empty := 0
	for seat in Crew.SEATS:
		var spot := seat_rect(seat)
		canvas.draw_rect(spot, Cast.tint(seat) if crew.is_human(seat) else Color("#8d6f86"), false, 5.0)
		var under := spot.position + Vector2(spot.size.x * 0.5, spot.size.y)
		if crew.is_human(seat):
			Cast.mark(canvas, seat, spot.position + Vector2(20, 14), 62, -0.16)
			_say(canvas, Cast.title(seat), under + Vector2(-92, 34), 26, Cast.tint(seat), 184, HORIZONTAL_ALIGNMENT_CENTER)
			_say(canvas, Hands.device_name(crew.device(seat)) + ("，你的主角" if seat == 0 and cast.has_hero else ""), under + Vector2(-92, 58), 17, DIM, 184, HORIZONTAL_ALIGNMENT_CENTER)
			if crew.rows[seat].ready: Caption.draw(canvas, spot.get_center() + Vector2(0, 74), "好了！", 46, true, 9.0, still)
			var device := crew.device(seat)
			_key(canvas, Hands.cap(device), under + Vector2(-38, 84), 18)
			_say(canvas, "等一下" if crew.rows[seat].ready else "準備好", under + Vector2(20, 91), 18, MILK)
			_key(canvas, Hands.cap(device, &"leave"), under + Vector2(-38, 121), 16 if Hands.cap(device, &"leave").length() > 5 else 18)
			_say(canvas, "離開", under + Vector2(20, 128), 18, DIM)
			continue
		var stand := crew.wanted > here.size() + empty
		if empty == 0 or here.is_empty() and empty < free.size():
			# The keys that still work, one empty seat each, so that nobody has to read a list.
			for index in (free.size() if not here.is_empty() else 1):
				var kind: String = free[index if not here.is_empty() else empty]
				var row := under + Vector2(0, 26 + index * 38)
				_key(canvas, Hands.cap(kind), row + Vector2(-52, 0), 18)
				_say(canvas, Hands.device_name(kind) if free.size() > 1 or here.is_empty() else "手把", row + Vector2(-14, 7), 18, MILK)
		else: _say(canvas, "電腦來玩" if stand and not here.is_empty() else "空著", under + Vector2(-92, 34), 20, DIM, 184, HORIZONTAL_ALIGNMENT_CENTER)
		empty += 1


# --- Points ------------------------------------------------------------------------

## How many of this game's points have already dropped under somebody.
func _landed(seat: int) -> int:
	var row := _gain(seat)
	return clampi(floori((clock - GAIN_AT) / GAIN_EVERY) + 1, 0, int(row.get("points", 0)))


func _gain(seat: int) -> Dictionary:
	for row: Dictionary in gained:
		if row.seat == seat: return row
	return {}


func take_cues() -> Array[String]:
	var out := cues.duplicate()
	cues.clear()
	return out


func _count_points() -> void:
	var now := 0
	for row: Dictionary in gained: now = maxi(now, _landed(row.seat))
	if now > _counted: cues.append("pickup_part")
	_counted = now
	if final and not counting() and _counted < 9:
		_counted = 9
		cues.append("success")


func counting() -> bool: return clock < GAIN_AT + GAIN_EVERY * 3.0 + 0.3


## Stickers of a tower lie closer together once several people have won.
func _step(best: Array[int]) -> float:
	if not final or counting() or best.size() < 2: return STEP
	var close := minf(STEP, TIE_ROOM / maxf(1.0, float(tally.points[best[0]])))
	return lerpf(STEP, close, 1.0 if still else smoothstep(0.0, 0.35, clock - GAIN_AT - GAIN_EVERY * 3.0 - 0.3))


## Everybody stands on a tower of their own stickers, one for each point.
func _draw_score() -> void:
	if _hall != null:
		var tall := _hall.get_width() * MAIN.size.y / MAIN.size.x
		draw_texture_rect_region(_hall, MAIN, Rect2(0, _hall.get_height() - tall, _hall.get_width(), tall), Color(0.8, 0.76, 0.84))
	var seats := crew.players()
	var best := tally.winners()
	var over := not counting()
	var step := _step(best)
	if final and over: _name_winners(best, seats)
	else: _say(self, "第 %d 局的結果" % number, MAIN.position + Vector2(20, 38), 26, MILK)
	for index in seats.size():
		var seat := seats[index]
		var x := MAIN.position.x + MAIN.size.x * (index + 0.5) / seats.size()
		var row := _gain(seat)
		var count: int = tally.points[seat] - int(row.get("points", 0)) + _landed(seat)
		var since := clock - GAIN_AT - GAIN_EVERY * (_landed(seat) - 1)
		var squash := 0.0 if still or _landed(seat) == 0 else 0.14 * exp(-since * 9.0) * cos(since * 30.0)
		Props.contact_shadow(self, Vector2(x, FLOOR + 4), 120.0, 0.5)
		for number_at in count:
			Cast.mark(self, seat, Vector2(x + (3.0 if number_at % 2 else -3.0), FLOOR - 22 - number_at * step), 58, 0.1 * (1 if number_at % 2 else -1))
		var feet := Vector2(x, FLOOR - (count * step + 22 if count > 0 else 0))
		var won := final and over and seat in best
		var lost: bool = final and over and not won
		var mood := "plain"
		if lost: mood = ["sorry", "shocked", "stinky"][index % 3]
		elif won: mood = "tongue"
		if won and not still: feet.y -= 16.0 * absf(sin(clock * 7.0))
		Cast.stand(self, cast.pose(seat, &"up" if won or _landed(seat) > 0 and not over else &"idle", mood), feet, FIGURE, 0.0, Vector2(1.0 + squash, 1.0 - squash))
		if won: Stamps.draw_stamp(self, CROWN, feet + Vector2(0, -158 * FIGURE), 66, 0.12)
		_say(self, "%d 分" % count, Vector2(x - 90, FLOOR + 38), 26, MILK, 180, HORIZONTAL_ALIGNMENT_CENTER)
		if pressed.has(seat): _say(self, "好了", Vector2(x + 34, FLOOR + 38), 18, Cast.tint(seat), 80, HORIZONTAL_ALIGNMENT_CENTER)
	_say(self, "這一局", SIDE.position + Vector2(0, 38), 24, MILK, SIDE.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	for index in gained.size():
		var row: Dictionary = gained[index]
		var y := SIDE.position.y + 92 + index * 82
		_say(self, "第 %d 名" % (row.place + 1), Vector2(SIDE.position.x + 12, y + 8), 20, DIM)
		Cast.mark(self, row.seat, Vector2(SIDE.position.x + 104, y), 52)
		_say(self, "+%d" % row.points, Vector2(SIDE.position.x + 140, y + 12), 32, Cast.tint(row.seat))


## One winner is named beside their tower, which may reach the top; several over the
## heads of all.
func _name_winners(best: Array[int], seats: Array[int]) -> void:
	var aside := 0.5 if best.size() > 1 else 0.7 if seats.find(best[0]) * 2 < seats.size() else 0.3
	var at := MAIN.position + Vector2(MAIN.size.x * aside, 48.0 if best.size() == 1 else 30.0)
	Caption.draw(self, at, Cast.names(best) + "贏了！", 54 if best.size() < 3 else 46, true, clock - GAIN_AT - GAIN_EVERY * 3.0 - 0.3, still)


# --- The group photograph --------------------------------------------------------------

func _draw_booth() -> void:
	if booth.phase == "shoot":
		_say(self, "第 %d 張" % mini(Booth.SHOTS, booth.shots.size() + 1), SIDE.position + Vector2(0, 50), 28, MILK, SIDE.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_say(self, "一共 4 張", SIDE.position + Vector2(0, 374), 20, DIM, SIDE.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		for index in booth.seats.size(): _pose_card(booth.seats[index], index)
		return
	var boss := booth.boss()
	_stamp_tray(boss)
	_victims(boss)
	_reaction()


## What each player does just now, and with which keys.
func _pose_card(seat: int, index: int) -> void:
	var area := Rect2(MAIN.position + Vector2(12 if index % 2 == 0 else 594, 14 + (index / 2) * 200), Vector2(222, 186))
	_card(self, area, Color("#3a2450"), Cast.tint(seat))
	Cast.mark(self, seat, area.position + Vector2(30, 28), 54, -0.1)
	_say(self, Cast.title(seat), area.position + Vector2(64, 36), 24, Cast.tint(seat))
	_say(self, str(Booth.POSES[booth.poses[seat]][0]), area.position + Vector2(0, 84), 30, MILK, area.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if not crew.is_human(seat):
		_say(self, "電腦", area.position + Vector2(0, 134), 20, DIM, area.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var device := crew.device(seat)
	_key(self, Hands.cap(device, &"move"), area.position + Vector2(52, 120), 18)
	_say(self, "換姿勢", area.position + Vector2(104, 127), 19, DIM)
	_key(self, Hands.cap(device), area.position + Vector2(52, 160), 18)
	_say(self, "擠到前面", area.position + Vector2(104, 167), 19, DIM)


## The winner's stamps, to the right of the print.
func _stamp_tray(boss: int) -> void:
	var from := MAIN.position + Vector2(598, 0)
	var choosing := booth.phase == "choose"
	_say(self, "%s的印章" % Cast.title(boss), from + Vector2(0, 38), 24, Cast.tint(boss), 216, HORIZONTAL_ALIGNMENT_CENTER)
	for index in Booth.PRANKS.size():
		var spot := Rect2(from + Vector2(10 + (index % 2) * 102, 54 + (index / 2) * 90), Vector2(94, 84))
		var held := index == booth.prank
		if held: _card(self, spot, Paper.TICKET, Cast.tint(boss))
		Stamps.draw_stamp_in(self, Booth.PRANKS[index], Rect2(spot.get_center() - Vector2(38, 38), Vector2(76, 76)), Color.WHITE if held or choosing else Color(0.6, 0.55, 0.62))


## Whose face it will be, to the left of it.
func _victims(boss: int) -> void:
	var from := MAIN.position + Vector2(8, 0)
	_say(self, "蓋在誰的臉上", from + Vector2(0, 38), 24, MILK, 230, HORIZONTAL_ALIGNMENT_CENTER)
	var here := booth.others()
	var tall := 350.0 / here.size()
	for index in here.size():
		var seat := here[index]
		var spot := Rect2(from + Vector2(6, 56 + index * tall), Vector2(218, tall - 8))
		var aimed := seat == booth.victim
		_card(self, spot, Color("#4a2d63") if aimed else Color("#2c1c3e"), Cast.tint(seat) if aimed else Color("#5b4470"))
		var room := minf(0.72, (tall - 12.0) / 150.0)
		Cast.stand(self, cast.pose(seat, &"up" if aimed else &"idle", "shocked" if aimed else "plain"), Vector2(spot.position.x + 58, spot.end.y - 4), room)
		Cast.mark(self, seat, Vector2(spot.end.x - 66, spot.get_center().y - 14), 46)
		_say(self, Cast.title(seat), Vector2(spot.end.x - 116, spot.get_center().y + 34), 22, Cast.tint(seat), 100, HORIZONTAL_ALIGNMENT_CENTER)


func _reaction() -> void:
	if booth.phase == "choose":
		var boss := booth.boss()
		_say(self, "贏的人", SIDE.position + Vector2(0, 44), 24, MILK, SIDE.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var feet := Vector2(SIDE.get_center().x, SIDE.end.y - 40)
		Cast.stand(self, cast.pose(boss, &"up", "tongue"), feet, 1.7)
		Stamps.draw_stamp(self, CROWN, feet + Vector2(0, -252), 86, 0.1)
		return
	var prank: Dictionary = booth.pranks[-1]
	var hits: int = booth.slams()[0]
	var bump := 0.0 if still else 0.12 * _shake
	var feet := Vector2(SIDE.get_center().x, SIDE.end.y - 40)
	_say(self, Cast.title(prank.on), SIDE.position + Vector2(0, 44), 26, Cast.tint(prank.on), SIDE.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	Cast.stand(self, cast.pose(prank.on, &"up" if hits < Booth.SHOTS else &"idle", "shocked" if hits < Booth.SHOTS else "sorry"), feet, 1.7, 0.0, Vector2(1.0 + bump, 1.0 - bump))
	if hits > 0: Stamps.draw_stamp(self, prank.stamp, feet + Cast.FACE * 1.7 * Vector2(1.0, 1.0 - bump), Sheet.STAMP * 1.7, -0.12)


## Flat: mark
func _paint_booth(canvas: Control) -> void:
	if booth.phase == "shoot":
		var left := booth.left()
		canvas.draw_rect(LOOK, Paper.TICKET, false, 6.0)
		if left > 0.0 and left < 3.0: Caption.draw(canvas, LOOK.position + Vector2(LOOK.size.x * 0.5, 62), str(ceili(left)), 92, true, 1.0 - fposmod(left, 1.0), still)
		return
	if booth.phase == "choose" and booth.time > 0.25:
		var spot := _face_on_glass(0, booth.victim)
		var hover := Vector2.ZERO if still else Vector2(8 * sin(age * 5.0), -34 + 10 * sin(age * 8.0))
		Stamps.draw_stamp(canvas, Booth.PRANKS[booth.prank], spot.at + hover, spot.size * 1.5, 0.1 * sin(age * 4.0), Color(1, 1, 1, 0.92))
	elif booth.phase == "slam":
		var now := booth.slams()
		if now[0] < Booth.SHOTS:
			var prank: Dictionary = booth.pranks[-1]
			var spot := _face_on_glass(now[0], prank.on)
			var fall: float = now[1] * now[1]
			Stamps.draw_stamp(canvas, prank.stamp, spot.at + Vector2(0, -150 * (1.0 - fall)), spot.size * lerpf(4.2, 1.0, fall), lerpf(0.6, -0.12, fall))


func _face_on_glass(index: int, seat: int) -> Dictionary:
	var spot := sheet.spot(index, seat)
	return {"at": sheet.position + spot.at * sheet.scale, "size": spot.size * sheet.scale.x}


# --- Into the album -------------------------------------------------------------------

func _draw_keep() -> void:
	_say(self, "拍貼本滿了，要換掉哪一張？", MAIN.position + Vector2(22, 44), 28, MILK)
	for index in old_prints.size():
		var spot := Rect2(MAIN.position + Vector2(24 + (index % 4) * 200, 62 + (index / 4) * 180), Vector2(132, 165))
		if index == chosen: _card(self, spot.grow(8), Paper.TICKET, Paper.CORAL)
		var old := Machine.thumbnail(str(old_prints[index].get("frame", "")))
		if old != null: draw_texture_rect(old, spot, false)
		else: _say(self, str(old_prints[index].get("title", "")), spot.position + Vector2(4, 90), 16, INK if index == chosen else DIM, 124, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_done() -> void:
	var people := booth.seats
	var last: Dictionary = booth.pranks[-1] if not booth.pranks.is_empty() else {}
	for index in people.size():
		var seat := people[index]
		var left := index % 2 == 0
		var feet := Vector2(MAIN.position.x + (126 if left else 702), MAIN.position.y + (212 if index < 2 and people.size() > 2 else 412))
		var stamped: bool = booth.pranks.any(func(row: Dictionary) -> bool: return row.on == seat)
		var hop := 0.0 if still or stamped else 9.0 * absf(sin(age * 6.0 + index))
		Cast.stand(self, cast.pose(seat, &"idle" if stamped else &"up", "sorry" if stamped else ["tongue", "plain"][index % 2]), feet - Vector2(0, hop), 1.2)
		if seat in booth.winners: Stamps.draw_stamp(self, CROWN, feet + Vector2(0, -186 - hop), 66, 0.12)
	_say(self, "拍好了", SIDE.position + Vector2(0, 46), 30, MILK, SIDE.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var lines := closing_line.split("\n")
	for index in lines.size(): _fit(lines[index], SIDE.position + Vector2(6, 96 + index * 30), 19, DIM, SIDE.size.x - 12)
	if last.is_empty(): return
	Stamps.draw_stamp(self, last.stamp, SIDE.get_center() + Vector2(0, 60), 150, -0.12)
