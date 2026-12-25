extends "res://game/ui/ensemble_stage.gd"
## The shot looks out from the apron. When the director changes his
## mark the curtains close first, so nobody skates across the floor.
## While the register reads the log, the stage goes dark behind its 312
## records: one small lamp behind one face each. The player puts 311 of them out;
## the last one never goes out by itself.
const Finale = preload("res://game/story/theatre_finale.gd")
const SET := "res://assets/world/starlit-auditorium.webp"
const ROW := "res://assets/characters/late-audience.webp"
const LOANS := "res://assets/minigames/backdrops/props-case.webp"
const STOOL := Rect2(42,350,208,202)
# Sheet order follows the carousel; the hotel sends its bedside ghost.
const GUESTS := [
	Rect2(33,13,199,232), Rect2(277,5,212,239), Rect2(528,5,182,234),
	Rect2(25,269,239,225), Rect2(270,249,219,247), Rect2(505,241,204,255),
	Rect2(12,499,206,239), Rect2(), Rect2(239,498,240,240), Rect2(499,506,231,230),
]
var finale: Finale
var audience: Texture2D
var flats: Texture2D
var loans: Texture2D
const LOG_ROWS := [
	["03:08", "總部", "刪除 312 筆，請確認"],
	["03:08", "值班", "等一下"],
	["03:12", "值班", "確認　×311"],
	["03:12", "名冊", "第 312 筆　票務．票票"],
	["03:12", "值班", "更改　第 312 筆　→　本人"],
]
## Log rows on screen at each log beat.
const LOG_DEPTH := {Finale.Beat.ORDERED: 2, Finale.Beat.PRESSED: 3, Finale.Beat.SLIP: 4, Finale.Beat.SWAPPED: 5}
const RECORDS := 312
const RECORD_COLUMNS := 24
const FACES := "res://assets/ui/register-faces.webp"
const FACE := Vector2(42, 60)
const GRID := Vector2(678, 112)
const PITCH := Vector2(24, 35)
const SLOT := Vector2(21, 30)
## The last card once everybody else is out, and nobody is in its way.
const LAST_CARD := 3.0
## Seconds a lamp takes to go cold.
const COOLING := 0.55
const AMBER := Color("#ffb347")
const COLD := Color("#8fd0dc")
const DEAD := Color("#26313c")
const FRAME_SLOT := Rect2(548, 150, 184, 236)
var _seen := -1
var _time := 1.0
## The cards lie on a layer of their own: photographs this small need a soft filter.
var _grid: Control
var _faces: Texture2D
var _ticket: Texture2D
## Where the ticket seller's head is in her own picture.
var _last_face := Rect2()
## How many records are out, and when each of them went.
var _out := 0
var _went := PackedFloat32Array()
var _clock := 0.0


func prepare(story: Finale, world: Node3D) -> void:
	finale = story
	prepare_cast(world)
	art = Art.open(SET)
	audience = Art.open(ROW)
	flats = Art.open(Art.FLATS)
	loans = Art.open(LOANS)
	_faces = _soft(Art.open(FACES))
	_ticket = _soft(visitors.ticket)
	_last_face = _head(_ticket)
	_went.resize(RECORDS)
	_grid = Control.new()
	_grid.name = "Records"
	_grid.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grid.draw.connect(_draw_records)
	_grid.hide()
	add_child(_grid)


func refresh() -> void:
	if _seen != finale.beat:
		_seen = finale.beat
		var timed := _seen in [Finale.Beat.SCENERY, Finale.Beat.CALL, Finale.Beat.JOIN, Finale.Beat.SIGNED]
		_time = 0.0 if timed and not Paper.reduced_motion() else 1.0
		if _seen <= Finale.Beat.PRESSED: _out = 0
		set_process(_time < 1.0 or _cooling())
	_grid.visible = LOG_DEPTH.has(_seen)
	_grid.queue_redraw()
	queue_redraw()


## This many names have been confirmed by now.
func put_out(count: int) -> void:
	for index in range(_out, mini(count, RECORDS - 1)): _went[index] = _clock if not Paper.reduced_motion() else -COOLING
	_out = clampi(count, 0, RECORDS - 1)
	if _cooling(): set_process(true)
	_grid.queue_redraw()


func _cooling() -> bool:
	return _out > 0 and _clock - _went[_out - 1] < COOLING


func _process(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta): return
	_clock += minf(delta, 0.1)
	var duration := 0.45 if _seen == Finale.Beat.SCENERY else 1.05
	_time = 1.0 if Paper.reduced_motion() else minf(1.0, _time + minf(delta, 0.1) / duration)
	if _time >= 1.0 and not _cooling(): set_process(false)
	if _grid.visible: _grid.queue_redraw()
	queue_redraw()


func _draw() -> void:
	if finale == null or size.x < 1: return
	draw_set_transform(Vector2.ZERO, 0, size / FRAME)
	if art != null:
		draw_texture_rect(art, Rect2(Vector2.ZERO,FRAME),false)
	else:
		draw_rect(Rect2(Vector2.ZERO,FRAME), Color("#262439"))
		draw_rect(Rect2(0,416,1280,304), Color("#884536"))
	if _seen >= Finale.Beat.SCENERY:
		_hanging_flat(124)
		_hanging_flat(1156)
	if _seen >= Finale.Beat.CALL: _balcony()
	var joined := _seen > Finale.Beat.JOIN or (_seen == Finale.Beat.JOIN and _time >= 0.45)
	# For the photograph the interface steps aside and leaves the middle to the player.
	if joined: _person(crew, DIRECTOR[2 if _seen >= Finale.Beat.SHUTTER else 0], 469 if _seen >= Finale.Beat.SHUTTER else 640, 514, 229)
	_cast(joined)
	if _seen in [Finale.Beat.INVITE, Finale.Beat.LENS]:
		_prop(CAMERA, 640, 583, 196, true)
	if _seen >= Finale.Beat.SCENERY:
		_souvenir()
	if not joined and _seen >= Finale.Beat.LENS:
		_person(crew, DIRECTOR[0], -40 if _seen == Finale.Beat.LENS else -15, 522, 228)
	if _seen == Finale.Beat.JOIN and _time < 1.0:
		_drape(smoothstep(0, 0.39, _time) - smoothstep(0.48, 1.0, _time))
	if LOG_DEPTH.has(_seen): _register(int(LOG_DEPTH[_seen]))
	elif _seen == Finale.Beat.CHOICE: _last_frame()


func _cast(joined: bool) -> void:
	var signed := _seen >= Finale.Beat.SHUTTER
	var camera := _seen in [Finale.Beat.LENS, Finale.Beat.CALL]
	var calling := _seen >= Finale.Beat.CALL and not joined
	_person(crew, BAKER[2 if signed else 0], 307, 491, 219)
	_person(crew, LULU[2 if signed else (1 if camera else 0)], 944, 498, 214)
	_actor(visitors.ticket_greet if signed or _seen == Finale.Beat.INVITE else visitors.ticket, 145, 546, Cast.stage_height("ticket",PLAYER_HEIGHT))
	_actor(visitors.announcer_greet if signed or calling else visitors.announcer, 1103, 540, Cast.stage_height("announcer",PLAYER_HEIGHT))
	if not signed: _actor(visitors.wave if calling else visitors.hero, 469, 560, PLAYER_HEIGHT, 0.961)
	elif finale.signed(): _actor(visitors.hero, 640, 588, PLAYER_HEIGHT, 0.961)
	else: _gap(640, 588)
	var imp: Texture2D = visitors.imp_greet if signed else (visitors.reach if calling else visitors.imp)
	_actor(imp, 785, 563, Cast.stage_height("imp",PLAYER_HEIGHT))


## An empty place in the group, one person wide, with the light still on it.
func _gap(x: float, base: float) -> void:
	for ring in 5:
		draw_circle(Vector2(x, base - 118), 104.0 - ring * 17, Color(0.62, 0.84, 0.92, 0.07))
	_shadow(x, base, 58)
	draw_rect(Rect2(x - 46, base + 6, 92, 5), COLD)


## The night of the outage as the register kept it.
func _register(depth: int) -> void:
	draw_rect(Rect2(Vector2.ZERO, FRAME), Color(0.02, 0.03, 0.05, 0.86))
	var font := Paper.font()
	for i in depth:
		var row: Array = LOG_ROWS[i]
		var y := 176.0 + i * 74.0
		var tone := AMBER if str(row[1]) == "值班" else COLD
		if i == depth - 1: draw_rect(Rect2(66, y - 40, 574, 58), Color(tone, 0.12))
		draw_string(font, Vector2(84, y), str(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color(tone, 0.6))
		draw_string(font, Vector2(176, y), str(row[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color(tone, 0.6))
		draw_string(font, Vector2(248, y), str(row[2]), HORIZONTAL_ALIGNMENT_LEFT, 390, 28, tone)


func _draw_records() -> void:
	_grid.draw_set_transform(Vector2.ZERO, 0, size / FRAME)
	for i in RECORDS - 1: _record(i)
	_last_record(_seen >= Finale.Beat.SLIP)


func _place(index: int) -> Rect2:
	return Rect2(GRID + Vector2(index % RECORD_COLUMNS, index / RECORD_COLUMNS) * PITCH, SLOT)


## A face with the lamp behind it, or the empty place it leaves.
func _record(index: int) -> void:
	var area := _place(index)
	var light := 1.0
	if index < _out:
		light = 1.0 - clampf((_clock - _went[index]) / COOLING, 0.0, 1.0)
		_grid.draw_rect(area, Color(DEAD, 0.42))
		_grid.draw_rect(area.grow(-0.5), Color(DEAD, 0.9), false, 1.0)
		if light <= 0.0: return
		# The wire glows once more before it is cold.
		light *= light
	var tone := COLD.lerp(AMBER, 1.0 - light) if index < _out else COLD
	if index == _out and _seen == Finale.Beat.PRESSED: tone = COLD.lightened(0.62)
	if _faces == null:
		_grid.draw_rect(area, Color(tone, light))
		return
	_grid.draw_texture_rect_region(_faces, area, Rect2(Vector2(index % RECORD_COLUMNS, index / RECORD_COLUMNS) * FACE, FACE), Color(tone, light))


## Number 312 is the ticket seller. Hers is the only face the register shows in
## colour, and up close, once she has said so.
func _last_record(told: bool) -> void:
	var area := _place(RECORDS - 1)
	if told: area = Rect2(area.end - area.size * LAST_CARD, area.size * LAST_CARD)
	if told: _grid.draw_rect(area.grow(7), Color(0.02, 0.03, 0.05, 0.9))
	_grid.draw_rect(area, Color("#dcd3b8") if told else COLD.darkened(0.2))
	if _last_face.has_area(): _grid.draw_texture_rect_region(_ticket, area, _last_face, Color.WHITE if told else COLD)
	if told: _grid.draw_rect(area.grow(3), AMBER, false, 3)


## The same picture with smaller sizes of itself, for drawing it small.
static func _soft(picture: Texture2D) -> Texture2D:
	var image := picture.get_image() if picture != null else null
	if image == null or image.is_empty(): return picture
	if image.is_compressed(): image.decompress()
	if image.has_mipmaps() or image.generate_mipmaps() != OK: return picture
	return ImageTexture.create_from_image(image)


## Head and chest of a standing picture, in the shape of a record.
func _head(standing: Texture2D) -> Rect2:
	var image := standing.get_image() if standing != null else null
	if image == null or image.is_empty(): return Rect2()
	var body := Rect2(image.get_used_rect())
	var tall := body.size.y * 0.6
	var wide := tall * SLOT.x / SLOT.y
	return Rect2(body.get_center().x - wide * 0.5, maxf(0.0, body.position.y - tall * 0.05), wide, tall)


## Record 312 as a frame on the wall: the player's own face, or nothing.
func _last_frame() -> void:
	draw_rect(Rect2(Vector2.ZERO, FRAME), Color(0.02, 0.03, 0.05, 0.8))
	var slot := FRAME_SLOT
	draw_rect(slot.grow(12), DEAD)
	draw_rect(slot.grow(12), AMBER if finale.signed() else COLD, false, 3)
	draw_rect(slot, Color("#cfd8d6") if finale.signed() else Color("#0a0e13"))
	if finale.signed() and visitors.hero != null:
		var face: Texture2D = visitors.hero
		var whole := face.get_size()
		# Head and shoulders of the traveller's own standing pose.
		var crop := Rect2(whole.x * 0.18, whole.y * 0.02, whole.x * 0.64, whole.x * 0.64 * slot.size.y / slot.size.x)
		draw_texture_rect_region(face, slot, crop)
	var font := Paper.font()
	draw_string(font, Vector2(slot.position.x - 60, slot.end.y + 62), "312 / 312" if finale.signed() else "311 / 312", HORIZONTAL_ALIGNMENT_CENTER, slot.size.x + 120, 34, AMBER if finale.signed() else COLD)
	for i in finale.CHOICES.size():
		var chosen: bool = i == finale.answer
		var x := 250.0 if i == 0 else 1030.0
		draw_string(font, Vector2(x - 190, 290), finale.CHOICES[i], HORIZONTAL_ALIGNMENT_CENTER, 380, 34 if chosen else 27, (AMBER if i == 0 else COLD) if chosen else Color(COLD, 0.35))


func _hanging_flat(x: float) -> void:
	var rise := smoothstep(0.0, 0.94, _time) if _seen == Finale.Beat.SCENERY else 1.0
	var top := 100.0 - 295.0 * (1.0 - rise)
	var panel := Rect2(x - 74, top, 148, 148)
	for side in [-1, 1]:
		var at: float = x + 55 * side
		draw_line(Vector2(at,0), Vector2(at,top), INK, 7)
		draw_line(Vector2(at,0), Vector2(at,top), TRIM, 3)
	for rim in [[14,INK], [11,TRIM], [7,Color("#7a3929")], [4,CREAM]]:
		draw_rect(panel.grow(rim[0]), rim[1])
	if flats != null: draw_texture_rect_region(flats, panel, Art.cell(flats,finale.index,2))
	for side in [-1, 1]:
		for y in [top - 7, top + 155]:
			draw_circle(Vector2(x + 81 * side, y), 6.0, CREAM)


func _souvenir() -> void:
	_prop(STOOL, 640, 669, 82, true)
	if loans != null:
		draw_texture_rect_region(loans, Rect2(594,518,92,92), Art.cell(loans,finale.index,2))


func _balcony() -> void:
	for i in GUESTS.size():
		var slot: Rect2 = GUESTS[i]
		var sheet := audience
		if not slot.has_area():
			sheet = loans
			slot = Art.cell(loans,i,2)
		if sheet == null: continue
		var col := i % 5
		var selected := i == finale.index
		var h := 96.0 if selected else 81.0
		var w := h * slot.size.x / slot.size.y
		var x := 265.0 + col * 80.0 if i < 5 else 695.0 + col * 80.0
		var appear := smoothstep(0.04 * i, 0.52 + 0.04 * i, _time) if _seen == Finale.Beat.CALL else 1.0
		var y := 209.0 - 0.00021 * pow(x - 640, 2) + 21.0 * (1.0 - appear)
		if _seen == Finale.Beat.SIGNED: y -= 20.0 * sin(PI * clampf((_time - 0.054 * i) * 2, 0, 1))
		var center := Vector2(x, y - h * 0.48)
		for ring in 4:
			draw_circle(center, 58.0 - ring * 8, Color(0.45, 0.86, 1.0, 0.075 * appear))
		if selected:
			draw_arc(center, 49.0, 0, TAU, 48, Color(TRIM,appear), 3)
		var tint := Color(1.0,1.0,1.0,appear) if selected else Color(0.84,0.96,1,0.88 * appear)
		draw_texture_rect_region(sheet, Rect2(x - w * 0.5, y - h, w, h), slot, tint)


func _drape(amount: float) -> void:
	# A pair of velvet wings overlaps before switching the director's mark.
	var width := roundf(658 * amount)
	if width < 1: return
	for right in [false, true]:
		var start := FRAME.x - width if right else 0.0
		draw_rect(Rect2(start,0,width,FRAME.y), Color("#651635"))
		for i in 11:
			var x := start + width * i / 11.0
			draw_rect(Rect2(x,0,width / 22,FRAME.y), Color("#991f3c"))
			draw_rect(Rect2(x,0,width / 50,FRAME.y), Color("#b02c43"))
			draw_rect(Rect2(x + width / 15,0,width / 80,FRAME.y), Color("#451333"))
		var edge := start if right else width
		draw_line(Vector2(edge,0), Vector2(edge,FRAME.y), TRIM, 7)
		draw_line(Vector2(start,680), Vector2(start + width,680), TRIM, 8)
