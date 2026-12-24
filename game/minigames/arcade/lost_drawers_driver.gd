extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/lost_drawers_view.gd")
const REVEAL := 1.5
## What a wrong pair costs, so opening drawers at random never pays. The first one in a round is free.
const MISS_COST := 8
var _slips := 0
var cards: Array[int] = []
var cursor := 0
var first := -1
var second := -1
var show_for := 0.0
var swapped := Vector2i(-1, -1)
var shuffle_at := -99.0
var columns := 2
var _next_swap := 0.0
var _wrong := 0
var _new_rack := 0.0


func _init() -> void:
	verb = "找出兩件一樣的失物"
	hint = [["方向鍵", "選抽屜"], ["空白鍵", "打開"]]
	round_seconds = 45.0
	thresholds = [30, 80, 130]
	verdicts = [
		"抽屜把你登記成失物了。",
		"有領走幾件，沒有人來認。",
		"你找得比抽屜換位置還快。",
		"整櫃都清空，那隻左腳也有人領。",
	]
	variants = [{"id":"creak", "label":"很舊的櫃子", "interval":7.0},
		{"id":"haunted", "label":"抽屜會鬧鬼", "interval":4.0}]
	view_script = View


func _start() -> void:
	_slips = 0
	_wrong = 0
	_fill()


func _fill() -> void:
	columns = 2 + int(heat() > 0.23) + int(heat() > 0.59)
	cards.clear()
	var offset := rng.randi_range(0, 3)
	for i in columns:
		cards.append((i + offset) % 4)
		cards.append((i + offset) % 4)
	for i in range(cards.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var old := cards[i]
		cards[i] = cards[j]
		cards[j] = old
	cursor = 0
	first = -1
	second = -1
	show_for = 0.0
	shuffle_at = -99.0
	swapped = Vector2i(-1, -1)
	_next_swap = float(variant.interval)
	_new_rack = window(REVEAL)


func _warm_up(_delta: float) -> void:
	_new_rack = maxf(0.0, REVEAL - clock)
	cursor = mini(cards.size() - 1, int(clock * 2))
	if clock > REVEAL:
		first = cursor


func _advance(delta: float) -> void:
	if _new_rack > 0.0:
		_new_rack = maxf(0.0, _new_rack - delta)
		return
	if show_for > 0:
		show_for -= delta
		if show_for <= 0:
			_close()
		return
	_next_swap -= delta
	if _next_swap <= 0 and heat() >= 0.18:
		_next_swap = window(float(variant.interval))
		_trade()


func _trade() -> void:
	var available: Array[int] = []
	for i in cards.size():
		if cards[i] >= 0 and i != first:
			available.append(i)
	if available.size() < 2:
		return
	var a := available[rng.randi() % available.size()]
	for b in available:
		if cards[a] == cards[b]:
			continue
		var item := cards[a]
		cards[a] = cards[b]
		cards[b] = item
		swapped = Vector2i(a, b)
		shuffle_at = clock
		sound(62)
		return


func _push(button: StringName) -> void:
	if show_for > 0.0:
		return
	match button:
		&"left", &"right":
			cursor += 1 if button == &"right" else -1
			cursor = posmod(cursor, cards.size())
			sound(55)
		&"up", &"down":
			cursor = (cursor + columns) % cards.size()
			sound(57)
		&"action":
			if cards[cursor] < 0 or cursor == first:
				return
			_new_rack = 0.0
			if first < 0:
				first = cursor
				sound(68)
			else:
				second = cursor
				show_for = 0.56
				if cards[first] == cards[second]:
					reward(10, "湊成一對！", 81)
					_wrong = 0
				else:
					sound(48)
					_wrong += 1
					say(_fine("再看看"), false)


func _close() -> void:
	if cards[first] == cards[second]:
		cards[first] = -1
		cards[second] = -1
	elif _wrong >= 2:
		_wrong = 0
		stumble("失物：一捲旅客！", 1.62)
	first = -1
	second = -1
	if cards.max() < 0:
		_fill()


func _picture(into: Dictionary) -> void:
	into.cards = cards
	into.cursor = cursor
	into.columns = columns
	into.first = first
	into.second = second
	into.swapped = swapped
	into.shuffle_at = shuffle_at
	into.preview = _new_rack / window(REVEAL)


func _fine(word: String) -> String:
	_slips += 1
	if _slips == 1:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
