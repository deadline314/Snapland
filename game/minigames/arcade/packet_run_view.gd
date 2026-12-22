extends "res://game/minigames/jobs/job_view.gd"
## Picture for 駭入接線: the board glows on an old tube screen. Wires, nodes and
## packets are phosphor, so everything has a halo and a scan line over it.

const SCREEN := Rect2(338, 176, 604, 396)
const ORIGIN := Vector2(384, 222)
const PITCH := Vector2(64, 76)
const PHOSPHOR := Color("#54d6b4")
const WIRE := Color("#1f6b62")
const TRACER := Color("#ff4f43")

var _wires: PackedVector2Array = []
var _wired_at := -1.0


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 208)


func _draw_backdrop() -> void:
	scenery("hack_bg")
	var flicker := 0.0 if reduced_motion else 0.03 * sin(now * 31.0)
	draw_rect(SCREEN, Color("#03100f"))
	glow(SCREEN.get_center(), SCREEN.size * 0.72, PHOSPHOR, 0.15 + flicker)


func _spot(node: Vector2) -> Vector2:
	return ORIGIN + node * PITCH


func _draw_scene() -> void:
	if fade(state.caught_at, state.caught_seconds) > 0.0:
		_draw_employee()
		_scan()
		return
	_draw_wires()
	var trail: Array = state.trail
	for index in range(1, trail.size()):
		draw_line(_spot(trail[index - 1]), _spot(trail[index]), Color(PHOSPHOR, 0.75 * index / trail.size()), 5.0)
	if not trail.is_empty(): draw_line(_spot(trail[-1]), _spot(state.packet), PHOSPHOR, 5.0)
	_draw_goals()
	for tracer: Dictionary in state.tracers:
		var from := _spot(Vector2(tracer.at))
		var spot := from.lerp(_spot(Vector2(tracer.to)), clampf(tracer.along, 0, 1))
		draw_line(from, spot, Color(TRACER, 0.7), 6.0)
		glow(spot, Vector2(52, 52), TRACER, 0.75)
		draw_set_transform(spot, now * 4.0 if not reduced_motion else 0.0)
		draw_rect(Rect2(-11, -11, 22, 22), TRACER, false, 4.0)
		draw_rect(Rect2(-4, -4, 8, 8), Color.WHITE)
		draw_set_transform(Vector2.ZERO)
	_draw_packet()
	_scan()


func _draw_wires() -> void:
	if _wired_at != float(state.board_at):
		_wired_at = state.board_at
		_wires.clear()
		var links: Dictionary = state.links
		for node: Vector2i in links:
			for step: Vector2i in links[node]:
				if step.x + step.y > 0:
					_wires.append(_spot(node))
					_wires.append(_spot(node + step))
	var grown := pop_in(age(state.board_at), 0.4)
	draw_multiline(_wires, Color(WIRE, 0.35 * grown), 13.0)
	draw_multiline(_wires, Color(WIRE.lightened(0.15), grown), 4.0)
	for node: Vector2i in state.links:
		draw_rect(Rect2(_spot(node) - Vector2(4, 4), Vector2(8, 8)), WIRE.lightened(0.35))


func _draw_goals() -> void:
	var beat := pulse(1.4)
	for file: Vector2i in state.files:
		var at := _spot(file)
		glow(at, Vector2(36, 36), WARM, 0.35 + 0.25 * beat)
		draw_rect(Rect2(at + Vector2(-10, -13), Vector2(20, 26)), Color("#3a2608"))
		draw_rect(Rect2(at + Vector2(-8, -11), Vector2(16, 22)), WARM)
		for line in 3: draw_rect(Rect2(at + Vector2(-5, -6 + line * 6), Vector2(10, 2)), Color("#3a2608"))
	var open: bool = (state.files as Array).is_empty()
	var port := _spot(state.port)
	var tone := Color("#d8ffe9") if open else WIRE.lightened(0.2)
	if open: glow(port, Vector2(70, 70) * (0.8 + 0.4 * beat), PHOSPHOR, 0.9)
	draw_rect(Rect2(port - Vector2(17, 17), Vector2(34, 34)), Color("#03100f"))
	draw_rect(Rect2(port - Vector2(17, 17), Vector2(34, 34)), tone, false, 4.0)
	draw_colored_polygon(PackedVector2Array([port + Vector2(-6, -9), port + Vector2(9, 0), port + Vector2(-6, 9)]), tone)


func _draw_packet() -> void:
	var at := _spot(state.packet)
	glow(at, Vector2(60, 60), Color("#bfffe9"), 0.9)
	draw_circle(at, 10, Color.WHITE)
	draw_arc(at, 15, 0, TAU, 16, PHOSPHOR, 3.0)
	if not bool(state.started):
		# Waiting: show which ways lead on.
		for step: Vector2i in state.links[state.node]:
			var way := Vector2(step)
			var tip := at + way * (34.0 + 5.0 * pulse(2.0))
			var side := way.orthogonal() * 8.0
			draw_colored_polygon(PackedVector2Array([tip + way * 11.0, tip + side, tip - side]), Color.WHITE)
	elif state.wanted != state.heading:
		var way := Vector2(state.wanted)
		draw_line(at + way * 20.0, at + way * 34.0, WARM, 5.0)


func _scan() -> void:
	for line in int(SCREEN.size.y / 6.0):
		draw_rect(Rect2(SCREEN.position.x, SCREEN.position.y + line * 6.0, SCREEN.size.x, 2), Color(0, 0, 0, 0.26))
	if not reduced_motion:
		draw_rect(Rect2(SCREEN.position + Vector2(0, fposmod(now * 90.0, SCREEN.size.y - 40.0)), Vector2(SCREEN.size.x, 40)), Color(PHOSPHOR, 0.05))
	for index in int(state.boards):
		if index < 8: draw_rect(Rect2(SCREEN.position.x + 12 + index * 18, SCREEN.end.y - 18, 12, 8), WARM)


## Caught: the staff board on the intranet, with the player's own photo.
func _draw_employee() -> void:
	var elapsed := age(state.caught_at)
	draw_rect(SCREEN, Color("#d5ddd6") if elapsed < 0.09 and not reduced_motion else Color("#08201d"))
	var card := Rect2(SCREEN.get_center() - Vector2(108, 150), Vector2(216, 248))
	draw_rect(card.grow(8), WARM)
	draw_rect(card, Color("#6f8d8a"))
	var grow := pop_in(elapsed)
	player_portrait(card.get_center() + Vector2(0, 118), 7.0 * grow, card)
	label(Vector2(SCREEN.get_center().x, card.end.y + 34), "本月模範員工", 32, WARM, grow)


func player_portrait(feet: Vector2, unit: float, _frame: Rect2) -> void:
	var picture := player_art.pose(&"idle", true, "shocked")
	if picture == null: return
	# The head and shoulders fill the frame; the rest stays below its edge.
	var extent := picture.get_size()
	var part := Rect2(extent * Vector2(0.14, 0.1), extent * Vector2(0.72, 0.52))
	var size_on_card := Vector2(200, 200 * part.size.y / part.size.x) * (unit / 7.0)
	draw_texture_rect_region(picture, Rect2(feet - Vector2(size_on_card.x * 0.5, size_on_card.y), size_on_card), part)
