extends RefCounted
## The park's films as data: the opening and the first look at every district.
## game/data/cutscenes.json holds them; CutscenePlayer shows them. A new district
## needs a row here and nothing else.
##
## films: {id: film}. An id is "opening", "arrival:<region>" or "ending:<what>". A film has
##   region: the district whose origin its places are measured from ("welcome" is
##     the island's own metres).
##   shots: one row per shot, shown in turn.
##   ends: "walker" (default) hands the view to the walking camera; "print" does the
##     same and turns the last picture into the district's photograph; "dark" fades
##     out where it is and has no shot that goes home.
##
## A shot:
##   seconds; enter: "cut" (default), "fade" (out of black), "flash" (out of white)
##   look: the spot in the middle of the picture, [x, y, z], or several to pass by
##   yaw, pitch: degrees the lens stands east of south, and above the horizon
##   away: metres from lens to spot; height: metres of picture height there
##     (each a number, or several spread evenly over the shot)
##   ease: "both" (default), "in", "out", "none"
##   around: a ride id; its places are then measured from that ride
##   home: true: the last shot (never in a film that ends "dark"). Its places are measured from the walker, wherever
##     they stand, and it ends exactly on the walking camera
##   still: share of the shot (0..1) that reduced motion shows, default 0.5
##   cues: things that happen, each {"at": seconds (default 0), ...}:
##     phase: "night"...; "" gives the player's own hour back
##     stalls: 0..1 of the light on the names over the stalls: turned down they leave the
##       picture to the district's own machine and ride; it comes up slowly, and back by itself
##     lamps: 0..1 of the island's lamps; walker: whether the player is in sight
##     rides: {id: {power, crowd, clock}} (RideHost.stage); {} is the ride as the save has it
##     gone: [node names] of the park that are not there for the rest of the film
##     cast: [{id, who, at, pose, to, left, shade, lit}] people put in the picture (CutsceneStage);
##       lit: 0..1 of a lamp turned on them
##     pose: {cast id: pose}; leave: [cast ids]
##     firework: {at: [x, y, z], colour: "#rrggbb", kind: peony|ring|willow, rise: metres}
##     music: an AudioDirector context; hush: true stops the music, false lets it in
##     sfx: a sound id
##     say: {who, text, seconds}; title: {text, seconds}: words on a black picture
##     pass: true brings the player's old staff pass up, false puts it away
##     snap: {reveal: [cast ids]}: a photograph is taken; those people are in the
##       print first and in the park afterwards. without: [cast ids] on the screen but
##       not in the print. ask: {text, wait}: the film stands still until the player
##       presses the shutter, or for `wait` seconds
const PATH := "res://game/data/cutscenes.json"
const RideCatalog := preload("res://game/rides/ride_catalog.gd")
const RegionRoutes := preload("res://game/core/region_routes.gd")
const DistrictSites := preload("res://game/world/district_sites.gd")
const OPENING := "opening"
const ARRIVAL := "arrival:"
## What the outside looks like at the end of the staff photograph.
const PIER := "ending:pier"
## The park at night behind the stickers and the names (credits_roll.gd sets its length).
const CREDITS := "ending:credits"
const ENTERS := ["cut", "fade", "flash"]
const EASES := ["both", "in", "out", "none"]
const ENDS := ["walker", "print", "dark"]
const CUES := ["at", "phase", "lamps", "walker", "rides", "gone", "cast", "pose", "leave", "stalls", "firework", "music", "hush", "sfx", "say", "title", "pass", "snap"]
const SHOT := ["note", "seconds", "enter", "look", "yaw", "pitch", "away", "height", "ease", "around", "home", "still", "cues"]
## Characters somebody reads in a second, and the time to notice a line at all.
const READING := 7.0
const NOTICE := 0.5

static var _films: Dictionary = {}


static func films() -> Dictionary:
	if _films.is_empty():
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if read is Dictionary and read.get("films") is Dictionary: _films = read.films
		else: push_error("The films could not be read: " + PATH)
	return _films


## Show other films than the ones in the park: a draft, or a test's own. {} goes back.
static func use(rows: Dictionary) -> void:
	_films = rows


## The longest a film can stand still for the player to press the shutter.
static func waits(row: Dictionary) -> float:
	var total := 0.0
	for shot: Dictionary in row.shots:
		for cue: Dictionary in shot.get("cues", []): total += float((cue.get("snap", {}) as Dictionary).get("ask", {}).get("wait", 0.0))
	return total


## The film `id`, or {} (with a warning) when it is missing or broken: the game
## then goes on without it.
static func film(id: String) -> Dictionary:
	var row: Variant = films().get(id)
	if not row is Dictionary: return {}
	var faults := check(row)
	if faults.is_empty(): return row
	push_warning("Film '%s' is not shown: %s" % [id, "; ".join(faults)])
	return {}


static func arrival(region: String) -> String:
	return ARRIVAL + region


static func seconds(row: Dictionary) -> float:
	var total := 0.0
	for shot: Dictionary in row.shots: total += float(shot.seconds)
	return total


## Every ride a film shows, in the order they come up.
static func rides(row: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for shot: Dictionary in row.shots:
		var named: Array = [str(shot.around)] if shot.has("around") else []
		for cue: Dictionary in shot.get("cues", []): named.append_array((cue.get("rides", {}) as Dictionary).keys())
		for id: String in named:
			if id not in found: found.append(id)
	return found


## Island metres that a shot's places are measured from (a home shot: the walker).
static func origin(row: Dictionary, shot: Dictionary) -> Vector3:
	if shot.has("around"):
		var ride: Dictionary = RideCatalog.ROWS[shot.around]
		return Vector3(ride.at.x, float(ride.get("y", 0.0)), ride.at.y)
	var region := str(row.get("region", "welcome"))
	return DistrictSites.origin(region) if DistrictSites.has(region) else Vector3.ZERO


static func spot(from: Array) -> Vector3:
	return Vector3(from[0], from[1], from[2])


## What is wrong with a film, in words; empty when it can be shown.
static func check(row: Dictionary) -> PackedStringArray:
	var faults := PackedStringArray()
	if not RegionRoutes.supports(str(row.get("region", "welcome"))): faults.append("unknown region")
	if str(row.get("ends", "walker")) not in ENDS: faults.append("unknown ending")
	if not row.get("shots") is Array or (row.shots as Array).is_empty():
		faults.append("no shots")
		return faults
	for index: int in row.shots.size():
		if not row.shots[index] is Dictionary:
			faults.append("shot %d is not a row" % index)
			continue
		for fault in _check_shot(row.shots[index], index == row.shots.size() - 1 and str(row.get("ends", "walker")) != "dark"): faults.append("shot %d: %s" % [index, fault])
	return faults


static func _check_shot(shot: Dictionary, goes_home: bool) -> PackedStringArray:
	var faults := PackedStringArray()
	for key: String in shot:
		if key not in SHOT: faults.append("unknown '%s'" % key)
	if not _number(shot.get("seconds")) or float(shot.seconds) <= 0.0: faults.append("no seconds")
	if str(shot.get("enter", "cut")) not in ENTERS: faults.append("unknown entrance")
	if str(shot.get("ease", "both")) not in EASES: faults.append("unknown ease")
	if shot.has("around") and not RideCatalog.ROWS.has(shot.around): faults.append("unknown ride")
	if bool(shot.get("home", false)) != goes_home: faults.append("only the last shot goes home, and it must")
	if places(shot.get("look")).is_empty(): faults.append("nothing to look at")
	for key: String in ["yaw", "pitch", "away", "height"]:
		var values: Variant = shot.get(key)
		if not _number(values) and not (values is Array and not values.is_empty() and values.all(_number)): faults.append("no %s" % key)
	if not shot.get("cues", []) is Array: return faults
	for cue: Variant in shot.get("cues", []):
		if cue is Dictionary: faults.append_array(_check_cue(cue, float(shot.get("seconds", 0.0))))
		else: faults.append("a cue is not a row")
	return faults


static func _check_cue(cue: Dictionary, length: float) -> PackedStringArray:
	var faults := PackedStringArray()
	for key: String in cue:
		if key not in CUES: faults.append("unknown cue '%s'" % key)
	var at := float(cue.get("at", 0.0))
	if at < 0.0 or at >= length: faults.append("a cue at %.1f s is outside the shot" % at)
	if cue.has("stalls") and (not _number(cue.stalls) or float(cue.stalls) < 0.0 or float(cue.stalls) > 1.0): faults.append("the stalls need a share from 0 to 1")
	for id: String in cue.get("rides", {}):
		if not RideCatalog.ROWS.has(id): faults.append("unknown ride '%s'" % id)
	for actor: Dictionary in cue.get("cast", []):
		if not actor.has("id") or not actor.has("who") or places(actor.get("at")).is_empty(): faults.append("somebody without id, who or at")
	if (cue.get("snap", {}) as Dictionary).has("ask"):
		var ask: Dictionary = cue.snap.ask
		if str(ask.get("text", "")).is_empty() or float(ask.get("wait", 0.0)) < 1.0 or float(ask.get("wait", 0.0)) > 10.0: faults.append("a press without words, or without an end to the wait")
	if cue.has("firework") and places(cue.firework.get("at")).is_empty(): faults.append("a firework without a place")
	for key: String in ["say", "title"]:
		if not cue.has(key): continue
		var line: Dictionary = cue[key]
		if str(line.get("text", "")).is_empty(): faults.append("an empty line")
		elif float(line.get("seconds", 0.0)) < reading_time(str(line.text)): faults.append("too little time to read '%s'" % line.text)
	return faults


static func reading_time(text: String) -> float:
	return NOTICE + text.length() / READING


## One [x, y, z] or a list of them, as a list.
static func places(value: Variant) -> Array:
	if not value is Array or value.is_empty(): return []
	var rows: Array = value if value[0] is Array else [value]
	for row: Variant in rows:
		if not row is Array or row.size() != 3 or not row.all(_number): return []
	return rows


static func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))
