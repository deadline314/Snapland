extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/cast_photo_view.gd")
const Mood = View.Mood
var cast: Array[int] = []
var moods: Array[int] = []
var shot := 0
var elapsed := 0.0
var posing := 0.0
var time_limit := 0.0
var freeze := 0.0
var _slow := 0
var _face := 1


func _init() -> void:
	verb = "等大家都睜眼看鏡頭，就拍下去"
	hint = [["空白鍵", "拍一張"]]
	round_seconds = 38.0
	thresholds = [36, 94, 148]
	verdicts = [
		"只有你一個人有睜眼。",
		"這張可以交差了。",
		"沒有一個人躲過鏡頭。",
		"全部都有睜眼，公司沒有想到。",
	]
	variants = [{"id":"stage", "label":"從前排開始站", "first":0,"step":1}, {"id":"wings", "label":"有人從後台溜進來", "first":9,"step":-1}]
	view_script = View


func _start() -> void:
	cast.clear()
	shot = 0
	_add_member()
	_add_member()
	_resume_play()


func _add_member() -> void:
	if cast.size() < 10:
		cast.append(posmod(int(variant.first) + int(variant.step) * cast.size(), 10))


func _resume_play() -> void:
	elapsed = 0
	freeze = 0
	posing = rng.randf_range(1.0, 1.48) - 0.23 * heat()
	time_limit = posing + window(0.81 - 0.41 * heat())
	_slow = rng.randi_range(0, cast.size() - 1)
	_face = Mood.BLINK if cast.size() <= 4 else 1 + shot % 4
	moods.resize(cast.size())
	_expressions()


func _expressions() -> void:
	moods.fill(Mood.READY)
	if elapsed >= posing:
		return
	var remaining := (posing - elapsed) / posing
	moods[_slow] = _face
	if remaining > 0.47:
		moods[(_slow + 1) % cast.size()] = Mood.TURN if cast.size() > 3 else Mood.BLINK
	if remaining < 0.81 and remaining > 0.20 and cast.size() >= 6:
		moods[(_slow + 3) % cast.size()] = Mood.BLINK


func ready_count() -> int:
	return moods.count(Mood.READY)


func _warm_up(delta: float) -> void:
	elapsed += delta
	_expressions()
	if elapsed >= posing + 0.39:
		freeze = 0.4


func _advance(delta: float) -> void:
	if freeze > 0:
		freeze -= delta
		if freeze <= 0:
			_add_member()
			_resume_play()
		return
	elapsed += pace(delta)
	_expressions()
	if elapsed >= time_limit:
		stumble("有人眨眼了！", 1.72)


func _push(button: StringName) -> void:
	if button != &"action" or freeze > 0:
		return
	if ready_count() != cast.size():
		stumble("拍到了，再一張！", 1.72)
		return
	shot += 1
	freeze = 0.52
	reward(9 + int(cast.size() / 4.0), "", 84)
	sound(67)


func _picture(into: Dictionary) -> void:
	into.cast = cast
	into.moods = moods
	into.ready_total = ready_count()
	into.time = elapsed
	into.snap = freeze
