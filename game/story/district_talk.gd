extends RefCounted
## What the residents of each district say about each other's debts. A place
## that only had a sign now has people next to it: information points play a
## short exchange, moving things get a remark under their report. Each press
## turns to the next one, so nobody repeats themselves back to back.
const DATA_PATH := "res://game/data/district_talk.json"

var _scenes: Dictionary = {}
var _remarks: Dictionary = {}
## Presses per point since the game was opened; not worth a place in the save.
var _turns: Dictionary = {}


func _init(path: String = DATA_PATH) -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_warning("District talk could not be read: %s" % path)
		return
	_scenes = parsed.get("scenes", {})
	_remarks = parsed.get("remarks", {})


## The next exchange at an information point, [] when nobody lives there.
func scene(point: String) -> Array:
	var exchanges: Array = _scenes.get(point, [])
	return [] if exchanges.is_empty() else (exchanges[_turn(point, exchanges.size())] as Array).duplicate(true)


## A report followed by whoever is standing next to it.
func with_remark(point: String, report: String) -> String:
	var remarks: Array = _remarks.get(point, [])
	if remarks.is_empty() or report.is_empty(): return report
	return report + "\n" + str(remarks[_turn(point, remarks.size())])


func _turn(point: String, count: int) -> int:
	var turn := int(_turns.get(point, 0))
	_turns[point] = turn + 1
	return turn % count
