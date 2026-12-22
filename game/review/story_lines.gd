extends "res://game/review/ending_check.gd"
## Walks real conversations in the real panel, checks that no line of the main
## story is taller than its paper, and pictures one line per scene when a
## display is available.
const Director = preload("res://game/story/story_director.gd")
## actor, conversation id, line to picture
const PICTURES := [["ticket", "ticket-both-done", 0], ["imp", "imp-ask", 2], ["announcer", "announcer-ask", 3], ["ticket", "ticket-slip", 1]]


func _ready() -> void:
	if not prepare(): return
	Progress.photos["photo-welcome-story-1"] = {}
	await launch()
	var story := Director.new()
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/data/first_park_story.json")).conversations
	await read("arrival", "", story.intro_lines(), 5)
	await read("main", "ticket", story.main_lines(), 5)
	for shot: Array in PICTURES:
		for variant: Dictionary in book[shot[0]]:
			if str(variant.id) == str(shot[1]): await read(str(variant.id), str(shot[0]), variant.lines, int(shot[2]))
	for actor: String in book:
		for variant: Dictionary in book[actor]:
			await read("", actor, variant.lines, -1)
	var residents: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/data/district_talk.json"))
	for point: String in residents.scenes:
		for exchange in (residents.scenes[point] as Array).size():
			var pictured := 2 if exchange == 0 and point in ["circus:auditorium", "coast:lighthouse"] else -1
			await read(point.replace(":", "-") if pictured >= 0 else "", "", main.district_talk.scene(point), pictured)
	for point: String in residents.remarks:
		for turn in (residents.remarks[point] as Array).size():
			main._notice(main.district_talk.with_remark(point, "轉了一圈。最高那節的燈沒跟著晃。"))
			await get_tree().process_frame
			_check(main.toast.get_rect().end.x <= get_viewport().get_visible_rect().size.x and main.toast.size.y < 160.0, "notice fits: " + main.toast.text)
	await photograph("notice")
	main._show_album()
	await photograph("album")
	main._show_ticket()
	await photograph("staff-pass")
	main._show_game_info("game-030")
	await photograph("rules")
	main._open_tutorial("game-030", "game_info", false)
	await photograph("lesson")
	await finish("PASS: story lines fit their paper")


## One picture of whatever is on screen, once it has settled.
func photograph(title: String) -> void:
	if not native: return
	for i in 50: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SNAPLAND_CAPTURE_DIR").path_join(title + ".png"))


func read(title: String, partner: String, lines: Array, pictured: int) -> void:
	main._start_dialogue(lines, Callable(), Callable(), "", partner)
	for index in lines.size():
		var words: Label = main.dialogue_label
		words.visible_characters = -1
		await get_tree().process_frame
		_check(words.get_line_count() <= 3, "line fits: " + words.text)
		if index == pictured: await photograph(title)
		if index < lines.size() - 1: main._next_dialogue()
	main._cancel_dialogue()
	await get_tree().process_frame
