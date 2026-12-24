extends SceneTree
## The title: a sky without jumps for every minute of a day, a name that can be
## read, and a wheel that never shows an empty cabin or the same picture twice.
const Clock := preload("res://game/ui/title_clock.gd")
const PaperMotion := preload("res://game/ui/paper_motion.gd")
const Stamps := preload("res://game/photo/stamp_book.gd")
const Poses := preload("res://game/photo/pose_book.gd")
const TimeOfDay := preload("res://game/core/time_of_day.gd")
var failures := 0
## Both read the player's look from an autoload, which a script run finds only later.
var Stage: GDScript
var TitleName: GDScript


func _check(value: bool, message: String) -> void:
	if value: return
	failures += 1
	push_error("Title: " + message)


func _initialize() -> void: _run.call_deferred()


func _run() -> void:
	Stage = load("res://game/ui/title_stage.gd")
	TitleName = load("res://game/ui/title_name.gd")
	_sky()
	_name()
	await _wheel()
	print("Title checks finished with %d failures" % failures)
	quit(1 if failures else 0)


func _sky() -> void:
	var worst := 0.0
	var before := Clock.sky(-1.0 / 60.0)
	for minute in 24 * 60:
		var now := Clock.sky(minute / 60.0)
		for key: String in ["top", "low", "sea", "ambient", "key"]:
			var a: Color = before[key]
			var b: Color = now[key]
			worst = maxf(worst, maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))))
		worst = maxf(worst, absf(before.lamps - now.lamps))
		before = now
	_check(worst < 0.03, "no minute of the day changes the sky by a visible step (%.3f)" % worst)
	for row: Array in [[6.0, "dawn"], [9.0, "noon"], [13.0, "noon"], [18.0, "dusk"], [22.0, "night"], [2.0, "night"]]:
		_check(Clock.phase(row[0]) == row[1], "%.1f belongs to %s" % row)
	for part: Array in Clock.PARTS: _check(TimeOfDay.phase_ids().has(part[1]) and TitleName.DAY.has(part[1]) and TitleName.PENS.has(part[1]), "%s is a part of the day everywhere" % part[1])
	_check(Clock.stamp(18.25).ends_with("18:15") and Clock.stamp(-1.0).ends_with("23:00"), "the date stamp reads like a clock")
	Clock.pretend = 25.5
	_check(is_equal_approx(Clock.hour(), 1.5), "hours wrap at midnight")
	Clock.pretend = -1.0
	_check(Clock.hour() >= 0.0 and Clock.hour() < 24.0, "the computer's clock is read")


func _name() -> void:
	for word: String in TitleName.WORDS:
		for letter in word: _check(TitleName.LETTERS.has(letter), letter + " can be written")
	for part: String in TitleName.DAY:
		_check(TitleName.DAY[part].size() == 8, part + " fills eight pictures")
		for row: Array in TitleName.DAY[part]:
			var who := str(row[1])
			_check(Stamps.art("bg_" + str(row[0])) != null, "%s has the backdrop %s" % [part, row[0]])
			_check(Poses.STUDIO.has(who.substr(1)) if who.begins_with("@") else Stamps.art("extra_" + who) != null, "%s has somebody called %s" % [part, who])
	var strips: Control = TitleName.new()
	root.add_child(strips)
	PaperMotion.force_motion(true)
	strips.open("noon")
	strips.turn_to("night")
	for step in 60: strips._process(0.1)
	_check(strips.phase == "night" and strips._coming.is_empty(), "a new part of the day takes all eight again")
	PaperMotion.force_motion(false)
	strips.turn_to("dawn")
	_check(strips.phase == "dawn", "without motion the pictures simply change")
	strips.queue_free()


func _wheel() -> void:
	var stage: Control = Stage.new()
	root.add_child(stage)
	PaperMotion.force_motion(true)
	stage.build([] as Array[Texture2D])
	await process_frame
	_check(stage._cards.size() == 12 and stage._shows.count(stage.CURTAIN) == 3, "a new player's wheel is full, with three curtains still closed")
	var at: Vector3 = stage._cards[0].global_position
	for step in 40: stage._process(0.05)
	_check(stage._cards[0].global_position.distance_to(at) > 0.2, "the wheel turns")
	for shot in 8:
		var before: Array = stage._shows.duplicate()
		stage._send_up()
		for step in 200:
			await process_frame
			if stage._shows != before: break
		var seen := {}
		for picture: int in stage._shows:
			if picture != stage.CURTAIN: _check(not seen.has(picture), "no picture hangs twice")
			seen[picture] = true
		_check(stage._shows != before, "a new print takes the place of an old one")
	PaperMotion.force_motion(false)
	stage.set_hour(21.0)
	_check(is_equal_approx(stage._lamps, 1.0), "the lamps are on at night")
	stage.queue_free()
	await process_frame
