extends SceneTree
## 鏡中回拍 rules (MAIN-78): a player who echoes 雙雙's poses on the beat
## knocks out all six shards; untouched rounds never do and end shut in the
## mirror; a press is judged against the nearest answer beat as right, wrong,
## off the beat or missed; only three right in a phrase take a shard; act two
## brings the squat and a silhouette beat, act three (announced) reverses every
## pose; 雙雙 winds up before every pose; five shards earn no medal; rewards
## leave the sticker counts alone; the view runs headless with reduced motion.

const Game = preload("res://game/minigames/arcade/mirror_echo_driver.gd")
const Shuang = preload("res://game/minigames/arcade/shuangshuang_rig.gd")
const ProgressScript = preload("res://game/core/progress.gd")
const STEP := 1.0 / 60.0
const KEYS := {&"left": KEY_LEFT, &"right": KEY_RIGHT, &"up": KEY_UP, &"down": KEY_DOWN}

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	assert(OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path())
	var game := _round(1)
	_check(is_equal_approx(game.round_seconds, 120.0) and game.hint.size() == 1, "a 120 s show with one hint line")
	_echoing_wins()
	_untouched_never_wins()
	_presses_are_judged_by_the_nearest_beat()
	_only_three_right_take_a_shard()
	_acts_add_the_squat_shadow_and_mirror()
	_every_pose_is_wound_up()
	_five_shards_earn_no_medal()
	_rewards_leave_counts_alone()
	await _view_runs_headless_with_reduced_motion()
	for failure in failures:
		push_error("FAIL: " + failure)
	if failures.is_empty():
		print("PASS: mirror echo echoing wins, untouched never wins, beat judging, three right per shard, squat shadow and mirror acts, wind-up before poses, shard medal, rewards outside counts, headless reduced view")
	quit(0 if failures.is_empty() else 1)


func _echoing_wins() -> void:
	for assisted in [false, true]:
		for seed in [2, 13, 31]:
			var game := _round(seed, assisted)
			var won_at := -1.0
			while game.stage != "done":
				_bot(game)
				game.step(STEP)
				if won_at < 0.0 and game.phase == "finale":
					won_at = game.play_time
			var label := "seed %d%s" % [seed, " assisted" if assisted else ""]
			_check(game.shards == Game.SHARDS and game.medal() >= 1 and game.snapshot().success, "%s: echoing knocks out all six shards (%d)" % [label, game.shards])
			_check(won_at > 25.0 and won_at < 100.0, "%s: the duel takes a while (%.0f s)" % [label, won_at])
			if not assisted:
				_check(game.medal() == 3, "%s: echoing on the beat earns gold (%d points)" % [label, game.score])


func _untouched_never_wins() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 78
	for seed in 50:
		var game := _round(seed)
		var guard := 0
		while game.stage != "done" and guard < 40000:
			game.step(STEP * rng.randf_range(0.4, 2.2))
			guard += 1
		if game.shards != 0 or game.score != 0 or game.snapshot().success or game.medal() != 0:
			_check(false, "seed %d: an untouched show earns nothing" % seed)
			return
		if game.phase != "trapped" or game.fail_at < 0.0:
			_check(false, "seed %d: an untouched show ends shut in the mirror" % seed)
			return


func _presses_are_judged_by_the_nearest_beat() -> void:
	var game := _first_phrase(4)
	_until(game, game.response_time(0) - STEP * 0.5)
	var wrong: StringName = &"left" if game.expected(0) != &"left" else &"right"
	_tap(game, wrong)
	_check(game.results[0] == "wrong" and game.score == 0, "the wrong pose on the beat is wrong and scores nothing")
	_until(game, game.response_time(1) + 0.22)
	_tap(game, game.expected(1))
	_check(game.results[1] == "off" and game.score == 0, "the right pose a fifth of a second late is off the beat")
	_until(game, game.response_time(2) - STEP * 0.5)
	_tap(game, game.expected(2))
	_check(game.results[2] == "hit" and game.score >= 55, "the right pose on the beat is right and scores")
	var other := _first_phrase(5)
	_until(other, other.response_time(0) + Game.LOOSE + 0.05)
	_check(other.results[0] == "miss", "no press by the end of the beat is a miss")
	var early := _first_phrase(6)
	_until(early, early.call_time(1))
	_tap(early, early.expected(0))
	_check(early.results.all(func(result: String) -> bool: return result.is_empty()) and early.score == 0, "posing along during 雙雙's bar is not judged")


func _only_three_right_take_a_shard() -> void:
	var game := _first_phrase(8)
	for k in 3:
		_until(game, game.response_time(k) - STEP * 0.5)
		_tap(game, game.expected(k))
	_until(game, game.bar_at + 7.0 * game.beat_len + STEP)
	_check(game.shards == 1 and game.flash_at > 0.0, "three right take a shard with a flash")
	var miss := _first_phrase(9)
	for k in 2:
		_until(miss, miss.response_time(k) - STEP * 0.5)
		_tap(miss, miss.expected(k))
	_until(miss, miss.bar_at + 8.0 * miss.beat_len + STEP)
	_check(miss.shards == 0 and miss.react == "fail" and miss.stage == "play" and miss.bar_kind == "phrase", "two right take nothing and the duel goes on")


func _acts_add_the_squat_shadow_and_mirror() -> void:
	var game := _first_phrase(10)
	var first: Array = game.calls.duplicate()
	_check(not first.has(&"down") and game.shadow == -1 and not game.mirrored, "act one has no squat, no silhouette, no mirror")
	game.shards = 2
	_until(game, game.bar_at + 8.0 * game.beat_len + STEP)
	_check(game.bar_kind == "count" and game.banner == "會有蹲下的動作！", "act two is announced by a count-in")
	_until(game, game.bar_at + 4.0 * game.beat_len + STEP)
	_check(game.calls.has(&"down") and game.shadow >= 0 and game.beat_len < 0.65, "act two adds the squat, a silhouette beat and a faster drum")
	game.shards = 4
	_until(game, game.bar_at + 8.0 * game.beat_len + STEP)
	_check(game.bar_kind == "count" and game.banner == "鏡像！要反過來擺", "act three is announced before it starts")
	_until(game, game.bar_at + 4.0 * game.beat_len + STEP)
	var reversed := game.mirrored
	for k in 3:
		reversed = reversed and game.expected(k) == Game.MIRROR[game.calls[k]]
	_check(reversed, "act three asks for every pose reversed")
	for k in 3:
		_until(game, game.response_time(k) - STEP * 0.5)
		_tap(game, game.calls[k])
	_check(not game.results.has("hit"), "copying 雙雙 straight in act three is wrong")


func _every_pose_is_wound_up() -> void:
	var rig = Shuang.build()
	var ok := true
	for pose: StringName in Shuang.POSES:
		var keys: Array = rig.moves["strike_" + String(pose)].keys
		ok = ok and keys[1][1] == "wind" and keys[2][1] == String(pose) and float(keys[2][0]) <= Game.CALL_LEAD + 0.03
	_check(ok, "雙雙 winds up before every pose and lands it on the beat")
	var still := rig.solve("strike_left", 0.0, 0.0)
	var struck := rig.solve("strike_left", 0.3, 0.0)
	_check(still[0].xform != struck[0].xform, "a struck pose moves the rig")


func _five_shards_earn_no_medal() -> void:
	var game := _round(14)
	game.shards = 5
	game.score = 1500
	_check(game.medal() == 0, "five shards and 1500 points still earn no medal")
	game.shards = 6
	_check(game.medal() == 3, "the sixth shard earns the medal by score")


func _rewards_leave_counts_alone() -> void:
	var progress: Node = ProgressScript.new()
	progress.name = "EchoProgressProbe"
	root.add_child(progress)
	progress.reset_progress()
	_check(not bool(progress.record_rift_result("circus", true, 1200, 2).saved), "a closed circus rift keeps nothing")
	for index in range(1, 13):
		progress.photos["photo-circus-devil-%d" % index] = {"devil": true}
	var normal: int = progress.normal_count()
	var first: Dictionary = progress.record_rift_result("circus", true, 1200, 2)
	var trapped: Dictionary = progress.record_rift_result("circus", false, 0, 0)
	_check(first.saved and first.first and trapped.kept, "the curtain call photo and the trapped photo are kept")
	_check(progress.normal_count() == normal and progress.devil_count("circus") == 12, "no sticker count changes")
	progress.queue_free()


func _view_runs_headless_with_reduced_motion() -> void:
	var game := _round(16)
	_check(game.create_view() == null, "the driver stays headless")
	var view = Game.VIEW.new()
	root.add_child(view)
	_advance(game, 8.0)
	view.present(game.snapshot(), true)
	await process_frame
	_check(view.rig.reduced_motion, "reduced motion reaches the rig")
	view.queue_free()
	await process_frame


# --- Helpers ----------------------------------------------------------------

func _round(seed: int, assisted := false) -> Game:
	var game := Game.new()
	game.round_seed = seed
	game.reset(assisted, "day")
	return game


## A round advanced to the start of its first phrase.
func _first_phrase(seed: int) -> Game:
	var game := _round(seed)
	var guard := 0
	while game.bar_kind != "phrase" and guard < 2000:
		game.step(STEP)
		guard += 1
	return game


## Echo: strike the pose asked for on the frame nearest each answer beat.
func _bot(game: Game) -> void:
	if game.stage != "play" or game.phase != "duel" or game.bar_kind != "phrase":
		return
	for k in 3:
		var due := game.response_time(k)
		if game.results[k].is_empty() and game.clock + STEP * 0.5 >= due and game.clock < due + 0.05:
			_tap(game, game.expected(k))


func _until(game: Game, clock: float) -> void:
	var guard := 0
	while game.clock < clock and game.stage == "play" and guard < 20000:
		game.step(STEP)
		guard += 1


func _key(game: Game, code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	game.handle_input(event, Vector2.ZERO)


func _tap(game: Game, pose: StringName) -> void:
	_key(game, KEYS[pose], true)
	_key(game, KEYS[pose], false)


func _advance(game: Game, seconds: float) -> void:
	for i in int(ceilf(seconds / STEP)):
		game.step(STEP)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
