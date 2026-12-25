extends Node
## Decides when a film is shown and gives the screen back: the opening for a new
## save, and the first look at every district. Main owns the screen and the save;
## the films themselves are data (cutscene_book.gd).
##
## An arrival waits until the player is free: a fight, a menu, a ride or a district
## that is still being built comes first. It is written down the moment it starts, so
## it never shows twice, and it is dropped when the player leaves before that.
const Book := preload("res://game/story/cutscene_book.gd")
const Player := preload("res://game/story/cutscene_player.gd")
const Print := preload("res://game/ui/film_print.gd")
const CreditsRoll := preload("res://game/story/credits_roll.gd")
const CreditsView := preload("res://game/ui/credits_view.gd")
const RegionRoutes := preload("res://game/core/region_routes.gd")
const MODAL := "film"
## Kept with the other things the player has been shown once.
const SEEN := "credits:"
const PRINT_SECONDS := 1.9
const FLASH_SECONDS := 0.4
const LIFT_SECONDS := 0.8

var main: Node
var player: Player
## The district whose arrival is still to be shown.
var waiting := ""
var _after := Callable()
var _named: Print


static func attach(owner_main: Node) -> Node:
	var made: Node = (load("res://game/story/film_host.gd") as GDScript).new()
	made.name = "FilmHost"
	made.main = owner_main
	owner_main.add_child(made)
	return made


func running() -> bool:
	return is_instance_valid(player)


## The picture with the district's name is on the screen.
func naming() -> bool:
	return is_instance_valid(_named)


## A film, the wait for one, or the name after it: whatever else has news waits.
func busy() -> bool:
	return running() or naming() or not waiting.is_empty()


## Take the picture with the name away: something else needs the whole screen.
func clear_name() -> void:
	if naming(): _named.queue_free()
	_named = null


## The opening, for the first time or again. False when it cannot be shown; the
## caller then goes on without it. `after` is called when the player has the park.
func opening(after: Callable) -> bool:
	return _show(Book.OPENING, after, false)


## What follows a group photograph. False when it cannot be shown; nothing has changed then.
func ending(id: String, after: Callable) -> bool:
	return _show(id, after, false)


## The stickers, the names and the photograph `ending` (its id in the album). Whoever
## has seen it once may leave it. False when it cannot be shown.
func credits(ending_id: String, after: Callable, back_to := "回到園區") -> bool:
	var film := Book.film(Book.CREDITS)
	if film.is_empty(): return false
	var roll: CreditsRoll = CreditsRoll.of(ending_id, Progress.prints, Progress.photos, bool(Progress.settings.get("reduced_motion", false)))
	var sheet := CreditsView.new()
	sheet.open(roll, Progress.has_seen_lesson(SEEN + ending_id), back_to)
	if not _run(roll.stretch(film, Book.seconds(film)), _seen_credits.bind(ending_id, after), false, sheet):
		sheet.free()
		return false
	return true


func _seen_credits(ending_id: String, after: Callable) -> void:
	if not Progress.has_seen_lesson(SEEN + ending_id):
		Progress.mark_lesson_seen(SEEN + ending_id)
		Progress.save_progress()
	if after.is_valid(): after.call()


## The walker is in a district. Shown at once behind a travel cover, else as soon
## as the player is free.
func arrive(region: String) -> void:
	if Progress.arrival_stamps.has(region) or not RegionRoutes.supports(region) or region == RegionRoutes.ORDER[0]: return
	waiting = region
	if main._transition_busy(): _start_waiting(false)


## Again, from the district's own map.
func replay(region: String) -> void:
	if not _show(Book.arrival(region), _sign.bind(region), true): _sign(null, region)


## Stop without a word (the park is being left).
func drop() -> void:
	waiting = ""
	if not running(): return
	player.finish(true, false)
	_give_back()


func _process(_delta: float) -> void:
	if not waiting.is_empty() and not main._transition_busy(): _start_waiting(true)


func _start_waiting(lead: bool) -> void:
	if main.world_region != waiting:
		waiting = ""
		return
	if not _free() or main.world.district_host.built(waiting) == null: return
	var region := waiting
	waiting = ""
	if not Progress.stamp_arrival(region): return
	if not _show(Book.arrival(region), _sign.bind(region), lead): _sign(null, region)
	# Knowing one more district opens things; the news of it waits behind the film.
	main._refresh_quest_line()


## Nothing else has the screen or the walker's hands.
func _free() -> bool:
	if running() or main.quitting or main.session != null or main.modal_kind != "" or is_instance_valid(main.title_screen): return false
	var world: Node3D = main.world
	if world.blocked or world.is_riding() or world.staging_photo(): return false
	if is_instance_valid(main.encounters) and main.encounters.active: return false
	return not (is_instance_valid(world.field_games) and world.field_games.is_busy())


func _show(id: String, after: Callable, lead: bool) -> bool:
	return _run(Book.film(id), after, lead)


func _run(film: Dictionary, after: Callable, lead: bool, view: Control = null) -> bool:
	if running() or main.quitting or film.is_empty(): return false
	player = Player.new()
	main.world.add_child(player)
	main.world.blocked = true
	var options := {
		"appearance": Progress.appearance, "equipped": Progress.equipped, "audio": main.audio, "lead": lead,
		"reduced": bool(Progress.settings.get("reduced_motion", false)), "view": view,
	}
	if not player.play(main.world, main.ui, film, options):
		player.queue_free()
		player = null
		main.world.blocked = false
		return false
	_after = after
	player.finished.connect(_over)
	main.show_film()
	return true


func _over(skipped: bool) -> void:
	var picture: Texture2D = null if skipped else player.last_picture
	var after := _after
	var dark: bool = player.film.get("ends", "walker") == "dark"
	_give_back()
	if dark: _lift_black()
	if after.is_valid(): after.call(picture) if after.get_argument_count() > 0 else after.call()


## The park comes back out of the black a film ended in.
func _lift_black() -> void:
	var cover := ColorRect.new()
	cover.name = "FilmBlack"
	cover.color = Color(0.015, 0.02, 0.03)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main.ui.add_child(cover)
	var fade := cover.create_tween()
	fade.tween_property(cover, "color:a", 0.0, LIFT_SECONDS)
	fade.tween_callback(cover.queue_free)


func _give_back() -> void:
	player.queue_free()
	player = null
	_after = Callable()
	main.hide_film()


## The district's name, once: written under the picture the film ended on, or on the
## arrival card when there is no such picture.
func _sign(picture: Texture2D, region: String) -> void:
	main.hold_message()
	main.hush_place_note()
	if picture == null:
		main.arrival_stamp.show_region(region)
		return
	var still := bool(Progress.settings.get("reduced_motion", false))
	var home: Control = main.ui
	var made := Print.new()
	_named = made
	made.picture = picture
	made.heading = RegionRoutes.title(region)
	made.number = "第 %02d 區" % maxi(RegionRoutes.ORDER.find(region), 0)
	home.add_child(made)
	made.keep(home.size, PRINT_SECONDS, still)
	main.audio.play_sfx("photo_shutter")
	if still: return
	var flash := ColorRect.new()
	flash.color = Color(1.0, 0.98, 0.94)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home.add_child(flash)
	var fade := flash.create_tween()
	fade.tween_property(flash, "color:a", 0.0, FLASH_SECONDS)
	fade.tween_callback(flash.queue_free)
