extends "res://game/minigames/nightmarket/market_driver.gd"
## 布幌換招牌: one sign, two faces. The real one brings paying customers, the
## shoe-shine one is for the inspector. Keep the real one up for as long as he
## cannot see it. White boots give the man in plain clothes away.

const DOOR := 640.0
const COUNTER := 74.0
const DEAL := 0.75
const PATIENCE := 1.9
const SIGHT := 250.0
const NOTICE := 0.34
const FLIP := 0.16
const FARE := 34
const FINE := 40
const LATE := 24
## The sign must have been up this long for a last-moment turn to be nerve, not flapping.
const DARED := 0.6

## Each: {"id", "kind", "x", "dir", "pace", "state", "at", "deal", "turns", "seen"}.
var people: Array[Dictionary] = []
var real := false
var flip_at := -99.0
var shown_for := 0.0
var notice := 0.0
var streak := 0
var sold := 0
var sold_at := -99.0
var late_at := -99.0
var torn_at := -99.0
var parade := false
var _next := 0.0
var _count := 0


func _init() -> void:
	verb = "稽查來了就把招牌翻面"
	hint = [["空白鍵", "翻招牌"], ["白雨鞋", "是稽查"]]
	round_seconds = 50.0
	thresholds = [200, 380, 540]
	verdicts = ["招牌被沒收，掛在他的辦公室。", "擦了兩雙鞋，也賣了一點別的。", "稽查說這條街很乾淨。", "稽查還介紹客人來找你擦鞋。"]
	variants = [
		{"id": "plain", "label": "今天有便衣", "disguise": 0.5, "back": 0.2},
		{"id": "return", "label": "稽查會突然回頭看", "disguise": 0.15, "back": 0.6},
	]
	participation_buttons = [&"action"]
	score_label = "生意"
	view_script = load("res://game/minigames/arcade/banner_cart_view.gd")


func _open() -> void:
	people.clear()
	real = false
	flip_at = -99.0
	shown_for = 0.0
	notice = 0.0
	streak = 0
	sold = 0
	sold_at = -99.0
	late_at = -99.0
	torn_at = -99.0
	parade = false
	_next = 0.0
	_count = 0


func _arrive() -> void:
	_count += 1
	var cop := _count % 5 == 0 or (_count > 6 and rng.randf() < 0.12 + 0.14 * heat())
	if stage == "play" and not parade and heat() > 0.55:
		parade = true
		for index in 5: _walk_in("cop", -1.0, 170.0, index * 92.0)
		say("稽查大隊來了", false)
		_next = 4.2
		return
	var direction := 1.0 if rng.randf() < 0.5 else -1.0
	if cop: _walk_in("plain" if rng.randf() < float(variant.disguise) else "cop", direction, rng.randf_range(135.0, 175.0) * (1.0 + 0.3 * heat()), 0.0)
	else: _walk_in("guest", direction, rng.randf_range(170.0, 240.0) * (1.0 + 0.25 * heat()), 0.0)
	_next = rng.randf_range(0.75, 1.25) * lerpf(1.0, 0.6, heat())


func _walk_in(kind: String, direction: float, speed: float, behind: float) -> void:
	people.append({"id": _count, "kind": kind, "look": rng.randi() % 5, "x": DOOR - direction * (760.0 + behind), "dir": direction, "pace": speed, "state": "walk", "at": clock, "deal": 0.0, "turns": int(kind != "guest" and behind == 0.0 and rng.randf() < float(variant.back)), "missed": false})


func _play(delta: float) -> void:
	_next -= delta
	if _next <= 0.0: _arrive()
	var watched := false
	var crowd := 0
	for person in people:
		if person.kind == "guest":
			_guest(person, delta)
			crowd += int(person.state == "deal")
		else:
			_patrol(person, delta)
			watched = watched or sees(person)
	for index in range(people.size() - 1, -1, -1):
		if absf(float(people[index].x) - DOOR) > 1250.0 or (absf(float(people[index].x) - DOOR) > 780.0 and signf(float(people[index].x) - DOOR) == float(people[index].dir)): people.remove_at(index)
	if watched and showing() and stage == "play":
		notice += delta / window(NOTICE)
		if notice >= 1.0: _raid()
	else:
		if notice > 0.35 and not showing():
			late_at = clock
			feel(&"near", 1.0, Vector2(DOOR, 300))
			var fooled := false
			for person in people:
				if sees(person) and not bool(person.get("fooled", false)):
					person.fooled = true
					fooled = true
			if fooled and shown_for >= DARED: pay(LATE, "剛好翻過去", 88)
			notice = 0.0
		notice = maxf(0.0, notice - delta * 2.0)


func _dazed(delta: float) -> void:
	for person in people: person.x = float(person.x) + float(person.dir) * float(person.pace) * delta * 0.4


func _recover() -> void:
	people.clear()
	_next = 0.4
	notice = 0.0


## The real side is up and has finished turning.
func showing() -> bool:
	return real and clock - flip_at > FLIP * 0.5


func sees(person: Dictionary) -> bool:
	if person.kind == "guest": return false
	var ahead := (DOOR - float(person.x)) * float(person.dir)
	return ahead > -34.0 and ahead < SIGHT


func _guest(person: Dictionary, delta: float) -> void:
	match person.state:
		"walk":
			var before := float(person.x) - DOOR
			person.x = float(person.x) + float(person.dir) * float(person.pace) * delta
			var queue := 0
			for other in people: queue += int(other.kind == "guest" and other.state == "deal")
			if absf(float(person.x) - DOOR) < COUNTER + 40.0 and absf(before) >= absf(float(person.x) - DOOR) and not bool(person.missed) and queue < 3:
				if showing():
					person.state = "deal"
					person.at = clock
				elif absf(float(person.x) - DOOR) < 14.0: person.missed = true
		"deal":
			if showing(): person.deal = float(person.deal) + delta / DEAL * (1.0 + 0.3 * heat())
			# A sign that turns away sends him back to thinking it over.
			else: person.deal = 0.0
			if not showing() and clock - float(person.at) > PATIENCE: _give_up(person)
			if float(person.deal) >= 1.0:
				person.state = "walk"
				person.missed = true
				person.happy = true
				streak += 1
				sold += 1
				sold_at = clock
				pay(FARE + mini(streak, 7) * 3, "", 70 + mini(streak, 12))


func _give_up(person: Dictionary) -> void:
	person.state = "walk"
	person.missed = true
	streak = 0


func _patrol(person: Dictionary, delta: float) -> void:
	if person.state == "turn":
		# He stops, thinks, and looks over his shoulder: half a second's warning.
		if clock - float(person.at) > window(0.62):
			person.state = "walk"
			person.dir = -float(person.dir)
		return
	person.x = float(person.x) + float(person.dir) * float(person.pace) * delta
	var past := (float(person.x) - DOOR) * float(person.dir)
	if int(person.turns) > 0 and past > 130.0:
		person.turns = 0
		person.state = "turn"
		person.at = clock


func _raid() -> void:
	notice = 0.0
	streak = 0
	torn_at = clock
	real = false
	if touched:
		fine(FINE)
		blunder("招牌被沒收", 1.8)
	else: funny_fail("招牌被沒收")


func _push(_button: StringName) -> void:
	shown_for = clock - flip_at if real else 0.0
	real = not real
	flip_at = clock
	sound(66 if real else 59)


func _demo(_delta: float) -> void:
	var danger := people.any(func(person: Dictionary) -> bool: return sees(person))
	act(&"action", real == danger)


func _show(into: Dictionary) -> void:
	into.people = people
	into.real = real
	into.flip_at = flip_at
	into.notice = notice
	into.sold_at = sold_at
	into.late_at = late_at
	into.torn_at = torn_at
	into.streak = streak
	into.watched = people.any(func(person: Dictionary) -> bool: return sees(person))
