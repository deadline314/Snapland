@abstract
extends "res://game/ui/keepsake_panel.gd"
## Both authored finales wait for a real exposure, lock input while
## reading the frame and return to the same shutter on a failed write.
## The last word has been said and the player goes on. Without a listener the page closes.
signal ended
var story: RefCounted
var _voiced_beat := -1


func setup(world: Node3D, sound: Node) -> void:
	story.begin(Progress)
	var portrait := make_stage()
	portrait.prepare(story, world)
	mount(portrait, sound)
	skip.tooltip_text = "跳過對話 · X"
	_refresh()


@abstract func make_stage() -> Control


func _refresh() -> void:
	stage.refresh()
	var words: Array = story.line()
	if busy:
		audio.stop_dialogue_phrase()
	elif _voiced_beat != story.beat:
		_voiced_beat = story.beat
		audio.play_dialogue_phrase(words[0], words[1])
	if busy: words[2] = "沖印中…"
	if retrying: words[2] = "再試一次"
	caption(words,story.tip())


@abstract func caption(words: Array, tip: String) -> void


func move(direction: int, jump: bool) -> void:
	if busy or not previous.visible: return
	story.choose(direction, jump)
	audio.play_sfx("interact")
	_refresh()


func confirm() -> void:
	if busy: return
	if story.beat == story.Beat.END:
		if ended.get_connections().is_empty(): close()
		else: ended.emit()
		return
	if story.beat == story.Beat.SHUTTER:
		busy = true
		retrying = false
		_refresh()
		shutter.emit()
		return
	cue()
	story.beat += 1
	_refresh()


func cue() -> void:
	audio.play_sfx("interact")


func finish(saved: bool) -> void:
	busy = false
	retrying = not saved
	if saved:
		story.beat = story.Beat.SIGNED
		audio.play_sfx("quest_complete")
	_refresh()


func skip_lines() -> void:
	if busy or not skip.visible: return
	story.skip_lines()
	_refresh()
