extends SceneTree
## What the credits show for every kind of album: no sticker at all, a few, hundreds,
## and files that are gone or broken. Nothing is drawn here.
const Roll := preload("res://game/story/credits_roll.gd")
const Shelf := preload("res://game/ui/picture_shelf.gd")
const Book := preload("res://game/story/cutscene_book.gd")
const Routes := preload("res://game/core/region_routes.gd")
const Homecomers := preload("res://game/world/homecomers.gd")
const FIRST := Roll.Party.ID
const SECOND := Roll.Finale.ID
var failures: Array[String] = []
var folder := ""


func _initialize() -> void:
	folder = OS.get_environment("SNAPLAND_SAVE_PATH").get_base_dir()
	if not folder.is_absolute_path():
		push_error("The credits tests need an absolute isolated save path")
		quit(1)
		return
	folder = folder.path_join("credits-test")
	DirAccess.make_dir_recursive_absolute(folder)
	_test_choice()
	_test_words()
	_test_time()
	await _test_shelf()
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	for failure in failures: push_error("FAIL: " + failure)
	if failures.is_empty(): print("PASS: the credits run with any album")
	quit(0 if failures.is_empty() else 1)


func _print_row(number: int, zone: String, there := true) -> Dictionary:
	var file := folder.path_join("p%03d.webp" % number)
	if there and not FileAccess.file_exists(file):
		var image := Image.create(48, 60, false, Image.FORMAT_RGB8)
		image.fill(Color.from_hsv(fposmod(number * 0.13, 1.0), 0.5, 0.9))
		image.save_webp(file)
	return {"frame": file if there else folder.path_join("gone-%d.webp" % number), "zone": zone, "title": "", "source": ""}


## `many` stickers, district after district as a player walks through them.
func _album(many: int) -> Array:
	return range(many).map(func(index: int) -> Dictionary: return _print_row(index, Routes.ORDER[index * Routes.ORDER.size() / maxi(1, many)]))


func _test_choice() -> void:
	for rule: Dictionary in Roll.ENDINGS.values():
		for many: int in [0, 1, 2, 5, rule.all]:
			_check(Roll.choose(_album(many), rule.all, rule.each) == Array(range(many), TYPE_INT, "", null), "%d stickers are all shown, in order" % many)
		for many: int in [rule.all + 1, 60, 120, 400]:
			var album := _album(many)
			var shown := Roll.choose(album, rule.all, rule.each)
			var sorted := shown.duplicate()
			sorted.sort()
			_check(shown == sorted and shown.front() == 0 and shown.back() == many - 1, "%d stickers: in order, with the first and the last one" % many)
			_check(shown.size() <= rule.each * Routes.ORDER.size() + 2, "%d stickers: %d are few enough" % [many, shown.size()])
			var zones := {}
			for index in shown: zones[album[index].zone] = int(zones.get(album[index].zone, 0)) + 1
			_check(zones.size() == Routes.ORDER.size() and zones.values().min() >= mini(rule.each, many / Routes.ORDER.size()), "%d stickers: some of every district %s" % [many, zones])
	# Files that are gone are left out, wherever they were.
	var holes := _album(120)
	for index in [0, 1, 50, 119]: holes[index] = _print_row(index, holes[index].zone, false)
	var left := Roll.choose(holes, 14, 2)
	_check(left.front() == 2 and left.back() == 118 and 50 not in left, "missing files are not shown: %s" % [left])
	_check(Roll.choose([_print_row(1, "welcome", false), {}], 14, 2).is_empty(), "nothing but missing files is nothing")


func _test_words() -> void:
	var photos := {"photo-harbor-game-3": {}, "photo-welcome-game-1": {}, "photo-harbor-devil-3": {}, "photo-time-night": {}, FIRST: {}}
	var album := _album(3)
	album[1].zone = "nowhere"
	var roll := Roll.of(FIRST, album, photos, false)
	_check(Array(roll.names) == [Homecomers.person("harbor:2").name, Homecomers.person("welcome:0").name], "the people of the player's own photographs, in that order: %s" % [roll.names])
	_check(roll.cards.map(func(card: Dictionary) -> int: return card.number) == [1, 2, 3], "every sticker has its number")
	_check(roll.cards[0].where == Routes.title("welcome") and roll.cards[1].where == "", "and its place, when there is one")
	_check(roll.photo.is_empty() and not roll.under.is_empty(), "a photograph without a file is no obstacle")
	photos[FIRST] = {"frames": [_print_row(7, "welcome").frame], "original_frames": [_print_row(8, "welcome").frame]}
	_check(Roll.of(FIRST, [], photos, false).photo.ends_with("p008.webp"), "the big photograph comes last")
	photos[FIRST].original_frames = [folder.path_join("gone.webp")]
	_check(Roll.of(FIRST, [], photos, false).photo.ends_with("p007.webp"), "or the small one")
	for pair: Array in Roll.MAKERS: _check(str(pair[1]) in [str(ProjectSettings.get_setting("application/config/name")), "Godot Engine"], "nobody is made up: " + str(pair[1]))


func _crowd(many: int) -> Dictionary:
	var photos := {}
	for zone: String in Homecomers.table().people:
		for number in Homecomers.table().people[zone].size():
			if photos.size() < many: photos[Homecomers.photo_of("%s:%d" % [zone, number])] = {}
	return photos


func _test_time() -> void:
	var base := Book.film(Book.CREDITS)
	var length := Book.seconds(base)
	for reduced: bool in [false, true]:
		var first := Roll.of(FIRST, _album(60), _crowd(60), reduced)
		var second := Roll.of(SECOND, _album(120), _crowd(180), reduced)
		_check(first.names.size() == 60 and second.names.size() == 180, "everybody is named")
		_check(first.seconds > 40.0 and first.seconds < 72.0, "the first ending takes about a minute: %.0f s" % first.seconds)
		_check(second.seconds > first.seconds and second.seconds < 125.0, "the second one may take longer: %.0f s" % second.seconds)
		for many: int in [0, 1, 3, 400]:
			for people: int in [0, 1, 180]:
				var roll := Roll.of(FIRST, _album(many), _crowd(people), reduced)
				_check(is_finite(roll.seconds) and roll.seconds > 10.0 and roll.seconds < 125.0, "%d stickers and %d people: %.0f s" % [many, people, roll.seconds])
				_check(roll.beat >= Roll.LEAST_BEAT and Roll.OPENING + maxi(0, roll.cards.size() - 1) * roll.beat + Roll.LEAST_BEAT <= Roll.OPENING + roll.rolling, "%d stickers: the last one is looked at too" % many)
				var film: Dictionary = roll.stretch(base, length)
				_check(Book.check(film).is_empty() and absf(Book.seconds(film) - roll.seconds - 1.0) < 0.01, "the park is as long as the roll")
	_check(absf(Book.seconds(base) - length) < 0.001, "the film in the book is left alone")


func _test_shelf() -> void:
	var files := PackedStringArray()
	for row: Dictionary in _album(6): files.append(row.frame)
	var broken := folder.path_join("broken.webp")
	var file := FileAccess.open(broken, FileAccess.WRITE)
	file.store_string("this is not a picture, it only says that it is one")
	file.close()
	var shelf := Shelf.new()
	var wanted := PackedStringArray([files[0], broken, files[1], folder.path_join("never.webp")])
	for frame in 400:
		shelf.want(wanted)
		_check(shelf._jobs.size() <= Shelf.AT_ONCE, "only a few are read at the same time")
		if shelf._done.size() == wanted.size(): break
		await process_frame
	_check(shelf.picture(files[0]) != null and shelf.picture(files[1]) != null, "pictures are read")
	_check(shelf.has(broken) and shelf.picture(broken) == null and shelf.has(wanted[3]) and shelf.picture(wanted[3]) == null, "a broken file and a missing one are known as such")
	shelf.want(PackedStringArray([files[2]]))
	_check(shelf.picture(files[0]) == null and shelf.held() == 1, "what is over is let go")
	shelf.close()
	_check(shelf.held() == 0, "and nothing stays")


func _check(value: bool, message: String) -> void:
	if not value: failures.append(message)
