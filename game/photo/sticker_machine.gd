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
## How fast the pen runs over the print, 0 to 1; 0 when it rests or is lifted.
signal scratching(level: float)

const CameraFlash = preload("res://game/ui/camera_flash.gd")
const Paper := preload("res://game/ui/paper_ui.gd")
const Prompts := preload("res://game/ui/input_prompts.gd")
const Stamps := preload("res://game/photo/stamp_book.gd")
const Poses := preload("res://game/photo/pose_book.gd")
const Sheet := preload("res://game/photo/print_sheet.gd")
const FoilSheen := preload("res://game/photo/foil_sheen.gd")
const Store := preload("res://game/photo/print_store.gd")
const Ledger := preload("res://game/combat/refit_ledger.gd")
const Residents := preload("res://game/world/residents.gd")
const Wishes := preload("res://game/photo/photo_wishes.gd")
const Fun := preload("res://game/photo/booth_fun.gd")
const Homecomers := preload("res://game/world/homecomers.gd")
const Unlocks := preload("res://game/core/feature_unlocks.gd")

## Rows of the feature table this machine asks about, and the button each one is.
const TOOLS := {"pen": "tool:pen", "frames": "tool:border", "story_strip": "story"}

const STAGE := Vector2(1344, 756)
## The part of the painting that is the stage, in picture pixels.
const CABINET := Rect2(Vector2(108, 58), STAGE)
## Holes of the painted cabinet, in stage pixels.
const MAIN := Rect2(96, 74, 828, 426)
const SIDE := Rect2(996, 74, 212, 424)
const SLOT := Rect2(1112, 586, 80, 62)
const HINT := Rect2(212, 518, 640, 66)
const WORK := Rect2(108, 80, 330, 414)
const TRAY := Rect2(458, 86, 456, 404)
## What the painting shows to be pressed. The two domes are round.
const KNOBS := {
	"knob:back": Rect2(97, 604, 66, 66), "knob:go": Rect2(999, 574, 66, 66),
	"knob:light": Rect2(204, 597, 656, 82), "knob:slot": Rect2(1084, 560, 148, 110), "knob:pen": Rect2(1264, 280, 74, 290),
}
## The pen inside its holder.
const PEN := Rect2(1282, 332, 34, 212)
const FIRST_SNAP := 0.4
const COLUMNS := 5
const PER_PAGE := 20
const SHOT_SECONDS := 2.8
const SWAPS := 8
## When the paper is all the way out of the slot.
const PAPER_OUT := 0.45
## It is held up to the glass from here on, in this place.
const HELD_UP := 1.1
const HELD_AT := Rect2(MAIN.position + Vector2(250, 6), Vector2(330, 412))
## A stamp straight from the tray, in print pixels.
const STAMP := 112.0
## What can be done with a stamp that has been picked up again.
const EDITS := [["grow", "放大"], ["shrink", "縮小"], ["turn", "轉"], ["flip", "翻面"], ["drop", "拿掉"]]
const EDIT := Vector2(56, 36)

const NIGHT := Color("#170f24")
const GLASS := Color("#2b1a40")
const HOT := Color("#f0428f")
const MILK := Color("#fff4e6")
## Lettering on the cream part of the cabinet.
const INK := Color("#35101f")
const DIM := Color("#cbb9dc")

var zone := "welcome"
var title := ""
var source := ""
var directory := ""
var companions: Array = []
## People who came back ("harbor:2"); one of them runs into a picture.
var visitors: Array = []
## Who did, this time.
var slipped := ""
## The story the machine is calling out, or {}; and its four pictures as one sticker.
var story: Dictionary = {}
var strip := false
var dice := RandomNumberGenerator.new()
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
## Which lamp the pictures are taken in.
var light := 0
## The player wears what suits this place.
var _dressed := false
## The stamp or pen follows the arrows instead of the tray being browsed.
var in_hand := false
## Whether the mouse moved last, or the keys.
var _by_mouse := false
var cursor := Sheet.SHEET * 0.5
## How the stamp in the hand was turned and sized before it goes down. As long as
## nobody touches it (`shaped`), the machine tilts it a little by itself.
var hand_turn := 0.0
var hand_size := 1.0
var shaped := false
## The stamp on the print that was picked up again, or -1.
var picked := -1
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
var _nib := Vector2.ZERO
var _rub := 0.0
var _dropped := false
## The mouse button is down on the picked stamp: where it went down, and the way
## from there to the middle of the stamp.
var _carry := false
var _from := Vector2.ZERO
var _grip := Vector2.ZERO
## A stamp under the mouse that a click would pick up, or -1.
var _under := -1
## Where the row of buttons lies. It stays put while they are used.
var _row := Rect2()
var _twisting := false
## Where the stamp in the hand would be if no head took it, and how it was turned
## and sized before one did.
var _loose := Vector2.ZERO
var _was := {}
## The head that takes the stamp in the hand right now: {at, size, turn}, and how far.
var _worn := {}
var _pull := 0.0
var _slip: Texture2D
var _busy := false
var _still := false
var _sheen: ColorRect
## Feature id -> open; asked once, when the player sits down.
var _open: Dictionary = {}
## Tools that have just been opened -> what to say about them.
var _fresh: Dictionary = {}
## Shot or old sticker last pointed at: what the round button acts on.
var _aimed := ""
var _slip_at := -1
var _odd := ""
## How far each part of the cabinet is pushed in, 1 to 0.
var _push: Dictionary = {}
var _held := ""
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
	for key: String in ["zone", "title", "source", "directory", "companions", "shots", "visitors"]:
		if config.has(key): set(key, config[key])
	dice.randomize()
	for id: String in TOOLS.keys() + ["film", "wardrobe"]: _open[id] = Progress.has_feature(id)
	for id: String in TOOLS:
		if Progress.feature_is_new(id): _fresh[id] = str(Unlocks.row(id).news)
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
	# One photo: there is nothing to choose from.
	if shots.size() == 1: _enter("deco")
	grab_focus.call_deferred()


func _fit() -> void:
	_scale = minf(size.x / STAGE.x, size.y / STAGE.y)
	_origin = (size - STAGE * _scale) * 0.5
	_lay_sheets()
	_lay_sheen()
	queue_redraw()


## Film from the fights brings a stamp out early. It keeps its place on the page.
func _develop(row: Dictionary) -> bool:
	if not _open.film or not bool(Progress.update_refit(func(ledger: Dictionary) -> bool: return Ledger.buy_stamp(ledger, int(row.id)))):
		cue.emit("back")
		return false
	row.open = true
	cue.emit("shutter")
	return true


func _shut_words(row: Dictionary) -> String:
	var words := "再拍 %d 張%s的拍貼就會有這個印章" % [row.need, Stamps.ZONES[row.zone].name]
	if not _open.film: return words + "。"
	var film := int(Progress.refit.film)
	if film < Ledger.STAMP_FILM: return words + "，或是用 %d 格底片換。" % Ledger.STAMP_FILM
	return words + "。按下去可以用 %d 格底片換，你有 %d 格。" % [Ledger.STAMP_FILM, film]


func _enter(next: String) -> void:
	phase = next
	_clock = 0.0
	in_hand = false
	_drawing = false
	_let_go()
	_aimed = {"pick": "shot0", "swap": "swap0"}.get(next, "")
	_focus = {"set": "shoot", "pick": "shot0", "deco": "tool:stamp", "swap": "swap0", "done": "close"}.get(next, "")
	if next in ["set", "shoot", "pick"]: strip = false
	if next == "pick":
		_dressed = Stamps.suits(backdrop if source.begins_with("studio") else zone, Progress.equipped)
		foil = _dressed or source.begins_with("ride") and shots.all(func(row: Dictionary) -> bool: return str(row.get("pose", "caught")) != "caught") or not story.is_empty() and shots.all(func(row: Dictionary) -> bool: return bool(row.get("hit", false)))
	if next == "deco":
		work.use(shots[chosen])
		work.strip = shots if strip else []
		work.caption = _name()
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
	work.light = light
	var place := WORK if phase != "shoot" else Rect2(MAIN.position + Vector2(250, 4), Vector2(330, 414))
	work.scale = Vector2.ONE * place.size.x / Sheet.SHEET.x * _scale
	work.position = _origin + place.position * _scale
	if phase == "set" or phase == "shoot": _preview()
	if phase != "pick": return
	for index in shots.size():
		var piece: Sheet = Sheet.new()
		piece.use(shots[index])
		piece.foil = foil
		piece.light = light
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
	for id: String in _push:
		if id != _held: _push[id] = maxf(0.0, _push[id] - delta * 5.0)
	if phase == "shoot":
		if _clock >= SHOT_SECONDS: _snap()
	elif phase == "deco" and in_hand and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_steer(delta)
		if tool == "stamp": _twist(delta)
	elif phase == "done" and not _dropped and _clock >= PAPER_OUT:
		_dropped = true
		cue.emit("paper")
	_reach(delta)
	_catch_light()
	_scratch(delta)
	queue_redraw()


## Glossy paper catches the light once it is held up to the glass.
func _catch_light() -> void:
	var held := phase == "done" and _slip != null and bool(record.get("foil", false)) and (_still or _clock >= HELD_UP)
	if held == is_instance_valid(_sheen): return
	if not held:
		_sheen.queue_free()
		_sheen = null
		return
	_sheen = FoilSheen.new()
	_sheen.still = _still
	add_child(_sheen)
	_lay_sheen()
	_sheen.play(true)


func _lay_sheen() -> void:
	if is_instance_valid(_sheen): _sheen.lay(Rect2(_origin + HELD_AT.position * _scale, HELD_AT.size * _scale))


func _exit_tree() -> void:
	if _rub > 0.0: scratching.emit(0.0)


## The pen is heard as fast as it moves, and dies away when it stands still.
func _scratch(delta: float) -> void:
	var away := _nib.distance_to(cursor)
	_nib = cursor
	var level := maxf(_rub - delta * 7.0, minf(away / maxf(delta, 0.001) / 900.0, 1.0)) if _drawing else 0.0
	if level == _rub: return
	_rub = level
	scratching.emit(level)


func _snap() -> void:
	_clock = 0.0
	_flash = 1.0
	var shot := {"backdrop": backdrop, "pose": Poses.STUDIO[_pose], "companion": companion}
	var who := [companion] if not companion.is_empty() else []
	if shots.size() == _slip_at and not slipped.is_empty():
		shot.slip = slipped
		who.append(slipped)
	shot.who = who
	if not story.is_empty():
		var beat: Dictionary = story.beats[shots.size()]
		shot.hit = shot.pose == beat.pose
		shot.line = beat.right if shot.hit else beat.wrong
	elif shots.size() == Fun.COVERED:
		shot.extra = _odd
		shot.covered = true
	shots.append(shot)
	cue.emit("shutter")
	if shots.size() < 4: return
	_enter("pick")
	if not story.is_empty(): press("strip")


## Decided before the first flash: who runs in, when, and what is behind the curtain.
func _start(told: Dictionary) -> void:
	shots.clear()
	story = told
	slipped = Fun.next_visitor(visitors, Progress.prints, dice)
	_slip_at = dice.randi_range(0, 3 if not story.is_empty() else Fun.COVERED - 1)
	_odd = Fun.next_extra(Progress.prints, dice)
	if not story.is_empty(): backdrop = zone if Stamps.ZONES.has(zone) else "welcome"
	_enter("shoot")


## What the sticker is called in the album and on its own edge.
func _name() -> String:
	return str(story.title) if strip else title


## Arrow keys carry the stamp or the pen over the print.
func _steer(delta: float) -> void:
	var push := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if push == Vector2.ZERO: return
	_under = -1
	if picked >= 0:
		_slide(_loose + push * delta * 340.0, "steer")
	cursor = (cursor + push * delta * 340.0).clamp(Vector2(12, 12), Sheet.SHEET - Vector2(12, 12))
	if tool == "pen" and _drawing: work.extend_stroke(cursor)


## Shoulder buttons or Q and E turn what is in the hand, the triggers or Z and X size it.
func _twist(delta: float) -> void:
	var turn := Input.get_axis("stamp_turn_left", "stamp_turn_right")
	var grow := Input.get_axis("stamp_shrink", "stamp_grow")
	if turn == 0.0 and grow == 0.0:
		if _twisting: work.end_change()
		_twisting = false
		return
	_twisting = true
	_under = -1
	_shape(turn * delta * 1.8, exp(grow * delta * 0.9), "twist")


## Turns and sizes the picked stamp, or else the one in the hand.
func _shape(turn: float, factor: float, kind := "") -> void:
	if picked >= 0:
		var row: Dictionary = work.stamps[picked]
		_was = {} if _was.is_empty() else {"turn": wrapf(float(_was.turn) + turn, -PI, PI), "size": float(_was.size) * factor}
		work.change_stamp(picked, {"turn": wrapf(float(row.turn) + turn, -PI, PI), "size": float(row.size) * factor}, kind)
		return
	shaped = true
	hand_turn = wrapf(hand_turn + turn, -PI, PI)
	hand_size = clampf(hand_size * factor, Sheet.SMALLEST / STAMP, Sheet.BIGGEST / STAMP)


## A crown that comes near a head is put on it, softly; further away it is free again.
func _reach(delta: float) -> void:
	var near := work.fits(stamp_id, cursor) if phase == "deco" and in_hand and tool == "stamp" and picked < 0 and _under < 0 else {}
	if near.is_empty():
		_pull = 0.0 if _still else move_toward(_pull, 0.0, delta * 7.0)
		if _pull <= 0.0: _worn = {}
		return
	if shaped: near.merge({"size": STAMP * hand_size, "turn": hand_turn}, true)
	if _pull <= 0.0: cue.emit("select")
	_worn = near
	_pull = 1.0 if _still else move_toward(_pull, 1.0, delta * 7.0)


## Moves the picked stamp to `at`, or onto the head that is close to it. The size and
## the turn it had come back when it leaves the head again.
func _slide(at: Vector2, kind: String) -> void:
	_loose = at.clamp(Vector2(12, 12), Sheet.SHEET - Vector2(12, 12))
	var row: Dictionary = work.stamps[picked]
	var near := work.fits(int(row.id), _loose)
	if near.is_empty():
		work.change_stamp(picked, {"at": _loose}.merged(_was), kind)
		_was = {}
	elif _was.is_empty():
		_was = {"size": row.size, "turn": row.turn}
		work.change_stamp(picked, near, kind)
		cue.emit("select")
	else: work.change_stamp(picked, {"at": near.at}, kind)
	_place_row()


func _pick(index: int) -> void:
	_let_go()
	picked = index
	_loose = work.stamps[index].at
	# Worn already: it keeps the size it has.
	_was = {} if work.fits(int(work.stamps[index].id), _loose).is_empty() else {"size": work.stamps[index].size, "turn": work.stamps[index].turn}
	in_hand = true
	_place_row()
	cue.emit("select")


func _let_go() -> void:
	picked = -1
	_under = -1
	_carry = false
	if work != null: work.end_change()


func _undo() -> void:
	var many := work.stamps.size()
	_carry = false
	work.undo()
	if work.stamps.size() != many: _let_go()
	elif picked >= 0: _place_row()


## Over the stamp, or under it when there is no room, and always on the print.
func _place_row() -> void:
	var row: Dictionary = work.stamps[picked]
	var part := WORK.size.x / Sheet.SHEET.x
	var middle: Vector2 = WORK.position + row.at * part
	var tall := float(row.size) * part * 0.5 * (absf(cos(row.turn)) + absf(sin(row.turn))) + 8.0
	var area := Vector2(EDIT.x * EDITS.size() + 16.0, EDIT.y + 8.0)
	var top := middle.y - tall - area.y
	if top < WORK.position.y + 4.0: top = middle.y + tall
	_row = Rect2(Vector2(clampf(middle.x - area.x * 0.5, WORK.position.x + 6.0, WORK.end.x - area.x - 6.0), clampf(top, WORK.position.y + 4.0, WORK.end.y - area.y - 4.0)), area)


func _edit_rect(index: int) -> Rect2:
	return Rect2(_row.position + Vector2(8.0 + index * EDIT.x, 4.0), EDIT)


func _edit(id: String) -> void:
	match id:
		"edit:grow": _shape(0.0, 1.15)
		"edit:shrink": _shape(0.0, 1.0 / 1.15)
		"edit:turn": _shape(PI / 12.0, 1.0)
		"edit:flip": work.change_stamp(picked, {"flip": not bool(work.stamps[picked].get("flip", false))})
		"edit:drop":
			work.drop_stamp(picked)
			_let_go()
			_hover = ""
	cue.emit("back" if id == "edit:drop" else "select")


# --- Doing things ---------------------------------------------------------------

## The mark comes off what has been tried.
func _look_at(id: String) -> void:
	for tool_id: String in _fresh.keys():
		if id != TOOLS[tool_id] and not (tool_id == "pen" and id == "knob:pen") and not (tool_id == "frames" and id == "knob:light"): continue
		_fresh.erase(tool_id)
		Progress.mark_feature_seen(tool_id)


## What has just been opened and can be used right here, or "".
func _fresh_words() -> String:
	for tool_id: String in _fresh:
		if phase == ("set" if tool_id == "story_strip" else "deco"): return _fresh[tool_id]
	return ""


func press(id: String) -> void:
	if _busy: return
	_look_at(id)
	var parts := id.split(":")
	if parts[0] == "knob":
		_push[id] = 1.0
		_turn_knob(id)
		queue_redraw()
		return
	match parts[0]:
		"cloth": backdrop = parts[1]
		"beside": companion = parts[1]
		"shoot": _start({})
		"story": _start(Fun.story(zone))
		"strip":
			strip = true
			_enter("deco")
		"pose":
			_pose = int(parts[1])
			_preview()
		"tool":
			if parts[1] == "fill":
				work.fill_up(_stamps.filter(func(row: Dictionary) -> bool: return row.open), hash(source) + work.stamps.size() * 7 + chosen)
				if _open.frames and work.border == "white" and Stamps.open_zones(_counts).has(zone): work.border = zone
				work.queue_redraw()
			elif parts[1] == "undo": _undo()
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


## The parts of the cabinet itself. Each does what the screen offers just now.
func _turn_knob(id: String) -> void:
	if not _live(id):
		cue.emit("move")
		return
	match id:
		"knob:back": _step_back()
		"knob:light":
			light = posmod(light + 1, Sheet.LIGHTS.size())
			work.light = light
			for piece: Sheet in _small: piece.light = light
			cue.emit("select")
		"knob:pen":
			if tool == "pen" and in_hand:
				in_hand = false
				_drawing = false
			else:
				tool = "pen"
				page = 0
				_take_up()
			cue.emit("select")
		_:
			match phase:
				"shoot": _snap()
				"pick", "swap": press(_aimed)
				_: press({"set": "shoot", "deco": "print", "done": "close"}[phase])


func _live(id: String) -> bool:
	match id:
		"knob:light": return _open.frames and phase in ["set", "shoot", "pick", "deco"]
		"knob:pen": return _open.pen and phase == "deco"
		"knob:slot": return phase in ["deco", "done"]
		"knob:go": return phase != "shoot" or _clock >= FIRST_SNAP
	return true


## What is written under the round button.
func _go_words() -> String:
	return {"set": "開始拍", "shoot": "馬上拍", "pick": "選這張", "deco": "印出來", "swap": "換這張", "done": "收好"}[phase]


func _knob_hint(id: String) -> String:
	if id == "knob:light" and not _open.frames: return str(Unlocks.row("frames").soon)
	if id == "knob:pen" and not _open.pen: return str(Unlocks.row("pen").soon)
	match id:
		"knob:light": return "按燈條可以換照片的燈光。" if _live(id) else "照片已經印好了，燈光不能再換。"
		"knob:pen":
			if phase == "deco": return "把筆放回去。" if tool == "pen" and in_hand else "拿起這枝筆，就可以在照片上畫。"
			return "挑好照片以後，就可以拿這枝筆來畫。" if phase != "done" else "照片已經印好了，不能再畫。"
		"knob:slot": return {"deco": "按下去就會印，拍貼會從這裡出來。", "done": "把印好的拍貼拿走。"}.get(phase, "印好的拍貼會從這裡出來。")
		"knob:go": return {"set": "按下去就開始拍四張。", "shoot": "不想等倒數，按下去就會拍。", "pick": "用亮著的那一張來裝飾。", "deco": "裝飾好了，就按這裡印出來。", "swap": "換掉亮著的那一張。", "done": "收進拍貼本，然後離開。"}[phase]
	if phase == "deco": return "把手上的東西放下。" if in_hand else "回去換一張照片。" if shots.size() > 1 else "先不印，離開拍貼機。"
	if phase == "pick" and source.begins_with("studio"): return "這四張不要，回去重拍。"
	return {"set": "不拍了，離開拍貼機。", "shoot": "先停下來，回去換背景。", "pick": "先不印，離開拍貼機。", "swap": "都不換的話，這張新的就不會留下來。", "done": "收進拍貼本，然後離開。"}[phase]


func _take_up() -> void:
	in_hand = true
	cursor = Sheet.SHEET * 0.5
	hand_turn = 0.0
	hand_size = 1.0
	shaped = false
	_let_go()


func _put_down() -> void:
	if picked >= 0: _let_go()
	elif tool == "stamp":
		var tilt := 0.32 * sin(work.stamps.size() * 2.7 + cursor.x * 0.02)
		_reach(0.0)
		var spot := {"at": cursor, "size": STAMP * hand_size, "turn": hand_turn if shaped else tilt}
		if not _worn.is_empty() and not work.fits(stamp_id, cursor).is_empty(): spot = _worn
		if work.add_stamp(stamp_id, spot.at, clampf(spot.size, Sheet.SMALLEST, Sheet.BIGGEST), spot.turn): cue.emit("stamp")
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
	record = {"frame": path, "title": _name(), "foil": foil, "guest": not strip and bool(shots[chosen].get("guest", false))}
	record.merge(facts())
	if not strip and not str(shots[chosen].get("extra", "")).is_empty(): record["extra"] = str(shots[chosen].extra)
	_busy = false
	if Progress.prints.size() >= Store.MAX_PRINTS: _enter("swap")
	else: _keep(-1)


## What is in the picture and on the print so far: kept with it, and what the
## residents' wishes look at.
func facts() -> Dictionary:
	var row := {"zone": zone, "source": source, "light": light, "pose": Poses.STUDIO[_pose], "who": [companion] if not companion.is_empty() else []}
	if phase in ["pick", "deco", "swap", "done"] and not shots.is_empty():
		var at := chosen if phase != "pick" or not _aimed.begins_with("shot") else int(_aimed.trim_prefix("shot"))
		var shot: Dictionary = shots[clampi(at, 0, shots.size() - 1)]
		row.pose = str(shot.get("pose", "plain"))
		row.phase = str(shot.get("phase", ""))
		row.who = shot.get("who", [shot.companion] if not str(shot.get("companion", "")).is_empty() else [])
		if strip:
			# All four are on it, so it has everybody in it and no single pose.
			row.source = "story:" + zone
			row.pose = ""
			row.who = []
			for one: Dictionary in shots:
				for person: String in one.who:
					if person not in row.who: row.who.append(person)
	if phase in ["deco", "swap", "done"]:
		row.border = work.border
		row.pen = not work.strokes.is_empty()
		var used := {}
		for stamp: Dictionary in work.stamps: used[int(stamp.id)] = true
		row.stamps = used.keys()
	return row


## The machine never decides which old sticker goes; the player does.
func _keep(swap: int) -> void:
	if not Progress.add_print(record, swap):
		push_warning("The sticker could not be added to the album")
	printed.emit(record)
	_dropped = false
	_enter("done")


func _pages() -> int:
	return maxi(1, ceili(_stamps.size() / float(PER_PAGE)))


# --- Input ----------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_by_mouse = true
		var at: Vector2 = (event.position - _origin) / _scale
		if phase == "deco" and tool == "stamp" and _adjust(event, at):
			accept_event()
			return
		var on_print := phase == "deco" and WORK.has_point(at) and tool in ["stamp", "pen"]
		if on_print:
			cursor = (at - WORK.position) * Sheet.SHEET.x / WORK.size.x
			in_hand = true
		_hover = "" if on_print else _hit(at)
		if _hover.begins_with("shot") or _hover.begins_with("swap"): _aim(_hover)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if not _hover.is_empty() and (not KNOBS.has(_hover) or _live(_hover)) else CURSOR_ARROW
		if event is InputEventMouseMotion and _drawing and on_print and tool == "pen": work.extend_stroke(cursor)
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and on_print:
				_drawing = false
				_put_down()
			elif event.pressed and not _hover.is_empty():
				if KNOBS.has(_hover): _held = _hover
				else:
					in_hand = false
					_focus = _hover
				press(_hover)
			elif not event.pressed:
				_drawing = false
				_held = ""
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and phase == "deco": _undo()
		accept_event()


## The mouse on stamps that are already on the print. True when that was all the
## event was for; anything else goes on as if they were not there.
func _adjust(event: InputEventMouse, at: Vector2) -> bool:
	var spot := (at - WORK.position) * Sheet.SHEET.x / WORK.size.x
	if _carry:
		if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			# A hand that shakes while it clicks moves nothing.
			if _from != Vector2.INF and spot.distance_to(_from) < 6.0: return true
			_from = Vector2.INF
			_slide(spot + _grip, "drag")
			return true
		if event is InputEventMouseMotion or event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_carry = false
			work.end_change()
			return true
	var act := ""
	if picked >= 0 and _row.has_point(at):
		act = "edit:"
		for index in EDITS.size():
			if _edit_rect(index).has_point(at): act += EDITS[index][0]
	var found := -1
	if act.is_empty() and WORK.has_point(at):
		found = work.stamp_at(spot)
		if picked >= 0 and spot.distance_to(work.stamps[picked].at) < float(work.stamps[picked].size) * 0.4: found = picked
	_under = found if found != picked else -1
	if event is InputEventMouseMotion:
		if act.is_empty() and found < 0: return false
		_hover = act
		cursor = spot.clamp(Vector2.ZERO, Sheet.SHEET)
		in_hand = true
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if found < 0 or found != picked else CURSOR_MOVE
		return true
	if not event is InputEventMouseButton or not event.pressed: return false
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if picked < 0 and not WORK.has_point(at): return false
		if picked < 0 and found >= 0: _pick(found)
		in_hand = true
		_shape(0.0, 1.07 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.07, "wheel")
		if picked >= 0: _place_row()
		return true
	if event.button_index != MOUSE_BUTTON_LEFT: return false
	if not act.is_empty():
		if act != "edit:": _edit(act)
		return true
	if found >= 0:
		if found != picked: _pick(found)
		_carry = true
		_from = spot
		_grip = work.stamps[picked].at - spot
		work.end_change()
		return true
	if picked < 0: return false
	# Beside it on the print: only put it down. A button elsewhere still works.
	_let_go()
	return WORK.has_point(at)


## The host gives keys and pad buttons here first.
func handle(event: InputEvent) -> bool:
	if not event.is_pressed() and not event.is_action_released("ui_accept"): return false
	if event is InputEventKey or event is InputEventJoypadButton:
		_by_mouse = false
		_under = -1
	if event.is_action_pressed("ui_cancel"):
		_step_back()
		return true
	if phase == "shoot":
		var turn := int(event.is_action_pressed("ui_right")) - int(event.is_action_pressed("ui_left"))
		if turn != 0:
			_pose = posmod(_pose + turn, Poses.STUDIO.size())
			_preview()
			cue.emit("select")
		if event.is_action_pressed("ui_accept"): press("knob:go")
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
		_let_go()
	elif phase == "deco" and shots.size() > 1: _enter("pick")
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
		if KNOBS.has(row.id) and not _live(row.id): continue
		var step := (row.rect as Rect2).get_center() - from
		var along := step.dot(way)
		if row.id == _focus or along < 4.0: continue
		var cost := along + absf(step.dot(way.orthogonal())) * 2.4
		if cost < best:
			best = cost
			next = row.id
	if next != _focus: cue.emit("move")
	_focus = next
	if next.begins_with("shot") or next.begins_with("swap"): _aim(next)


func _aim(id: String) -> void:
	_aimed = id
	_focus = id


func _hit(at: Vector2) -> String:
	for row: Dictionary in _hits:
		if (row.rect as Rect2).has_point(at): return row.id
	return ""


# --- Picture --------------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#05060a"))
	draw_set_transform(_origin, 0.0, Vector2.ONE * _scale)
	var body := Stamps.art("machine")
	if body != null: draw_texture_rect_region(body, Rect2(Vector2.ZERO, STAGE), CABINET)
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
	_draw_knobs()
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
	_note("會拍四張，閃光前可以換姿勢。第四張要印出來才看得到。", 48)
	var fits := Stamps.suits(backdrop, Progress.equipped)
	if fits or _open.wardrobe: _note("你今天穿得很搭，拍貼會印在亮面紙上。" if fits else "穿「%s」來拍，拍貼會印在亮面紙上。" % str(Stamps.dress(backdrop).get("name", "")), 134)
	if _open.story_strip: _button("story", "拍四格漫畫", Rect2(SIDE.position + Vector2(14, 234), Vector2(184, 48)))
	if _open.wardrobe: _button("dress", "換衣服", Rect2(SIDE.position + Vector2(14, 292), Vector2(184, 48)))
	_button("shoot", "開始拍", Rect2(SIDE.position + Vector2(14, 350), Vector2(184, 54)), true)


func _draw_shoot() -> void:
	var left := SHOT_SECONDS - _clock
	var whole := clampi(ceili(left), 1, 3)
	var at := MAIN.position + Vector2(128, 296 if not story.is_empty() or shots.size() == Fun.COVERED else 210)
	var part := fposmod(left, 1.0)
	draw_circle(at, 74.0, Color.WHITE)
	draw_circle(at, 65.0, HOT)
	draw_arc(at, 69.5, -PI * 0.5, -PI * 0.5 + TAU * part, 48, Color("#ffd23f"), 9.0, true)
	_words(str(whole), at + Vector2(-60, 30), 86, Color.WHITE, 120, HORIZONTAL_ALIGNMENT_CENTER)
	_words("第 %d 張" % mini(shots.size() + 1, 4), MAIN.position + Vector2(620, 60), 30)
	if not story.is_empty(): _call_out(str(story.beats[mini(shots.size(), 3)].call))
	elif shots.size() == Fun.COVERED: _call_out("這張要印出來才看得到！")
	for index in Poses.STUDIO.size():
		var on := index == _pose
		var row := Rect2(MAIN.position + Vector2(608, 88 + index * 44), Vector2(206, 42))
		_hits.append({"id": "pose:%d" % index, "rect": row})
		if _hover == "pose:%d" % index: draw_rect(row, Color("#6b2c6e"))
		_words(str(Poses.POSES[Poses.STUDIO[index]][0]), MAIN.position + Vector2(636, 120 + index * 44), 28 if on else 21, Color("#ffd23f") if on else DIM)
		if on: draw_colored_polygon(PackedVector2Array([MAIN.position + Vector2(612, 101 + index * 44), MAIN.position + Vector2(626, 110 + index * 44), MAIN.position + Vector2(612, 119 + index * 44)]), Color("#ffd23f"))
	for index in 4:
		var spot := Rect2(SIDE.position + Vector2(34 + (index % 2) * 76, 40 + (index / 2) * 100), Vector2(66, 84))
		draw_rect(spot, MILK if index < shots.size() else GLASS)
		draw_rect(spot, HOT, false, 3.0)
	_note(Prompts.pick("按左右鍵換姿勢，也可以點名字。倒數完就會拍。", "按 ← → 換姿勢。倒數完就會拍。"), 270)


## The machine talks: a paper bubble over the countdown.
func _call_out(text: String) -> void:
	var area := Rect2(MAIN.position + Vector2(12, 16), Vector2(228, 112))
	var nod := 0.0 if _still else 4.0 * maxf(0.0, 1.0 - _clock * 3.0)
	area.position.y += nod
	var face := StyleBoxFlat.new()
	face.bg_color = MILK
	face.border_color = HOT
	face.set_border_width_all(5)
	face.set_corner_radius_all(22)
	draw_style_box(face, area)
	var rows := _folded(text, 196.0, 25).split("\n")
	for index in rows.size():
		_words(rows[index], area.position + Vector2(0, 65 + (index - (rows.size() - 1) * 0.5) * 33), 25, INK, area.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_pick() -> void:
	_words("挑一張來裝飾", MAIN.position + Vector2(22, 52), 34)
	if foil: _words("你今天穿得很搭，這次會印在亮面紙上！" if _dressed else "四張都照著做了，這次會印在亮面紙上！" if not story.is_empty() else "四張都有擺姿勢，這次會印在亮面紙上！", MAIN.position + Vector2(270, 50), 20, Color("#ffd23f"))
	for index in shots.size():
		var spot := _shot_rect(index)
		var on := _aimed == "shot%d" % index
		_hits.append({"id": "shot%d" % index, "rect": spot})
		draw_rect(spot.grow(9.0 if on else 4.0), HOT if on else MILK)
		var row: Dictionary = shots[index]
		var pose: Array = Poses.POSES.get(str(row.get("pose", "plain")), Poses.POSES.plain)
		var under := "還不知道拍到什麼" if row.get("covered", false) else "有人跑進來了" if not str(row.get("slip", "")).is_empty() else str(row.name) if not str(row.get("name", "")).is_empty() else str(pose[0])
		_words(under, spot.position + Vector2(0, 268), 21, Color("#ffd23f") if on else DIM, spot.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_words(title, SIDE.position + Vector2(16, 42), 25, MILK, 184)
	var haunted := shots.any(func(row: Dictionary) -> bool: return bool(row.get("guest", false)))
	if haunted: _note("第三張好像多了一個人。", 74)
	elif not slipped.is_empty() and _slip_at < shots.size(): _note("第 %d 張有人跑進來了，是%s。" % [_slip_at + 1, Homecomers.person(slipped).get("name", "剛剛路過的人")], 74)
	else: _note("每一張都可以拿來裝飾。", 74)
	if not story.is_empty(): _button("strip", "四格一起印", Rect2(SIDE.position + Vector2(14, 238), Vector2(184, 48)), true)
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
	for pair: Array in [["stamp", "印章"], ["pen", "筆", "pen"], ["border", "外框", "frames"], ["fill", "一鍵貼滿"], ["undo", "退一步"]]:
		if pair.size() > 2 and not _open[pair[2]]: continue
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
		CameraFlash.draw(canvas, Rect2(_origin + MAIN.position * _scale, MAIN.size * _scale), _flash * _flash, _still)
	if phase != "deco" or not in_hand or tool not in ["stamp", "pen"]: return
	var at := _origin + (WORK.position + cursor * WORK.size.x / Sheet.SHEET.x) * _scale
	if tool == "stamp":
		if picked >= 0 or _under >= 0: _paint_picked(canvas)
		elif not _worn.is_empty():
			var part := WORK.size.x / Sheet.SHEET.x * _scale
			var ease := smoothstep(0.0, 1.0, _pull)
			var free := STAMP * hand_size if shaped else 80.0 * Sheet.SHEET.x / WORK.size.x
			Stamps.draw_stamp(canvas, stamp_id, at.lerp(_origin + WORK.position * _scale + _worn.at * part, ease), lerpf(free, _worn.size, ease) * part, lerpf(hand_turn, _worn.turn, ease), Color(1, 1, 1, lerpf(0.85, 1.0, ease)))
		elif shaped: Stamps.draw_stamp(canvas, stamp_id, at, STAMP * hand_size * WORK.size.x / Sheet.SHEET.x * _scale, hand_turn, Color(1, 1, 1, 0.85))
		else: Stamps.draw_stamp(canvas, stamp_id, at, 80.0 * _scale * (1.0 + 0.04 * sin(_age * 7.0)), 0.0, Color(1, 1, 1, 0.85))
	else:
		canvas.draw_circle(at, 9.0 * _scale, Color.WHITE)
		canvas.draw_circle(at, 6.0 * _scale, Stamps.INKS[ink])


## A frame round the stamp a click would pick up, or has picked up, and what can
## be done with it. None of this is on the print itself.
func _paint_picked(canvas: CanvasItem) -> void:
	var row: Dictionary = work.stamps[picked if picked >= 0 else _under]
	var part := WORK.size.x / Sheet.SHEET.x
	var half := Vector2.ONE * float(row.size) * part * 0.5
	canvas.draw_set_transform(_origin + (WORK.position + row.at * part) * _scale, float(row.turn), Vector2.ONE * _scale)
	canvas.draw_rect(Rect2(-half, half * 2.0), Color(INK, 0.55), false, 6.0)
	canvas.draw_rect(Rect2(-half, half * 2.0), Color("#ffd23f") if picked >= 0 else MILK, false, 3.0)
	if picked < 0 or _carry:
		canvas.draw_set_transform(Vector2.ZERO)
		return
	canvas.draw_set_transform(_origin, 0.0, Vector2.ONE * _scale)
	var face := StyleBoxFlat.new()
	face.bg_color = MILK
	face.border_color = HOT
	face.set_border_width_all(3)
	face.set_corner_radius_all(int(_row.size.y * 0.5))
	face.shadow_color = Color(0, 0, 0, 0.35)
	face.shadow_size = 5
	canvas.draw_style_box(face, _row)
	for index in EDITS.size():
		var spot := _edit_rect(index)
		var lit: bool = _hover == "edit:" + EDITS[index][0]
		if lit:
			var on := StyleBoxFlat.new()
			on.bg_color = HOT
			on.set_corner_radius_all(int(spot.size.y * 0.5))
			canvas.draw_style_box(on, spot)
		canvas.draw_string(Paper.font(), spot.position + Vector2(0, 26), EDITS[index][1], HORIZONTAL_ALIGNMENT_CENTER, spot.size.x, 21, Color.WHITE if lit else INK)
	canvas.draw_set_transform(Vector2.ZERO)


func _stamp_words() -> String:
	if picked >= 0: return "按住可以拖著走，滾輪可以放大縮小。點旁邊就放下。"
	if _under >= 0: return "點一下，就可以把這個印章再拿起來。"
	if not _worn.is_empty(): return "這樣剛好戴在頭上，現在蓋下去就好。"
	if Prompts.pad: return "搖桿移動，LB、RB 轉，LT、RT 縮小放大，A 蓋章，B 放下。"
	if _by_mouse: return "點照片就會蓋章，滾輪可以放大縮小，按右鍵退一步。"
	return "方向鍵移動，Q、E 轉，Z、X 縮小放大，Enter 蓋章，Esc 放下。"


func _draw_swap() -> void:
	_words("拍貼本滿了，要換掉哪一張？", MAIN.position + Vector2(22, 48), 30)
	for index in mini(SWAPS, Progress.prints.size()):
		var spot := Rect2(MAIN.position + Vector2(24 + (index % 4) * 200, 66 + (index / 4) * 178), Vector2(132, 165))
		_tile("swap%d" % index, spot.grow(5), _aimed == "swap%d" % index)
		var old := thumbnail(str(Progress.prints[index].frame))
		if old != null: draw_texture_rect(old, spot, false)
	_note("換掉的那張會不見，其他的都會留著。", 60)


func _draw_done() -> void:
	var rise := 1.0 if _still else clampf(_clock / HELD_UP, 0.0, 1.0)
	if _slip != null:
		# Out of the slot, then up to the glass to be looked at.
		var big := HELD_AT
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
	var odd := Fun.extra(str(record.get("extra", "")))
	if not odd.is_empty(): _note("%s%s現在待在廣場的拍貼牆旁邊。" % [odd.after, odd.name], 40)
	elif strip: _note("這篇漫畫會貼在廣場的牆上，拍貼本的「自己印」也找得到。", 40)
	elif source.begins_with("ride:"): _note("貼在%s上面，燈就會全部亮起來。" % title, 40)
	else: _note("自己印的都收在拍貼本的「自己印」那一頁。", 40)
	_button("close", "收好", Rect2(SIDE.position + Vector2(14, 340), Vector2(184, 62)), true)


## The painted controls answer: they light up under the hand, sink when pressed
## and go dark when they have nothing to do.
func _draw_knobs() -> void:
	const LIT := Color("#ffd23f")
	var body := Stamps.art("machine")
	for id: String in KNOBS:
		var spot: Rect2 = KNOBS[id]
		var ready := _live(id)
		var lit := ready and (_hover == id or _focus == id and not in_hand)
		var push := smoothstep(0.0, 1.0, float(_push.get(id, 0.0)))
		_hits.append({"id": id, "rect": spot})
		if id in ["knob:back", "knob:go"]:
			var middle := spot.get_center()
			if body != null and (push > 0.0 or lit):
				draw_circle(middle, 33.0, Color("#3a1026"))
				var rim := PackedVector2Array()
				var from := PackedVector2Array()
				for step in 40:
					var way := Vector2.from_angle(TAU * step / 40.0) * 32.0
					rim.append(middle + Vector2(0, 3.5 * push) + way * (1.0 - 0.1 * push))
					from.append((CABINET.position + middle + way) / body.get_size())
				draw_colored_polygon(rim, Color.WHITE.darkened(0.16 * push), from, body)
			if not ready: draw_circle(middle, 33.0, Color(0.09, 0.03, 0.08, 0.58))
			elif lit:
				draw_circle(middle + Vector2(0, 3.5 * push), 30.0, Color(1, 1, 1, 0.2))
				draw_arc(middle, 37.0, 0.0, TAU, 48, LIT, 4.0, true)
			elif id == "knob:go" and not _still: draw_arc(middle, 36.0, 0.0, TAU, 48, Color(HOT, 0.45 + 0.35 * sin(_age * 4.0)), 4.0, true)
		else:
			var cover := StyleBoxFlat.new()
			cover.set_corner_radius_all(34 if id != "knob:slot" else 14)
			cover.bg_color = Color(0, 0, 0, 0.3 * push)
			if id == "knob:light" and light > 0: cover.bg_color = Color([Color.WHITE, Color.WHITE, Color("#ff4fa6"), Color("#3f8cff")][light], 0.34).darkened(0.4 * push)
			if not ready and id != "knob:slot": cover.bg_color = Color(0.06, 0.03, 0.07, 0.55)
			if lit:
				cover.border_color = LIT
				cover.set_border_width_all(4)
			if id == "knob:pen" and phase == "deco" and tool == "pen" and in_hand:
				var empty := StyleBoxFlat.new()
				empty.bg_color = Color("#101218")
				empty.set_corner_radius_all(14)
				draw_style_box(empty, PEN)
			draw_style_box(cover, spot)
	_words("返回", Vector2(66, 702), 21, INK, 100, HORIZONTAL_ALIGNMENT_CENTER)
	_words(_go_words(), Vector2(977, 667), 20, MILK if _live("knob:go") else DIM, 100, HORIZONTAL_ALIGNMENT_CENTER)
	if _open.frames: _words("燈光：%s" % Sheet.LIGHTS[light][0], Vector2(432, 703), 21, INK, 200, HORIZONTAL_ALIGNMENT_CENTER)


## What to do with the pen, in the keys of the hand that holds it.
func _pen_words() -> String:
	if Prompts.pad: return "左搖桿移動，按 A 畫線，按 B 放下。"
	if _by_mouse: return "按住滑鼠就可以畫。"
	return "方向鍵移動，按空白鍵畫線，按 Esc 放下。"


## Dark ink on the cabinet's cream panel: what the thing under the hand does.
func _draw_hint() -> void:
	var text := ""
	var pointed := _hover if not _hover.is_empty() else _focus
	if _busy: text = "正在印……"
	elif KNOBS.has(pointed) and (pointed == _hover or not in_hand): text = _knob_hint(pointed)
	elif phase == "deco" and in_hand and tool == "stamp": text = _stamp_words()
	elif phase == "deco" and in_hand: text = _pen_words()
	elif not _fresh_words().is_empty() and (_hover.is_empty() or TOOLS.values().has(_hover)): text = _fresh_words()
	elif pointed.begins_with("stamp:"):
		for row: Dictionary in _stamps:
			if int(row.id) == int(pointed.trim_prefix("stamp:")):
				text = "%s的印章" % Stamps.ZONES[row.zone].name if row.open else _shut_words(row)
	elif pointed.begins_with("cloth:"): text = "%s的布景" % Stamps.ZONES[pointed.trim_prefix("cloth:")].name
	elif pointed == "tool:fill": text = "不知道要貼什麼的話，機器會幫你貼。"
	elif pointed == "shoot" and phase == "set": text = "拍四張，再挑一張來裝飾。第四張印出來才知道拍到什麼。"
	elif pointed == "story": text = "機器喊什麼，你就擺什麼姿勢。" + ("四張會變成一篇漫畫。" if not Fun.told(zone, Progress.prints) else "這篇你拍過了，可以再拍一次。")
	elif pointed == "strip": text = "四張會排成一篇漫畫，印在同一張拍貼上。"
	elif phase == "shoot" and not story.is_empty(): text = "機器喊什麼，你就擺什麼姿勢。"
	elif phase == "set": text = "去別的園區拍到拍貼，這裡就會多一塊布景。"
	var wish := Wishes.line(Wishes.closest(Progress.wishes, facts())) if phase in ["set", "pick", "deco"] else ""
	if not wish.is_empty(): _words(wish, HINT.position + Vector2(0, 24), 18, Color("#8c1f4d"), HINT.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_words(text, HINT.position + Vector2(0, 47 if wish.is_empty() else 52), 22 if wish.is_empty() else 19, INK, HINT.size.x, HORIZONTAL_ALIGNMENT_CENTER)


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
	for tool_id: String in _fresh:
		if TOOLS[tool_id] != id: continue
		var tag := Rect2(spot.end.x - 42, spot.position.y - 6, 38, 28)
		draw_rect(tag, Color("#ffd23f"))
		_words("新", tag.position + Vector2(0, 21), 20, INK, tag.size.x, HORIZONTAL_ALIGNMENT_CENTER)


## A few wrapped lines on the small screen.
func _note(text: String, top: float) -> void:
	draw_multiline_string(Paper.font(), SIDE.position + Vector2(16, top + 20), _folded(text, 188.0, 17), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, -1, DIM, TextServer.BREAK_MANDATORY)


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
		if image != null: image.generate_mipmaps()
		_old[path] = ImageTexture.create_from_image(image) if image != null else null
	return _old[path]


static func forget() -> void:
	_old.clear()
