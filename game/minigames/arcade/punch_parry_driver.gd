extends "res://game/minigames/jobs/job_driver.gd"
## 格擋: one button, one moment. The blade glints, then it lands; block on the
## landing. An usher swings straight, the clown pulls back and swings late, the
## ringmaster chains two or three. In the second half the hall light fails and
## only the glint is left.
##
## Too early leaves the arms open. A blow that lands punches a round hole in the
## coat, like a used ticket.

const View = preload("res://game/minigames/arcade/punch_parry_view.gd")
const GOOD_POINTS := 70
const SHARP_POINTS := 130
const FOE_POINTS := 150
const GOOD := 0.17
const SHARP := 0.075
const LATE := 0.05
const GLINT := 0.26
const OPEN := 0.42
const ENTER := 0.55
const BREAK := 0.85
const FOES := {
	"usher": {"guard": 2, "wind": 0.95, "feint": 0.0, "chain": 1},
	"clown": {"guard": 3, "wind": 0.85, "feint": 0.45, "chain": 1},
	"ring": {"guard": 5, "wind": 0.8, "feint": 0.2, "chain": 3},
}

var foe := "usher"
var guard := 0
var foes := 0
## "enter", "rest", "wind", "feint", "break".
var act := "enter"
var act_at := 0.0
var act_until := 0.0
var strike_at := 0.0
var chain := 0
var holes := 0
var open_until := -99.0
var parry_at := -99.0
var press_at := -99.0
var hit_at := -99.0
var landed_at := -99.0
var sharp := false
var _glinted := false


func _init() -> void:
	verb = "擋下來"
	hint = [["空白鍵", "刀子閃一下就擋"]]
	round_seconds = 45.0
	thresholds = [600, 1700, 2900]
	verdicts = ["你的外套可以拿來當票根了。", "有擋到幾下，算你有買票。", "剪票口今天沒有開張。", "團長問你，要不要來台上表演。"]
	variants = [
		{"id": "queue", "label": "剪票員先上", "order": ["usher", "usher", "clown", "usher", "ring", "clown", "ring"]},
		{"id": "circus", "label": "小丑先上", "order": ["clown", "usher", "ring", "clown", "usher", "ring", "ring"]},
	]
	participation_buttons = [&"action"]
	score_label = "擋刀"
	view_script = View


func _begin_round(_variant: Dictionary) -> void:
	foes = 0
	holes = 0
	chain = 0
	open_until = -99.0
	parry_at = -99.0
	press_at = -99.0
	hit_at = -99.0
	landed_at = -99.0
	_bring_foe()


func _go() -> void:
	_start("enter", ENTER)


func _bring_foe() -> void:
	var order: Array = variant.order
	foe = str(order[mini(foes, order.size() - 1)]) if foes < order.size() else ["usher", "clown", "ring"][rng.randi() % 3]
	guard = int(FOES[foe].guard)
	_start("enter", ENTER)


func _start(next: String, seconds: float) -> void:
	act = next
	act_at = clock
	act_until = clock + seconds


func _wind(quick := false) -> void:
	var seconds: float = float(FOES[foe].wind) * (1.0 - 0.28 * heat()) * rng.randf_range(0.85, 1.25)
	if quick: seconds = rng.randf_range(0.44, 0.56)
	if assisted: seconds *= 1.2
	_glinted = false
	_start("wind", seconds)
	strike_at = act_until


func _tick(_delta: float) -> void:
	match act:
		"enter": if clock >= act_until: _start("rest", rng.randf_range(0.2, 0.5))
		"rest":
			if clock < act_until: return
			if rng.randf() < float(FOES[foe].feint): _start("feint", rng.randf_range(0.5, 0.8))
			else:
				chain = rng.randi_range(1, int(FOES[foe].chain))
				_wind()
		"feint":
			if clock >= act_until:
				chain = rng.randi_range(1, int(FOES[foe].chain))
				_wind()
		"wind":
			if not _glinted and clock >= strike_at - GLINT:
				_glinted = true
				sound(1)
			if clock >= strike_at + LATE: _land()
		"break": if clock >= act_until: _bring_foe()


func _press(_button: StringName) -> void:
	if act == "break" or act == "enter" or clock - hit_at < 0.3: return
	if clock < open_until:
		# Hammering the button only keeps the arms down longer.
		open_until = clock + OPEN
		return
	press_at = clock
	var error := absf(strike_at - clock) if act == "wind" else 99.0
	if error > window(GOOD):
		open_until = clock + OPEN
		say("太早了", false)
		return
	sharp = error <= window(SHARP)
	parry_at = clock
	add_score(SHARP_POINTS if sharp else GOOD_POINTS, "彈開" if sharp else "擋到了")
	sound(3 if sharp else 2)
	if sharp: feel(&"near", 0.6, Vector2(660, 400))
	guard -= 1
	if guard <= 0:
		foes += 1
		add_score(FOE_POINTS)
		feel(&"big", 1.0, Vector2(760, 420))
		_start("break", BREAK)
	else: _next_blow()


func _next_blow() -> void:
	chain -= 1
	if chain > 0: _wind(true)
	else: _start("rest", rng.randf_range(0.35, 0.8) * (1.0 - 0.35 * heat()))


func _land() -> void:
	hit_at = clock
	landed_at = clock
	holes += 1
	sound(0)
	funny_fail("被剪一格")
	_next_blow()
	if act == "wind":
		# Room to breathe after being hit in the middle of a chain.
		act_until += 0.25
		strike_at = act_until


func _snapshot(into: Dictionary) -> void:
	into.foe = foe
	into.guard = guard
	into.guard_full = int(FOES[foe].guard)
	into.foes = foes
	into.act = act
	into.act_at = act_at
	into.act_until = act_until
	into.strike_at = strike_at if act == "wind" else 1e9
	into.glint = GLINT
	into.holes = holes
	into.parry_at = parry_at
	into.press_at = press_at
	into.hit_at = hit_at
	into.sharp = sharp
	into.open = clock < open_until
	into.dark = stage != "ready" and heat() >= 0.5
