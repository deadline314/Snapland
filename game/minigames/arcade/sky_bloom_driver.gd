extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/sky_bloom_view.gd")
## What a wrong press costs, so pressing at random never pays. The first one in a round is free.
const MISS_COST := 4
var _slips := 0
var stars: Array[Dictionary] = []
var blooms: Array[Dictionary] = []
var wave := 0
var _lag := 0.0
var _left := false


func _init() -> void:
	verb = "煙火升到最高，就按一下讓它開花"
	hint = [["空白鍵", "開花"]]
	round_seconds = 36.0
	thresholds = [42, 124, 218]
	verdicts = [
		"都往下掉了，你頭上在冒煙。",
		"有亮，聲音有點啞。",
		"兩顆接著開花。",
		"對岸打電話來問那是什麼。",
	]
	variants = [{"id":"spiral", "label":"煙火會晃", "curl":2}, {"id":"twins", "label":"一次兩顆", "curl":3}]
	view_script = View


func _start() -> void:
	_slips = 0
	wave = 0
	_left = rng.randi_range(0, 1) == 0
	_resume_play()


func _resume_play() -> void:
	stars.clear()
	blooms.clear()
	_launch()


func _launch() -> void:
	wave += 1
	_lag = 0.0
	_left = not _left
	var pair: bool = heat() >= 0.42 and (wave % 2 == 1 or variant.id == "twins")
	var duration := 1.49 - heat() * 0.66
	for i in (2 if pair else 1):
		var diff := (-1 if _left else 1) * (1 if i == 0 else -1)
		stars.append({"x":640 + diff * rng.randf_range(172, 343), "y":rng.randf_range(230, 311),
			"wait":duration + i * 0.48, "duration":duration, "index":(wave + i) % 5,
			"sway":wave % variant.curl == 0 or i == 1})


func opening() -> float:
	return window(0.205)


func _move(delta: float) -> void:
	for star in stars:
		star.wait -= delta
	for bloom in blooms:
		bloom.age += delta
	while not blooms.is_empty() and blooms[0].age > 1.39:
		blooms.pop_front()


func _warm_up(delta: float) -> void:
	_move(delta)
	if not stars.is_empty() and stars[0].wait <= 0:
		_flower(1.0)


func _advance(delta: float) -> void:
	_move(pace(delta))
	if stars.is_empty():
		_lag += delta
		if _lag >= 0.26:
			_launch()
	elif stars[0].wait < -opening():
		stumble("開錯地方了！", 1.87)


func _push(button: StringName) -> void:
	if button != &"action" or stars.is_empty():
		return
	var error := absf(stars[0].wait)
	if error > opening():
		# An early tap makes a tiny spark, without a head impact.
		_flower(0)
		say(_fine("還太早！"), false)
		sound(52)
		return
	var quality := 1.0 - error / opening()
	_flower(quality)
	reward(5 + roundi(8 * quality), "", 74 + roundi(9 * quality))
	if quality >= 0.72:
		sound(88)


func _flower(quality: float) -> void:
	var bloom: Dictionary = stars.pop_front()
	bloom.age = 0.0
	bloom.quality = quality
	if blooms.size() >= 4:
		blooms.pop_front()
	blooms.append(bloom)


func _picture(into: Dictionary) -> void:
	into.stars = stars
	into.blooms = blooms
	into.opening = opening()


func _fine(word: String) -> String:
	_slips += 1
	if _slips == 1:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
