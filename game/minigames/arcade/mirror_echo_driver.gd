extends "res://game/minigames/arcade/arcade_driver.gd"
## 鏡中回拍, the circus other space's finale (design/01-park/other-space.md §5e).
## Not a catalogue minigame: it earns no stickers and is started by the rift door.
##
## A call-and-response duel on a drum beat. Each phrase is two bars of four
## beats: on beats one to three of the first bar 雙雙 strikes a pose (winding up
## first, a pose card over its head), beat four flashes "your turn", and on
## beats one to three of the second bar the traveller strikes the same poses
## with the arrows. Three right on the beat and the flash takes a duo photo and
## knocks a shard off the mirror; six shards and the mirror shatters.
##
## Act two adds the squat and one beat per phrase shown only as a silhouette;
## act three (announced, with the mirror flashing) asks for every pose reversed.

const VIEW = preload("res://game/minigames/arcade/mirror_echo_view.gd")

const SHARDS := 6
## Beats per minute in each act; assist slows the drum.
const TEMPO := [90.0, 100.0, 105.0]
const ASSIST_TEMPO := 0.85
## A press within HIT of a response beat is judged; within LOOSE it is off the beat.
const HIT := 0.16
const LOOSE := 0.3
const CALL_LEAD := 0.14
const FINALE_PHOTO := 1.8
const FINALE_END := 3.6
const TRAPPED_SECONDS := 4.0
const TRAPPED_PHOTO := 2.4
const POOL := [[&"left", &"right", &"up"], [&"left", &"right", &"up", &"down"], [&"left", &"right", &"up", &"down"]]
const MIRROR := {&"left": &"right", &"right": &"left", &"up": &"down", &"down": &"up"}
const NOTES := {&"left": 60, &"right": 64, &"up": 67, &"down": 55}

var shards := 0
var phrases := 0
var phase := "duel"
var phase_at := -99.0
## The bar now playing: "count" (four beats of count-in) or "phrase" (eight).
var bar_kind := "count"
var bar_at := 0.0
var bar_act := 1
var beat_len := 0.6
var calls: Array[StringName] = []
## The call beat shown only as a silhouette (-1 for none).
var shadow := -1
var mirrored := false
## Per response beat: "" waiting, "hit", "wrong", "off" or "miss".
var results: Array[String] = ["", "", ""]
var answered: Array[StringName] = [&"", &"", &""]
var judged := false
var banner := ""
var banner_at := -99.0
var hero_pose: StringName = &"idle"
var hero_pose_at := -99.0
var react := ""
var react_at := -99.0
var flash_at := -99.0
var _last_beat := -1


func _init() -> void:
	verb = "看雙雙擺三個姿勢，下一小節照拍子跟著擺！"
	hint = [["方向鍵", "擺姿勢（左、右、上、蹲）"]]
	round_seconds = 120.0
	thresholds = [900, 1200, 1400]
	verdicts = ["你被關在鏡子裡面了。", "鏡子破了，雙雙認輸！", "拍子很準，雙雙都看傻了。", "雙雙說，你才是它的倒影。"]
	variants = [{"id": "spotlight", "label": "聚光燈"}, {"id": "footlights", "label": "腳燈"}]
	score_label = "鏡片"
	view_script = VIEW


func reset(assisted_mode: bool, clock_text: String) -> void:
	super.reset(assisted_mode, clock_text)
	round_seconds = 120.0 * clampf(round_scale, 0.1, 1.0)
	_refresh()


func score_summary(practice: bool) -> Dictionary:
	var summary := super.score_summary(practice)
	summary.rule = "打下六片鏡片才有獎牌：銅 %d、銀 %d、金 %d 分。壓軸不會送拍貼。" % thresholds
	summary.qualification_text = "練習的分數不會存起來。" if practice else ""
	return summary


func medal() -> int:
	return super.medal() if shards >= SHARDS else 0


func act() -> int:
	return 1 + mini(2, shards / 2)


## When response beat `k` (0..2) of the current phrase falls.
func response_time(k: int) -> float:
	return bar_at + (4 + k) * beat_len


func call_time(k: int) -> float:
	return bar_at + k * beat_len


## The pose the traveller must strike on response beat `k`.
func expected(k: int) -> StringName:
	return MIRROR[calls[k]] if mirrored else calls[k]


func beat() -> int:
	return int(floorf((clock - bar_at) / beat_len))


# --- Round ------------------------------------------------------------------

func _begin_round(_variant: Dictionary) -> void:
	shards = 0
	phrases = 0
	phase = "duel"
	phase_at = -99.0
	banner = ""
	banner_at = -99.0
	hero_pose = &"idle"
	hero_pose_at = -99.0
	react = ""
	react_at = -99.0
	flash_at = -99.0
	calls.clear()
	results = ["", "", ""]
	answered = [&"", &"", &""]
	bar_act = 1
	_count(0.0, "")


func _go() -> void:
	_count(clock, "預備——")


func _beat_seconds(for_act: int) -> float:
	return 60.0 / (float(TEMPO[for_act - 1]) * (ASSIST_TEMPO if assisted else 1.0))


## Four beats of count-in, with an announcement when a new act starts.
func _count(at: float, words: String) -> void:
	bar_kind = "count"
	bar_at = at
	bar_act = act()
	beat_len = _beat_seconds(bar_act)
	judged = false
	_last_beat = -1
	if not words.is_empty():
		banner = words
		banner_at = at


func _phrase(at: float) -> void:
	bar_kind = "phrase"
	bar_at = at
	bar_act = act()
	beat_len = _beat_seconds(bar_act)
	mirrored = bar_act >= 3
	var pool: Array = POOL[bar_act - 1]
	calls.clear()
	for k in 3:
		calls.append(pool[rng.randi() % pool.size()])
	# Never three of a kind, and act two on always shows its new squat once.
	if calls[0] == calls[1] and calls[1] == calls[2]:
		calls[2] = pool[(pool.find(calls[2]) + 1) % pool.size()]
	if bar_act == 2 and not calls.has(&"down"):
		calls[rng.randi() % 3] = &"down"
	shadow = rng.randi() % 3 if bar_act == 2 else -1
	results = ["", "", ""]
	answered = [&"", &"", &""]
	judged = false
	_last_beat = -1
	phrases += 1


func _tick(_delta: float) -> void:
	match phase:
		"duel":
			_duel()
			if round_seconds - play_time <= TRAPPED_SECONDS and shards < SHARDS:
				phase = "trapped"
				phase_at = clock
		"trapped":
			if clock - phase_at >= 1.4 and fail_at < 0.0:
				funny_fail("鏡子把你關起來了", false)
				sound(45)
		"finale":
			if clock - phase_at >= FINALE_END:
				play_time = round_seconds


func _duel() -> void:
	var into := clock - bar_at
	var now_beat := beat()
	if now_beat != _last_beat and now_beat >= 0:
		_last_beat = now_beat
		_drum(now_beat)
	if bar_kind == "count":
		if into >= 4.0 * beat_len:
			_phrase(bar_at + 4.0 * beat_len)
		return
	for k in 3:
		if results[k].is_empty() and clock > response_time(k) + window(LOOSE):
			results[k] = "miss"
			_react("miss")
	if not judged and into >= 7.0 * beat_len:
		_judge()
	if phase == "duel" and into >= 8.0 * beat_len:
		var next := bar_at + 8.0 * beat_len
		if act() != bar_act:
			_count(next, "鏡像！要反過來擺" if act() >= 3 else "會有蹲下的動作！")
		else:
			_phrase(next)


func _drum(index: int) -> void:
	if bar_kind == "count":
		sound(48 if index == 3 else 43)
	elif index < 3:
		sound(NOTES[calls[index]])
	elif index == 3:
		sound(72)
	else:
		sound(43)


func _judge() -> void:
	judged = true
	if results.all(func(result: String) -> bool: return result == "hit"):
		shards += 1
		flash_at = clock
		add_score(60, "拍子都對！")
		sound(84)
		if shards >= SHARDS:
			phase = "finale"
			phase_at = clock
			say("鏡子破了！", true)
	else:
		_react("fail")
		say("再來一段！", false)


func _react(kind: String) -> void:
	react = kind
	react_at = clock


func _press(button: StringName) -> void:
	if not MIRROR.has(button):
		return
	hero_pose = button
	hero_pose_at = clock
	if phase != "duel" or bar_kind != "phrase":
		return
	var k := 0
	for i in range(1, 3):
		if absf(clock - response_time(i)) < absf(clock - response_time(k)):
			k = i
	var off := clock - response_time(k)
	if absf(off) > window(LOOSE) or not results[k].is_empty():
		return
	answered[k] = button
	if absf(off) > window(HIT):
		results[k] = "off"
		_react("off")
		say("太早了" if off < 0.0 else "慢了半拍", false)
		sound(50)
	elif button != expected(k):
		results[k] = "wrong"
		_react("wrong")
		say("擺錯了", false)
		sound(45)
	else:
		results[k] = "hit"
		add_score(40 + roundi(20.0 * (1.0 - absf(off) / window(HIT))), "對！")
		sound(NOTES[button] + 12)


func _round_over() -> void:
	if shards >= SHARDS:
		add_score(roundi(maxf(0.0, round_seconds - play_time)))


func _snapshot(into: Dictionary) -> void:
	into.phase = phase
	into.phase_at = phase_at
	into.bar_kind = bar_kind
	into.bar_at = bar_at
	into.beat_len = beat_len
	into.beat = beat()
	into.calls = calls.duplicate()
	into.shadow = shadow
	into.mirrored = mirrored
	into.results = results.duplicate()
	into.answered = answered.duplicate()
	into.judged = judged
	into.shards = shards
	into.act = act()
	into.bar_act = bar_act
	into.banner = banner
	into.banner_at = banner_at
	into.hero_pose = hero_pose
	into.hero_pose_at = hero_pose_at
	into.react = react
	into.react_at = react_at
	into.flash_at = flash_at
	into.call_lead = CALL_LEAD
	into.photo_ready = (phase == "finale" and clock - phase_at >= FINALE_PHOTO) or (phase == "trapped" and clock - phase_at >= TRAPPED_PHOTO)
	into.cleared = shards >= SHARDS
	into.progress_text = "鏡片 %d / %d" % [shards, SHARDS]
