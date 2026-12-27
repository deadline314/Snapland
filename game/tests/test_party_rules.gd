extends SceneTree
## The rules of people playing together on one computer (MAIN-117), without the
## screen: who sits where, whose keys are whose, the games and the draw of three, the
## points and the group photograph.

const Crew = preload("res://game/minigames/party/party_crew.gd")
const Hands = preload("res://game/minigames/party/party_hands.gd")
const Tally = preload("res://game/minigames/party/party_tally.gd")
const Round = preload("res://game/minigames/party/party_round.gd")
const Booth = preload("res://game/minigames/party/party_booth.gd")
const Games = preload("res://game/minigames/party/party_games.gd")
const TICK := 1.0 / 30.0

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_check_seats()
	_check_takeover()
	_check_hands()
	_check_points()
	_check_draw()
	_check_rounds()
	_check_mishaps()
	_check_booth()
	for failure in _failures: push_error("FAIL: " + failure)
	if _failures.is_empty(): print("PASS: people sit down, leave and are replaced, the games give points, and the winner stamps somebody (%d checks)" % _checks)
	quit(0 if _failures.is_empty() else 1)


func _check(fine: bool, what: String) -> void:
	_checks += 1
	if not fine: _failures.append(what)


func _check_seats() -> void:
	var crew := Crew.new()
	_check(not crew.all_ready(), "an empty lobby must not start")
	_check(crew.join("left") == 0 and crew.join("right") == 1 and crew.join("pad:3") == 2, "seats go to whoever presses, in order")
	_check(crew.join("left") == 0 and crew.humans().size() == 3, "a device sits down only once")
	crew.leave("right")
	_check(crew.humans() == ([0, 2] as Array[int]) and crew.join("pad:7") == 1, "a free seat can be taken again")
	_check(crew.join("pad:9") == 3 and crew.join("pad:10") == -1, "the fifth person finds no seat")
	crew.leave("pad:9")
	crew.leave("pad:7")
	crew.change_wanted(-5)
	_check(crew.wanted == 2, "never fewer places than people")
	for seat in crew.humans(): crew.set_ready(seat)
	_check(crew.all_ready(), "everybody ready starts the evening")
	crew.change_wanted(1)
	crew.start()
	_check(crew.players().size() == 3 and crew.players().filter(crew.is_cpu).size() == 1, "the computer fills up to the number that was asked for")
	var alone := Crew.new()
	alone.join("left")
	alone.wanted = 1
	alone.start()
	_check(alone.players().size() == 2, "one person gets at least one opponent")


func _check_takeover() -> void:
	var crew := Crew.new()
	var heard: Array[String] = []
	crew.changed.connect(func(seat: int, what: String) -> void: heard.append("%d %s" % [seat, what]))
	crew.join("left")
	crew.join("pad:0")
	crew.start()
	_check(crew.leave("pad:0", "lost") == 1 and crew.is_cpu(1), "the computer takes the seat of a lost pad")
	_check(crew.leave("pad:0", "lost") == -1, "losing it twice changes nothing")
	_check(crew.join("pad:5") == 1 and crew.is_human(1), "another pad may take the seat that was left")
	crew.leave("left")
	crew.leave("pad:5")
	_check(crew.humans().is_empty() and crew.players().size() == 4, "the game keeps its players when everybody has left")
	_check(crew.join("left") == 0, "somebody who comes back gets the old seat")
	_check(heard == ["0 joined", "1 joined", "1 lost", "1 back", "0 left", "1 left", "0 back"], "every change is told once: %s" % [heard])
	crew.gather()
	_check(crew.players() == ([0] as Array[int]) and not crew.rows[0].ready, "back in the lobby only the people stay")


func _key(code: Key, pressed: bool, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	return event


func _stick(value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.device = 2
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = value
	return event


func _check_hands() -> void:
	var hands := Hands.new()
	var left := hands.read(_key(KEY_F, true))
	var right := hands.read(_key(KEY_ENTER, true))
	_check(left.size() == 1 and left[0].device == "left" and left[0].button == &"act" and left[0].pressed, "F is the left half's key")
	_check(right.size() == 1 and right[0].device == "right" and right[0].button == &"act", "Enter is the right half's key")
	_check(hands.read(_key(KEY_F, true, true)).is_empty(), "a repeating key is not a new press")
	_check(hands.read(_key(KEY_SPACE, true)).is_empty(), "a second key for the same button changes nothing")
	_check(hands.read(_key(KEY_F, false)).is_empty() and hands.read(_key(KEY_SPACE, false)).size() == 1, "the button is let go with the last of its keys")
	_check(hands.read(_key(KEY_K, true)).is_empty(), "other keys belong to nobody")
	_check(hands.read(_stick(0.9)).size() == 1 and hands.is_held("pad:2", &"right"), "a stick is a button")
	_check(hands.read(_stick(0.45)).is_empty(), "a stick that wobbles stays pressed")
	_check(hands.read(_stick(-0.9)).size() == 2 and hands.is_held("pad:2", &"left"), "a stick thrown across lets go of the other side")
	var gone := hands.drop("pad:2")
	_check(gone.size() == 1 and not gone[0].pressed and not hands.is_held("pad:2", &"left"), "a lost pad lets go of everything")
	_check(hands.is_held("right", &"act") and hands.drop_all().size() == 1, "the others keep holding until all are dropped")
	for device: String in ["left", "right", "pad:0"]:
		for button: StringName in [&"act", &"move", &"leave"]: _check(not Hands.cap(device, button).is_empty(), "%s has a key to show for %s" % [device, button])


func _check_points() -> void:
	var tally := Tally.new([0, 1, 2, 3])
	var rows := tally.add({0: 10, 1: 30, 2: 20, 3: 5})
	_check(rows.map(func(row: Dictionary) -> int: return row.seat) == [1, 2, 0, 3] and rows.map(func(row: Dictionary) -> int: return row.points) == [3, 2, 1, 0], "3, 2, 1, 0 by result")
	rows = tally.add({0: 9, 1: 9, 2: 9, 3: 1})
	_check(rows.map(func(row: Dictionary) -> int: return row.points) == [3, 3, 3, 0], "equal results share the better place")
	tally.add({0: 0, 1: 0, 2: 0, 3: 0})
	_check(tally.points == {0: 4, 1: 6, 2: 5, 3: 0} and tally.winners() == ([1] as Array[int]), "a game nobody played gives nothing")
	var tied := Tally.new([0, 1])
	tied.add({0: 2, 1: 1})
	tied.add({0: 1, 1: 2})
	_check(tied.winners() == ([0, 1] as Array[int]), "a full tie has two winners")


func _run_round(kind: String, seats: Array[int], bots: Array[int], seed_value: int, stir := Callable()) -> Round:
	var rules: Round = load(kind).new()
	rules.begin(seats, seed_value)
	for seat in bots: rules.set_bot(seat, true)
	var guard := 0
	while rules.phase != "over" and guard < 4000:
		if stir.is_valid(): stir.call(rules)
		rules.step(TICK)
		guard += 1
	return rules


func _check_rounds() -> void:
	for row: Dictionary in Games.LIST:
		var kind: String = row.rules
		var all: Array[int] = [0, 1, 2, 3]
		var won := {}
		for seed_value in 12:
			var rules := _run_round(kind, all, all, seed_value)
			_check(rules.phase == "over" and rules.play_time <= 60.0, "%s ends within a minute (%.1f)" % [kind, rules.play_time])
			var best: int = rules.scores.values().max()
			_check(best > 0, "%s gives somebody points" % kind)
			for seat in all:
				if rules.scores[seat] == best: won[seat] = true
		_check(won.size() >= 3, "%s can be won from different seats: %s" % [kind, won.keys()])
		var pair: Array[int] = [1, 3]
		var idle := _run_round(kind, pair, [], 5)
		_check(idle.phase == "over" and idle.scores == {1: 0, 3: 0}, "%s gives nothing for standing still: %s" % [kind, idle.scores])
		var mixed := _run_round(kind, pair, [3], 6)
		_check(mixed.scores[1] == 0 and mixed.scores[3] > 0, "%s: the computer plays only its own seat" % kind)
		# A person leaves in the middle with a key held down, and comes back later.
		var swap := func(rules: Round) -> void:
			if rules.phase == "play" and rules.play_time < 1.0: rules.command(1, &"act", true)
			elif rules.phase == "play" and rules.play_time > 3.0: rules.set_bot(1, rules.play_time < 6.0)
		_check(_run_round(kind, pair, [3], 7, swap).phase == "over", "%s ends although somebody left with a key held" % kind)
		var same := _run_round(kind, all, all, 9)
		_check(same.scores == _run_round(kind, all, all, 9).scores, "%s plays the same from the same seed" % kind)


## Three a time, nothing twice in one evening, and everything comes up before it repeats.
func _check_draw() -> void:
	var games := Games.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	var first := games.draw(dice) + games.draw(dice)
	var third := games.draw(dice)
	for row: Dictionary in Games.LIST: _check(first.count(row) + third.count(row) >= 1 and first.count(row) <= 1, "%s comes up in three evenings, and not twice before the others" % row.id)
	for evening in 40:
		var drawn := games.draw(dice)
		_check(drawn.size() == Games.EVENING and drawn[0] != drawn[1] and drawn[1] != drawn[2] and drawn[0] != drawn[2], "three different games every time")
	for row: Dictionary in Games.LIST: _check(ResourceLoader.exists(row.rules) and ResourceLoader.exists(row.view), "%s has its rules and its picture" % row.id)


func _begin(id: String, seats: Array[int]) -> Round:
	var rules: Round = load(Games.named([id])[0].rules).new()
	rules.begin(seats, 3)
	while rules.phase == "ready": rules.step(TICK)
	return rules


func _tap(rules: Round, seat: int, button := &"act") -> void:
	rules.command(seat, button, true)
	rules.command(seat, button, false)


## Steps until `done` says so; false when that never happens.
func _wait(rules: Round, done: Callable) -> bool:
	for step in 1800:
		if done.call(): return true
		rules.step(TICK)
	return false


## Each game's own way to lose, played by hand.
func _check_mishaps() -> void:
	var chairs := _begin("chairs", [0, 1, 2])
	_tap(chairs, 0)
	_check(chairs.rows[0].state == "floor" and chairs.scores[0] == 0 and not chairs.quiet, "chairs: too early means the floor")
	_check(_wait(chairs, func() -> bool: return chairs.stage == "stop") and chairs.quiet, "chairs: the music really stops")
	_tap(chairs, 1)
	_tap(chairs, 2)
	_check(chairs.scores[1] == 2 and chairs.scores[2] == 1 and chairs.stools.size() == 2, "chairs: the first one down gets more")
	_check(_wait(chairs, func() -> bool: return chairs.go == 1) and chairs.rows[0].state == "walk" and not chairs.quiet, "chairs: everybody walks again, with music")
	var fish := _begin("fish", [0, 1])
	_wait(fish, func() -> bool: return fish.stage == "pass")
	var holder: int = fish.bags[0].holder
	var other := 1 - holder
	_wait(fish, func() -> bool: return fish.bags[0].held > 1.0)
	_tap(fish, holder)
	_check(fish.bags[0].holder == other, "fish: one press throws it on")
	_wait(fish, func() -> bool: return fish.stage == "show")
	_check(fish.rows[other].wet >= 0.0 and fish.rows[other].pot == 0.0, "fish: whoever holds it at the end is soaked")
	var stare := _begin("stare", [0, 1])
	stare.command(0, &"act", true)
	_check(_wait(stare, func() -> bool: return stare.face(0) == "cry"), "stare: nobody can keep the eyes open for ever")
	var duck := _begin("duck", [0, 1])
	for stroke in 12: _tap(duck, 0)
	_check(duck.rows[0].state == "over" and duck.rows[1].state == "row", "duck: too fast turns the duck over")
	_check(_wait(duck, func() -> bool: return duck.rows[0].state == "row"), "duck: and the swimmer climbs back on")
	var treats := _begin("treats", [0, 1])
	_tap(treats, 0, &"right")
	for index in 5: treats.rows[0].stack.append(index % treats.SWEETS)
	treats.falling.clear()
	treats.falling.append({"kind": -1, "x": treats.rows[0].x, "y": treats.top(0) - 4.0, "v": 215.0, "out": -1.0, "caught": false})
	_check(_wait(treats, func() -> bool: return treats.rows[0].stun > 0.0) and treats.rows[0].stack.size() == 2 and treats.spills[0].kinds.size() == 3, "treats: the iron takes half the tower")


func _check_booth() -> void:
	var booth := Booth.new()
	booth.begin([0, 1, 2], [2], 4)
	booth.set_bot(0, true)
	var pose: int = booth.poses[1]
	booth.command(1, &"right", true)
	_check(booth.poses[1] != pose, "a person changes the pose")
	booth.command(1, &"act", true)
	_check(booth.front[0] == 1 and booth.preview().people[0].seat == 1, "a person pushes to the front")
	booth.command(3, &"act", true)
	_check(booth.front.size() == 3, "somebody without a seat is not in the picture")
	_step_booth(booth, "choose", 30.0)
	_check(booth.phase == "choose" and booth.shots.size() == Booth.SHOTS, "four pictures, then the stamp")
	_check(booth.shots.all(func(row: Dictionary) -> bool: return row.people.size() == 3), "everybody is in all four")
	_check(booth.others() == ([0, 1] as Array[int]) and booth.victim != 2, "the winner cannot be the victim")
	booth.command(1, &"act", true)
	booth.step(0.5)
	_check(booth.phase == "choose", "only the winner stamps")
	var victim := booth.victim
	booth.command(2, &"right", true)
	_check(booth.victim != victim and booth.victim != 2, "the winner picks somebody else")
	var stamp := booth.prank
	booth.command(2, &"down", true)
	booth.command(2, &"act", true)
	_check(booth.prank != stamp and booth.phase == "slam" and booth.pranks == [{"by": 2, "on": booth.victim, "stamp": Booth.PRANKS[booth.prank]}], "one stamp on one face")
	_step_booth(booth, "done", 10.0)
	_check(booth.phase == "done" and booth.pranks.size() == 1 and booth.others().size() == 2, "the photograph is finished")
	# Nobody touches anything: it still ends, with a stamp from each of two winners.
	var idle := Booth.new()
	idle.begin([0, 1], [0, 1], 8)
	_step_booth(idle, "done", 90.0)
	_check(idle.phase == "done" and idle.pranks.map(func(row: Dictionary) -> int: return row.on) == [1, 0], "both winners stamp the other one, even without a key")


func _step_booth(booth: Booth, until: String, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and booth.phase != until:
		booth.step(TICK)
		left -= TICK
