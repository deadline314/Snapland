extends RefCounted
## Opens the page after a minigame in each of its states and measures it. Shared by
## the headless test and the picture tour, so both look at the same pages.
const Catalog := preload("res://game/core/game_catalog.gd")
const ParkVariety := preload("res://game/core/park_variety.gd")
const HintLine := preload("res://game/ui/hint_line.gd")
const Paper := preload("res://game/ui/paper_ui.gd")
const CalmPicks := preload("res://game/tests/calm_daily_picks.gd")

const ROWS := [{"label": "命中：第 1 環・中心穿環", "amount": 100}, {"label": "連續加分", "amount": 20}, {"label": "回合節奏", "amount": 30}, {"label": "完成獎勵", "amount": 40}, {"label": "準確操作", "amount": 50}, {"label": "失誤", "amount": 0, "count": 1, "progress_only": true}]


## The booth whose round has just ended.
static var booth := "game-009"


## one / two / three / four: a silver medal with that many pictures. full: every note the page
## can carry at once. rows: an early game with a score breakdown. miss: nothing kept.
static func open(main: Node, case: String, thumbs: Array[Image], originals: Array[Image]) -> void:
	var id := booth
	# Enough stickers for every zone's booths to stand among today's picks.
	for filler in 170: Progress.photos["photo-harbor-filler-%d" % filler] = {}
	Progress.daily_bonus = {}
	if case == "full":
		for pick: String in main._daily_picks():
			if bool(main._definition(pick).get("arcade", false)): id = pick
	else:
		# On some days the booth is one of today's picks: its extra line belongs to "full" only.
		CalmPicks.settle(Progress)
		if case == "rows": id = "game-001"
	var count: int = {"one": 1, "two": 2, "three": 3, "miss": 0, "practice": 0}.get(case, 4)
	var photo := str(Catalog.identity(id).get("photo_id", ""))
	Progress.photos.erase(photo)
	var good := case != "miss"
	var summary := {"arcade": true, "medal": 2 if good else 0, "total": 1240 if good else 310, "verdict": "再快兩秒就是金牌，老闆說他等你明天再來一次。" if good else "這一次差一點，老闆說再試一次看看。", "rows": [], "thresholds": [600, 1100, 1700]}
	if case == "rows": summary = {"qualification_text": "這次沒有拿到普通拍貼。可以再玩一次，或是開輔助。", "rows": ROWS, "medal": 2}
	var result := {"game_id": id, "success": good, "score": 1240 if good else 310, "ordinary_eligible": good and case != "practice", "practice": case == "practice", "devil": case == "full", "score_summary": summary}
	var small: Array[String] = []
	var large: Array[String] = []
	if count > 0:
		var folder: String = main._photo_directory()
		DirAccess.make_dir_recursive_absolute(folder)
		main.photo_frames.assign(thumbs.slice(0, count))
		main.photo_original_frames.assign(originals.slice(0, count))
		small = main._save_photo_frames(id)
		large = main._save_photo_original_frames(id)
	if case == "full": main.fresh_fail_sticker = id
	main._game_finished(result, small, large)


## The close-up of a picture, or null while none is held up.
static func close_up(main: Node) -> Control:
	return main.overlay.get_node_or_null("ResultPhotoViewer")


## Everything the page (or the close-up on top of it) shows that leaves the window,
## is cut short or covers another thing.
static func problems(main: Node, shown: Node = null) -> Array[String]:
	var found: Array[String] = []
	var view: Rect2 = main.get_viewport().get_visible_rect()
	view.size.y -= HintLine.reserve() / Paper.physical_scale(main.overlay)
	var things: Array[Control] = []
	for node in (main.overlay if shown == null else shown).find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree(): continue
		if not (control is Label or control is Button or control is TextureRect or str(control.name).ends_with("ResultMedal")): continue
		if control.get_parent() is Button: continue
		things.append(control)
		if not view.grow(0.5).encloses(control.get_global_rect()): found.append("%s leaves the window: %s" % [_say(control), control.get_global_rect()])
		if control is Label and control.get_visible_line_count() < control.get_line_count(): found.append("%s is cut short" % _say(control))
	for first in things.size():
		for second in range(first + 1, things.size()):
			if things[first].is_ancestor_of(things[second]): continue
			var shared := things[first].get_global_rect().intersection(things[second].get_global_rect())
			if shared.size.x > 1.0 and shared.size.y > 1.0: found.append("%s covers %s" % [_say(things[first]), _say(things[second])])
	return found


static func _say(control: Control) -> String:
	return "%s「%s」" % [control.name, control.text] if control is Label or control is Button else str(control.name)


## The picture as it is drawn, in window pixels.
static func photo_size(main: Node, index := 0) -> Vector2:
	return drawn(main, main.overlay.find_child("ResultPhoto%d" % index, true, false) as TextureRect)


static func drawn(main: Node, photo: TextureRect) -> Vector2:
	if photo == null: return Vector2.ZERO
	var fit := minf(photo.size.x / 16.0, photo.size.y / 9.0)
	return (Vector2(16, 9) * fit * photo.get_global_transform_with_canvas().get_scale() * main.get_viewport().get_final_transform().get_scale()).round()
