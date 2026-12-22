extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/rotating_sets_view.gd")
var wheel := 0.0
var direction := 1
var target := 0
var duo := false
var frozen := 0.0
var turns := 0
var travel := 0.0


func _init() -> void:
	verb = "他的家鄉轉進金框，就按下去停住"
	hint = [["空白鍵", "停住"]]
	round_seconds = 39.0
	thresholds = [32, 90, 158]
	verdicts = [
		"他站在鬼屋前面說，不是這裡。",
		"第一個有回到對的地方。",
		"換景中間都沒有空檔。",
		"十區都有停對，沒有人站錯門。",
	]
	variants = [{"id":"dawn", "label":"一開始往前轉", "direction":1}, {"id":"dusk", "label":"一開始往回轉", "direction":-1}]
	view_script = View


func _start() -> void:
	wheel = rng.randi_range(0, 9)
	direction = variant.direction
	turns = 0
	_resume_play()


func _resume_play() -> void:
	frozen = 0
	travel = 0
	turns += 1
	if heat() > 0.36 and turns % 3 == 0:
		direction *= -1
	duo = heat() > 0.51 and turns % 2 == 0
	target = posmod(roundi(wheel) + direction * rng.randi_range(2, 4), 10)
	sound(69 if direction < 0 else 65)


func aligned() -> bool:
	var gap := wrapf(wheel - target, -5, 5)
	return absf(gap) <= window(0.37)


func _warm_up(delta: float) -> void:
	if frozen > 0:
		return
	wheel = fposmod(wheel + direction * delta * 2.2, 10)
	if aligned():
		frozen = 0.5


func _advance(delta: float) -> void:
	if frozen > 0:
		frozen -= delta
		if frozen <= 0:
			_resume_play()
		return
	var advance := delta * pace(1.4 + heat() * 1.36)
	wheel = fposmod(wheel + direction * advance, 10)
	travel += advance
	if travel > 7.6:
		stumble("轉過頭了！", 1.73)


func _push(button: StringName) -> void:
	if button != &"action" or frozen > 0:
		return
	if not aligned():
		stumble("怎麼會是鬼屋！", 1.73)
		return
	wheel = target
	frozen = 0.46
	reward(17 if duo else 12, "", 82 if duo else 76)


func _picture(into: Dictionary) -> void:
	into.wheel = wheel
	into.direction = direction
	into.target = target
	into.duo = duo
	into.frozen = frozen > 0
	into.aligned = aligned()
