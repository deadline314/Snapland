extends Control
## The sticker machine: pick one of four shots, decorate it, print it. It takes
## its own pictures in front of a painted cloth, or the four from a ride. The
## player's own paper doll is in all of them. The finished print is written to
## `directory` and kept in Progress; the host only hears about it.
## Draws above the print what the player is holding.
class Hand extends Control:
	var machine: Control
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		z_index = 2
	func _process(_delta: float) -> void: queue_redraw()
	func _draw() -> void: machine.paint_hand(self)

signal printed(record: Dictionary)
signal closed
## The player wants to change clothes before the pictures.
signal dress_wanted
signal cue(sound: String)

const Paper := preload("res://game/ui/paper_ui.gd")
const Stamps := preload("res://game/photo/stamp_book.gd")
const Poses := preload("res://game/photo/pose_book.gd")
const Sheet := preload("res://game/photo/print_sheet.gd")
const Store := preload("res://game/photo/print_store.gd")
const Ledger := preload("res://game/combat/refit_ledger.gd")
const Residents := preload("res://game/world/residents.gd")

const STAGE := Vector2(1280, 720)
## Holes of the painted cabinet, in stage pixels.
const MAIN := Rect2(84, 62, 828, 426)
const SIDE := Rect2(984, 62, 212, 424)
const SLOT := Rect2(1100, 574, 80, 62)
const LAMP := Vector2(1020, 596)
const HINT := Rect2(200, 506, 640, 66)
const WORK := Rect2(96, 68, 330, 414)
const TRAY := Rect2(446, 74, 456, 404)
const COLUMNS := 5
const PER_PAGE := 20
const SHOT_SECONDS := 2.8
const SWAPS := 8

const NIGHT := Color("#170f24")
const GLASS := Color("#2b1a40")
const HOT := Color("#f0428f")
const MILK := Color("#fff4e6")
const DIM := Color("#cbb9dc")

var zone := "welcome"
var title := ""
var source := ""
var directory := ""
var companions: Array = []
var shots: Array = []
var chosen := 0
var phase := "set"
var tool := "stamp"
var backdrop := "welcome"
var companion := ""
var stamp_id := 0
var ink := 0
var page := 0
var foil := false
## The player wears what suits this place.
var _dressed := false
## The stamp or pen follows the arrows instead of the tray being browsed.
var in_hand := false
var cursor := Sheet.SHEET * 0.5
var work: Sheet
var record: Dictionary = {}

var _counts: Dictionary = {}
var _stamps: Array = []
var _small: Array = []
var _hits: Array = []
var _focus := ""
var _hover := ""
var _clock := 0.0
var _age := 0.0
var _flash := 0.0
var _pose := 0
var _drawing := false
var _slip: Texture2D
var _busy := false
var _still := false
var _scale := 1.0
var _origin := Vector2.ZERO


## `config`: zone, title, source, directory, and either shots (from a ride, each
## with a "picture") or nothing, for the machine's own camera; companions are
## resident ids that may stand beside the player.
func begin(config: Dictionary) -> void:
	name = "StickerMachine"
	theme = Paper.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	focus_mode = FOCUS_ALL
	texture_filter = TEXTURE_FILTER_LINEAR
	for key: String in ["zone", "title", "source", "directory", "companions", "shots"]:
		if config.has(key): set(key, config[key])
	_counts = Progress.photo_counts()
	_stamps = Stamps.stamps(_counts, Progress.refit.stamps)
	stamp_id = int(_stamps[0].id)
	backdrop = zone if Stamps.ZONES.has(zone) else "welcome"
	_still = bool(Progress.settings.get("reduced_motion", false))
	work = Sheet.new()
	work.caption = title
	add_child(work)
	var hand := Hand.new()
	hand.machine = self
	add_child(hand)
	resized.connect(_fit)
	_fit()
	_enter("pick" if not shots.is_empty() else "set")
	grab_focus.call_deferred()


func _fit() -> void:
	_scale = minf(size.x / STAGE.x, size.y / STAGE.y)
	_origin = (size - STAGE * _scale) * 0.5
	_lay_sheets()
	queue_redraw()


## Film from the fights brings a stamp out early. It keeps its place on the page.
func _develop(row: Dictionary) -> bool:
	if not bool(Progress.update_refit(func(ledger: Dictionary) -> bool: return Ledger.buy_stamp(ledger, int(row.id)))):
		cue.emit("back")
		return false
	row.open = true
	cue.emit("print")
	return true


func _shut_words(row: Dictionary) -> String:
	var words := "再拍 %d 張%s的拍貼就會有這個印章" % [row.need, Stamps.ZONES[row.zone].name]
	var film := int(Progress.refit.film)
	if film < Ledger.STAMP_FILM: return words + "，或是用 %d 格底片換。" % Ledger.STAMP_FILM
	return words + "。按下去可以用 %d 格底片換，你有 %d 格。" % [Ledger.STAMP_FILM, film]


func _enter(next: String) -> void:
	phase = next
	_clock = 0.0
	in_hand = false
	_drawing = false
	_focus = {"set": "shoot", "pick": "shot0", "deco": "tool:stamp", "swap": "swap0", "done": "close"}.get(next, "")
	if next == "pick":
		_dressed = Stamps.suits(backdrop if source.begins_with("studio") else zone, Progress.equipped)
		foil = _dressed or source.begins_with("ride") and shots.all(func(row: Dictionary) -> bool: return str(row.get("pose", "caught")) != "caught")
	if next == "deco":
		work.use(shots[chosen])
		work.foil = foil
		work.border = "white"
	_lay_sheets()
	queue_redraw()


## The print sits on the glass; in "pick" all four hang side by side.
func _lay_sheets() -> void:
	if work == null: return
	for piece: Control in _small: piece.queue_free()
	_small.clear()
	work.visible = phase in ["set", "shoot", "deco"]
	var place := WORK if phase != "shoot" else Rect2(MAIN.position + Vector2(250, 4), Vector2(330, 414))
	work.scale = Vector2.ONE * place.size.x / Sheet.SHEET.x * _scale
	work.position = _origin + place.position * _scale
	if phase == "set" or phase == "shoot": _preview()
	if phase != "pick": return
	for index in shots.size():
		var piece: Sheet = Sheet.new()
		piece.use(shots[index])
		piece.foil = foil
		var spot := _shot_rect(index)
		piece.scale = Vector2.ONE * spot.size.x / Sheet.SHEET.x * _scale
		piece.position = _origin + spot.position * _scale
		piece.show_behind_parent = false
		add_child(piece)
		_small.append(piece)


func _shot_rect(index: int) -> Rect2:
	return Rect2(MAIN.position + Vector2(18 + index * 201, 84), Vector2(189, 236))


func _preview() -> void:
	work.use({"backdrop": backdrop, "pose": Poses.STUDIO[_pose], "companion": companion})


# --- Time -----------------------------------------------------------------------

func _process(delta: float) -> void:
	_age += delta
	_clock += delta
	_flash = maxf(0.0, _flash - delta * 2.4)
	if phase == "shoot":
		if _clock >= SHOT_SECONDS:
			_clock = 0.0
			_flash = 0.3 if _still else 1.0
			shots.append({"backdrop": backdrop, "pose": Poses.STUDIO[_pose], "companion": companion})
			cue.emit("shutter")
			if shots.size() >= 4: _enter("pick")
	elif phase == "deco" and in_hand and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): _steer(delta)
	queue_redraw()


## Arrow keys carry the stamp or the pen over the print.
func _steer(delta: float) -> void:
	var push := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if push == Vector2.ZERO: return
	cursor = (cursor + push * delta * 340.0).clamp(Vector2(12, 12), Sheet.SHEET - Vector2(12, 12))
	if tool == "pen" and _drawing: work.extend_stroke(cursor)


# --- Doing things ---------------------------------------------------------------

func press(id: String) -> void:
	if _busy: return
	var parts := id.split(":")
	match parts[0]:
		"cloth": backdrop = parts[1]
		"beside": companion = parts[1]
		"shoot":
			shots.clear()
			_enter("shoot")
		"tool":
			if parts[1] == "fill":
				work.fill_up(_stamps.filter(func(row: Dictionary) -> bool: return row.open), hash(source) + work.stamps.size() * 7 + chosen)
				if work.border == "white" and Stamps.open_zones(_counts).has(zone): work.border = zone
				work.queue_redraw()
			elif parts[1] == "undo": work.undo()
			else:
				tool = parts[1]
				page = 0
		"stamp":
			for row: Dictionary in _stamps:
				if int(row.id) != int(parts[1]): continue
				if not row.open and not _develop(row): break
				stamp_id = int(row.id)
				_take_up()
				break
		"ink":
			ink = int(parts[1])
			_take_up()
		"border":
			work.border = parts[1]
			work.queue_redraw()
		"page": page = posmod(page + int(parts[1]), _pages())
		"print": _print()
		"again": _enter("set")
		"close":
			closed.emit()
			return
		"dress":
			dress_wanted.emit()
			return
	if id.begins_with("shot") and id != "shoot":
		chosen = int(id.trim_prefix("shot"))
		_enter("deco")
	if id.begins_with("swap"): _keep(int(id.trim_prefix("swap")))
	if phase == "set": _preview()
	cue.emit("select")
	queue_redraw()


func _take_up() -> void:
	in_hand = true
	cursor = Sheet.SHEET * 0.5


func _put_down() -> void:
	if tool == "stamp":
		var tilt := 0.32 * sin(work.stamps.size() * 2.7 + cursor.x * 0.02)
		if work.add_stamp(stamp_id, cursor, 112.0, tilt): cue.emit("stamp")
	elif not _drawing:
		_drawing = true
		work.begin_stroke(ink, cursor)
	else: _drawing = false


func _print() -> void:
	_busy = true
	cue.emit("print")
	var image: Image = await work.develop(self)
	if not is_inside_tree(): return
	var path := ""
	if image != null:
		DirAccess.make_dir_recursive_absolute(directory)
		path = directory.path_join("print-%d-%d.webp" % [int(Time.get_unix_time_from_system()), Time.get_ticks_msec() % 100000])
		if image.save_webp(path, true, 0.9) != OK:
			push_warning("Cannot save the sticker: " + path)
			path = ""
		_slip = ImageTexture.create_from_image(image)
	record = {"frame": path, "zone": zone, "title": title, "source": source, "foil": foil, "guest": bool(shots[chosen].get("guest", false))}
	_busy = false
	if Progress.prints.size() >= Store.MAX_PRINTS: _enter("swap")
	else: _keep(-1)


## The machine never decides which old sticker goes; the player does.
func _keep(swap: int) -> void:
	if not Progress.add_print(record, swap):
		push_warning("The sticker could not be added to the album")
	printed.emit(record)
	cue.emit("success")
	_enter("done")


func _pages() -> int:
	return maxi(1, ceili(_stamps.size() / float(PER_PAGE)))


# --- Input ----------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var at: Vector2 = (event.position - _origin) / _scale
		var on_print := phase == "deco" and WORK.has_point(at) and tool in ["stamp", "pen"]
		if on_print:
			cursor = (at - WORK.position) * Sheet.SHEET.x / WORK.size.x
			in_hand = true
		_hover = "" if on_print else _hit(at)
		if event is InputEventMouseMotion and _drawing and on_print and tool == "pen": work.extend_stroke(cursor)
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and on_print:
				_drawing = false
				_put_down()
			elif event.pressed and not _hover.is_empty():
				in_hand = false
				_focus = _hover
				press(_hover)
			elif not event.pressed: _drawing = false
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and phase == "deco": work.undo()
		accept_event()


## The host gives keys and pad buttons here first.
func handle(event: InputEvent) -> bool:
	if not event.is_pressed() and not event.is_action_released("ui_accept"): return false
	if event.is_action_pressed("ui_cancel"):
		_step_back()
		return true
	if phase == "shoot":
		var turn := int(event.is_action_pressed("ui_right")) - int(event.is_action_pressed("ui_left"))
		if turn != 0:
			_pose = posmod(_pose + turn, Poses.STUDIO.size())
			_preview()
			cue.emit("select")
		return event.is_action("ui_accept") or turn != 0
	if in_hand:
		if event.is_action_pressed("ui_accept"): _put_down()
		return event.is_action("ui_accept") or event.is_action("ui_left") or event.is_action("ui_right") or event.is_action("ui_up") or event.is_action("ui_down")
	if event.is_action_pressed("ui_accept"):
		if not _focus.is_empty(): press(_focus)
		return true
	for pair: Array in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
		if event.is_action_pressed(pair[0], true):
			_move(pair[1])
			return true
	return false


func _step_back() -> void:
	if _busy: return
	if in_hand:
		in_hand = false
		_drawing = false
	elif phase == "deco": _enter("pick")
	elif phase == "shoot": _enter("set")
	elif phase == "pick" and source.begins_with("studio"): _enter("set")
	else: closed.emit()
	cue.emit("back")


func _move(way: Vector2) -> void:
	var from := Vector2.INF
	for row: Dictionary in _hits:
		if row.id == _focus: from = (row.rect as Rect2).get_center()
	if from == Vector2.INF:
		if not _hits.is_empty(): _focus = _hits[0].id
		return
	var best := INF
	var next := _focus
	for row: Dictionary in _hits:
		var step := (row.rect as Rect2).get_center() - from
		var along := step.dot(way)
		if row.id == _focus or along < 4.0: continue
		var cost := along + absf(step.dot(way.orthogonal())) * 2.4
		if cost < best:
			best = cost
			next = row.id
	if next != _focus: cue.emit("move")
	_focus = next


func _hit(at: Vector2) -> String:
	for row: Dictionary in _hits:
		if (row.rect as Rect2).has_point(at): return row.id
	return ""


# --- Picture --------------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#05060a"))
	draw_set_transform(_origin, 0.0, Vector2.ONE * _scale)
	var body := Stamps.art("machine")
	if body != null: draw_texture_rect_region(body, Rect2(Vector2.ZERO, STAGE), Rect2(120, 70, 1280, 720))
	_hits.clear()
	_glass(MAIN)
	_glass(SIDE)
	match phase:
		"set": _draw_set()
		"shoot": _draw_shoot()
		"pick": _draw_pick()
		"deco": _draw_deco()
		"swap": _draw_swap()
		"done": _draw_done()
	_draw_hint()
	draw_set_transform(Vector2.ZERO)


func _glass(area: Rect2) -> void:
	draw_rect(area, NIGHT)
	const BANDS := 8
	for index in BANDS:
		draw_rect(Rect2(area.position + Vector2(0, area.size.y * index / BANDS), Vector2(area.size.x, area.size.y / BANDS + 1)), Color(GLASS.lerp(Color("#103244"), float(index) / BANDS), 0.85))


func _draw_set() -> void:
	_words("背景", TRAY.position + Vector2(4, 22), 22)
	var open := Stamps.open_zones(_counts)
	var index := 0
	for id: String in Stamps.ZONES:
		var spot := Rect2(TRAY.position + Vector2(4 + (index % 6) * 74, 34 + (index / 6) * 92), Vector2(64, 80))
		# The machine always has the backdrop of the zone it stands in.
		var ready := open.has(id) or id == zone
		_tile("cloth:" + id if ready else "", spot, id == backdrop)
		var cloth := Stamps.art("bg_" + id)
		if cloth != null: draw_texture_rect(cloth, spot.grow(-4), false, Color.WHITE if ready else Color(0.16, 0.14, 0.2))
		if not ready: _words("?", spot.position + Vector2(24, 52), 30, DIM)
		index += 1
	_words("找誰一起拍", TRAY.position + Vector2(4, 248), 22)
	var people := [""] + companions
	for spot_index in mini(people.size(), 6):
		var spot := Rect2(TRAY.position + Vector2(4 + spot_index * 74, 260), Vector2(66, 96))
		var id := str(people[spot_index])
		_tile("beside:" + id, spot, id == companion)
		if id.is_empty(): _words("自己", spot.position + Vector2(13, 56), 20, MILK)
		else:
			var entry: Dictionary = Residents.table().people.get(id, {})
			var sheet := Residents.art(id)
			if entry.is_empty() or sheet == null: continue
			var cell: Array = entry.cells[Residents.LOOK]
			var wide := float(cell[2])
			draw_texture_rect_region(sheet, spot.grow(-5).grow_individual(0, 0, 0, -18), Rect2(cell[0], cell[1], wide, wide * 1.2))
			_words(str(entry.name), spot.position + Vector2(5, 90), 15, MILK, 58)
	_words("你", SIDE.position + Vector2(18, 40), 24)
	_note("會拍四張。閃光前可以按左右換姿勢。", 72)
	var fits := Stamps.suits(backdrop, Progress.equipped)
	_note("你今天穿得很搭，拍貼會印在亮面紙上。" if fits else "穿「%s」來拍，拍貼會印在亮面紙上。" % str(Stamps.dress(backdrop).get("name", "")), 168)
	_button("dress", "換衣服", Rect2(SIDE.position + Vector2(14, 292), Vector2(184, 48)))
	_button("shoot", "開始拍", Rect2(SIDE.position + Vector2(14, 350), Vector2(184, 54)), true)


func _draw_shoot() -> void:
	var left := SHOT_SECONDS - _clock
	var whole := clampi(ceili(left), 1, 3)
	var at := MAIN.position + Vector2(128, 210)
	var part := fposmod(left, 1.0)
	draw_circle(at, 74.0, Color.WHITE)
	draw_circle(at, 65.0, HOT)
	draw_arc(at, 69.5, -PI * 0.5, -PI * 0.5 + TAU * part, 48, Color("#ffd23f"), 9.0, true)
	_words(str(whole), at + Vector2(-60, 30), 86, Color.WHITE, 120, HORIZONTAL_ALIGNMENT_CENTER)
	_words("第 %d 張" % mini(shots.size() + 1, 4), MAIN.position + Vector2(620, 60), 30)
	for index in Poses.STUDIO.size():
		var on := index == _pose
		_words(str(Poses.POSES[Poses.STUDIO[index]][0]), MAIN.position + Vector2(636, 120 + index * 44), 28 if on else 21, Color("#ffd23f") if on else DIM)
		if on: draw_colored_polygon(PackedVector2Array([MAIN.position + Vector2(612, 101 + index * 44), MAIN.position + Vector2(626, 110 + index * 44), MAIN.position + Vector2(612, 119 + index * 44)]), Color("#ffd23f"))
	for index in 4:
		var spot := Rect2(SIDE.position + Vector2(34 + (index % 2) * 76, 40 + (index / 2) * 100), Vector2(66, 84))
		draw_rect(spot, MILK if index < shots.size() else GLASS)
		draw_rect(spot, HOT, false, 3.0)
	_note("左右鍵換姿勢，倒數完就會拍。", 270)


func _draw_pick() -> void:
	_words("挑一張來裝飾", MAIN.position + Vector2(22, 52), 34)
	if foil: _words("你今天穿得很搭，這次會印在亮面紙上！" if _dressed else "四張都有擺姿勢，這次會印在亮面紙上！", MAIN.position + Vector2(270, 50), 20, Color("#ffd23f"))
	for index in shots.size():
		var spot := _shot_rect(index)
		var on := _focus == "shot%d" % index or _hover == "shot%d" % index
		_hits.append({"id": "shot%d" % index, "rect": spot})
		draw_rect(spot.grow(9.0 if on else 4.0), HOT if on else MILK)
		var row: Dictionary = shots[index]
		var pose: Array = Poses.POSES.get(str(row.get("pose", "plain")), Poses.POSES.plain)
		_words(str(pose[0]), spot.position + Vector2(0, 268), 21, Color("#ffd23f") if on else DIM, spot.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_words(title, SIDE.position + Vector2(16, 42), 25, MILK, 184)
	var haunted := shots.any(func(row: Dictionary) -> bool: return bool(row.get("guest", false)))
	_note("第三張好像多了一個人。" if haunted else "每一張都可以拿來裝飾。", 74)
	if source.begins_with("studio"): _button("again", "重拍", Rect2(SIDE.position + Vector2(14, 296), Vector2(184, 48)))
	_button("close", "先不印", Rect2(SIDE.position + Vector2(14, 354), Vector2(184, 48)))


func _draw_deco() -> void:
	draw_rect(WORK.grow(4), MILK)
	match tool:
		"stamp": _draw_stamps()
		"pen":
			_words("選顏色，然後在照片上畫", TRAY.position + Vector2(4, 24), 22)
			for index in Stamps.INKS.size():
				var spot := Rect2(TRAY.position + Vector2(10 + (index % 3) * 142, 60 + (index / 3) * 142), Vector2(122, 122))
				_tile("ink:%d" % index, spot, index == ink)
				draw_circle(spot.get_center(), 34, Color.WHITE)
				draw_circle(spot.get_center(), 27, Stamps.INKS[index])
		"border":
			_words("選外框", TRAY.position + Vector2(4, 24), 22)
			var index := 0
			for id: String in ["white"] + Stamps.open_zones(_counts):
				var spot := Rect2(TRAY.position + Vector2(4 + (index % 3) * 150, 40 + (index / 3) * 88), Vector2(140, 78))
				_tile("border:" + id, spot, work.border == id)
				var tint: Color = MILK if id == "white" else Stamps.ZONES[id].tint
				draw_rect(spot.grow(-8), tint, false, 10.0)
				_words("白邊" if id == "white" else str(Stamps.ZONES[id].name), spot.position + Vector2(0, 46), 17, MILK, 140, HORIZONTAL_ALIGNMENT_CENTER)
				index += 1
	var row := 0
	for pair: Array in [["stamp", "印章"], ["pen", "筆"], ["border", "外框"], ["fill", "一鍵貼滿"], ["undo", "退一步"]]:
		_button("tool:" + pair[0], pair[1], Rect2(SIDE.position + Vector2(14, 14 + row * 60), Vector2(184, 50)), tool == pair[0])
		row += 1
	_button("print", "印出來", Rect2(SIDE.position + Vector2(14, 340), Vector2(184, 66)), true)


func _draw_stamps() -> void:
	var step := Vector2(90, 90)
	for index in PER_PAGE:
		var at := page * PER_PAGE + index
		if at >= _stamps.size(): break
		var row: Dictionary = _stamps[at]
		var spot := Rect2(TRAY.position + Vector2((index % COLUMNS) * step.x, (index / COLUMNS) * step.y), Vector2(84, 84))
		_tile("stamp:%d" % row.id, spot, int(row.id) == stamp_id and in_hand)
		Stamps.draw_stamp_in(self, int(row.id), spot.grow(-7), Color.WHITE if row.open else Color(0.05, 0.03, 0.09, 0.9))
	if _pages() > 1:
		_button("page:-1", "‹", Rect2(TRAY.position + Vector2(130, 364), Vector2(52, 40)))
		_words("%d / %d" % [page + 1, _pages()], TRAY.position + Vector2(190, 392), 20, MILK, 70, HORIZONTAL_ALIGNMENT_CENTER)
		_button("page:1", "›", Rect2(TRAY.position + Vector2(268, 364), Vector2(52, 40)))


## What is in the hand, drawn above the print (see Ghost).
func paint_hand(canvas: CanvasItem) -> void:
	if phase == "shoot" and _flash > 0.0:
		canvas.draw_rect(Rect2(_origin + MAIN.position * _scale, MAIN.size * _scale), Color(1, 1, 1, _flash * _flash))
	if phase != "deco" or not in_hand or tool not in ["stamp", "pen"]: return
	var at := _origin + (WORK.position + cursor * WORK.size.x / Sheet.SHEET.x) * _scale
	if tool == "stamp": Stamps.draw_stamp(canvas, stamp_id, at, 80.0 * _scale * (1.0 + 0.04 * sin(_age * 7.0)), 0.0, Color(1, 1, 1, 0.85))
	else:
		canvas.draw_circle(at, 9.0 * _scale, Color.WHITE)
		canvas.draw_circle(at, 6.0 * _scale, Stamps.INKS[ink])


func _draw_swap() -> void:
	_words("拍貼本滿了，要換掉哪一張？", MAIN.position + Vector2(22, 48), 30)
	for index in mini(SWAPS, Progress.prints.size()):
		var spot := Rect2(MAIN.position + Vector2(24 + (index % 4) * 200, 66 + (index / 4) * 178), Vector2(132, 165))
		_tile("swap%d" % index, spot.grow(5), false)
		var old := thumbnail(str(Progress.prints[index].frame))
		if old != null: draw_texture_rect(old, spot, false)
	_note("換掉的那張會不見，其他的都會留著。", 60)


func _draw_done() -> void:
	var rise := 1.0 if _still else clampf(_clock / 1.1, 0.0, 1.0)
	if _slip != null:
		# Out of the slot, then up to the glass to be looked at.
		var big := Rect2(MAIN.position + Vector2(250, 6), Vector2(330, 412))
		if rise < 0.55:
			var share := smoothstep(0.0, 0.5, rise)
			var out := Rect2(SLOT.position + Vector2(8, 30), Vector2(64, 80 * share))
			draw_texture_rect_region(_slip, out, Rect2(0, 600 * (1.0 - share), 480, 600 * share))
		else:
			var share := smoothstep(0.55, 1.0, rise)
			var from := Rect2(SLOT.position + Vector2(8, 30), Vector2(64, 80))
			var now := Rect2(from.position.lerp(big.position, share), from.size.lerp(big.size, share))
			draw_rect(Rect2(now.position + Vector2(5, 8), now.size), Color(0, 0, 0, 0.4))
			draw_texture_rect(_slip, now, false)
	_words("印好了", MAIN.position + Vector2(28, 66), 40)
	_words("貼進拍貼本的第 %d 張" % Progress.prints.size(), MAIN.position + Vector2(28, 104), 19, DIM)
	if source.begins_with("ride:"): _note("貼在%s上面，燈就會全部亮起來。" % title, 40)
	else: _note("自己印的都收在拍貼本的「自己印」那一頁。", 40)
	_button("close", "收好", Rect2(SIDE.position + Vector2(14, 340), Vector2(184, 62)), true)


## Dark ink on the cabinet's cream panel: what the thing under the hand does.
func _draw_hint() -> void:
	var text := ""
	var pointed := _hover if not _hover.is_empty() else _focus
	if _busy: text = "正在印……"
	elif phase == "deco" and in_hand: text = "方向鍵移動，確認鍵%s，返回鍵放下。滑鼠可以直接點照片。" % ("蓋章" if tool == "stamp" else "下筆或停筆")
	elif pointed.begins_with("stamp:"):
		for row: Dictionary in _stamps:
			if int(row.id) == int(pointed.trim_prefix("stamp:")):
				text = "%s的印章" % Stamps.ZONES[row.zone].name if row.open else _shut_words(row)
	elif pointed.begins_with("cloth:"): text = "%s的布景" % Stamps.ZONES[pointed.trim_prefix("cloth:")].name
	elif pointed == "tool:fill": text = "不知道要貼什麼的話，機器會幫你貼。"
	elif phase == "set": text = "去別的園區拍到拍貼，這裡就會多一塊布景。"
	_words(text, HINT.position + Vector2(0, 47), 20, Color("#5a2c3a"), HINT.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _tile(id: String, spot: Rect2, on: bool) -> void:
	if not id.is_empty(): _hits.append({"id": id, "rect": spot})
	var lit := not id.is_empty() and (_focus == id or _hover == id)
	draw_rect(spot, Color("#3a2457") if not on else Color("#6b2c6e"))
	if lit or on: draw_rect(spot, Color("#ffd23f") if lit else HOT, false, 4.0)


func _button(id: String, words: String, spot: Rect2, strong := false) -> void:
	_hits.append({"id": id, "rect": spot})
	var lit := _focus == id and not in_hand or _hover == id
	var face := StyleBoxFlat.new()
	face.bg_color = HOT if strong else Color("#40225c")
	face.border_color = Color("#ffd23f") if lit else Color("#ffd9ee") if strong else Color("#8d5cb8")
	face.set_border_width_all(4 if lit else 2)
	face.set_corner_radius_all(int(spot.size.y * 0.5))
	face.shadow_color = Color(HOT, 0.45 if lit else 0.0)
	face.shadow_size = 10 if lit else 0
	draw_style_box(face, spot)
	_words(words, spot.position + Vector2(0, spot.size.y * 0.5 + 9), 25 if spot.size.y > 44 else 22, Color.WHITE, spot.size.x, HORIZONTAL_ALIGNMENT_CENTER)


## A few wrapped lines on the small screen.
func _note(text: String, top: float) -> void:
	draw_multiline_string(Paper.font(), SIDE.position + Vector2(16, top + 20), _folded(text, 186.0, 18), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, -1, DIM, TextServer.BREAK_MANDATORY)


## Breaks after a comma or a full stop when it can, and never starts a line with one.
func _folded(text: String, wide: float, points: int) -> String:
	const ENDS := "，。、！？」』；："
	var lines: PackedStringArray = []
	var line := ""
	for place in text.length():
		var glyph := text[place]
		var over := Paper.font().get_string_size(line + glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > wide
		if over and not ENDS.contains(glyph):
			# A tail of one or two characters takes the last clause down with it.
			var cut := maxi(line.rfind("，"), line.rfind("。")) + 1
			if text.length() - place > 3 or cut < 4: cut = line.length()
			lines.append(line.left(cut))
			line = line.substr(cut)
		line += glyph
	lines.append(line)
	return "\n".join(lines)


func _words(text: String, at: Vector2, points: int, tone := MILK, wide := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(Paper.font(), at, text, align, wide, points, tone)


static var _old: Dictionary = {}

## A saved print as a texture, a few kept in memory.
static func thumbnail(path: String) -> Texture2D:
	if path.is_empty(): return null
	if not _old.has(path):
		if _old.size() > 24: _old.clear()
		var image := Image.load_from_file(path) if FileAccess.file_exists(path) else null
		_old[path] = ImageTexture.create_from_image(image) if image != null else null
	return _old[path]


static func forget() -> void:
	_old.clear()
