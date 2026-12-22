extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/baton_band_view.gd")
const Pit = preload("res://game/audio/theatre_instruments.gd")
const PHRASES := [[0,4,7,9,7,4,2,4,5,9,12,9,7,4,2,0], [7,9,12,7,4,5,9,4,2,4,5,7,4,2,0,0]]
const SYNC := [1.0,0.5,0.5,1.0,1.5,0.5,0.5,0.5,1.5,1.0,0.5,1.0]
const MELODY := [Pit.BELL, Pit.REED, Pit.BRASS, Pit.BARS, Pit.FLUTE, Pit.HARP, Pit.GUITAR]
var notes: Array[Dictionary] = []
var streak := 0
var singer := 0
var _cursor := 0
var _pulse := 0.0


func _init() -> void:
	verb = "音符碰到金色圓圈，就敲一下"
	hint = [["空白鍵", "指揮"]]
	round_seconds = 37.0
	thresholds = [45, 141, 240]
	verdicts = [
		"頭髮豎起來了，樂譜沒有豎起來。",
		"開始有點像音樂了。",
		"切分拍都沒有漏掉。",
		"機器停下來，等你先敲。",
	]
	variants = [{"id":"pier", "label":"港灣的曲子", "piece":0}, {"id":"midnight", "label":"晚上的曲子", "piece":1}]
	view_script = View


func _start() -> void:
	_cursor = 0
	_resume_play()


func _resume_play() -> void:
	streak = 0
	singer = 0
	notes.clear()
	_pulse = 1.35
	_fill()


func members() -> int:
	return mini(10, 1 + int(streak / 2.0))


func tolerance() -> float:
	return window(0.142)


func _fill() -> void:
	while _pulse < 3.25:
		var pitch: int = PHRASES[variant.piece][_cursor % 16]
		notes.append({"wait":_pulse, "pitch":pitch, "index":_cursor})
		var rapid := (play_time + _pulse) / round_seconds >= 0.46
		var beat := 0.64 if heat() < 0.3 else 0.54
		_pulse += beat * (float(SYNC[_cursor % SYNC.size()]) if rapid else 1.0)
		_cursor += 1


func _move(delta: float) -> void:
	for beat: Dictionary in notes:
		beat.wait -= delta
	_pulse -= delta
	_fill()


func _warm_up(delta: float) -> void:
	_move(delta)
	if notes[0].wait <= 0:
		var demo: Dictionary = notes.pop_front()
		sound(Pit.cue(Pit.BELL, demo.pitch))
		streak += 1


func _advance(delta: float) -> void:
	_move(pace(delta))
	if notes[0].wait < -tolerance():
		_clash()


func _clash() -> void:
	stumble("走音了！", 1.43)
	sound(Pit.cue(Pit.CYMBAL))
	sound(Pit.cue(Pit.REED, 1))
	sound(Pit.cue(Pit.BRASS, 6))


func _push(button: StringName) -> void:
	if button != &"action":
		return
	var beat: Dictionary = notes[0]
	var offset := absf(beat.wait)
	if offset > tolerance():
		_clash()
		return
	streak += 1
	notes.pop_front()
	var ensemble := members()
	var total := 0
	for instrument: int in MELODY:
		if instrument < ensemble:
			total += 1
	singer = MELODY[beat.index % total]
	reward(5 if offset <= window(0.08) else 4, "", Pit.cue(singer, beat.pitch))
	if ensemble >= 3:
		sound(Pit.cue(Pit.SNARE if ensemble < 4 or beat.index % 4 != 0 else Pit.CYMBAL))
	if ensemble >= 5:
		var root := 0 if beat.pitch in [0,4,7,12] else 5
		sound(Pit.cue(Pit.CELLO if ensemble >= 8 else Pit.REED, root))
	if ensemble >= 7:
		sound(Pit.cue(Pit.FLUTE if singer != Pit.FLUTE else Pit.BARS, (beat.pitch + 7) % 12))


func _picture(into: Dictionary) -> void:
	into.notes = notes
	into.members = members()
	into.singer = singer
	into.span = tolerance()
