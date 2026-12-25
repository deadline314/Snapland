extends "res://game/ui/ensemble_panel.gd"
## Somebody wants to see what is outside. Whoever listens shows it and takes this
## page away, or calls stay().
signal outside
const Party := preload("res://game/story/closing_party.gd")
const Stage := preload("res://game/ui/closing_stage.gd")


func _init() -> void:
	name = "ClosingParty"
	story = Party.new()


func make_stage() -> Control:
	return Stage.new()


func setup(world: Node3D, sound: Node) -> void:
	super(world, sound)
	stage.live.posted.connect(func() -> void: audio.play_sfx("ui_move"))


func confirm() -> void:
	if busy or story.beat != Party.Beat.SIGNED or outside.get_connections().is_empty():
		super()
		return
	cue()
	outside.emit()


## Nothing to see out there: the same words are said here.
func stay() -> void:
	story.beat = Party.Beat.END
	_refresh()


func caption(words: Array, tip: String) -> void:
	if story.beat == Party.Beat.PRINT and not stage.actual_photo:
		tip = "插畫　·　" + tip
	var picking: bool = story.beat in [Party.Beat.PRINT, Party.Beat.CAKE]
	var can_skip: bool = story.beat in [Party.Beat.INVITE, Party.Beat.COUNT, Party.Beat.JOIN, Party.Beat.SIGNED]
	say(words, tip, picking, can_skip)
	previous.tooltip_text = "上一張" if story.beat == Party.Beat.PRINT else "往左放"
	next.tooltip_text = "下一張" if story.beat == Party.Beat.PRINT else "往右放"


func cue() -> void:
	if story.beat == Party.Beat.CALL:
		audio.play_note(79)
		audio.play_note(86)
	elif story.beat == Party.Beat.CAKE:
		audio.play_note(72)
	else:
		audio.play_sfx("interact")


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
