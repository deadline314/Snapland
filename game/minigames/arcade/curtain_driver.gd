extends "res://game/minigames/arcade/arcade_driver.gd"
## Shared by the later district finales. The last beat belongs to the photograph,
## including on a timeout. A high partial score can never award a backstage win.
const PHOTO_AT := 1.12
const HOLD_PHOTO := 1.26
const CURTAIN := PHOTO_AT + HOLD_PHOTO
var ending := ""
var ending_at := -99.0
var show_seconds := 120.0


func reset(assisted_mode: bool, clock_text: String) -> void:
	ending = ""
	ending_at = -99.0
	super.reset(assisted_mode, clock_text)
	round_seconds = show_seconds * clampf(round_scale, 0.1, 1.0)
	_refresh()


func score_summary(practice: bool) -> Dictionary:
	var summary := super.score_summary(practice)
	summary.rule = "謝完幕才會有獎牌。銅 %d、銀 %d、金 %d 分。劇照會另外存起來。" % thresholds
	summary.qualification_text = "練習的時候不會存劇照。" if practice else ""
	return summary


func medal() -> int:
	return super.medal() if ending == "bow" else 0


func finish_show(won: bool) -> void:
	if not ending.is_empty(): return
	ending = "bow" if won else "gag"
	ending_at = clock
	_word = ""
	sound(84 if won else 43)
	if not won: funny_fail("", false)


func _tick(delta: float) -> void:
	if ending.is_empty():
		var available := round_seconds - CURTAIN - (play_time - delta)
		if available > 0.0: _perform(minf(available, delta))
		if ending.is_empty() and available <= delta: finish_show(false)
	elif clock - ending_at >= CURTAIN:
		play_time = round_seconds


func _press(button: StringName) -> void:
	if ending.is_empty(): _play(button)


func _snapshot(into: Dictionary) -> void:
	into.ending = ending
	into.ending_at = ending_at
	into.photo_ready = not ending.is_empty() and clock - ending_at >= PHOTO_AT and stage == "play"
	into.ordinary_eligible = false
	into.devil = false
	_pose(into)


func _perform(_delta: float) -> void:
	pass


func _play(_button: StringName) -> void:
	pass


func _pose(_into: Dictionary) -> void:
	pass
