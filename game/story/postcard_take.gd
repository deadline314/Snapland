extends RefCounted
## One short, free visit. All edits stay in memory until the actual shutter
## succeeds. No timer can fail a visit, even in the four moving-target scenes.
const MAX_TRAIL := 192
const PEN_START := Vector2(0.54, 0.55)
const DEFAULT_CREDIT := "島上旅人"
const BEATS := ["press", "talk", "align", "catch", "pump", "pick", "sequence", "stack", "trail", "credit"]

var stop: Dictionary
var manual := false
var step := 0
var selection := 0
var count := 0
var offset := 0
var time := 0.0
var tip := ""
var caption := ""
var swatch := 0
var blocks: Array[Vector2i] = []
var trail := PackedVector2Array()
var cursor := PEN_START


func _init(source: Dictionary, no_timing := false) -> void:
	stop = source
	manual = no_timing
	_enter()


func done() -> bool:
	return step >= stop.steps.size()


func current() -> Dictionary:
	return {} if done() else stop.steps[step]


func mode() -> String:
	return str(current().get("mode", ""))


func _enter() -> void:
	selection = 0
	count = 0
	offset = int(current().get("offset", -2 if mode() == "catch" and manual else 0))
	time = 0.0
	tip = ""


func options() -> Array:
	return current().get("options", [])


func aiming() -> bool:
	return mode() == "align" or (mode() == "catch" and manual)


func aim() -> float:
	if mode() == "catch" and not manual:
		return -cos(time * 1.82)
	return float(offset) / 3.0


func aligned() -> bool:
	return absf(aim()) <= 0.26


func move(direction: Vector2i) -> void:
	if direction == Vector2i.ZERO or done():
		return
	tip = ""
	if mode() == "trail":
		if trail.is_empty():
			draw_to(cursor)
		draw_to(cursor + Vector2(direction) * 0.055)
	elif aiming():
		offset = clampi(offset + signi(direction.x), -3, 3)
	elif not options().is_empty():
		selection = posmod(selection + signi(direction.x), options().size())


func draw_to(normalized: Vector2) -> void:
	if mode() != "trail" or not normalized.is_finite():
		return
	cursor = normalized.clamp(Vector2(0.41, 0.20), Vector2(0.91, 0.80))
	if not trail.is_empty() and trail[-1].distance_to(cursor) < 0.009:
		return
	# Bound the scratch buffer, keeping both ends of longer strokes.
	if trail.size() >= MAX_TRAIL:
		for i in range(MAX_TRAIL / 2):
			trail[i] = trail[i * 2]
		trail.resize(MAX_TRAIL / 2)
	trail.append(cursor)
	tip = ""


func skip_dialogue() -> void:
	while mode() == "talk":
		step += 1
	_enter()


func _put_block() -> bool:
	var shift: Vector2i = [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT][selection]
	var next := Vector2i.ZERO if blocks.is_empty() else blocks[-1] + shift
	if blocks.has(next):
		tip = "這裡已經有一塊，試試別的方向。"
		return false
	blocks.append(next)
	return blocks.size() == 3


func _clean_credit(value: String) -> String:
	var cleaned := ""
	for letter in value.left(32):
		var code := letter.unicode_at(0)
		if code >= 32 and code != 127 and (code < 0x200b or code > 0x206f):
			cleaned += letter
	cleaned = cleaned.strip_edges().left(10)
	return DEFAULT_CREDIT if cleaned.is_empty() else cleaned


func press(credit := "") -> bool:
	if done():
		return false
	var beat := current()
	tip = ""
	match mode():
		"press", "talk":
			pass
		"pump":
			count += 1
			if count < beat.presses:
				return false
		"align", "catch":
			if not aligned():
				tip = "往黃框移一格。" if aiming() else "等圖案再次進入黃框就按下。"
				return false
		"pick":
			if beat.target >= 0 and selection != beat.target:
				tip = "還差一點，換個選擇試試。"
				return false
			swatch = selection
			caption = beat.options[selection]
		"sequence":
			if selection != beat.order[count]:
				tip = "下一個是「%s」。" % beat.options[beat.order[count]]
				return false
			count += 1
			if count < beat.order.size():
				return false
		"stack":
			if not _put_block():
				return false
		"trail":
			if trail.size() < 2:
				tip = "拖動畫面，或按一下方向鍵。"
				return false
		"credit":
			caption = "特別演出　" + _clean_credit(credit)
		_:
			tip = "布景尚未就緒，請離開後重試。"
			return false
	step += 1
	_enter()
	return true
