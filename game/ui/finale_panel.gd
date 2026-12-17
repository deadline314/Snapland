extends "res://game/ui/ensemble_panel.gd"
const Finale = preload("res://game/story/theatre_finale.gd")
const Stage = preload("res://game/ui/finale_stage.gd")


func _init() -> void:
	name = "CurtainCall"
	story = Finale.new()


func make_stage() -> Control:
	return Stage.new()


func caption(words: Array, tip: String) -> void:
	var selecting: bool = story.beat == Finale.Beat.SCENERY
	var skippable: bool = story.beat in [Finale.Beat.INVITE, Finale.Beat.JOIN, Finale.Beat.SIGNED]
	say(words, tip, selecting, skippable)
	previous.tooltip_text = "上一區"
	next.tooltip_text = "下一區"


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
	if story.beat == Finale.Beat.SCENERY:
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
