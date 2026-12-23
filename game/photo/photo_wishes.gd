extends RefCounted
## The one photo each resident would like to have. A wish names what has to be in
## the picture or on the print (who, where, day or night, a stamp, a lamp...);
## nothing about it is judged. Texts and needs live in photo_wishes.json, what the
## player has done about them in Progress.wishes.
const DATA := "res://game/data/photo_wishes.json"
const Stamps := preload("res://game/photo/stamp_book.gd")
const Poses := preload("res://game/photo/pose_book.gd")
const Sheet := preload("res://game/photo/print_sheet.gd")
const Rides := preload("res://game/rides/ride_catalog.gd")
const Residents := preload("res://game/world/residents.gd")
const ASKED := 1
const DONE := 2
const COINS := 60
const NEEDS := ["with", "zone", "phase", "pose", "ride", "stamp", "light", "pen", "border"]
const PHASES := {"noon": "白天", "night": "晚上"}

static var _table: Dictionary = {}


static func table() -> Dictionary:
	if _table.is_empty():
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if read is Dictionary: _table = read
		else: push_error("Photo wishes could not be read: " + DATA)
	return _table


## Does this print, or a draft of one, have what `key` of a wish asks for?
static func has(key: String, wanted: Variant, print_row: Dictionary) -> bool:
	match key:
		"with": return (wanted as Array).all(func(person: String) -> bool: return person in print_row.get("who", []))
		"ride": return str(print_row.get("source", "")) == "ride:" + str(wanted)
		"stamp": return (print_row.get("stamps", []) as Array).any(func(id: Variant) -> bool: return Stamps.zone_of_stamp(int(id)) == str(wanted))
		"light": return int(print_row.get("light", 0)) == int(wanted)
		"pen": return print_row.get("pen", false) == true
	return str(print_row.get(key, "")) == str(wanted)


static func fits(person: String, print_row: Dictionary) -> bool:
	var need: Dictionary = table().get(person, {}).get("need", {})
	return not need.is_empty() and need.keys().all(func(key: String) -> bool: return has(key, need[key], print_row))


## Newest print in the album that somebody wished for, or {}.
static func match_in(person: String, prints: Array) -> Dictionary:
	for index in range(prints.size() - 1, -1, -1):
		if fits(person, prints[index]): return prints[index]
	return {}


## One part of a wish, as a player would say it.
static func words(key: String, wanted: Variant) -> String:
	match key:
		"with": return "拍到" + "跟".join((wanted as Array).map(func(person: String) -> String: return str(Residents.table().people.get(person, {}).get("name", ""))))
		"zone": return "在%s拍" % Stamps.ZONES[wanted].name
		"phase": return "%s拍" % PHASES.get(wanted, "")
		"pose": return "擺「%s」" % Poses.POSES[wanted][0]
		"ride": return "搭%s拍" % Rides.ROWS[wanted].name
		"stamp": return "貼%s的印章" % Stamps.ZONES[wanted].name
		"light": return "燈光用「%s」" % Sheet.LIGHTS[int(wanted)][0]
		"pen": return "用筆畫一下"
		"border": return "外框用%s的" % Stamps.ZONES[wanted].name
	return ""


## The open wish this draft is closest to: {person, name, parts: [[words, met]]}.
## `only` limits which parts count as progress, for a camera that knows no stamps.
static func closest(asked: Dictionary, draft: Dictionary) -> Dictionary:
	var best := {}
	var share := 0.0
	for person: String in asked:
		if int(asked[person].get("stage", 0)) != ASKED: continue
		var need: Dictionary = table().get(person, {}).get("need", {})
		var parts := []
		var met := 0
		for key: String in NEEDS:
			if not need.has(key): continue
			var there := has(key, need[key], draft)
			met += int(there)
			parts.append([words(key, need[key]), there])
		if parts.is_empty() or met == 0: continue
		var now := float(met) / parts.size()
		if now > share:
			share = now
			best = {"person": person, "name": str(Residents.table().people.get(person, {}).get("name", "")), "parts": parts}
	return best


static func line(found: Dictionary) -> String:
	if found.is_empty(): return ""
	return "%s想要的：" % found.name + "　".join(found.parts.map(func(part: Array) -> String: return ("✓" if part[1] else "·") + str(part[0])))
