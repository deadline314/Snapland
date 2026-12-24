extends "res://game/minigames/candy/plant_driver.gd"
## 兩秤同落: two chutes, two pans, two thumbs. The left key throws the left pan
## to its other lane, the right key the right one. Sugar beans go in the pans,
## iron weights do not. Beans that land on both sides at once pay triple.

const View = preload("res://game/minigames/arcade/bean_seesaw_view.gd")
const TOP := 200.0
const PAN_Y := 566.0
const LANES: Array[Array] = [[250.0, 430.0], [850.0, 1030.0]]
const BEAN_PAY := 10
const PAIR_PAY := 40
const GOLD_PAY := 60
const SLAM := 1.55
const IRON_FINE := 60
const SHIFT := 0.09

## Which lane each pan is in: 0 outer or left, 1 inner or right.
var pans: Array[int] = [0, 1]
var moved_at: Array[float] = [-99.0, -99.0]
## Each drop: {"side", "lane", "kind" ("bean", "gold", "iron"), "y", "beat", "gone"}.
var drops: Array[Dictionary] = []
var next_beat := 0.0
var beat := 0
var caught_at: Array[float] = [-99.0, -99.0]
var pair_at := -99.0
var pair_beat := -1
var pair_side := -1
var slam_side := 0
var last_lane: Array[int] = [0, 1]
var fast_said := false


func _init() -> void:
	verb = "兩隻手各管一邊"
	hint = [["←", "左盤換邊"], ["→", "右盤換邊"]]
	round_seconds = 45.0
	thresholds = [850, 1250, 1700]
	verdicts = ["左手不知道右手在做什麼。", "兩隻手，有一隻可以用。", "左手右手都沒有閒著。", "你可以同時上兩個班了。"]
	variants = [
		{"id": "pairs", "label": "兩邊同時掉", "offset": 0.0},
		{"id": "stagger", "label": "左右輪流掉", "offset": 0.5},
	]
	participation_buttons = HORIZONTAL_INPUT
	score_label = "過秤"
	view_script = View


func _set_up(_choice: Dictionary) -> void:
	pans = [0, 1]
	drops.clear()
	next_beat = 0.0
	beat = 0
	pair_beat = -1
	last_lane = [0, 1]
	fast_said = false


func fall() -> float:
	return pace(lerpf(265.0, 520.0, heat()))


func gap() -> float:
	return window(lerpf(1.0, 0.56, heat()))


func _warm_up(_delta: float) -> void:
	pass


func _push(button: StringName) -> void:
	var side := 0 if button == &"left" else 1
	pans[side] = 1 - pans[side]
	moved_at[side] = clock
	sound(1)


func _play(delta: float) -> void:
	if heat() >= 0.5 and not fast_said:
		fast_said = true
		say("秤砣有包糖果紙", false)
		sound(0)
	next_beat -= delta
	if next_beat <= 0.0:
		next_beat += gap()
		_spawn()
	for index in range(drops.size() - 1, -1, -1):
		var drop := drops[index]
		drop.y += fall() * delta
		if not drop.gone and drop.y >= PAN_Y:
			drop.gone = true
			_arrive(drop)
			if cut(): return
		if drop.y > 800.0: drops.remove_at(index)


## Every pattern leaves one safe lane on each side, and never asks a thumb to
## switch on two beats running at the start.
func _spawn() -> void:
	beat += 1
	for side in 2:
		var roll := rng.randf()
		var lane := rng.randi() % 2
		if rng.randf() > 0.35 + 0.45 * heat(): lane = last_lane[side]
		var y := TOP - 40.0 - (float(variant.offset) * fall() * gap() if side == 1 else 0.0)
		if roll < 0.42:
			_let_go(side, lane, "bean", y)
			last_lane[side] = lane
		elif roll < 0.42 + 0.34:
			_let_go(side, lane, "bean" if rng.randf() > 0.16 else "gold", y)
			_let_go(side, 1 - lane, "iron", y)
			last_lane[side] = lane
		elif roll < 0.9:
			_let_go(side, 1 - lane, "iron", y)
			last_lane[side] = lane


func _let_go(side: int, lane: int, kind: String, y: float) -> void:
	drops.append({"side": side, "lane": lane, "kind": kind, "y": y, "beat": beat, "gone": false, "disguised": kind == "iron" and heat() > 0.5 and rng.randf() < 0.4})


func _arrive(drop: Dictionary) -> void:
	var side: int = drop.side
	if pans[side] != int(drop.lane):
		if drop.kind == "iron" and clock - moved_at[side] < 0.16: feel(&"near", 0.9, Vector2(LANES[side][drop.lane], PAN_Y))
		return
	if not touched: return
	if drop.kind == "iron":
		slam_side = side
		drops.clear()
		next_beat = 0.5
		fine(IRON_FINE)
		blunder("接到秤砣了，扣 %d 分" % IRON_FINE, SLAM, Vector2(LANES[side][drop.lane], PAN_Y))
		return
	caught_at[side] = clock
	drop.y = 900.0
	add_score(GOLD_PAY if drop.kind == "gold" else BEAN_PAY, "金豆" if drop.kind == "gold" else "")
	sound(2)
	if pair_beat == int(drop.beat) and pair_side != side:
		pair_at = clock
		add_score(PAIR_PAY, "同時接到")
		feel(&"big", 0.7)
		sound(3)
		pair_beat = -1
	else:
		pair_beat = drop.beat
		pair_side = side


func _picture(into: Dictionary) -> void:
	into.pans = pans
	into.moved_at = moved_at
	into.drops = drops
	into.caught_at = caught_at
	into.pair_at = pair_at
	into.slam_side = slam_side
	into.shift = SHIFT
