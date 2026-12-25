extends RefCounted
## What the save keeps about the player's own stickers and the rides: read and
## repaired here, stored by Progress. Prints are the player's work, so nothing in
## the game throws one away; at the cap the machine asks which to swap.
const MAX_PRINTS := 120
const MAX_TEXT := 260


## Places in `prints` whose picture is still on the disk, in the order they were printed.
static func kept(prints: Array) -> Array[int]:
	var there: Array[int] = []
	for index in prints.size():
		if FileAccess.file_exists(str(prints[index].get("frame", ""))): there.append(index)
	return there


static func valid_prints(value: Variant) -> Array:
	var kept := []
	if not value is Array: return kept
	for row: Variant in value:
		if kept.size() >= MAX_PRINTS: break
		if not row is Dictionary: continue
		var clean := {}
		for key: String in ["frame", "zone", "title", "source"]:
			if typeof(row.get(key)) == TYPE_STRING and (row[key] as String).length() <= MAX_TEXT: clean[key] = row[key]
		if clean.size() < 4: continue
		clean["foil"] = _yes(row.get("foil"))
		clean["guest"] = _yes(row.get("guest"))
		# What the residents' wishes look at; older prints simply do not have it.
		for key: String in ["phase", "pose", "border", "extra"]:
			if typeof(row.get(key)) == TYPE_STRING and (row[key] as String).length() <= 32: clean[key] = row[key]
		clean["pen"] = _yes(row.get("pen"))
		var light: Variant = row.get("light", 0)
		clean["light"] = clampi(int(light), 0, 9) if typeof(light) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(light)) else 0
		var who: Variant = row.get("who", [])
		clean["who"] = who.filter(func(one: Variant) -> bool: return typeof(one) == TYPE_STRING and (one as String).length() <= 32).slice(0, 8) if who is Array else []
		var stamps: Variant = row.get("stamps", [])
		clean["stamps"] = stamps.filter(func(one: Variant) -> bool: return typeof(one) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(one))).map(func(one: Variant) -> int: return int(one)).slice(0, 40) if stamps is Array else []
		kept.append(clean)
	return kept


## ride id -> {"rides": times ridden, "pasted": its sticker is on it, "guest": seen}
static func valid_rides(value: Variant) -> Dictionary:
	var kept := {}
	if not value is Dictionary: return kept
	for id: Variant in value:
		var row: Variant = value[id]
		if typeof(id) != TYPE_STRING or not row is Dictionary or kept.size() >= 64: continue
		var times: Variant = row.get("rides", 0)
		if typeof(times) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(times)): times = 0
		kept[id] = {"rides": clampi(int(times), 0, 9999), "pasted": _yes(row.get("pasted")), "guest": _yes(row.get("guest"))}
	return kept


## person -> {"stage": 1 asked, 2 has the photo; "frame": which one}
static func valid_wishes(value: Variant) -> Dictionary:
	var kept := {}
	if not value is Dictionary: return kept
	for person: Variant in value:
		var row: Variant = value[person]
		if typeof(person) != TYPE_STRING or not row is Dictionary or kept.size() >= 64: continue
		var stage: Variant = row.get("stage", 0)
		if typeof(stage) not in [TYPE_INT, TYPE_FLOAT] or float(stage) not in [1.0, 2.0]: continue
		var frame: Variant = row.get("frame", "")
		kept[person] = {"stage": int(stage), "frame": frame if typeof(frame) == TYPE_STRING and (frame as String).length() <= MAX_TEXT else ""}
	return kept


## Only a real true: comparing a stray number or text with one is a script error.
static func _yes(value: Variant) -> bool:
	return value is bool and value
