extends RefCounted
## Fights as data: which arena, which rule, who comes in which wave.
## `rank` orders difficulty; `par` is the time a clean run takes.

const ORDER := ["welcome", "harbor", "candy", "nightmarket", "circus", "toy", "garden", "hotel", "sky", "cinema", "theatre"]
const TABLE := {
	"road_1": {"region": "welcome", "arena": "road", "waves": [["usher"]], "par": 15.0, "first": true},
	"road_2": {"region": "welcome", "arena": "road", "waves": [["usher", "usher"]], "par": 23.0},
	"road_3": {"region": "welcome", "arena": "road", "waves": [["balloon", "usher"], ["sweeper"]], "par": 32.0},
	"harbor_1": {"region": "harbor", "arena": "harbor", "waves": [["usher", "balloon"], ["usher"]], "par": 31.0},
	"harbor_2": {"region": "harbor", "arena": "harbor", "waves": [["sweeper", "usher"], ["usher", "balloon"]], "par": 39.0},
	"candy_1": {"region": "candy", "arena": "candy", "waves": [["sweeper"], ["sweeper", "usher"]], "par": 38.0},
	"candy_2": {"region": "candy", "arena": "candy", "waves": [["swan"], ["usher", "sweeper"]], "par": 41.0},
	"nightmarket_1": {"region": "nightmarket", "arena": "nightmarket", "waves": [["clown", "usher"], ["balloon", "usher"]], "par": 40.0},
	"nightmarket_2": {"region": "nightmarket", "arena": "nightmarket", "waves": [["balloon", "usher", "usher"], ["clown"]], "par": 44.0},
	"circus_1": {"region": "circus", "arena": "circus", "waves": [["clown"], ["clown", "usher"]], "par": 33.0},
	"circus_2": {"region": "circus", "arena": "circus", "waves": [["clown", "clown"], ["sweeper", "clown"]], "par": 50.0},
	"toy_1": {"region": "toy", "arena": "toy", "waves": [["sweeper", "usher"], ["usher", "usher"], ["porter"]], "par": 55.0},
	"toy_2": {"region": "toy", "arena": "toy", "waves": [["usher", "usher", "usher"], ["porter", "balloon"]], "par": 56.0},
	"garden_1": {"region": "garden", "arena": "garden", "waves": [["nurse", "swan"], ["usher", "usher"]], "par": 46.0},
	"garden_2": {"region": "garden", "arena": "garden", "waves": [["choir", "usher", "usher"], ["swan"]], "par": 50.0},
	"hotel_1": {"region": "hotel", "arena": "hotel", "waves": [["nurse", "porter"], ["usher", "usher"]], "par": 54.0},
	"hotel_2": {"region": "hotel", "arena": "hotel", "waves": [["nurse", "usher"], ["porter", "nurse"]], "par": 53.0},
	"sky_1": {"region": "sky", "arena": "sky", "waves": [["balloon", "balloon", "swan"]], "par": 39.0},
	"sky_2": {"region": "sky", "arena": "sky", "waves": [["swan", "clown"], ["balloon", "choir"]], "par": 53.0},
	"cinema_1": {"region": "cinema", "arena": "cinema", "waves": [["choir", "clown"], ["balloon", "usher"]], "par": 50.0},
	"cinema_2": {"region": "cinema", "arena": "cinema", "waves": [["usher", "sweeper"], ["choir", "porter"]], "par": 56.0},
	"theatre_1": {"region": "theatre", "arena": "theatre", "waves": [["choir", "porter"], ["clown", "nurse", "swan"]], "par": 62.0},
	"theatre_2": {"region": "theatre", "arena": "theatre", "waves": [["clown", "clown"], ["porter", "swan"], ["choir", "nurse", "usher"]], "par": 79.0},
	"boss_ringmaster": {"region": "circus", "arena": "circus", "waves": [["ringmaster"]], "par": 74.0, "boss": "ringmaster"},
	"boss_presser": {"region": "toy", "arena": "toy", "waves": [["presser"]], "par": 82.0, "boss": "presser"},
	"boss_director": {"region": "cinema", "arena": "cinema", "waves": [["director"]], "par": 82.0, "boss": "director"},
	"boss_registrar": {"region": "theatre", "arena": "theatre", "waves": [["registrar"]], "par": 107.0, "boss": "registrar"},
}


## Each district's arena rule (see combat_rules.gd). The road has none.
const RULES := {"harbor": "searchlight", "candy": "vats", "nightmarket": "odds", "circus": "mirrors", "toy": "presses", "garden": "flowers", "hotel": "blackout", "sky": "gusts", "cinema": "cues", "theatre": "racks"}


## Enemy toughness grows with how far down the island the district lies.
static func strength(region: String) -> float:
	return 1.1 + 0.1 * float(maxi(0, ORDER.find(region)))


static func get_encounter(id: String) -> Dictionary:
	var row: Dictionary = (TABLE.get(id, {}) as Dictionary).duplicate(true)
	if row.is_empty(): return row
	row["id"] = id
	# A boss brings enough of its own; its arena stands still.
	if not row.has("rule"): row["rule"] = "" if row.has("boss") else str(RULES.get(str(row.region), ""))
	row["strength"] = 1.0 if row.has("boss") or row.get("first", false) else strength(str(row.region))
	return row


static func patrols(region: String) -> Array[String]:
	var list: Array[String] = []
	for id: String in TABLE:
		if TABLE[id].region == region and not TABLE[id].has("boss"): list.append(id)
	return list
