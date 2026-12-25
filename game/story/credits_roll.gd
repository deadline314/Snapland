extends RefCounted
## What rolls by after an ending: the player's own stickers in the order they were
## printed, the people they brought back, who made the game, and the photograph that
## was just taken. Read from the save once; nothing here is drawn or written down.
const Homecomers := preload("res://game/world/homecomers.gd")
const Routes := preload("res://game/core/region_routes.gd")
const Party := preload("res://game/story/closing_party.gd")
const Finale := preload("res://game/story/theatre_finale.gd")
## Each ending: the words under its photograph, how many stickers are shown without
## leaving any out, and how many of a district otherwise.
const ENDINGS := {
	Party.ID: {"under": "員工大合照", "all": 14, "each": 2},
	Finale.ID: {"under": "第 312 格", "all": 24, "each": 3},
}
## Only names the project itself states (project.godot, export_presets.cfg).
const MAKERS := [["做這個遊戲的人", "Snapland"], ["遊戲引擎", "Godot Engine"]]
const HEADING := "回來的人"
const COLUMNS := 2
## The picture is laid out on 1280 x 720. Pixels of that.
const TALL := 720.0
const ROW := 44.0
const HEAD := 62.0
const GAP := 92.0
const SPEED := 56.0
## With a whole park of names the roll goes a little faster.
const LONG_ROLL := 45
const LONG_SPEED := 64.0
const OPENING := 1.4
## A sticker is looked at for at least three of these, and seldom for more than twelve seconds.
const LEAST_BEAT := 1.9
const MOST_BEAT := 4.0
## Quiet pages instead of a roll, for whoever wants less movement.
const PAGE_ROWS := 10
const PAGE_SECONDS := 5.0
## The photograph comes up, and is looked at for as long as the player likes.
const LAST := 4.0

## {"frame", "number" (1 for the first one ever printed), "where"} in the order shown.
var cards: Array[Dictionary] = []
var names: PackedStringArray = []
var photo := ""
var under := ""
var beat := LEAST_BEAT
## Seconds the names and the makers take, and everything until the photograph stands.
var rolling := 0.0
var seconds := 0.0
var calm := false


## `prints` are Progress.prints, `photos` Progress.photos.
static func of(ending: String, prints: Array, photos: Dictionary, reduced: bool) -> RefCounted:
	var roll: RefCounted = (load("res://game/story/credits_roll.gd") as GDScript).new()
	var rule: Dictionary = ENDINGS[ending]
	roll.calm = reduced
	roll.under = rule.under
	roll.photo = kept_file(photos.get(ending))
	for index in choose(prints, rule.all, rule.each):
		var row: Dictionary = prints[index]
		roll.cards.append({"frame": str(row.frame), "number": index + 1, "where": Routes.title(str(row.zone)) if Routes.supports(str(row.zone)) else ""})
	for id: String in photos:
		var who := Homecomers.of_photo(id)
		if not who.is_empty() and not Homecomers.person(who).is_empty(): roll.names.append(str(Homecomers.person(who).name))
	roll._time()
	return roll


## Places in `prints` to show. A sticker whose file is gone is left out. More than
## `all`: `each` of every district, spread over the time the player spent there, and
## always the first and the last one.
static func choose(prints: Array, all: int, each: int) -> Array[int]:
	var there: Array[int] = []
	for index in prints.size():
		if FileAccess.file_exists(str(prints[index].get("frame", ""))): there.append(index)
	if there.size() <= all: return there
	var zones := {}
	for index in there:
		var zone := str(prints[index].get("zone", ""))
		if not zones.has(zone): zones[zone] = [] as Array[int]
		zones[zone].append(index)
	var kept := {there.front(): true, there.back(): true}
	for zone: String in zones:
		var row: Array[int] = zones[zone]
		for pick in mini(each, row.size()):
			kept[row[roundi(float(pick) * (row.size() - 1) / maxi(1, mini(each, row.size()) - 1))]] = true
	var chosen: Array[int] = []
	chosen.assign(kept.keys())
	chosen.sort()
	return chosen


## The file of a photograph in the album: the big one, else the small one, else "".
static func kept_file(record: Variant) -> String:
	if not record is Dictionary: return ""
	for key: String in ["original_frames", "frames"]:
		var files: Variant = record.get(key)
		if files is Array and not files.is_empty() and files[0] is String and FileAccess.file_exists(files[0]): return files[0]
	return ""


func rows() -> int:
	return ceili(names.size() / float(COLUMNS))


## Height of the whole column: the names under their heading, then the makers.
func column() -> float:
	var tall := MAKERS.size() * (HEAD + ROW + GAP * 0.5)
	return tall if names.is_empty() else tall + HEAD + rows() * ROW + GAP


func pages() -> int:
	return ceili(rows() / float(PAGE_ROWS)) + 1


func _time() -> void:
	rolling = pages() * PAGE_SECONDS if calm else (TALL + column()) / (LONG_SPEED if rows() > LONG_ROLL else SPEED)
	# Every sticker gets its time, even when hardly anybody is back yet.
	rolling = maxf(rolling, cards.size() * LEAST_BEAT + LEAST_BEAT * 2.0)
	beat = LEAST_BEAT if cards.is_empty() else clampf(rolling / (cards.size() + 2.0), LEAST_BEAT, MOST_BEAT)
	seconds = OPENING + rolling + LAST


## The film behind it, as long as the roll.
func stretch(film: Dictionary, length: float) -> Dictionary:
	var made := film.duplicate(true)
	var factor := (seconds + 1.0) / length
	for shot: Dictionary in made.shots:
		shot.seconds = float(shot.seconds) * factor
		for cue: Dictionary in shot.get("cues", []):
			if cue.has("at"): cue["at"] = float(cue.at) * factor
	return made
