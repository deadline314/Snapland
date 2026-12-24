extends RefCounted
## Which parts of the game are open. The rows live in game/data/feature_unlocks.json;
## this reads them and asks the saved progress, and nothing else decides. A new
## feature is one new row plus one `Progress.has_feature(id)` where it is entered.
##
## A row: id; name; place (where it is found, for the table in design/); when (open as
## soon as ANY of these groups holds, each group being {measure: at least}); news (said
## once when it opens, "" for something that shows itself); soon (what a closed door
## answers, "" when there is no door); button (the pause menu's key that carries the
## mark); points (interaction ids, or beginnings ending in ":" or "-", that stay away
## or answer with `soon`); tool (its news is said by the sticker machine); words (how texts name it:
## no text may use them while it is closed, see test_feature_unlocks.gd).
##
## Saved under "unlocks": {"opened": [ids], "seen": [ids]}, or {"all": true} for a
## save from before features opened one by one. What is opened once stays open.

const TABLE := "res://game/data/feature_unlocks.json"
const SETTING := "unlock_all"
const FirstLoop := preload("res://game/story/first_loop.gd")
const ClosingParty := preload("res://game/story/closing_party.gd")
const MET_PATROL := "met-patrol"
const REGISTERED := "ticket-six"
## What a condition may count, and how. Every one of them only ever grows.
const MEASURES := ["reported", "guide_over", "prints", "cards", "rides", "met", "fights", "jobs", "registered", "regions", "party_ready"]

static var _rows: Array[Dictionary] = []


static func rows() -> Array[Dictionary]:
	if _rows.is_empty():
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
		for row: Variant in (read.get("features", []) if read is Dictionary else []):
			if row is Dictionary and row.get("id") is String and row.get("when") is Array: _rows.append(row)
			else: push_error("Feature unlocks: a row of %s is damaged: %s" % [TABLE, row])
		if _rows.is_empty(): push_error("Feature unlocks: %s cannot be read; everything is open." % TABLE)
	return _rows


static func row(id: String) -> Dictionary:
	for entry in rows():
		if entry.id == id: return entry
	return {}


static func fresh() -> Dictionary:
	return {"opened": [], "seen": []}


## The saved field as it is used. A save without it is older than this; a damaged one
## must not take anything away either. One that never reached the island starts new.
static func validated(saved: Variant, started: bool) -> Dictionary:
	if saved == null: return {"all": true} if started else fresh()
	if not saved is Dictionary:
		push_warning("The list of opened features in the save is damaged; everything is open.")
		return {"all": true}
	if saved.get("all") is bool and saved.all: return {"all": true}
	var kept := fresh()
	for key: String in kept:
		for id: Variant in (saved.get(key) if saved.get(key) is Array else []):
			if id is String and not kept[key].has(id): kept[key].append(id)
	return kept


static func everything(progress: Node) -> bool:
	return bool(progress.unlocks.get("all", false)) or bool(progress.settings.get(SETTING, false))


## An unknown id is open: a missing row must never lock a player out.
static func is_open(id: String, progress: Node) -> bool:
	if everything(progress) or (progress.unlocks.get("opened", []) as Array).has(id): return true
	var entry := row(id)
	return entry.is_empty() or holds(entry.when, func(name: String) -> int: return measure(name, progress))


## `count` gives the size of a measure; plain, so tests can walk through a whole game.
static func holds(when: Array, count: Callable) -> bool:
	return when.any(func(group: Dictionary) -> bool:
		return group.keys().all(func(name: String) -> bool: return int(count.call(name)) >= int(group[name])))


static func measure(name: String, progress: Node) -> int:
	match name:
		"reported": return int(progress.photos.has(FirstLoop.REPORT))
		"guide_over": return int(progress.has_seen_lesson(FirstLoop.DONE))
		"prints": return progress.prints.size()
		"cards": return progress.normal_count()
		"rides": return progress.rides.keys().filter(progress.ride_whole).size()
		"met": return int(progress.has_seen_lesson(MET_PATROL))
		"fights": return int(progress.refit.get("fights", 0))
		"jobs": return progress.quests.size() + progress.errands.size()
		"registered": return int(progress.has_seen_lesson(REGISTERED))
		"regions": return maxi(0, progress.arrival_stamps.size() - int(progress.arrival_stamps.has("welcome")))
		"party_ready": return int(ClosingParty.ready(progress))
	push_error("Feature unlocks: nothing counts '%s'" % name)
	return 0


## Rows that have just opened, in the order of the table, now kept as open.
static func note_opened(progress: Node) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if bool(progress.unlocks.get("all", false)): return found
	# With the setting on nothing is news, and nothing becomes news once it is off again.
	var quiet := everything(progress)
	for entry in rows():
		if progress.unlocks.opened.has(entry.id) or not holds(entry.when, func(name: String) -> int: return measure(name, progress)): continue
		progress.unlocks.opened.append(entry.id)
		if quiet: progress.unlocks.seen.append(entry.id)
		else: found.append(entry)
	return found


## Opened during this game and not looked at yet: wears the mark. Things that open
## without a word wear it too when they have a key in the menu.
static func is_new(id: String, progress: Node) -> bool:
	if everything(progress): return false
	return progress.unlocks.opened.has(id) and not progress.unlocks.seen.has(id)


static func note_seen(id: String, progress: Node) -> bool:
	if not is_new(id, progress): return false
	progress.unlocks.seen.append(id)
	return true


## Interaction ids, or their beginnings, that belong to closed rows -> row.
static func shut_points(progress: Node) -> Dictionary:
	var shut := {}
	for entry in rows():
		if not entry.has("points") or is_open(entry.id, progress): continue
		for point: String in entry.points: shut[point] = entry
	return shut
