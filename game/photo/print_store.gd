extends RefCounted
## What the save keeps about the player's own stickers and the rides: read and
## repaired here, stored by Progress. Prints are the player's work, so nothing in
## the game throws one away; at the cap the machine asks which to swap.
const MAX_PRINTS := 120
const MAX_TEXT := 260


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


## Only a real true: comparing a stray number or text with one is a script error.
static func _yes(value: Variant) -> bool:
	return value is bool and value
