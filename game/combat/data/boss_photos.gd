extends RefCounted
## The picture a won boss fight leaves in the album: one per boss, on the page of
## his district. It is a photo, not a card, so it never counts toward a total.

const Encounters = preload("res://game/combat/data/encounters.gd")
const Enemies = preload("res://game/combat/data/enemies.gd")
const PREFIX := "photo-boss-"


## "" for anybody who is not one of the bosses.
static func id_of(boss: String) -> String:
	return PREFIX + boss if Encounters.TABLE.has("boss_" + boss) else ""


static func boss_of(photo_id: String) -> String:
	var boss := photo_id.trim_prefix(PREFIX) if photo_id.begins_with(PREFIX) else ""
	return boss if not id_of(boss).is_empty() else ""


static func region_of(boss: String) -> String:
	return str(Encounters.TABLE.get("boss_" + boss, {}).get("region", ""))


static func title(boss: String) -> String:
	return "打贏%s的那一刻" % Enemies.body(boss).name


## The bosses of one district whose picture has been taken, as album lines.
static func entries(region: String, photos: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for id: String in Encounters.TABLE:
		var row: Dictionary = Encounters.TABLE[id]
		if not row.has("boss") or row.region != region or not photos.has(id_of(row.boss)): continue
		found.append({"id": id_of(row.boss), "boss": str(row.boss), "title": title(row.boss),
			"instructions": "這是你打贏%s的時候拍到的。你再打贏一次，就會換成新的照片。這張不會算進拍貼數。" % Enemies.body(row.boss).name})
	return found


## The tall piece with both of them in it. `middle` comes from the save, so it may be anything.
static func sticker(picture: Image, middle: Variant) -> Image:
	var at := clampf(float(middle), 0.0, 1.0) if typeof(middle) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(middle)) else 0.5
	var wide := mini(picture.get_width(), roundi(picture.get_height() * 0.8))
	return picture.get_region(Rect2i(clampi(roundi(at * picture.get_width() - wide * 0.5), 0, picture.get_width() - wide), 0, wide, picture.get_height()))
