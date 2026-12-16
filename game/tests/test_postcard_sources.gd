extends SceneTree
## Exercise the authored interactions independently of the UI and the renderer.
## Integration checks in review/postcard_route also resolve the 3-D anchors.
const Stops = preload("res://game/story/postcard_stops.gd")
const Take = preload("res://game/story/postcard_take.gd")
const Visit = preload("res://game/story/regional_visit.gd")
const Errands = preload("res://game/story/resident_errands.gd")
const Routes = preload("res://game/core/region_routes.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const Pages = preload("res://game/story/script_pages.gd")
const Save = preload("res://game/core/progress.gd")
var failures := 0


func _init() -> void:
	var save := Save.new()
	var reach := {}
	var total := 0
	var actions := {}
	for region in Save.ZONES:
		check(total >= Routes.threshold(region), "can reach " + region)
		var sources := {}
		for game in Catalog.definitions(region):
			check(not str(game.instructions).is_empty() and not str(game.mode).is_empty(), "game " + game.id)
			sources[Catalog.identity(game.id).photo_id] = true
		check(sources.size() == 12, "twelve regular games per district")
		if region == "welcome":
			for suffix in ["explore-1", "explore-2", "explore-3", "story-1", "quest-1", "quest-2"]:
				sources["photo-welcome-" + suffix] = true
		else:
			var greeting := Visit.entry(region)
			check(not greeting.is_empty() and not Visit.lines(region).is_empty() and not Pages.page(greeting.id).is_empty(), "story and page " + region)
			sources[greeting.id] = true
			if Errands.has(region):
				sources[Errands.photo_id(region)] = true
			for stop in Stops.for_region(region):
				check(Stops.at(stop.anchor) == stop and Stops.lookup(stop.id) == stop, "landmark is unique " + stop.id)
				check(not reach.has(stop.anchor) and not stop.spot.is_empty() and not stop.instructions.is_empty(), stop.anchor)
				reach[stop.anchor] = true
				if stop.kind == "quest":
					check(stop.steps.size() == 3, stop.title)
				for beat in stop.steps:
					actions[beat.mode] = true
				_play(stop, false)
				_play(stop, true)
				sources[stop.id] = true
		for kind in {"game":12, "explore":3, "story":1, "quest":2}:
			var slots: int = {"game":12, "explore":3, "story":1, "quest":2}[kind]
			for i in range(1, slots + 1):
				var id := "photo-%s-%s-%d" % [region, kind, i]
				check(sources.has(id) and save._is_canonical_normal_photo(id, region), "missing " + id)
				check(not save._is_canonical_normal_photo(id, "other"), "counts only in its own region")
		check(sources.size() == 18, "exactly 18 sources " + region)
		save.photos.merge(sources)
		check(save.normal_count_for_zone(region) == 18, "18 normal photos " + region)
		total += sources.size()
	check(reach.size() == 47 and actions.size() == Take.BEATS.size(), "all 47 landmarks and all mechanics")
	for invalid in ["", "photo-candy-quest-0", "photo-sky-explore-4", "photo-sky-explore-01", "photo-hotel-quest-3", "photo-hotel-story-2", "photo-theatre-game-1", "photo-welcome-devil-3", "photo-cinema-explore-2/"]:
		save.photos[invalid] = {}
	check(total == 180 and Routes.threshold("theatre") == 180 and save.normal_count() == 180, "exactly 180, no out-of-band keys")
	save.photos.erase("photo-cinema-quest-2")
	check(save.normal_count() == 179 and save.normal_count() < Routes.threshold("theatre"), "the last photo matters")
	save.free()
	var credits := Take.new(Stops.lookup("photo-cinema-explore-3"))
	credits.press("  \n\t ")
	check(credits.caption.ends_with(Take.DEFAULT_CREDIT), "blank guest credit has a printable default")
	var drawing := Take.new(Stops.lookup("photo-garden-explore-3"))
	for i in 500:
		drawing.draw_to(Vector2(0.25 + (i % 20) * 0.02, 0.5))
	check(drawing.trail.size() <= Take.MAX_TRAIL and drawing.press(), "a long trace has bounded storage")
	if failures == 0:
		print("PASS: 180 normal sources, 47 landmarks, ten districts and replayable actions")
	quit(1 if failures else 0)


func _play(stop: Dictionary, manual: bool) -> void:
	var take := Take.new(stop, manual)
	for beat in stop.steps:
		var start := take.step
		check(take.mode() in Take.BEATS and not beat.prompt.is_empty(), stop.id)
		match take.mode():
			"align", "catch":
				check(not take.press(), "no credit outside target")
				if take.aiming():
					for turn in absi(take.offset):
						take.move(Vector2i(-signi(take.offset), 0))
				else:
					take.time = 0.85
			"pick":
				if beat.target >= 0:
					take.selection = posmod(beat.target + 1, beat.options.size())
					check(not take.press(), "rejects wrong selection")
					take.selection = beat.target
			"sequence":
				take.selection = posmod(beat.order[0] + 1, beat.options.size())
				check(not take.press() and take.count == 0, "rejects wrong beat")
				for i in beat.order.size():
					take.selection = beat.order[i]
					if i < beat.order.size() - 1:
						check(not take.press(), "needs complete sequence")
			"pump":
				for i in beat.presses - 1:
					check(not take.press(), "needs all strokes")
			"stack":
				take.press()
				take.press()
				take.selection = 2
				check(not take.press() and take.blocks.size() == 2, "rejects overlapping blocks")
				take.selection = 1
			"trail":
				check(not take.press(), "no blank drawing")
				take.move(Vector2i.RIGHT)
		check(take.press() and take.step == start + 1, stop.id + " " + beat.mode)
	check(take.done() and not take.press(), "one shutter for " + stop.id)


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
