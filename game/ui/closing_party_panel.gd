extends "res://game/ui/keepsake_panel.gd"
const Party := preload("res://game/story/closing_party.gd")
const Stage := preload("res://game/ui/closing_stage.gd")
var story := Party.new()
var pier: Stage


func setup(world: Node3D, sound: Node) -> void:
	name = "ClosingParty"
	story.begin(Progress)
	pier = Stage.new()
	pier.prepare(story, world)
	mount(pier, sound)
	skip.tooltip_text = "略過這段對話 · X"
	_refresh()


func _refresh() -> void:
	pier.refresh()
	var tip := story.tip()
	if story.beat == Party.Beat.PRINT and not pier.actual_photo:
		tip = "故事插畫　·　" + tip
	var picking := story.beat in [Party.Beat.PRINT, Party.Beat.CAKE]
	var can_skip := story.beat in [Party.Beat.INVITE, Party.Beat.COUNT, Party.Beat.JOIN, Party.Beat.SIGNED]
	var words := story.line()
	if busy: words[2] = "沖印中…"
	if retrying: words[2] = "再試一次"
	say(words, tip, picking, can_skip)
	previous.tooltip_text = "上一張" if story.beat == Party.Beat.PRINT else "往左放"
	next.tooltip_text = "下一張" if story.beat == Party.Beat.PRINT else "往右放"


func move(direction: int, jump: bool) -> void:
	if busy or not previous.visible: return
	story.choose(direction, jump)
	audio.play_sfx("interact")
	_refresh()


func confirm() -> void:
	if busy: return
	if story.beat == Party.Beat.END:
		close()
		return
	if story.beat == Party.Beat.SHUTTER:
		busy = true
		retrying = false
		_refresh()
		shutter.emit()
		return
	if story.beat == Party.Beat.CALL:
		audio.play_note(79)
		audio.play_note(86)
	elif story.beat == Party.Beat.CAKE:
		audio.play_note(72)
	else:
		audio.play_sfx("interact")
	story.beat += 1
	_refresh()


func finish(saved: bool) -> void:
	busy = false
	retrying = not saved
	if saved:
		story.beat = Party.Beat.SIGNED
		audio.play_sfx("quest_complete")
	_refresh()


func skip_lines() -> void:
	if busy or not skip.visible: return
	story.skip_lines()
	_refresh()


func _gui_input(event: InputEvent) -> void:
	if busy or not event is InputEventMouseButton or not event.pressed: return
	if not stage.get_rect().has_point(event.position): return
	if story.beat == Party.Beat.PRINT:
		if event.button_index == MOUSE_BUTTON_LEFT:
			move(-1 if event.position.x < stage.get_rect().get_center().x else 1, false)
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			move(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1, true)
		else: return
	elif story.beat == Party.Beat.CAKE and event.button_index == MOUSE_BUTTON_LEFT:
		var u: float = (event.position.x - stage.position.x) / stage.size.x
		var seat := clampi(roundi(4.0 * u) - 1, 0, 2)
		move(seat - story.seat, false)
	else: return
	accept_event()
