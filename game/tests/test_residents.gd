extends SceneTree
## Everyone with a line in the district talk stands near the place where they say
## it, on open floor, asleep with their district, and answers to the walker.
const Residents = preload("res://game/world/residents.gd")
const Park = preload("res://game/world/park_world.gd")
const Sites = preload("res://game/world/district_sites.gd")
const DialoguePanel = preload("res://game/ui/dialogue_panel.gd")
## A toy soldier that is a game of its own, and a voice behind a door that stays shut.
const UNSEEN := ["主角", "兵兵", "907", "小角", "票票", "阿浪"]
## As far as a voice carries over a workshop floor, and well inside the picture.
const EARSHOT := 8.0
var failures: Array[String] = []


func _init() -> void: _run.call_deferred()


func _check(ok: bool, text: String) -> void:
	if not ok: failures.append(text)


func _run() -> void:
	var table := Residents.table()
	_check_sheets(table)
	var world: Park = Park.new()
	root.add_child(world)
	await process_frame
	world.set_sticker_count(180)
	for region: String in Sites.regions(): world.district_host.ensure(region)
	await process_frame
	_check_posts(world, table)
	_check_cast(world)
	await _check_manners(world)
	_check_portraits()
	_check_missing(world)
	if failures.is_empty():
		print("PASS: residents stand by their own words")
	else:
		for text in failures: push_error("Residents: " + text)
	quit(0 if failures.is_empty() else 1)


func _group(world: Park, region: String) -> Residents:
	return world.residents if region == "coast" else (world.district_host.built(region) as Park).residents


func _check_sheets(table: Dictionary) -> void:
	_check(not table.people.is_empty(), "somebody lives here")
	for person: String in table.people:
		var entry: Dictionary = table.people[person]
		var sheet := Residents.art(person)
		if sheet == null:
			_check(false, person + " has no sheet")
			continue
		var bounds := Rect2(Vector2.ZERO, sheet.get_size())
		_check(entry.cells.has(Residents.LOOK), person + " can look up")
		for cell: String in entry.cells:
			var area: Array = entry.cells[cell]
			_check(bounds.encloses(Rect2(area[0], area[1], area[2], area[3])), "%s's %s lies on the sheet" % [person, cell])
		var poses := {}
		for step: Array in entry.script:
			_check(entry.cells.has(step[0]) and float(step[1]) > 0.5, "%s knows how to do %s" % [person, str(step[0])])
			poses[step[0]] = true
		_check(poses.size() >= 2 and not poses.has(Residents.LOOK), person + " has at least two moments of work")
		var tall := float(entry.cells[Residents.LOOK][3]) / float(table.pixels_per_metre)
		_check(absf(tall - float(entry.height)) < 0.06, "%s stands %.2f m tall, not %.2f" % [person, tall, float(entry.height)])


func _check_posts(world: Park, table: Dictionary) -> void:
	var counts := {}
	for post: Dictionary in table.posts:
		var turn := int(counts.get(post.region, 0))
		counts[post.region] = turn + 1
		var here := _group(world, str(post.region)).figures
		if turn >= here.size() or here[turn].shown_name != str(table.people[post.who].name):
			_check(false, "%s is not at the post in %s" % [post.who, post.region])
			continue
		var figure := here[turn]
		var at := figure.global_position
		for point: Dictionary in world.points:
			# Where they are talked to about their own photo is where they stand.
			if str(point.id).begins_with("wish:%s:" % post.who): continue
			var gap := Vector2(at.x - point.position.x, at.z - point.position.z).length()
			_check(gap > 1.2 or absf(at.y - point.position.y) > 2.5, "%s in %s leaves %s clear (%.2f m)" % [post.who, post.region, point.id, gap])
		_check(absf(at.y - world.ground_surface_y(at)) < 0.02 or post.at.size() > 2, "%s stands on the floor in %s" % [post.who, post.region])
		_check(not figure.is_processing(), "%s rests while nobody can see them" % post.who)


## Every named speaker of a talk point is in sight of it.
func _check_cast(world: Park) -> void:
	var talk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/data/district_talk.json"))
	var said: Dictionary = {}
	for point: String in talk.scenes:
		for exchange: Array in talk.scenes[point]:
			for line: Dictionary in exchange: said[point + "|" + str(line.speaker)] = true
	for point: String in talk.remarks:
		for line: String in talk.remarks[point]: said[point + "|" + line.get_slice("：", 0)] = true
	for pair: String in said:
		var point := pair.get_slice("|", 0)
		var who := pair.get_slice("|", 1)
		if who in UNSEEN: continue
		var group := _group(world, point.get_slice(":", 0))
		var nearest := INF
		var spot: Vector3 = world._point_by_id(point).position
		for figure in group.figures:
			if figure.shown_name == who: nearest = minf(nearest, figure.global_position.distance_to(spot))
		_check(nearest < INF, "%s speaks at %s and can be seen in that district" % [who, point])
		if talk.scenes.has(point): _check(nearest <= EARSHOT, "%s talks at %s from %.1f m away" % [who, point, nearest])


func _check_manners(world: Park) -> void:
	var figure: Residents.Figure = world.residents.figures[0]
	var home := figure.global_position
	world.place_player(home + Vector3(12, 0, 0))
	figure.work(0.1)
	_check(figure.cell != Residents.LOOK, "%s works while alone" % figure.shown_name)
	for side: float in [-1.0, 1.0]:
		world.place_player(home + Vector3(12, 0, 0))
		figure.work(0.1)
		world.place_player(home + Vector3(1.6 * side, 0, 0.2))
		for step in 6: figure.work(0.1)
		_check(figure.cell == Residents.LOOK and figure.sprite.flip_h == (side < 0.0), "a step closer turns the head to that side")
		for step in 40: figure.work(0.1)
		_check(figure.cell != Residents.LOOK, "the work goes on after a glance")
	world.residents.listen([figure.shown_name, "主角"])
	for step in 60: figure.work(0.1)
	_check(figure.cell == Residents.LOOK, "nobody works through a conversation")
	world.residents.listen([])
	for step in 20: figure.work(0.1)
	_check(figure.cell != Residents.LOOK, "and everyone goes back to it")
	var seen := {}
	for step in 400:
		figure.work(0.1)
		seen[figure.cell] = true
	_check(seen.size() >= 2, "the work has more than one pose")

	figure._set_on_screen(true)
	_check(figure.is_processing(), "in view, they move")
	world.apply_settings({"reduced_motion": true})
	_check(not figure.is_processing() and is_equal_approx(figure.sprite.scale.x, 1.0), "reduced motion holds them still")
	world.residents.listen([figure.shown_name])
	_check(figure.cell == Residents.LOOK, "a conversation still has their attention")
	world.residents.listen([])
	world.apply_settings({"reduced_motion": false})
	_check(figure.is_processing(), "and lets go of them again")
	figure._set_on_screen(false)
	_check(not figure.is_processing(), "out of view costs nothing")

	var harbor := world.district_host.built("harbor") as Park
	world.place_player(Vector3(0, 0.3, -60))
	world.district_host._stream(Vector2(0, -60))
	_check(not world.district_host.is_awake("harbor") and not harbor.residents.can_process(), "they sleep with their district")
	await process_frame


func _check_portraits() -> void:
	for person: String in Residents.table().people:
		var shown := str(Residents.table().people[person].name)
		_check(DialoguePanel.Bust._photo(shown, "neutral") != null, shown + " has a photo in the dialogue")
		_check(DialoguePanel.Bust._photo(shown, "crack") != null, shown + " falls back to the plain photo in a mood nobody painted")
	_check(DialoguePanel.Bust._photo("風帆修繕所", "neutral") == null, "a signboard has no face")


func _check_missing(world: Park) -> void:
	var kept := Residents._table
	Residents._table = {"pixels_per_metre": 112.0, "people": {"nobody": {"name": "空位", "height": 1.8, "script": [["a", 1]], "cells": {}}},
		"posts": [{"who": "nobody", "region": "coast", "at": [0, 0]}, {"who": "stranger", "region": "coast", "at": [0, 0]}]}
	var group := Residents.new()
	world.add_child(group)
	group.settle(world, "coast")
	_check(group.figures.is_empty(), "a missing sheet leaves an empty spot, not a broken park")
	group.queue_free()
	Residents._table = kept
