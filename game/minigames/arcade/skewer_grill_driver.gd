extends "res://game/minigames/nightmarket/market_driver.gd"
## 顧三支串: three skewers brown at their own pace. One key per skewer: the
## first press turns it, the second serves it. The browner the better, right up
## to the moment it catches fire. A cat and a man who eats for free also want one.

const LANES: Array[StringName] = [&"left", &"up", &"right"]
const RAW := 0.42
const FINE := 0.72
const BLACK := 1.0
const BLAZE := 1.42
const SIDE_PAY: Array[int] = [0, 14, 32, 0]
const PERFECT := 26
const TOSS := 0.42
const PAW_WAIT := 1.5
const FREE_SECONDS := 3.6
const FEE := 90

## Each: {"kind", "side", "heat", "pace", "born", "turn_at", "flare", "paw"}.
var sticks: Array[Dictionary] = []
var flying: Array[Dictionary] = []
var streak := 0
var free_at := -99.0
var spat_at := -99.0
var face_at := -99.0
var face_lane := 0
var cat_at := -99.0
var slap_at := -99.0
var served := 0
var _next_paw := 0.0
var _next_flare := 0.0
var _next_free := 0.0


func _init() -> void:
	verb = "烤串按一下會翻面，再按一下就端上桌"
	hint = [["← ↑ →", "翻面，再按就上桌"], ["越焦越貴", "整支黑掉就沒了"]]
	round_seconds = 50.0
	thresholds = [400, 1000, 1800]
	verdicts = ["串焦掉了，客人也走掉了。", "熟的有三支，生的不算你的。", "客人排到巷口，貓也在排隊。", "稽查想辭職，來跟你學烤串。"]
	variants = [
		{"id": "windy", "label": "風很大，火會突然變大", "paw": 11.0, "flare": 3.6, "speed": 1.0},
		{"id": "cats", "label": "附近有貓", "paw": 5.5, "flare": 7.5, "speed": 1.06},
	]
	participation_buttons = [&"left", &"up", &"right"]
	score_label = "串錢"
	view_script = load("res://game/minigames/arcade/skewer_grill_view.gd")


func _open() -> void:
	sticks.clear()
	flying.clear()
	for lane in 3: sticks.append(_fresh_stick(lane, 0.1 * lane))
	streak = 0
	served = 0
	free_at = -99.0
	spat_at = -99.0
	face_at = -99.0
	cat_at = -99.0
	slap_at = -99.0
	_next_paw = float(variant.paw) * 0.9
	_next_flare = float(variant.flare)
	_next_free = 21.0


func _fresh_stick(lane: int, warm := 0.0) -> Dictionary:
	return {"kind": rng.randi() % 4, "side": 0, "heat": [warm, 0.0], "pace": [0.2, 0.25, 0.225][lane] * rng.randf_range(0.88, 1.16), "born": clock, "turn_at": -99.0, "flare": -99.0, "paw": -99.0, "cold": 0.35}


## 0 raw, 1 cooked, 2 golden, 3 burnt.
static func grade(heat: float) -> int:
	return 0 if heat < RAW else (1 if heat < FINE else (2 if heat < BLACK else 3))


func freeloader() -> bool:
	return clock - free_at < FREE_SECONDS


func flaring(stick: Dictionary) -> bool:
	return clock - float(stick.flare) < 2.4


func _play(delta: float) -> void:
	_trouble(delta)
	for lane in 3:
		var stick := sticks[lane]
		if float(stick.cold) > 0.0:
			stick.cold = float(stick.cold) - delta
			continue
		var rate := float(stick.pace) * float(variant.speed) * (1.0 + 0.75 * heat()) * (2.1 if flaring(stick) else 1.0)
		stick.heat[stick.side] = float(stick.heat[stick.side]) + pace(rate) * delta
		if float(stick.heat[stick.side]) >= BLAZE: _burn(lane)
	for index in range(flying.size() - 1, -1, -1):
		if clock - float(flying[index].at) > TOSS + 0.2: flying.remove_at(index)


func _dazed(delta: float) -> void:
	_trouble(delta)


func _trouble(delta: float) -> void:
	_next_flare -= delta
	if _next_flare <= 0.0:
		_next_flare = float(variant.flare) * rng.randf_range(0.8, 1.3) * (1.0 - 0.35 * heat())
		sticks[rng.randi() % 3].flare = clock
		sound(131)
	_next_paw -= delta
	if _next_paw <= 0.0:
		_next_paw = float(variant.paw) * rng.randf_range(0.8, 1.25)
		# The cat goes for the best one on the grill.
		var best := 0
		for lane in 3:
			if float(sticks[lane].heat[sticks[lane].side]) + sticks[lane].side > float(sticks[best].heat[sticks[best].side]) + sticks[best].side: best = lane
		sticks[best].paw = clock
	for lane in 3:
		var stick := sticks[lane]
		if float(stick.paw) > 0.0 and clock - float(stick.paw) > window(PAW_WAIT):
			cat_at = clock
			say("被貓叼走了", false)
			sound(51)
			sticks[lane] = _fresh_stick(lane)
			streak = 0
	if stage == "play" and play_time > _next_free:
		_next_free = 999.0
		free_at = clock
		say("稽查來白吃了", false)


func _burn(lane: int) -> void:
	sticks[lane] = _fresh_stick(lane)
	streak = 0
	if stage != "play": return
	face_at = clock
	face_lane = lane
	if touched: blunder("燒起來了", 1.25)


func _push(button: StringName) -> void:
	var lane := LANES.find(button)
	if lane < 0: return
	var stick := sticks[lane]
	if float(stick.cold) > 0.0: return
	if float(stick.paw) > 0.0:
		# The same key slaps the paw away; the skewer stays where it is.
		stick.paw = -99.0
		slap_at = clock
		pay(20, "走開啦", 60)
		return
	if int(stick.side) == 0:
		stick.side = 1
		stick.turn_at = clock
		sound(64 + lane * 2)
		return
	_serve(lane)


func _serve(lane: int) -> void:
	var stick := sticks[lane]
	var marks := [grade(stick.heat[0]), grade(stick.heat[1])]
	flying.append({"kind": stick.kind, "lane": lane, "at": clock, "marks": marks, "free": freeloader()})
	sticks[lane] = _fresh_stick(lane)
	var burnt: bool = marks.has(3)
	if freeloader():
		if burnt:
			# The one time a black skewer is worth money.
			free_at = -99.0
			spat_at = clock
			feel(&"big")
			pay(FEE, "你吃焦的吧", 84)
		else: say("他沒有付錢", false)
		return
	if burnt or marks.has(0):
		streak = 0
		add_mistake("焦掉了" if burnt else "還是生的")
		sound(50)
		return
	streak += 1
	served += 1
	var golden := marks.count(2)
	pay(SIDE_PAY[marks[0]] + SIDE_PAY[marks[1]] + (PERFECT if golden == 2 else 0) + mini(streak, 6) * 3, "兩面都金黃" if golden == 2 else "", 72 + golden * 3 + mini(streak, 6))


func _demo(_delta: float) -> void:
	for lane in 3:
		var stick := sticks[lane]
		act(LANES[lane], float(stick.cold) <= 0.0 and float(stick.heat[stick.side]) > 0.5 - lane * 0.1)


func _show(into: Dictionary) -> void:
	into.sticks = sticks
	into.flying = flying
	into.free = freeloader()
	into.free_at = free_at
	into.spat_at = spat_at
	into.face_at = face_at
	into.face_lane = face_lane
	into.cat_at = cat_at
	into.slap_at = slap_at
	into.served = served
	into.streak = streak
