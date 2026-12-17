extends "res://game/review/ending_check.gd"
## Exercise the same doors as the visitor, including the 11 -> 12 boundary
## and the stage exit. Use one park, one save and one player for every district.
const Rifts = preload("res://game/core/rift_catalog.gd")
const Routes = preload("res://game/core/region_routes.gd")


func _ready() -> void:
	if not prepare(): return
	for zone: String in Rifts.SHOWS:
		for i in range(1, 12): Progress.photos["photo-%s-devil-%d" % [zone, i]] = {}
	await launch()
	await run_doors()
	await finish("PASS: district doors, album preview, assisted entry, return and cancellation")


func _control(id: String) -> Control:
	return main.overlay.find_child(id, true, false)


func _press(id: String, pad := false) -> bool:
	var button := _control(id) as Button
	if button == null or not button.is_visible_in_tree() or button.disabled:
		_check(false, "missing control %s (%s %s)" % [id, main.modal_kind, main.rift_zone])
		return false
	button.grab_focus()
	if pad: _pad(JOY_BUTTON_A)
	else: _key(KEY_ENTER)
	await _settle()
	return true


func run_doors() -> void:
	var walker: Vector3 = main.world.player.global_position
	var before := [Progress.normal_count(), Progress.coins]
	main._show_album()
	await _settle()
	_check(not _control("AlbumRiftDoor").visible, "hidden on ordinary page")
	if not await _press("AlbumTab_devil"): return
	var menu := _control("AlbumRegionSelector") as OptionButton
	for zone: String in Routes.ORDER:
		menu.select(Routes.ORDER.find(zone))
		menu.item_selected.emit(menu.selected)
		var button := _control("AlbumRiftDoor") as Button
		_check(button.visible == Rifts.SHOWS.has(zone), "door only for an available show " + zone)
		if button.visible: _check(str(Rifts.SHOWS[zone].place) in button.text, "door of " + zone)
	main._close()
	await _settle()
	for zone: String in Rifts.SHOWS:
		if not await _visit(zone): return
		_check(main.world.player.global_position.distance_to(walker) < 0.02, "no teleport to " + zone)
	_check(before == [Progress.normal_count(), Progress.coins], "no rewards or ordinary cards on preview or quit")


func _visit(zone: String) -> bool:
	var show: Dictionary = Rifts.SHOWS[zone]
	_check(show.zone == zone and show.id == "rift-" + zone and show.keepsakes.size() == 4, "complete " + zone)
	if zone != "welcome": main.world.district_host.ensure(zone)
	var point_id := Rifts.point_id(zone)
	var point: Dictionary = main.world._point_by_id(point_id)
	_check(not point.is_empty(), "park point " + zone)
	main._interact(point_id, str(point.get("title", show.place)))
	await _settle()
	_check(main.modal_kind == "rift" and main.rift_zone == zone, "park preview " + zone)
	main._close()
	_check(main.modal_kind.is_empty(), "park return " + zone)
	main._show_album(zone, 1)
	await _settle()
	var door := _control("AlbumRiftDoor") as Button
	_check("還差 1 張" in door.text, "eleven from " + zone)
	if not await _press("AlbumRiftDoor"): return false
	main._launch_rift(zone, true)
	var missing := _control("RiftMissing") as Label
	_check(missing != null and str(Catalog.definitions(zone).back().name) in missing.text and main.session == null and _control("RiftEnter") == null, "locked and specific " + zone)
	if zone == "harbor":
		if native:
			for tick in 32: await get_tree().process_frame
		await _snap("missing")
	if zone == "harbor": _pad(JOY_BUTTON_B)
	else: _key(KEY_ESCAPE)
	await _settle()
	door = _control("AlbumRiftDoor") as Button
	var page := _control("AlbumPageLabel") as Label
	if door == null or page == null:
		_check(false, "return to devil page " + zone)
		return false
	_check(door.has_focus() and "2 /" in page.text, "focus and page " + zone)
	main._close()
	Progress.photos["photo-%s-devil-12" % zone] = {}
	main._show_album(zone, 0)
	await _settle()
	door = _control("AlbumRiftDoor") as Button
	_check(door.text == str(show.name) and not door.tooltip_text.is_empty(), "ready " + zone)
	_check(get_viewport().get_visible_rect().encloses(door.get_global_rect()), "door on screen " + zone)
	if zone == "harbor":
		if native:
			for tick in 32: await get_tree().process_frame
		await _snap("ready")
	if not await _press("AlbumRiftDoor", true): return false

	if zone == "harbor":
		if native:
			for tick in 32: await get_tree().process_frame
		await _snap("entry")
	if zone == "harbor":
		_pad(JOY_BUTTON_DPAD_DOWN)
		await _settle()
		_check(_control("RiftEnterAssisted").has_focus(), "D-pad reaches assist")
	if not await _press("RiftEnterAssisted", zone == "harbor"): return false
	if main.session == null:
		_check(false, "launch " + zone)
		return false
	_check(main.session.game_id == show.id and main.session.assisted and not main.session.ended, "active assisted show " + zone)
	main.session._leave_from_hud()
	await _settle()
	_check(main.session == null and not main.world.blocked and main.world.visible and main.modal_kind.is_empty(), "clean exit " + zone)
	return true
