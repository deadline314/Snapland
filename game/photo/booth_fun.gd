extends RefCounted
## What may happen in a sticker machine besides four plain pictures: the machine
## calls out a tiny story, somebody who came back runs into a picture, and the
## last picture stays behind the curtain until it is printed. Texts live in
## booth_fun.json. Nothing here is saved on its own: what has happened is read
## from the prints the player kept.
const DATA := "res://game/data/booth_fun.json"
const ART := "res://assets/ui/photo/extra_%s.webp"
const PLACE_ART := "res://assets/world/photo/extra_%s.webp"
## Which of the four pictures stays covered.
const COVERED := 3

static var _table: Dictionary = {}


static func table() -> Dictionary:
	if _table.is_empty():
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if read is Dictionary: _table = read
		else: push_error("Booth stories could not be read: " + DATA)
	return _table


## The machine of every zone has its own story: {title, beats: four of {call, pose, right, wrong}}.
static func story(zone: String) -> Dictionary:
	var all: Dictionary = table().get("stories", {})
	return all.get(zone, all.get("welcome", {}))


static func told(zone: String, prints: Array) -> bool:
	return prints.any(func(row: Dictionary) -> bool: return str(row.get("source", "")) == "story:" + zone)


static func extra(id: String) -> Dictionary:
	return table().get("extras", {}).get(id, {})


## The odd guests on prints the player kept, in the order of the table.
static func found(prints: Array) -> Array[String]:
	var here: Array[String] = []
	for id: String in table().get("extras", {}):
		if prints.any(func(row: Dictionary) -> bool: return str(row.get("extra", "")) == id): here.append(id)
	return here


## A new one every time, until the player has them all.
static func next_extra(prints: Array, dice: RandomNumberGenerator) -> String:
	var all: Array = table().get("extras", {}).keys()
	var had := found(prints)
	return _pick(all.filter(func(id: String) -> bool: return id not in had), all, dice)


## Whoever has not been in a picture with the player yet comes first.
static func next_visitor(back: Array, prints: Array, dice: RandomNumberGenerator) -> String:
	var met := {}
	for row: Dictionary in prints:
		for who: Variant in row.get("who", []): met[str(who)] = true
	return _pick(back.filter(func(id: String) -> bool: return not met.has(id)), back, dice)


static func _pick(fresh: Array, all: Array, dice: RandomNumberGenerator) -> String:
	var from := fresh if not fresh.is_empty() else all
	return "" if from.is_empty() else str(from[dice.randi_range(0, from.size() - 1)])


## One of the lines of a kind; the same person always says the same one.
static func line(kind: String, who: String) -> String:
	var lines: Array = table().get("remarks", {}).get(kind, [])
	return "" if lines.is_empty() else str(lines[absi(hash(who)) % lines.size()])


## What somebody walking by says about the picture they are in, or "".
static func about_us(who: String, prints: Array) -> String:
	return line("again", who) if prints.any(func(row: Dictionary) -> bool: return who in row.get("who", [])) else ""


## What anybody says about the newest odd picture or story on the wall, or "".
static func about_wall(who: String, prints: Array) -> String:
	for index in range(prints.size() - 1, -1, -1):
		var row: Dictionary = prints[index]
		var guest := extra(str(row.get("extra", "")))
		if not guest.is_empty(): return str(guest.seen)
		if str(row.get("source", "")).begins_with("story:"): return line("story", who) % str(row.title)
	return ""
