extends "res://game/minigames/nightmarket/market_driver.gd"
## 雨夜外送: run a paper box of noodles down the market street. Sheets of rain
## come up the street and only a tarp keeps them off; every tarp is filling
## with water and will not hold a second person's worth of waiting.

const RUN := 345.0
const GRIP := 9.0
const DRIZZLE := 0.02
const SOAK := 7.0
const SHEET_WIDE := 190.0
const SHEET_PACE := 460.0
const AHEAD := 1080.0
const LOAD_SHEET := 0.2
const LOAD_WAIT := 0.12
const DUMP := 0.45
const TIP := 30
const DRY := 170
const LEG := 5

## Each: {"x", "wide", "load", "burst", "door", "served", "fold", "seat"}.
var roofs: Array[Dictionary] = []
## Left edges of the sheets still on the street.
var sheets: Array[float] = []
var at := 0.0
var pace_now := 0.0
var walked := 0.0
var facing := 1
var box := 1.0
## The soup went out through the bottom: this order pays nothing, the next one starts at its door.
var spilled := false
var served := 0
var serve_at := -99.0
var serve_spot := 0.0
var paid := 0
var burst_at := -99.0
var burst_spot := 0.0
var soaked_at := -99.0
var _next_sheet := 0.0
var _next_roof := 0.0
var _count := 0


func _init() -> void:
	verb = "趁雨還沒來，跑到下一個雨棚"
	hint = [["← →", "跑"], ["雨棚", "會破掉"]]
	round_seconds = 50.0
	thresholds = [370, 560, 750]
	verdicts = ["湯冷掉了，客人還在生氣。", "有送到，盒子黏在你手上。", "湯還是熱的，客人找你五塊。", "盒子是乾的，老闆懷疑你沒有出門。"]
	variants = [
		{"id": "dense", "label": "雨下一陣停一陣", "gap": [3.0, 2.6], "wide": [190.0, 270.0], "hole": [170.0, 270.0]},
		{"id": "torn", "label": "雨棚很小又會破", "gap": [2.7, 2.1], "wide": [130.0, 190.0], "hole": [150.0, 230.0]},
	]
	participation_buttons = HORIZONTAL_INPUT
	score_label = "跑腿費"
	view_script = load("res://game/minigames/arcade/rain_courier_view.gd")


func _open() -> void:
	at = 0.0
	pace_now = 0.0
	walked = 0.0
	facing = 1
	box = 1.0
	spilled = false
	served = 0
	serve_at = -99.0
	burst_at = -99.0
	soaked_at = -99.0
	roofs.clear()
	sheets.clear()
	_count = 0
	_next_roof = -150.0
	_next_sheet = 1.6
	_build()


func _build() -> void:
	while _next_roof < at + 1700.0:
		var span: Array = variant.wide
		var wide := rng.randf_range(span[0], span[1]) if _count > 0 else 300.0
		var door := _count > 0 and _count % LEG == 0
		# The shopkeeper only ever winds in a tarp that has another close by.
		var fold := heat() > 0.35 and not door and _count % 5 == 3
		roofs.append({"x": _next_roof, "wide": wide if not door else maxf(wide, 200.0), "load": rng.randf() * 0.3 if _count > 0 else 0.0, "burst": false, "door": door, "served": false, "fold": -99.0, "folds": fold, "seat": _count})
		var hole: Array = variant.hole
		_next_roof += float(roofs[-1].wide) + rng.randf_range(hole[0], hole[1]) * (0.8 if fold else 1.0)
		_count += 1
	while roofs.size() > 2 and float(roofs[0].x) + float(roofs[0].wide) < at - 700.0: roofs.pop_front()


func roof_over(x: float) -> int:
	for index in roofs.size():
		var roof := roofs[index]
		if x > float(roof.x) + 8.0 and x < float(roof.x) + float(roof.wide) - 8.0 and shelters(roof): return index
	return -1


func shelters(roof: Dictionary) -> bool:
	return not bool(roof.burst) and clock - float(roof.fold) > 90.0


func sheet_speed() -> float:
	return pace(SHEET_PACE * (1.0 + 0.25 * heat()))


func _play(delta: float) -> void:
	_weather(delta)
	var push := int(holding(&"right")) - int(holding(&"left"))
	pace_now = lerpf(pace_now, push * RUN, 1.0 - exp(-GRIP * delta))
	if push != 0: facing = push
	var step := pace_now * delta
	at = maxf(0.0, at + step)
	walked += absf(step)
	_build()
	_shelter(delta)
	_serve()


func _dazed(delta: float) -> void:
	pace_now = 0.0
	_weather(delta)


func _recover() -> void:
	box = 0.0


func _weather(delta: float) -> void:
	_next_sheet -= delta
	if _next_sheet <= 0.0:
		var gap: Array = variant.gap
		_next_sheet = lerpf(gap[0], gap[1], heat()) * rng.randf_range(0.8, 1.2)
		sheets.append(at + AHEAD)
	for index in range(sheets.size() - 1, -1, -1):
		var before := sheets[index]
		sheets[index] -= sheet_speed() * delta
		for roof in roofs:
			var middle := float(roof.x) + float(roof.wide) * 0.5
			if before >= middle and sheets[index] < middle: _fill(roof, LOAD_SHEET * rng.randf_range(0.7, 1.2))
		if sheets[index] < at - 760.0: sheets.remove_at(index)


func _fill(roof: Dictionary, amount: float) -> void:
	if not shelters(roof) or bool(roof.door): return
	roof.load = float(roof.load) + amount
	if float(roof.load) < 1.0: return
	roof.burst = true
	burst_at = clock
	burst_spot = float(roof.x) + float(roof.wide) * 0.5
	sound(129)
	if at > float(roof.x) and at < float(roof.x) + float(roof.wide): _wet(DUMP, "雨棚破了")
	elif absf(at - burst_spot) < float(roof.wide) * 0.5 + 90.0: feel(&"near", 0.8)


func _shelter(delta: float) -> void:
	var under := roof_over(at)
	for roof in roofs:
		if bool(roof.folds) and float(roof.fold) < -90.0 and float(roof.x) - at < 150.0 and float(roof.x) > at:
			roof.fold = clock
			say("收攤了", false)
			sound(128)
	if under >= 0:
		_fill(roofs[under], LOAD_WAIT * (1.0 / ASSIST_WINDOW if assisted else 1.0) * delta)
		return
	var rate := DRIZZLE
	for left in sheets:
		if at > left and at < left + SHEET_WIDE: rate += SOAK
	if rate > 1.0:
		if clock - soaked_at > 0.4: sound(129)
		soaked_at = clock
	_wet(rate * delta / (ASSIST_WINDOW if assisted else 1.0))


func _wet(amount: float, word := "") -> void:
	if stage != "play" or not touched or spilled: return
	box -= amount
	if box <= 0.0:
		box = 0.0
		spilled = true
		blunder("盒底掉了", 1.7, 129)
	elif not word.is_empty(): say(word, false)


func _serve() -> void:
	for roof in roofs:
		if not bool(roof.door) or bool(roof.served): continue
		var spot := float(roof.x) + float(roof.wide) * 0.6
		if at < spot: continue
		roof.served = true
		if spilled:
			spilled = false
			box = 1.0
			say("湯灑光了，這碗沒有錢", false)
			return
		paid = TIP + roundi(DRY * box)
		served += 1
		serve_at = clock
		serve_spot = spot
		if box > 0.85: feel(&"big")
		pay(paid, "完全沒濕" if box > 0.85 else ("有點濕" if box < 0.4 else "送到"), 76 + mini(served, 8))
		box = 1.0
		return


func _demo(_delta: float) -> void:
	# Wait for the first sheet to pass overhead, then run for the next tarp.
	act(&"right", clock > 0.25 and clock < 1.05)


func _show(into: Dictionary) -> void:
	into.at = at
	into.pace = pace_now
	into.walked = walked
	into.facing = facing
	into.box = box
	into.roofs = roofs
	into.sheets = sheets
	into.served = served
	into.serve_at = serve_at
	into.serve_spot = serve_spot
	into.paid = paid
	into.burst_at = burst_at
	into.burst_spot = burst_spot
	into.soaked_at = soaked_at
