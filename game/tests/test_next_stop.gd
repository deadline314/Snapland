extends SceneTree
## The rules behind the note under the portrait, over plain states: every step of
## the opening names one place, each district starts with its host, and the
## suggestion does not hop between equally near places.
const NextStop := preload("res://game/story/next_stop.gd")
const FirstLoop := preload("res://game/story/first_loop.gd")
const Routes := preload("res://game/core/region_routes.gd")
const Visit := preload("res://game/story/regional_visit.gd")
const Errands := preload("res://game/story/resident_errands.gd")
const Catalog := preload("res://game/core/game_catalog.gd")
const StoryDirector := preload("res://game/story/story_director.gd")

const REPORT := "photo-welcome-story-1"

var failures: Array[String] = []


func _initialize() -> void:
	_opening()
	_after_six()
	_districts()
	_staying_put()
	_said_once()
	if failures.is_empty(): print("PASS: next stop opening order, gates, hosts, steady choice and one-time lines")
	else:
		for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _state(changes: Dictionary) -> Dictionary:
	var state := {
		"region": "welcome", "cards": 0, "photos": {REPORT: {}}, "steps": {"quest-001": 0, "quest-002": 0},
		"goals": {"quest-001": {"point": "explore-003", "goal": "去長椅。"}, "quest-002": {"point": "explore-002", "goal": "去看展示燈。"}},
		"prints": 0, "rides": 0, "fought": false, "registered": false, "errand": -1, "going": "",
		"here": Vector3.ZERO, "place": func(point: String) -> Vector3: return Vector3(float(absi(hash(point)) % 90) + 1.0, 0, 0),
	}
	state.merge(changes, true)
	return state


func _expect(changes: Dictionary, id: String, point := "") -> void:
	var stop: Dictionary = NextStop.pick(_state(changes))
	_check(stop.get("id") == id and (point.is_empty() or stop.get("point") == point), "expected %s at %s, got %s" % [id, point, stop])


func _opening() -> void:
	_expect({"photos": {}}, "report", "guide")
	# The first trip round: a game, a print, a machine; then the people with requests.
	_expect({"cards": 1}, "play", FirstLoop.GAME)
	_expect({"cards": 2, "photos": {REPORT: {}, "photo-welcome-game-8": {}}}, "print", "booth:plaza")
	_expect({"cards": 2, "prints": 1, "powered": true}, "fight", NextStop.PATROL)
	_expect({"cards": 2, "prints": 1, "powered": true, "fought": true}, "witness", "quest-002")
	# Whoever skipped it, or went their own way, is not walked round.
	_expect({"cards": 1, "powered": true}, "witness", "quest-002")
	_expect({"cards": 2, "powered": true, "steps": {"quest-002": 3}, "photos": {REPORT: {}, "photo-welcome-game-4": {}}}, "print", "booth:plaza")
	_expect({"cards": 1, "steps": {"quest-002": 1}}, "witness", "explore-002")
	var played := {REPORT: {}, "photo-welcome-game-4": {}}
	_expect({"cards": 3, "steps": {"quest-002": 3}, "photos": played}, "print", "booth:plaza")
	_expect({"cards": 3, "steps": {"quest-002": 3}, "photos": played, "prints": 1}, "fight", NextStop.PATROL)
	_expect({"cards": 4, "steps": {"quest-002": 3}, "photos": played, "prints": 1, "fought": true}, "sticker")
	_expect({"cards": 5, "steps": {"quest-002": 3}, "photos": played, "prints": 1, "fought": true}, "ride")
	_expect({"cards": 5, "steps": {"quest-002": 3}, "photos": played, "prints": 1, "fought": true, "rides": 1}, "guarantor", "quest-001")
	var last := NextStop.pick(_state({"cards": 5, "steps": {"quest-001": 2, "quest-002": 3}, "photos": played, "prints": 1, "fought": true, "rides": 1}))
	_check(str(last.text).contains("再拍 1 張"), "the last sticker before the gates counts down: " + str(last))
	# A request whose place is unknown must never leave the note empty.
	_expect({"cards": 1, "steps": {"quest-002": 1}, "goals": {}}, "sticker")
	# What a request asks for is translated from its photograph to its place.
	_check(NextStop.goal_of({"target_id": "photo-welcome-explore-2", "goal": "看"}) == {"point": "explore-002", "goal": "看"}, "an exploration photograph names its spot")


func _after_six() -> void:
	_expect({"cards": 6}, "register", "guide")
	var gate := NextStop.pick(_state({"cards": 6, "registered": true}))
	_check(gate.id == "gate" and Routes.threshold(str(gate.point).trim_prefix("gate:")) <= 6, "an open gate is next: " + str(gate))
	_expect({"cards": 7, "registered": true, "photos": {REPORT: {}, Visit.photo_id("harbor"): {}}}, "sticker")


func _districts() -> void:
	for region: String in Routes.ORDER.slice(1):
		if Visit.photo_id(region).is_empty(): continue
		var state := {"region": region, "cards": Routes.threshold(region), "registered": true}
		var stop := NextStop.pick(_state(state))
		_check(stop.id == "host" and not str(stop.point).is_empty() and str(stop.text).contains(Visit.host_name(region)), "%s starts with its host: %s" % [region, stop])
		state.photos = {REPORT: {}, Visit.photo_id(region): {}}
		_check(NextStop.pick(_state(state)).id == ("asked" if Errands.has(region) else "sticker"), region + " then its errand or a game")
	# Everything collected and nothing left to say.
	var all := {REPORT: {}}
	for index in 3: all["photo-welcome-explore-%d" % (index + 1)] = {}
	for game: Dictionary in Catalog.definitions("welcome"): all[str(Catalog.identity(game.id).photo_id)] = {}
	all[Visit.photo_id("harbor")] = {}
	_check(NextStop.pick(_state({"cards": 180, "registered": true, "photos": all, "steps": {"quest-001": 3, "quest-002": 3}})).is_empty(), "a finished avenue suggests nothing")


func _staying_put() -> void:
	var state := {"cards": 7, "registered": true, "photos": {REPORT: {}, Visit.photo_id("harbor"): {}}}
	var first: Dictionary = NextStop.pick(_state(state))
	state.going = first.point
	state.here = Vector3(400, 0, 0)
	_check(NextStop.pick(_state(state)).point == first.point, "walking about does not change the suggestion")
	state.photos["photo-welcome-explore-1"] = {}
	state.going = "explore-001"
	_check(NextStop.pick(_state(state)).point != "explore-001", "a place that gave its photograph is let go")


func _said_once() -> void:
	var story := StoryDirector.new()
	var state := {"steps": {"quest-001": 1, "quest-002": 1}, "story_photo": true, "cards": 6, "photos": {}, "heard": []}
	var told := story.conversation_for("ticket", state)
	_check(told.id == "ticket-six" and told.once, "the clerk keeps her word at six: " + str(told.id))
	state.heard = ["ticket-six"]
	_check(story.conversation_for("ticket", state).id != "ticket-six", "and says it only once")


func _check(value: bool, message: String) -> void:
	if not value: failures.append(message)
