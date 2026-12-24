extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/film_splice_view.gd")
const HEAD := 640.0
## What a wrong press costs, so pressing at random never pays. The first one in a round is free.
const MISS_COST := 8
var _slips := 0
var splices: Array[Dictionary] = []
var footage := 0.0
var damage := 0
var _index := 0
var _cool := 0.0


func _init() -> void:
	verb = "紅色斷口進到框裡，就按下去接好"
	hint = [["空白鍵", "接膠捲"]]
	round_seconds = 39.0
	thresholds = [40, 115, 200]
	verdicts = [
		"主角現在倒著走回家。",
		"有播完，中間會跳一下。",
		"完全看不出來哪裡有接過。",
		"剪掉的三格接回來，臉也接回來了。",
	]
	variants = [{"id":"rush", "label":"斷口會連著來", "period":3}, {"id":"dust", "label":"舊片子有刮痕", "period":4}]
	view_script = View


func _start() -> void:
	_slips = 0
	footage = 0.0
	_index = 0
	_resume_play()


func _resume_play() -> void:
	damage = 0
	_cool = 0
	splices = [{"x":1010.0, "kind":"tear"}]
	_feed()


func _feed() -> void:
	while float(splices.back().x) < 1410:
		_index += 1
		var pair := heat() > 0.35 and _index % int(variant.period) == 0
		var scratch := heat() > 0.25 and not pair and _index % (3 if variant.id == "dust" else 6) == 1
		var gap := rng.randf_range(205.0, 244.0) if pair else rng.randf_range(338.0, 497.0)
		splices.append({"x":float(splices.back().x) + gap, "kind":"scratch" if scratch else "tear"})


func _warm_up(_delta: float) -> void:
	footage = clock * 264
	splices[0].x = 1010 - footage
	splices[0].kind = "taped" if splices[0].x <= HEAD else "tear"


func tolerance() -> float:
	return window(77.0 - heat() * 19.0)


func _advance(delta: float) -> void:
	_cool = maxf(0, _cool - delta)
	var dx := delta * pace(304.0 + 166.0 * heat())
	footage += dx
	for cut in splices:
		cut.x -= dx
		if cut.kind == "tear" and cut.x < HEAD - tolerance():
			cut.kind = "miss"
			_skip("少了一格！")
			if recovering > 0:
				return
	_feed()
	while splices.size() > 1 and splices.front().x < -60:
		splices.pop_front()


func _skip(line: String) -> void:
	damage += 1
	if damage >= 2:
		stumble("倒帶！", 1.76)
	else:
		say(line, false)
		sound(51)


func _push(button: StringName) -> void:
	if button != &"action" or _cool > 0:
		return
	_cool = 0.16
	for cut in splices:
		if absf(cut.x - HEAD) > tolerance():
			continue
		if cut.kind == "tear":
			cut.kind = "taped"
			reward(10, "接好了！", 78)
		elif cut.kind == "scratch":
			cut.kind = "miss"
			_skip(_fine("那只是刮痕！"))
		return
	_skip(_fine("慢了一拍！"))


func _picture(into: Dictionary) -> void:
	into.splices = splices
	into.footage = footage
	into.damage = damage
	into.margin = tolerance()
	into.press = _cool > 0


func _fine(word: String) -> String:
	_slips += 1
	if _slips == 1:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
