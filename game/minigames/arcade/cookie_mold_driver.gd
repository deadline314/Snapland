extends "res://game/minigames/candy/plant_driver.gd"
## 脫模計件: stamp the lever, the mould flies up, hold to spin it. It has to come
## down the right way up. One turn is easy money; every further turn pays far
## more, and a mould that lands on its side bites.

const View = preload("res://game/minigames/arcade/cookie_mold_view.gd")
const SPIN := 690.0
const DRIFT := 70.0
const FLAT := 29.0
const TRUE_FLAT := 9.0
const BITE := 1.45
const BITE_FINE := 35
const FLOOR_Y := 560.0
const TURN_PAY: Array[int] = [0, 40, 120, 250, 430, 660, 940]

## "rest" (on the lever), "fly", "drop" (biscuits falling out).
var act := "rest"
var act_at := 0.0
var air := 1.4
var height := 0.0
var angle := 0.0
var kick := 1.0
var landed_turns := 0
var landed_true := false
var pay_at := -99.0
var paid := 0
var tray := 0
var shape := 0
var bear_at := -99.0
var bear_said := false


func _init() -> void:
	verb = "翻過來"
	hint = [["空白鍵", "踩踏桿"], ["按住", "翻模"], ["放開", "平平落地"]]
	round_seconds = 45.0
	thresholds = [500, 850, 1250]
	verdicts = ["模具把你的手當成餅乾咬。", "沒有裂掉的有一盤。", "領班拿去給新來的人看。", "模具看到你，就會自己翻面。"]
	variants = [
		{"id": "light", "label": "模具薄，飛得高", "air": 1.5, "wobble": 0.0},
		{"id": "heavy", "label": "模具厚，轉得快", "air": 1.28, "wobble": 0.16},
	]
	participation_buttons = [&"action"]
	score_label = "計件"
	view_script = View


func _set_up(_choice: Dictionary) -> void:
	tray = 0
	pay_at = -99.0
	bear_at = -99.0
	bear_said = false
	kick = 1.0
	_rest()


func _rest() -> void:
	act = "rest"
	act_at = clock
	angle = 0.0
	height = 0.0
	shape = rng.randi() % 3
	# The bear leans on the far end of the lever more and more often.
	var strong := heat() >= 0.5 and rng.randf() < 0.55
	kick = 1.42 if strong else 1.0 + 0.12 * heat()
	if strong:
		bear_at = clock
		if not bear_said:
			bear_said = true
			say("熊來幫你踩", false)
			sound(0)


func spin_speed() -> float:
	return pace(SPIN * (1.0 + float(variant.wobble)))


func flight() -> float:
	return air * (1.0 + (ASSIST_WINDOW - 1.0) * 0.5 if assisted else 1.0)


func _push(_button: StringName) -> void:
	if act != "rest" or clock - act_at < 0.1: return
	act = "fly"
	act_at = clock
	air = float(variant.air) * kick
	sound(1)
	feel(&"hit", 0.6)


func _play(delta: float) -> void:
	match act:
		"fly":
			var share := (clock - act_at) / flight()
			height = 4.0 * share * (1.0 - share) * 250.0 * minf(1.5, kick)
			angle += (spin_speed() if holding(&"action") and clock - act_at > 0.08 else (pace(DRIFT) if angle > 0.0 else 0.0)) * delta
			if share >= 1.0: _land()
		"drop":
			if clock - act_at > 0.42: _rest()


func _land() -> void:
	height = 0.0
	var lean := absf(wrapf(angle, -180.0, 180.0))
	var turns := roundi(angle / 360.0)
	if lean > FLAT * (1.35 if assisted else 1.0):
		act = "bite"
		act_at = clock
		fine(BITE_FINE)
		blunder("被咬到了，扣 %d 分" % BITE_FINE, BITE)
		return
	landed_turns = turns
	landed_true = lean <= TRUE_FLAT
	act = "drop"
	act_at = clock
	angle = 0.0
	if turns < 1:
		say("沒有翻", false)
		sound(0)
		return
	paid = TURN_PAY[mini(turns, TURN_PAY.size() - 1)]
	if landed_true: paid = int(paid * 1.5)
	pay_at = clock
	tray += turns
	add_score(paid, "%d 圈%s" % [turns, "，很平" if landed_true else ""])
	if turns >= 3: feel(&"big", 0.8 + 0.1 * turns)
	elif lean > FLAT * 0.75: feel(&"near", 0.8)
	sound(3)


func _back() -> void:
	_rest()


func _picture(into: Dictionary) -> void:
	into.act = act
	into.act_at = act_at
	into.height = height
	into.angle = angle
	into.kick = kick
	into.flat = FLAT * (1.35 if assisted else 1.0)
	into.shape = shape
	into.pay_at = pay_at
	into.paid = paid
	into.tray = tray
	into.landed_turns = landed_turns
	into.landed_true = landed_true
	into.bear_at = bear_at
	into.spinning = act == "fly" and holding(&"action")
	into.share = clampf((clock - act_at) / flight(), 0.0, 1.0) if act == "fly" else 0.0
