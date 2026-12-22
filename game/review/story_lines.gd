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
	await finish("PASS: story lines fit their paper")


func read(title: String, partner: String, lines: Array, pictured: int) -> void:
	main._start_dialogue(lines, Callable(), Callable(), "", partner)
	for index in lines.size():
		var words: Label = main.dialogue_label
		words.visible_characters = -1
		await get_tree().process_frame
		_check(words.get_line_count() <= 3, "line fits: " + words.text)
		if native and index == pictured:
			for i in 50: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("SNAPLAND_CAPTURE_DIR").path_join(title + ".png"))
		if index < lines.size() - 1: main._next_dialogue()
	main._cancel_dialogue()
	await get_tree().process_frame
