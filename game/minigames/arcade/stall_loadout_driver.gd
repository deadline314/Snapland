extends "res://game/minigames/nightmarket/market_driver.gd"
## 七分鐘收攤: cram the stall into the truck before the inspector gets here.
## A fuller truck pays much more; one thing over the rail and it all tips out.
## Drive off whenever you dare.

const WIDE := 7
const TALL := 6
const ROOM := 9
const CAT := 8
const HOLD := [3.4, 1.7]
const REPEAT := 0.15
const WAVE := [16.0, 11.5]
const LEAVE := 0.95
## Pay for a truck by full rows, plus a little for every filled cell.
const ROWS: Array[int] = [0, 40, 100, 190, 310, 460, 640]
const CELL := 3
## Cells of each thing, unturned: column, row upward.
const SHAPES: Array[Array] = [
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(1, 0)],
	[Vector2i(0, 0)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)],
	[Vector2i(0, 0)],
]

## Things on the truck: {"shape", "cells", "at", "turn", "drop"}.
var cargo: Array[Dictionary] = []
var shape := 0
var coming := 0
var turn := 0
var column := 3
var held_since := 0.0
var trucks := 0
var truck_at := -99.0
var truck_full := 0
var truck_load: Array[Dictionary] = []
var away := false
var wave_at := 0.0
var wave := 14.0
var tip_at := -99.0
var tipped: Array[Dictionary] = []
var raid_at := -99.0
var paid := 0
var land_at := -99.0
var _bag: Array[int] = []
var _repeat := 0.0
var _cat_next := 0.0


func _init() -> void:
	verb = "塞滿就開走，不要被稽查抓到"
	hint = [["← →", "挪"], ["↑", "轉"], ["↓", "放"], ["空白鍵", "開車"]]
	round_seconds = 58.0
	thresholds = [300, 800, 1400]
	verdicts = ["鍋子掉在路上，稽查也還在路上。", "有收完，只是繩子綁得很醜。", "稽查到的時候，地上只剩一灘水。", "稽查問你們有沒有在幫人搬家。"]
	variants = [
		{"id": "long", "label": "長長的東西很多", "bag": [0, 0, 1, 2, 3, 4, 5, 6, 7]},
		{"id": "odd", "label": "每個形狀都很怪", "bag": [0, 1, 2, 3, 4, 5, 5, 6, 6]},
	]
	participation_buttons = [&"left", &"right", &"up", &"down", &"action", &"second"]
	score_label = "搬運費"
	view_script = load("res://game/minigames/arcade/stall_loadout_view.gd")


func _open() -> void:
	cargo.clear()
	_bag.clear()
	trucks = 0
	truck_at = -99.0
	tip_at = -99.0
	raid_at = -99.0
	land_at = -99.0
	away = false
	wave_at = clock
	wave = float(WAVE[0])
	_cat_next = 16.0
	coming = _draw()
	_take()


func _draw() -> int:
	if stage == "play" and play_time > _cat_next:
		_cat_next += 17.0
		return CAT
	if _bag.is_empty():
		for index: int in variant.bag: _bag.append(index)
		for index in range(_bag.size() - 1, 0, -1):
			var other := rng.randi_range(0, index)
			var hold := _bag[index]
			_bag[index] = _bag[other]
			_bag[other] = hold
	return _bag.pop_back()


func _take() -> void:
	shape = coming
	coming = _draw()
	turn = 0
	column = clampi(3 - int(width(shape, 0) > 2), 0, WIDE - width(shape, 0))
	held_since = clock
	_repeat = 0.0


## The cells of a thing after `turns` quarter turns, pushed back to column 0, row 0.
static func cells(which: int, turns: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var low := Vector2i(99, 99)
	for cell: Vector2i in SHAPES[which]:
		var spun := cell
		for index in turns % 4: spun = Vector2i(spun.y, -spun.x)
		out.append(spun)
		low = Vector2i(mini(low.x, spun.x), mini(low.y, spun.y))
	for index in out.size(): out[index] -= low
	return out


static func width(which: int, turns: int) -> int:
	var wide := 0
	for cell in cells(which, turns): wide = maxi(wide, cell.x + 1)
	return wide


func taken(cell: Vector2i) -> bool:
	return cargo.any(func(thing: Dictionary) -> bool: return (thing.cells as Array).has(cell))


## The row a thing comes to rest on when let go over `over`.
func rest_row(which: int, turns: int, over: int) -> int:
	var row := ROOM
	while row > 0:
		var free := true
		for cell in cells(which, turns):
			if taken(cell + Vector2i(over, row - 1)): free = false
		if not free: break
		row -= 1
	return row


func full_rows() -> int:
	var count := 0
	for row in TALL:
		var filled := 0
		for x in WIDE: filled += int(taken(Vector2i(x, row)))
		count += int(filled == WIDE)
	return count


func filled_cells() -> int:
	var count := 0
	for thing in cargo: count += (thing.cells as Array).size()
	return count


func worth() -> int:
	return ROWS[full_rows()] + filled_cells() * CELL


## Seconds until the inspector reaches the truck.
func wave_left() -> float:
	return window(wave) - (clock - wave_at)


func hold_limit() -> float:
	return window(lerpf(HOLD[0], HOLD[1], heat()))


func _play(delta: float) -> void:
	if away:
		if clock - truck_at > LEAVE:
			away = false
			held_since = clock
			wave_at = clock
			wave = lerpf(WAVE[0], WAVE[1], heat())
		return
	var push := int(holding(&"right")) - int(holding(&"left"))
	if push != 0:
		_repeat += delta
		if _repeat > REPEAT * 1.6:
			_repeat -= REPEAT * 0.6
			_shift(push)
	if clock - held_since > hold_limit(): _let_go()
	if stage == "play" and wave_left() < 0.0: _raid()


func _shift(push: int) -> void:
	var next := clampi(column + push, 0, WIDE - width(shape, turn))
	if next != column: sound(60)
	column = next


func _push(button: StringName) -> void:
	if away: return
	match button:
		&"left", &"right":
			_repeat = 0.0
			_shift(1 if button == &"right" else -1)
		&"up":
			turn = (turn + 1) % 4
			column = clampi(column, 0, WIDE - width(shape, turn))
			sound(64)
		&"down": _let_go()
		_: _drive()


func _let_go() -> void:
	var row := rest_row(shape, turn, column)
	var placed: Array[Vector2i] = []
	var top := 0
	for cell in cells(shape, turn):
		placed.append(cell + Vector2i(column, row))
		top = maxi(top, cell.y + row)
	cargo.append({"shape": shape, "cells": placed, "at": clock, "turn": turn, "from": ROOM - row})
	land_at = clock
	sound(54)
	if top >= TALL:
		if stage == "play" and touched: _tip()
		else: cargo.clear()
	_take()


func _tip() -> void:
	tipped = cargo.duplicate(true)
	tip_at = clock
	cargo.clear()
	blunder("整車翻掉了", 1.7)


func _drive() -> void:
	if cargo.is_empty(): return
	paid = worth()
	truck_full = full_rows()
	truck_load = cargo.duplicate()
	cargo.clear()
	trucks += 1
	truck_at = clock
	away = true
	if truck_full >= 3: feel(&"big")
	if wave_left() < 1.6: feel(&"near", 1.0, Vector2(980, 480))
	pay(paid, "滿了 %d 排" % truck_full if truck_full > 0 else "就先這樣吧", 70 + truck_full * 4)


func _raid() -> void:
	raid_at = clock
	tipped = cargo.duplicate(true)
	cargo.clear()
	if touched: blunder("全部被沒收", 1.7)
	else:
		wave_at = clock
	held_since = clock


func _recover() -> void:
	wave_at = clock
	wave = lerpf(WAVE[0], WAVE[1], heat())
	held_since = clock


func _demo(_delta: float) -> void:
	var beat := clock - held_since
	act(&"right", beat > 0.2 and beat < 0.3 and cargo.size() == 0)
	act(&"left", beat > 0.2 and beat < 0.3 and cargo.size() == 1)
	act(&"down", beat > 0.55)


func _show(into: Dictionary) -> void:
	into.cargo = cargo
	into.shape = shape
	into.coming = coming
	into.turn = turn
	into.column = column
	into.rest = rest_row(shape, turn, column)
	into.held = clampf((clock - held_since) / hold_limit(), 0.0, 1.0)
	into.full = full_rows()
	into.worth = worth()
	into.trucks = trucks
	into.truck_at = truck_at
	into.truck_load = truck_load
	into.away = away
	into.wave = clampf((clock - wave_at) / window(wave), 0.0, 1.0)
	into.tip_at = tip_at
	into.tipped = tipped
	into.raid_at = raid_at
	into.land_at = land_at
	into.paid = paid
