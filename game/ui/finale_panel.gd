extends "res://game/ui/ensemble_panel.gd"
const Finale = preload("res://game/story/theatre_finale.gd")
const Stage = preload("res://game/ui/finale_stage.gd")
const ConfirmRun = preload("res://game/story/confirm_run.gd")
const DutyPage := preload("res://game/ui/duty_page.gd")
const Pages := preload("res://game/story/script_pages.gd")
const Rumble := preload("res://game/ui/pad_rumble.gd")
## The register's line is read before there is anything to press.
const READING := 1.6
## Once all 311 are out nothing answers any more: this long after somebody tried
## again, or this long by itself, the ticket seller speaks.
const SILENCE := 1.2
const UNASKED := 3.4
const MAY_HOLD := "按著「確認」不放也可以，放開就會停。"
const CALM := "你按三下就好。"
## Pad weights for one press, and for the ones that go by while a key is held.
const NUDGE := [0.12, 0.22, 0.05]
const TREMBLE := [0.06, 0.0, 0.04]
const TREMBLE_EVERY := 5
## The print turns over, and its back is there alone before anybody talks.
const TURNING := 0.62
const BACK_ALONE := 3.6
const BACK_SHARE := 0.8
## The confirmations while they are being pressed; null at any other time.
var run: ConfirmRun
var _reading := 0.0
var _quiet := 0.0
var _hushed := false
var _trembled := 0
var back: Control
var _turn := 0.0
var _alone := 0.0


func _init() -> void:
	name = "CurtainCall"
	story = Finale.new()


func make_stage() -> Control:
	return Stage.new()


func setup(world: Node3D, sound: Node) -> void:
	super(world, sound)
	accept.button_down.connect(_press)
	accept.button_up.connect(_let_go)
	set_process(false)


func caption(words: Array, tip: String) -> void:
	var selecting: bool = story.beat in [Finale.Beat.SCENERY, Finale.Beat.CHOICE]
	var skippable: bool = story.beat in [Finale.Beat.INVITE, Finale.Beat.JOIN, Finale.Beat.SIGNED] or Finale.LOG.has(story.beat)
	if story.beat == Finale.Beat.PRESSED and run == null: _begin_run()
	var pressing := run != null
	if pressing and not run.done():
		if run.calm: tip = CALM
		elif run.runs(): tip = MAY_HOLD
	leave.visible = not pressing
	if back != null and story.beat == Finale.Beat.SIGNED:
		words = ["", "", ""]
		tip = ""
		skippable = false
	accept.visible = (not pressing or _reading <= 0.0) and not words[1].is_empty()
	if story.beat == Finale.Beat.END and back == null: _turn_over(true)
	say(words, tip, selecting, skippable)
	_hush(Finale.LOG.has(story.beat) and story.beat >= Finale.Beat.PRESSED)
	previous.tooltip_text = "上一區" if story.beat == Finale.Beat.SCENERY else Finale.CHOICES[0]
	next.tooltip_text = "下一區" if story.beat == Finale.Beat.SCENERY else Finale.CHOICES[1]


# --- The 311 confirmations ------------------------------------------------------------

func _begin_run() -> void:
	run = ConfirmRun.new()
	run.calm = Paper.reduced_motion()
	_reading = READING
	_quiet = UNASKED
	_trembled = 0
	# A lamp going out is all there is to hear.
	accept.set_meta(&"sound", "")
	set_process(true)


func _process(delta: float) -> void:
	if run == null:
		set_process(back != null and _read_back(delta))
		return
	if _reading > 0.0:
		_reading -= delta
		if _reading <= 0.0: _refresh()
		return
	_put_out(run.advance(delta), TREMBLE)
	if not run.done(): return
	_quiet -= delta
	if _quiet <= 0.0: _end_run()


func _press() -> void:
	if run == null or _reading > 0.0: return
	if run.done():
		_quiet = minf(_quiet, SILENCE)
		return
	var could_hold := run.runs()
	_put_out(run.press(), NUDGE)
	if run.runs() != could_hold or run.done(): _refresh()


func _let_go() -> void:
	if run != null: run.let_go()


func _put_out(count: int, weights: Array) -> void:
	if count <= 0: return
	stage.put_out(run.out)
	audio.play_sfx("record_out")
	_trembled += count
	if weights == NUDGE or _trembled >= TREMBLE_EVERY:
		_trembled = 0
		Rumble.play(weights)
	if run.done(): _refresh()


## Nobody pressed this line up, so a key still held must not press the next one either.
func _end_run() -> void:
	run = null
	set_process(false)
	accept.remove_meta(&"sound")
	accept.disabled = true
	story.beat = Finale.Beat.SLIP
	_refresh()


## No music from the first name to the last line of that log.
func _hush(on: bool) -> void:
	if _hushed == on: return
	_hushed = on
	audio.set_music_suppressed(on)


func _exit_tree() -> void:
	if _hushed and is_instance_valid(audio) and audio.is_inside_tree(): audio.set_music_suppressed(false)


## The confirming key counts when it goes down and when it is let go.
func _input(event: InputEvent) -> void:
	if run == null or not visible or not _confirms(event):
		super(event)
		return
	get_viewport().set_input_as_handled()
	if event.is_echo(): return
	if event.is_pressed(): _press()
	else: _let_go()


func _confirms(event: InputEvent) -> bool:
	if not (event is InputEventKey or event is InputEventJoypadButton): return false
	return event.is_action("interact") or event.is_action("ui_accept") or (event is InputEventKey and event.keycode == KEY_P)


func _notification(what: int) -> void:
	# The release of a held key goes to the other window.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT: _let_go()


## These presses have a beginning and an end of their own (_press, _let_go).
func confirm() -> void:
	if run != null or busy: return
	if story.beat != Finale.Beat.SIGNED: super()
	elif back == null:
		cue()
		_turn_over(false)
	elif _turn >= 1.0: _say_goodbye()


## Out they go all at once, but what the ticket seller says after it stays.
func skip_lines() -> void:
	if run == null:
		super()
		return
	stage.put_out(ConfirmRun.TOTAL)
	audio.play_sfx("record_out")
	_end_run()


# --- The back of the photograph -------------------------------------------------------

func _turn_over(at_once: bool) -> void:
	back = DutyPage.make(Pages.page(Finale.ID, story.details()))
	add_child(back)
	# Its text knows its height only once it has been laid out.
	back.minimum_size_changed.connect(_layout, CONNECT_DEFERRED)
	_turn = 1.0 if at_once or Paper.reduced_motion() else 0.0
	_alone = BACK_ALONE
	if at_once:
		_layout()
		return
	set_process(true)
	_refresh()


## False once the page has been read and somebody talks again.
func _read_back(delta: float) -> bool:
	if story.beat != Finale.Beat.SIGNED: return false
	if _turn < 1.0:
		_turn = minf(1.0, _turn + minf(delta, 0.1) / TURNING)
		_layout()
		return true
	_alone -= delta
	if _alone > 0.0: return true
	_say_goodbye()
	return false


func _say_goodbye() -> void:
	story.beat = Finale.Beat.END
	_refresh()


func _layout() -> void:
	super()
	if back == null or not is_instance_valid(next) or size.x < 2: return
	# Seen from the front until it stands on its edge, then from behind.
	var share := maxf(0.02, absf(cos(smoothstep(0.0, 1.0, _turn) * PI)))
	var front := _turn < 0.5
	var photo := Rect2(stage.position, stage.size)
	stage.visible = front
	stage.pivot_offset = stage.size * 0.5
	stage.scale.x = share if front else 1.0
	back.visible = not front
	back.reset_size()
	back.pivot_offset = back.size * 0.5
	var fit := minf(photo.size.x * BACK_SHARE / back.size.x, photo.size.y * 0.86 / back.size.y)
	back.scale = Vector2(fit * share, fit)
	back.position = (photo.get_center() - back.size * 0.5).round()
	var wide := photo.size.x * share
	_page.arrange(_page.sheet, Rect2(photo.get_center().x - wide * 0.5, photo.position.y, wide, photo.size.y), _speaker_rect if not line.text.is_empty() else Rect2())


func cue() -> void:
	match story.beat:
		Finale.Beat.LENS: audio.play_note(91)
		Finale.Beat.CALL:
			audio.play_note(72)
			audio.play_note(79)
			audio.play_note(88)
		_: audio.play_sfx("interact")


func _gui_input(event: InputEvent) -> void:
	if busy or not event is InputEventMouseButton or not event.pressed: return
	if not stage.get_rect().has_point(event.position): return
	if story.beat == Finale.Beat.CHOICE and event.button_index == MOUSE_BUTTON_LEFT:
		# Each half of the picture is one answer; a second click never confirms by itself.
		var wanted := 0 if event.position.x < stage.get_rect().get_center().x else 1
		if wanted != story.answer: move(wanted - story.answer, false)
	elif story.beat == Finale.Beat.SCENERY:
		if event.button_index == MOUSE_BUTTON_LEFT:
			move(-1 if event.position.x < stage.get_rect().get_center().x else 1, false)
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			move(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1, false)
		else: return
	elif story.beat == Finale.Beat.CALL and event.button_index == MOUSE_BUTTON_LEFT:
		if (event.position.x - stage.position.x) / stage.size.x > 0.18: return
		confirm()
	else: return
	accept_event()
