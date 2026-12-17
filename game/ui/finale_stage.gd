extends "res://game/ui/ensemble_stage.gd"
## The shot looks out from the apron. When the director changes his
## mark the curtains close first, so nobody skates across the floor.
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
var _seen := -1
var _time := 1.0


func prepare(story: Finale, world: Node3D) -> void:
	finale = story
	prepare_cast(world)
	art = Art.open(SET)
	audience = Art.open(ROW)
	flats = Art.open(Art.FLATS)
	loans = Art.open(LOANS)


func refresh() -> void:
	if _seen != finale.beat:
		_seen = finale.beat
		var timed := _seen in [Finale.Beat.SCENERY, Finale.Beat.CALL, Finale.Beat.JOIN, Finale.Beat.SIGNED]
		_time = 0.0 if timed and not Paper.reduced_motion() else 1.0
		set_process(_time < 1.0)
	queue_redraw()


func _process(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta): return
	var duration := 0.45 if _seen == Finale.Beat.SCENERY else 1.05
	_time = 1.0 if Paper.reduced_motion() else minf(1.0, _time + minf(delta, 0.1) / duration)
	if _time >= 1.0: set_process(false)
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
	if joined: _person(crew, DIRECTOR[2 if _seen >= Finale.Beat.SHUTTER else 0], 640, 514, 229)
	_cast(joined)
	if _seen in [Finale.Beat.INVITE, Finale.Beat.LENS]:
		_prop(CAMERA, 640, 583, 196, true)
	if _seen >= Finale.Beat.SCENERY:
		_souvenir()
	if not joined and _seen >= Finale.Beat.LENS:
		_person(crew, DIRECTOR[0], -40 if _seen == Finale.Beat.LENS else -15, 522, 228)
	if _seen == Finale.Beat.JOIN and _time < 1.0:
		_drape(smoothstep(0, 0.39, _time) - smoothstep(0.48, 1.0, _time))


func _cast(joined: bool) -> void:
	var signed := _seen >= Finale.Beat.SHUTTER
	var camera := _seen in [Finale.Beat.LENS, Finale.Beat.CALL]
	var calling := _seen >= Finale.Beat.CALL and not joined
	_person(crew, BAKER[2 if signed else 0], 307, 491, 219)
	_person(crew, LULU[2 if signed else (1 if camera else 0)], 944, 498, 214)
	_actor(visitors.ticket_greet if signed or _seen == Finale.Beat.INVITE else visitors.ticket, 145, 546, Cast.stage_height("ticket",PLAYER_HEIGHT))
	_actor(visitors.announcer_greet if signed or calling else visitors.announcer, 1103, 540, Cast.stage_height("announcer",PLAYER_HEIGHT))
	_actor(visitors.wave if signed or calling else visitors.hero, 469, 560, PLAYER_HEIGHT, 0.961)
	var imp: Texture2D = visitors.imp_greet if signed else (visitors.reach if calling else visitors.imp)
	_actor(imp, 785, 563, Cast.stage_height("imp",PLAYER_HEIGHT))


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
