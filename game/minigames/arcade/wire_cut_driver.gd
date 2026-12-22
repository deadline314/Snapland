extends "res://game/minigames/jobs/job_driver.gd"
## 拆彈: one clamp at the bottom blinks. Follow its wire up through the tangle
## and cut that one. Cases come faster and fuller; halfway through the lamp is
## knocked and only a swinging pool of light is left to read by.
##
## A wrong cut is not a real bomb. It is somebody's birthday.

const View = preload("res://game/minigames/arcade/wire_cut_view.gd")
const CUT_POINTS := 90
const SPARE_POINTS := 60
const CASE_POINTS := 60
const FUSE := 11.0
const FUSE_HOT := 4.0
const SWAP := 0.6
const PARTY := 1.3

## Wire `i` starts at slot `i` above and ends at clamp `ends[i]` below.
var ends: Array[int] = []
## Two bends per wire as offsets in slots, so the picture can tangle them.
var bends: Array[Vector2] = []
var cut: Array[bool] = []
var target := 0
var cursor := 0
var left_to_cut := 1
var cases := 0
var fuse := 0.0
var fuse_full := 1.0
var case_at := -99.0
var cut_at := -99.0
var party_at := -99.0


func _init() -> void:
	verb = "剪對的那一條"
	hint = [["← →", "換線"], ["空白鍵", "剪掉"]]
	round_seconds = 45.0
	thresholds = [450, 1150, 1900]
	verdicts = ["裡面是生日蛋糕。", "有拆掉幾個，手都是汗。", "剪刀比你的嘴巴還穩。", "寄件人想請你去上班。"]
	variants = [
		{"id": "same", "label": "線全部都同一個顏色", "colours": 1},
		{"id": "party", "label": "線的顏色會騙人", "colours": 4},
	]
	participation_buttons = [&"left", &"right", &"action"]
	score_label = "拆除"
	view_script = View


func _begin_round(_variant: Dictionary) -> void:
	cases = 0
	cut_at = -99.0
	party_at = -99.0
	_new_case()


func _new_case() -> void:
	var count := mini(7, 4 + cases / 2)
	ends.clear()
	bends.clear()
	cut.clear()
	for index in count:
		ends.append(index)
		cut.append(false)
		bends.append(Vector2(rng.randf_range(-2.6, 2.6), rng.randf_range(-2.6, 2.6)))
	for index in range(count - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var hold := ends[index]
		ends[index] = ends[other]
		ends[other] = hold
	left_to_cut = 1 + mini(2, cases / 3)
	cursor = count / 2
	_next_target()
	fuse_full = window(FUSE - FUSE_HOT * heat())
	fuse = fuse_full
	case_at = clock


func _next_target() -> void:
	var open: Array[int] = []
	for index in ends.size():
		if not cut[index]: open.append(ends[index])
	target = open[rng.randi() % open.size()]


func dark() -> bool:
	return stage != "ready" and heat() >= 0.5


func busy() -> bool:
	return clock - case_at < SWAP or clock - party_at < PARTY


func _tick(delta: float) -> void:
	if busy(): return
	fuse -= delta
	if fuse <= 0.0: _party("時間到")


func _press(button: StringName) -> void:
	if busy(): return
	match button:
		&"left", &"right":
			var step := -1 if button == &"left" else 1
			for hop in range(1, ends.size() + 1):
				var next := posmod(cursor + step * hop, ends.size())
				if not cut[next]:
					cursor = next
					break
			sound(0)
		&"action": _snip()


func _snip() -> void:
	if cut[cursor]: return
	cut[cursor] = true
	cut_at = clock
	if ends[cursor] != target:
		_party("生日快樂")
		return
	left_to_cut -= 1
	sound(2)
	if fuse < fuse_full * 0.15: feel(&"near")
	add_score(CUT_POINTS + int(SPARE_POINTS * fuse / fuse_full), "剪對了")
	if left_to_cut > 0:
		_next_target()
		_press(&"right")
		return
	cases += 1
	add_score(CASE_POINTS)
	feel(&"big")
	sound(3)
	_new_case()


func _party(word: String) -> void:
	party_at = clock
	sound(0)
	funny_fail(word)
	_new_case()
	# The next case waits until the streamers have landed.
	case_at = clock + PARTY - SWAP


func _snapshot(into: Dictionary) -> void:
	into.ends = ends
	into.bends = bends
	into.cut = cut
	into.target = target
	into.cursor = cursor
	into.left = left_to_cut
	into.cases = cases
	into.fuse = fuse
	into.fuse_full = fuse_full
	into.case_at = case_at
	into.cut_at = cut_at
	into.party_at = party_at
	into.party = PARTY
	into.dark = dark()
	into.colours = int(variant.colours)
