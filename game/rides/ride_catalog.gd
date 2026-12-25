extends RefCounted
## Every ride in the park, one row each. RideHost places them; the map, the
## sticker machine and the story of who was left aboard read the same rows.
## Edit a row to move or retune a ride; nothing else lists them.
##
## - zone: whose stamps and backdrops its photos take ("welcome" for the pier).
## - at, y, yaw: where the machine stands on the island (x/z metres).
## - radius: the paved circle. block: colliders (x, z, w, d) round `at`.
## - gate, booth: boarding spot and sticker machine, from `at`.
## - sound: its loop in assets/audio/ambience/rides (tools/audio/rides.py).
## - rig, skin, course: the machine; boards and sets: its painted sheets.
## - height, aim: the picture while riding, metres in view and what it centres on.
## - wide: the second photo, taken from afar so it shows which ride this is: where
##   the lens stands and looks, from `at`, and its angle. still: the same with the
##   machine at its platform, where reduced motion keeps it.
## - guest: the empty seat that turns out not to be empty; person: who sat there.
## - landmark: stays in sight from far away, asleep or not.
const ART := "res://assets/world/rides/%s.webp"

const RIGS := {
	"swinger": preload("res://game/rides/rigs/swinger.gd"), "ship": preload("res://game/rides/rigs/pendulum_ship.gd"),
	"cups": preload("res://game/rides/rigs/cups.gd"), "octopus": preload("res://game/rides/rigs/octopus.gd"),
	"carousel": preload("res://game/rides/rigs/carousel.gd"), "tower": preload("res://game/rides/rigs/tower.gd"),
	"coaster": preload("res://game/rides/rigs/coaster.gd"), "wheel": preload("res://game/rides/rigs/wheel.gd"),
	"set_train": preload("res://game/rides/rigs/set_train.gd"),
}

## The pier coaster in the pier's own metres: out of the station, up the north
## side over the beach, down along the deck, a loop, and home round the head.
const BAY_COURSE := {
	"points": [
		Vector3(-8.6, 1.0, 8), Vector3(-8.6, 1.0, 3), Vector3(-8.6, 1.3, -2), Vector3(-8.6, 4.6, -8), Vector3(-8.4, 8.2, -13.5),
		Vector3(-5.5, 9.4, -17), Vector3(0, 9.3, -18.2), Vector3(5.5, 8.4, -16.8), Vector3(9.6, 4.6, -12.2), Vector3(11.6, 1.5, -6),
		# A round loop, low enough to be fast at its top and wide enough to pass itself.
		Vector3(11.7, 1.3, -0.2), Vector3(12.22, 2.67, 2.18), Vector3(12.73, 5.42, 2.18), Vector3(13.25, 6.8, -0.2), Vector3(13.77, 5.43, -2.58), Vector3(14.28, 2.67, -2.58), Vector3(14.8, 1.3, -0.2),
		Vector3(13.8, 1.5, 7.4), Vector3(10.2, 2.4, 12.4), Vector3(5.2, 2.8, 15), Vector3(0, 2.3, 16), Vector3(-4.6, 2.3, 16),
		Vector3(-7.7, 1.7, 14.2), Vector3(-8.6, 1.05, 11),
	],
	"station": 8.0, "lift": 5, "chain": 3.4, "drag": 0.82, "limit": 13.0, "cars": 4, "gauge": 1.1, "ground": -0.7,
	"keep_off": [Rect2(1, -24, 6.5, 13)], "paint": Color("#e4dcc8"), "rail": Color("#a8322a"), "car": Color("#b5352b"),
	"flash": [0.38, 0.524, 0.72, 0.86],
}
## The studio tram: flat, slow, past four painted sets.
const TRAM_COURSE := {
	"points": [
		Vector3(-6, 0.35, 3.0), Vector3(-2, 0.35, 3.3), Vector3(2.5, 0.35, 3.2), Vector3(6.2, 0.5, 2.0), Vector3(7.0, 0.8, -0.8),
		Vector3(4.6, 1.2, -2.8), Vector3(1.6, 1.0, -1.8), Vector3(-1.6, 0.8, -1.4), Vector3(-4.4, 1.1, -2.9), Vector3(-7.2, 0.7, -1.4), Vector3(-7.6, 0.4, 1.4),
	],
	"station": 5.0, "chain": 1.75, "cars": 3, "gauge": 0.9, "ground": 0.0, "paint": Color("#5b6066"), "rail": Color("#c79a3a"),
	"car": Color("#2f4c63"), "flash": [0.28, 0.505, 0.64, 0.82], "glow": Color("#ffd28a"),
	"sets": [Vector3(5.6, -4.6, -14), Vector3(0.4, -4.0, 0), Vector3(-5.0, -4.9, 12), Vector3(0.0, 0.8, 0)],
}

const ROWS := {
	"pier_coaster": {
		"zone": "welcome", "name": "海灣飛車", "sound": "coaster", "rig": "coaster", "course": BAY_COURSE, "at": Vector2(22, 43), "radius": 0.0, "paved": false,
		"gate": Vector3(-5.4, 0.22, 7.4), "booth": Vector3(-5.4, 0.22, 2.6), "block": [Rect2(-9.4, 1.6, 1.7, 8.8)],
		"tint": Color("#ff8a5c"), "height": 13.0, "follow": true, "aim": Vector3(0, 3, 0), "guest": 1, "person": "xiaoyu", "landmark": true,
		# About to shoot up the loop, the beach behind.
		"wide": {"from": Vector3(5, 6, 11.5), "aim": Vector3(11.8, 4, 0.5), "fov": 36.0}, "still": {"from": Vector3(-4.6, 3.4, 0.5), "aim": Vector3(-8.4, 2.4, 8), "fov": 50.0},
	},
	"pier_swing": {
		"zone": "welcome", "name": "飛天鞦韆", "sound": "swing", "rig": "swinger", "sheet": "boards_sea", "at": Vector2(26.4, 44.6), "y": 0.22, "radius": 0.0, "paved": false,
		"gate": Vector3(0, 0, 7.4), "booth": Vector3(-3.4, 0, 7.0), "block": [Rect2(-2.4, -2.4, 4.8, 4.8)],
		"tint": Color("#ffc46b"), "height": 17.0, "aim": Vector3(0, 5.2, 0), "guest": 1, "person": "azheng", "landmark": true,
		# Thrown out over the pier, the sea behind the rail.
		"wide": {"from": Vector3(-5.6, 4.6, -12.5), "aim": Vector3(-0.3, 4.9, 1), "fov": 50.0}, "still": {"from": Vector3(7, 3.2, 9.5), "aim": Vector3(0.8, 4.2, 0), "fov": 52.0},
	},
	"harbor_ship": {
		"zone": "harbor", "name": "海盜船", "sound": "ship", "rig": "ship", "at": Vector2(-102, 61), "radius": 4.0,
		"gate": Vector3(0, 0, 4.4), "booth": Vector3(3.4, 0, 3.6), "block": [Rect2(-3.6, -1.9, 7.2, 3.8)],
		"tint": Color("#ff9a4a"), "height": 16.0, "aim": Vector3(0, 4.6, 0), "guest": 1, "person": "xiuqin", "landmark": true,
		# The bow at its highest, the container yard at its feet.
		"wide": {"from": Vector3(3, 12.2, 10), "aim": Vector3(-1.8, 5.4, -0.6), "fov": 48.0}, "still": {"from": Vector3(-2, 7, 13), "aim": Vector3(0, 4, 0), "fov": 45.0},
	},
	"candy_cups": {
		"zone": "candy", "name": "攪拌杯", "sound": "cups", "rig": "cups", "at": Vector2(154, -53), "radius": 4.5,
		"gate": Vector3(0, 0, 4.9), "booth": Vector3(3.6, 0, 4.0), "block": [Rect2(-3.6, -3.6, 7.2, 7.2)],
		"tint": Color("#ff7ab8"), "height": 11.0, "aim": Vector3(0, 1.0, 0), "guest": 1, "person": "dayuan",
		# The whole vat of cups, the factory's lamps behind.
		"wide": {"from": Vector3(3.2, 5.8, 10.5), "aim": Vector3(-0.3, 1.4, 0), "fov": 46.0}, "still": {"from": Vector3(3.4, 6.6, 9.6), "aim": Vector3(0, 0.9, 0), "fov": 45.0},
	},
	"market_octopus": {
		"zone": "nightmarket", "name": "章魚機", "sound": "octopus", "rig": "octopus", "at": Vector2(-54, -115), "radius": 5.8, "sweep": 6.6,
		"gate": Vector3(0, 0, 7.8), "booth": Vector3(3.6, 0, 7.4), "block": [Rect2(-5.2, -5.2, 10.4, 10.4)],
		"tint": Color("#ff4fc0"), "height": 14.0, "aim": Vector3(0, 2.6, 0), "guest": 8, "person": "xueli",
		# Up on an arm next to the tired face, the neon behind.
		"wide": {"from": Vector3(-3.5, 4.6, 11.5), "aim": Vector3(-2, 3.6, 0), "fov": 52.0}, "still": {"from": Vector3(4, 5, 12.5), "aim": Vector3(1.4, 3, 0), "fov": 52.0},
	},
	"circus_carousel": {
		"zone": "circus", "name": "旋轉木馬", "sound": "carousel", "rig": "carousel", "sheet": "boards_circus", "at": Vector2(113, -158.4), "radius": 4.8,
		"gate": Vector3(0, 0, 5.2), "booth": Vector3(3.6, 0, 4.4), "block": [Rect2(-3.7, -3.7, 7.4, 7.4)],
		"tint": Color("#ff6a5a"), "height": 10.5, "aim": Vector3(0, 1.7, 0), "guest": 1, "person": "xiaoyuan",
		# The striped roof, the ring of mirrors and the horses.
		"wide": {"from": Vector3(-1.8, 5.2, 12), "aim": Vector3(0, 2.9, 0), "fov": 46.0}, "still": {"from": Vector3(5, 4.8, 11), "aim": Vector3(0.4, 2.8, 0), "fov": 47.0},
	},
	"toy_tower": {
		"zone": "toy", "name": "彈簧塔", "sound": "spring", "rig": "tower", "skin": "spring", "at": Vector2(8, -145), "radius": 3.8,
		"gate": Vector3(0, 0, 4.2), "booth": Vector3(3.3, 0, 3.4), "block": [Rect2(-1.9, -4.4, 3.8, 6.3)],
		"tint": Color("#ffd24a"), "height": 15.5, "aim": Vector3(0, 5.0, 0), "guest": 1, "person": "xiaoen", "landmark": true,
		# The clown has just popped, the toy town far below.
		"wide": {"from": Vector3(3.5, 11, 10.5), "aim": Vector3(0.2, 8.7, 0), "fov": 58.0}, "still": {"from": Vector3(5, 3.5, 12.5), "aim": Vector3(0, 5.8, 0), "fov": 55.0},
	},
	"garden_seeds": {
		"zone": "garden", "name": "種子傘", "sound": "seeds", "rig": "tower", "skin": "seed", "at": Vector2(93, 7), "radius": 4.0,
		"gate": Vector3(0, 0, 4.4), "booth": Vector3(3.3, 0, 3.6), "block": [Rect2(-1.9, -1.9, 3.8, 3.8)],
		"tint": Color("#9fe870"), "height": 15.5, "aim": Vector3(0, 5.0, 0), "guest": 1, "person": "yelaoshi", "landmark": true,
		# Under the parachutes, the greenhouse behind.
		"wide": {"from": Vector3(-7.6, 9.6, 8.8), "aim": Vector3(0.3, 6.9, 0), "fov": 52.0}, "still": {"from": Vector3(4, 3.5, 12), "aim": Vector3(0.3, 4.6, 0), "fov": 50.0},
	},
	"hotel_lift": {
		"zone": "hotel", "name": "故障電梯", "sound": "lift", "rig": "tower", "skin": "lift", "standing": true, "at": Vector2(7, 84), "radius": 4.0,
		"gate": Vector3(0, 0, 4.4), "booth": Vector3(3.3, 0, 3.6), "block": [Rect2(-1.9, -1.9, 3.8, 3.8)],
		"tint": Color("#8fe0c0"), "height": 15.5, "aim": Vector3(0, 5.0, 0), "guest": 1, "person": "ade", "landmark": true,
		# The door open on a floor, the hotel's rooms beside it.
		"wide": {"from": Vector3(4.2, 9.6, 11), "aim": Vector3(-0.6, 7.5, 0), "fov": 48.0}, "still": {"from": Vector3(4, 3, 11), "aim": Vector3(0, 3.6, 0), "fov": 50.0},
	},
	"sky_wheel": {
		"zone": "sky", "name": "摩天輪", "sound": "wheel", "rig": "wheel", "at": Vector2(54, 99.5), "radius": 4.5,
		"gate": Vector3(0, 0, 4.9), "booth": Vector3(3.6, 0, 4.0), "block": [Rect2(-4.4, -1.5, 8.8, 3.0)],
		"tint": Color("#8ec8ff"), "height": 21.0, "aim": Vector3(0, 9.0, 0), "guest": 12, "person": "wenbin", "landmark": true,
		# The top of the wheel over the whole park, the old one too.
		"wide": {"from": Vector3(2, 18.2, 11.5), "aim": Vector3(0.2, 12.3, 0), "fov": 50.0}, "still": {"from": Vector3(-3, 3.2, 14), "aim": Vector3(0, 7, 0), "fov": 58.0},
	},
	"cinema_train": {
		"zone": "cinema", "name": "片場列車", "sound": "tram", "rig": "set_train", "course": TRAM_COURSE, "sets": "film_sets", "at": Vector2(46, -146), "radius": 7.5,
		"gate": Vector3(-4.6, 0, 5.4), "booth": Vector3(-0.6, 0, 6.0), "block": [Rect2(-7.0, -5.4, 13.6, 7.0)],
		"tint": Color("#ffd28a"), "height": 11.0, "follow": true, "aim": Vector3(0, 2.0, 0), "guest": 1, "person": "xiaolu",
		# In front of the desert set.
		"wide": {"from": Vector3(3.4, 3, 4.6), "aim": Vector3(4.1, 2.2, -3.5), "fov": 48.0}, "still": {"from": Vector3(-9, 4.5, 10), "aim": Vector3(-4.8, 1.7, 1.5), "fov": 48.0},
	},
}


## The machine for a row, assembled at second 0 of its run.
static func build(id: String) -> Node3D:
	var row: Dictionary = ROWS[id]
	var rig: Node3D = RIGS[row.rig].new()
	rig.name = "Machine"
	for key: String in ["skin", "course"]:
		if row.has(key): rig.set(key, row[key])
	for key: String in ["sheet", "sets"]:
		if row.has(key): rig.set(key, art(str(row[key])))
	rig.assemble()
	return rig


static func art(file: String) -> Texture2D:
	var path := ART % file
	if ResourceLoader.exists(path): return load(path)
	push_warning("Ride art is missing: %s" % path)
	return null


static func in_zone(zone: String) -> Array[String]:
	var found: Array[String] = []
	for id: String in ROWS:
		if ROWS[id].zone == zone: found.append(id)
	return found


## Where a walker stands to board, in island metres.
static func gate_point(id: String) -> Vector3:
	var row: Dictionary = ROWS[id]
	return _placed(row, row.gate) + Vector3(0, 0, 0.35)


static func booth_point(id: String) -> Vector3:
	var row: Dictionary = ROWS[id]
	return _placed(row, row.booth) + Vector3(0, 0, 1.15)


static func _placed(row: Dictionary, local: Vector3) -> Vector3:
	return Vector3(row.at.x, float(row.get("y", 0.0)), row.at.y) + local.rotated(Vector3.UP, deg_to_rad(float(row.get("yaw", 0.0))))


## Planting and clutter stay this far from a gate: the picture looks at it from
## the south, and one tree there hides the ride.
const GATE_CLEAR := 5.0
## A palm further out still reaches up into that view: half width and depth of
## the lane kept open straight south of the gate.
const GATE_LANE := Vector2(3.0, 12.0)
const BOOTH_LANE := Vector2(3.0, 9.0)


## True when a wire strung between two points would cross the air a ride moves through.
static func crossed(from: Vector2, to: Vector2) -> bool:
	for id: String in ROWS:
		var row: Dictionary = ROWS[id]
		if row.radius <= 0.0: continue
		var near := Geometry2D.get_closest_point_to_segment(row.at, from, to)
		if near.distance_to(row.at) < maxf(float(row.radius), float(row.get("sweep", 0.0))) + 0.5: return true
	return false


## True inside the ground a ride keeps clear of trees and other props.
static func claims(point: Vector2, margin := 0.0) -> bool:
	for id: String in ROWS:
		var row: Dictionary = ROWS[id]
		# "sweep" is how far the seats fly past the paving; a tree also needs room for its crown.
		if row.radius > 0.0 and point.distance_to(row.at) < maxf(float(row.radius) + 1.0, float(row.get("sweep", 0.0)) + 1.4) + margin: return true
		if row.radius <= 0.0: continue
		var gate := (row.at as Vector2) + Vector2(row.gate.x, row.gate.z)
		if point.distance_to(gate) < GATE_CLEAR + margin: return true
		if absf(point.x - gate.x) < GATE_LANE.x + margin and point.y > gate.y and point.y < gate.y + GATE_LANE.y + margin: return true
		# Nor may anything stand between the lens and the sticker machine.
		var booth := (row.at as Vector2) + Vector2(row.booth.x, row.booth.z)
		if absf(point.x - booth.x) < BOOTH_LANE.x + margin and point.y > booth.y - 1.0 and point.y < booth.y + BOOTH_LANE.y + margin: return true
	return false
