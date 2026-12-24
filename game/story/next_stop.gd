extends RefCounted
## The one thing worth doing next, for the note under the player's portrait.
## Pure rules over a plain state, so the note, the map and the automatic walk
## can never disagree. It only suggests: nothing here opens or closes anything.
##
## state: region, cards, photos, steps {quest: step}, goals {quest: {point, goal}},
## prints, loop_done (the first trip is over or skipped, FirstLoop), rides (finished), fought, registered (the ticket clerk kept her
## promise), errand (this district's, -1 before it is asked), here (Vector3), place
## (Callable: point id -> Vector3, INF when it is not standing), going (the point
## suggested so far: of equals it stays, so the note does not turn around).
##
## A stop is {"id", "point", "text"}; {} when there is nothing left to suggest.
## The point "patrol" is wherever the nearest clearing machine is.
const Catalog := preload("res://game/core/game_catalog.gd")
const Routes := preload("res://game/core/region_routes.gd")
const Visit := preload("res://game/story/regional_visit.gd")
const Stops := preload("res://game/story/postcard_stops.gd")
const Errands := preload("res://game/story/resident_errands.gd")
const Rides := preload("res://game/rides/ride_catalog.gd")
const Layout := preload("res://game/world/island_layout.gd")
const FirstLoop := preload("res://game/story/first_loop.gd")

const PATROL := "patrol"
## Photographs that open the first gates.
const FIRST_GATE := 6
## The first ride waits until this many: far enough in to be a treat, close
## enough to the gate that it still belongs to the opening.
const RIDE_AT := 5
const WITNESS := "quest-002"
const GUARANTOR := "quest-001"
const WITNESS_GAME := "photo-welcome-game-4"
const EXPLORES := {
	"explore-001": "去花壇擺個表情，拍一張照片",
	"explore-002": "去轉一下展示燈，拍歡迎牌的影子",
	"explore-003": "去長椅借小角的立牌，拍一張合照",
}


## What a request asks for right now, as a place on the island.
static func goal_of(step: Dictionary) -> Dictionary:
	var target := str(step.get("target_id", ""))
	if target.begins_with("photo-welcome-explore-"): target = "explore-%03d" % int(target.trim_prefix("photo-welcome-explore-"))
	return {"point": target, "goal": str(step.get("goal", ""))}


static func pick(state: Dictionary) -> Dictionary:
	if state.region != "welcome": return _in_district(state)
	if not state.photos.has("photo-welcome-story-1"): return _stop("report", "guide", "去導覽亭找票票報到")
	if int(state.cards) < FIRST_GATE: return _opening(state)
	if not state.registered: return _stop("register", "guide", "拍滿六張了，回導覽亭找票票")
	if not _been_out(state.photos): return _gate(state)
	if int(state.steps.get(GUARANTOR, 0)) in [1, 2]: return _errand("guarantor", state.goals.get(GUARANTOR, {}), state)
	return _next_sticker(state)


# --- From the first report to the first gate ------------------------------------------

static func _opening(state: Dictionary) -> Dictionary:
	if FirstLoop.leading(state):
		if not FirstLoop.has_picture(state): return _stop("play", FirstLoop.GAME, "去湧泉池玩「%s」，過關就有照片" % Catalog.find(FirstLoop.GAME).name)
		return _stop("print", "booth:plaza", "去廣場的拍貼機，把照片印成拍貼")
	var witness := int(state.steps.get(WITNESS, 0))
	if witness == 0 and int(state.prints) > 0 and not state.fought: return _fight()
	if witness == 0: return _stop("witness", WITNESS, "去廣播亭找阿浪，他在找人幫忙")
	if witness < 3 and not state.photos.has(WITNESS_GAME): return _errand("witness", state.goals.get(WITNESS, {}), state)
	if int(state.prints) == 0: return _stop("print", "booth:plaza", "去廣場的拍貼機，印一張自己的拍貼")
	if not state.fought: return _fight()
	if int(state.cards) < RIDE_AT: return _next_sticker(state)
	if int(state.rides) == 0:
		var ride := _nearest(Rides.in_zone("welcome").map(func(id: String) -> String: return "ride:" + id), state)
		if not ride.is_empty(): return _stop("ride", ride, "去搭%s，車上會幫你拍四張照片" % Rides.ROWS[ride.trim_prefix("ride:")].name)
	var guarantor := int(state.steps.get(GUARANTOR, 0))
	if guarantor == 0: return _stop("guarantor", GUARANTOR, "去拱門左邊找小角，他在找保人")
	if guarantor == 1: return _errand("guarantor", state.goals.get(GUARANTOR, {}), state)
	return _next_sticker(state)


static func _fight() -> Dictionary:
	return _stop("fight", PATROL, "去打附近的機器，趁它站不穩拍一張，會拿到底片")


## A request under way, in its own words. Without a place to go it is no use here.
static func _errand(id: String, goal: Dictionary, state: Dictionary) -> Dictionary:
	if str(goal.get("point", "")).is_empty(): return _next_sticker(state)
	return _stop(id, str(goal.point), str(goal.goal).trim_suffix("。"))


static func _gate(state: Dictionary) -> Dictionary:
	var best := ""
	var gap := INF
	for region: String in Layout.gate_regions():
		if Routes.threshold(region) > int(state.cards) or Routes.counts_down(region): continue
		var away: float = Layout.gate_point(region).distance_to(state.here)
		if away < gap:
			gap = away
			best = region
	return {} if best.is_empty() else _stop("gate", "gate:" + best, "%s的門開了，走過去看看" % Routes.title(best))


## A photograph from any other district means the player has been through a gate.
static func _been_out(photos: Dictionary) -> bool:
	for region: String in Routes.ORDER:
		if region != "welcome" and photos.has(Visit.photo_id(region)): return true
	return photos.keys().any(func(id: String) -> bool: return id.contains("-game-") and not id.begins_with("photo-welcome"))


# --- After that -------------------------------------------------------------------------

## First the person who runs the place, then whatever they ask, then the games.
static func _in_district(state: Dictionary) -> Dictionary:
	var region: String = state.region
	var greeting := Visit.photo_id(region)
	if not greeting.is_empty() and not state.photos.has(greeting) and int(state.cards) >= Routes.threshold(region):
		var stop := Stops.lookup(greeting)
		if stop.is_empty(): return _stop("host", Visit.point_id(region), "去找%s，拍報到的合照" % Visit.host_name(region))
		return _stop("host", str(stop.anchor), "去%s找%s，拍報到的合照" % [stop.spot, Visit.host_name(region)])
	if Errands.has(region) and not state.photos.has(Errands.photo_id(region)) and int(state.get("errand", -1)) < 0:
		return _stop("asked", Visit.point_id(region), "再去找%s，他有事要你幫忙" % Visit.host_name(region))
	return _next_sticker(state)


## The nearest thing here that has not given its photograph yet.
static func _next_sticker(state: Dictionary) -> Dictionary:
	var open := {}
	if state.region == "welcome":
		for id: String in EXPLORES:
			if not state.photos.has("photo-welcome-explore-%d" % int(id.trim_prefix("explore-"))): open[id] = EXPLORES[id]
	for game: Dictionary in Catalog.definitions(state.region):
		if not state.photos.has(str(Catalog.identity(game.id).photo_id)): open[game.id] = "去玩「%s」" % game.name
	var point := _nearest(open.keys(), state)
	if point.is_empty(): return {}
	var text: String = open[point]
	var missing := _until_next_gate(int(state.cards))
	return _stop("sticker", point, "%s，再拍 %d 張就會開新的門" % [text, missing] if missing > 0 else text)


static func _until_next_gate(cards: int) -> int:
	var missing := 0
	for region: String in Routes.ORDER:
		var short := Routes.threshold(region) - cards
		if short > 0 and (missing == 0 or short < missing): missing = short
	return missing


static func _nearest(points: Array, state: Dictionary) -> String:
	if points.has(state.going): return state.going
	var best := ""
	var gap := INF
	for point: String in points:
		var at: Vector3 = state.place.call(point)
		var away: float = at.distance_to(state.here) if at.is_finite() else INF
		if away < gap:
			gap = away
			best = point
	return best


static func _stop(id: String, point: String, text: String) -> Dictionary:
	return {"id": id, "point": point, "text": text}
