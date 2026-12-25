extends "res://game/ui/ensemble_stage.gd"
const Party := preload("res://game/story/closing_party.gd")
const LiveView := preload("res://game/ui/live_view.gd")
const SET := "res://assets/ui/moon-pier.webp"
const WELCOME_PRINT := "res://assets/ui/welcome-memory.webp"
const CAKE := Rect2(38,10,216,272)
const STOOL := Rect2(42,350,208,202)
const BELL := Rect2(336,299,176,259)
## An own sticker hangs behind everybody, big enough to read. Its lower part is behind
## the player; the face on it stays above the player's head.
const CLOTH := Rect2(484, 26, 312, 376)
const PLACES := [322.0, 640.0, 958.0]
const HOLD := 0.86
var party: Party
var print_texture: Texture2D
var actual_photo := false
## Over the picture from the moment it has gone out; the kept photograph is taken before that.
var live: LiveView
var _source := ""
var _lit := -1
var _slide := 1.0
var _arrival := 1.0
var _fanfare := 1.0


func prepare(story: Party, world: Node3D) -> void:
	party = story
	art = Art.open(SET)
	prepare_cast(world)
	live = LiveView.new()
	add_child(live)


func refresh() -> void:
	var changed := _lit != party.beat
	var reduced := Paper.reduced_motion()
	_lit = party.beat
	if _lit >= Party.Beat.SIGNED: live.open()
	else: live.close()
	if changed and _lit == Party.Beat.JOIN: _arrival = 1.0 if reduced else 0.0
	if changed and _lit == Party.Beat.SIGNED: _fanfare = 1.0 if reduced else 0.0
	if _lit >= Party.Beat.SHUTTER: _arrival = 1.0
	if _lit >= Party.Beat.PRINT and _source != party.source_id():
		_source = party.source_id()
		_load_snapshot()
		_slide = 1.0 if reduced else 0.0
	if _lit > Party.Beat.PRINT: _slide = 1.0
	if _lit > Party.Beat.SIGNED: _fanfare = 1.0
	set_process(minf(_slide, minf(_arrival, _fanfare)) < 1.0)
	queue_redraw()


func _load_snapshot() -> void:
	# Read only the selected, bounded thumbnail. Fast paging does not load
	# full-resolution originals or retain a gallery in memory.
	print_texture = null
	actual_photo = false
	if party.picture != null:
		# This page draws without smoothing, so the sticker is made as big as it is seen.
		var tall := clampf(CLOTH.size.y * size.y / FRAME.y * Paper.physical_scale(self), 64.0, 1200.0)
		var copy := party.picture.duplicate() as Image
		copy.resize(maxi(1, roundi(tall * copy.get_width() / copy.get_height())), roundi(tall), Image.INTERPOLATE_LANCZOS)
		print_texture = ImageTexture.create_from_image(copy)
		actual_photo = true
		return
	var path := Party.frame_path(Progress, _source)
	if not path.is_empty() and FileAccess.file_exists(path):
		var frame: Image = Progress._read_game_photo_image(_source, path, {})
		if frame != null:
			print_texture = ImageTexture.create_from_image(frame)
			actual_photo = true
			return
	if _source == Party.WELCOME:
		print_texture = Art.open(WELCOME_PRINT)
		if print_texture != null: return
	var sheet := Art.open(Art.FLATS)
	var entry := Party.Routes.ORDER.find(party.region())
	var rect := Art.cell(sheet, entry, 2.0)
	if not rect.has_area(): return
	var image := AtlasTexture.new()
	image.atlas = sheet
	image.region = rect
	image.filter_clip = true
	print_texture = image


func _process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0: return
	var dt := 2.0 if Paper.reduced_motion() else minf(delta, 0.1)
	_slide = minf(_slide + dt / 0.19, 1.0)
	_arrival = minf(_arrival + dt / HOLD, 1.0)
	_fanfare = minf(_fanfare + dt / 1.6, 1.0)
	if minf(_slide, minf(_arrival, _fanfare)) >= 1.0: set_process(false)
	queue_redraw()


func _draw() -> void:
	if party == null or size.x <= 0: return
	draw_set_transform(Vector2.ZERO, 0.0, size / FRAME)
	if art != null:
		draw_texture_rect(art, Rect2(Vector2.ZERO, FRAME), false)
	else:
		draw_rect(Rect2(Vector2.ZERO,FRAME), Color("#3d4467"))
		draw_rect(Rect2(0,453,1280,267), Color("#a16447"))
	var signed := party.beat >= Party.Beat.SHUTTER
	var placed := party.beat >= Party.Beat.CAKE
	if party.beat >= Party.Beat.PRINT: _picture()
	var choice := 2 if signed else (1 if placed else 0)
	var counts := party.beat in [Party.Beat.COUNT, Party.Beat.CALL]
	var hero: Texture2D = visitors.wave if signed else visitors.hero
	var ticket: Texture2D = visitors.ticket_greet if signed or party.beat == Party.Beat.INVITE else visitors.ticket
	var announcer: Texture2D = visitors.announcer_greet if signed or counts else visitors.announcer
	# Two rows leave a sightline between every pair of faces.
	_person(crew, BAKER[choice], 284, 485, 241)
	_actor(ticket, 139, 556, Cast.stage_height("ticket", PLAYER_HEIGHT))
	_actor(announcer, 1120, 519, Cast.stage_height("announcer", PLAYER_HEIGHT))
	_person(crew, LULU[2 if signed else (1 if counts else 0)], 465, 548, 233)
	_actor(hero, 640, 513, PLAYER_HEIGHT, 0.961)
	_director_and_imp(signed, counts)
	if placed: _dessert()
	if party.beat == Party.Beat.INVITE: _prop(CAMERA, 640, 651, 153, true)
	if party.beat == Party.Beat.CALL: _prop(BELL, 805, 628, 78, true)
	if party.beat == Party.Beat.SIGNED and _fanfare < 1.0: _ribbons()


func _picture() -> void:
	var own := party.picture != null
	var bounds := print_texture.get_size() if print_texture != null else Vector2(16, 9)
	var card := Rect2(500, 66, 280, 157.5)
	if own:
		# The paper is as wide as the sticker is.
		var fitted := bounds * minf(CLOTH.size.x / bounds.x, CLOTH.size.y / bounds.y)
		card = Rect2(CLOTH.get_center().x - fitted.x * 0.5, CLOTH.position.y, fitted.x, fitted.y)
	card.position.y -= 44.0 * pow(1.0 - _slide, 2)
	var y := card.position.y
	var hooks := [card.position.x + 18.0, card.end.x - 18.0]
	for x: float in hooks:
		draw_line(Vector2(x,0), Vector2(x,y), Color("#592d33"), 5)
		draw_line(Vector2(x,0), Vector2(x,y), TRIM, 2)
	draw_rect(card.grow(13), INK)
	draw_rect(card.grow(9), CREAM)
	draw_rect(card.grow(3), INK)
	if print_texture != null:
		var fit := minf(card.size.x / bounds.x, card.size.y / bounds.y)
		draw_texture_rect(print_texture, Rect2(card.get_center() - bounds * fit * 0.5, bounds * fit), false)
	for x: float in hooks:
		draw_rect(Rect2(x-7, y-21, 14, 28), Color("#874434"))
		draw_rect(Rect2(x-5, y-21, 9, 25), TRIM)


func _director_and_imp(signed: bool, counts: bool) -> void:
	var imp: Texture2D = visitors.imp_greet if signed or counts else visitors.imp
	var x := 795.0
	if party.beat >= Party.Beat.JOIN:
		# Key poses: the director reaches out, plants a foot, then tips
		# his hat only once he is safely back inside the photograph.
		var progress := smoothstep(0, 1, _arrival)
		var reach := sin(progress * PI)
		x += 108 * reach
		var director_x := lerpf(1320, 954, progress)
		var pose := 2 if signed else (1 if _arrival < 0.93 else 0)
		var lift := absf(sin(progress * TAU)) * 7
		_person(crew, DIRECTOR[pose], director_x, 496 - lift, 232)
		if _arrival < 0.97: imp = visitors.reach
	elif counts:
		_person(crew, DIRECTOR[0], 1332 if party.beat == Party.Beat.COUNT else 1311, 492, 223)
	_actor(imp, x, 553, Cast.stage_height("imp", PLAYER_HEIGHT))


func _dessert() -> void:
	if party.beat == Party.Beat.CAKE:
		for seat in PLACES.size():
			if party.seat == seat: continue
			_shadow(PLACES[seat], 646, 61)
			draw_arc(Vector2(PLACES[seat],634), 13, 0, TAU, 16, CREAM, 3)
	var at: float = PLACES[party.seat]
	_prop(STOOL, at, 648, 81, true)
	_prop(CAKE, at, 593, 94, false)


func _ribbons() -> void:
	for i in 32:
		var t := _fanfare * (1.0 + fposmod(i * 0.71, 0.56))
		if t >= 1.0: continue
		var x := (50.0 + i * 37.0) + sin(i + t * TAU) * 24
		var y := 710.0 * t * t
		var color: Color = [TRIM, Color("#53e6c5"), Color("#f97979"), CREAM][i % 4]
		color.a = clampf(6 * (1.0 - t), 0, 1)
		draw_line(Vector2(x,y), Vector2(x,y) + Vector2.from_angle(t * 12.0 + i) * 13, color, 5)
