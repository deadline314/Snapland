extends "res://game/minigames/party/party_round_view.gd"
## A class picture in front of a big screen, with an octopus who takes for ever. The
## eyes are the whole game, so everybody stands very close.

const STAGE = preload("res://assets/minigames/backdrops/starlight-sets.webp")
const SCENE := Rect2(0, 471, 836, 470)
const PROPS = preload("res://assets/ui/after-hours-props.webp")
const CAMERA := Rect2(288, 0, 288, 288)
const CREW = preload("res://assets/ui/photo/extra_octopus.webp")
const FLOOR := 706.0
const FIGURE := 2.3
const FACES := {"open": "shocked", "rest": "blink", "cry": "sorry"}
## The eyes on a figure's card, from the boots.
const EYES := [Vector2(-4, -87), Vector2(13, -87)]


func _spot(index: int) -> Vector2:
	var count := round_state.seats.size()
	var gap := minf(232.0, 700.0 / count)
	return Vector2(500 + (index - (count - 1) * 0.5) * gap, FLOOR - (14.0 if index % 2 else 0.0))


func _scene() -> void:
	draw_texture_rect_region(STAGE, Rect2(Vector2.ZERO, DESIGN), SCENE)
	progress = "第 %d 張，一共 %d 張" % [round_state.shot + 1, round_state.SHOTS]
	# Every other person stands half a step back.
	for back: int in [1, 0]:
		for index in round_state.seats.size():
			if index % 2 == back: _person(round_state.seats[index], _spot(index))
	_photographer()
	var shown: float = round_state.stage_time if round_state.stage == "show" else 9.0
	if shown < 9.0: _judge()
	flash(1.0 - shown * 3.0)


func _person(seat: int, feet: Vector2) -> void:
	var row: Dictionary = round_state.rows[seat]
	var face: String = round_state.face(seat)
	if round_state.phase == "ready": face = "open" if round_state.held(seat, &"act") else "rest"
	elif round_state.stage == "show": face = round_state.pictures[-1].faces[seat]
	var strain: float = 0.0 if round_state.phase != "play" or face != "open" else row.dry
	var shiver := 0.0 if still else sin(age * 50.0 + seat) * 3.0 * maxf(0.0, strain - 0.45)
	Props.contact_shadow(self, feet, 200.0)
	ring(seat, feet, 88.0)
	var at := feet + Vector2(shiver, 0)
	Cast.stand(self, cast.pose(seat, &"idle", FACES[face]), at, FIGURE)
	if face == "open" and strain > 0.25: _wells(at, strain)
	elif face == "cry": _fountains(at)
	if round_state.stage != "show": tag(seat, feet, FIGURE, 178.0)


## Tears gather under the open eyes; when they are as big as the eyes it is over.
## Flat: particle
func _wells(feet: Vector2, strain: float) -> void:
	for side in 2:
		var at: Vector2 = feet + (EYES[side] + Vector2(0, 6)) * FIGURE
		var big := 11.0 * strain
		draw_circle(at, big + 2.0, Color("#2b6fae"))
		draw_circle(at, big, Color("#9be4ff"))
		draw_circle(at - Vector2(big, big) * 0.35, big * 0.3, Color.WHITE)


## Drops of different sizes, each pointing the way it flies.
## Flat: particle
func _fountains(feet: Vector2) -> void:
	for side in 2:
		for index in 13:
			var part := fposmod(age * 1.7 + index * 0.618, 1.0)
			var reach := 78.0 + 13.0 * (index * 7 % 6)
			var out := float(side * 2 - 1)
			var at: Vector2 = feet + EYES[side] * FIGURE + Vector2(out * reach * part, -96.0 * part + 320.0 * part * part)
			var way := Vector2(out * reach, -96.0 + 640.0 * part).normalized()
			var big := (4.5 + index * 5 % 4) * (1.0 - part * 0.5)
			for layer: Array in [[big + 2.0, Color("#2b6fae")], [big, Color("#8fdcff")], [big * 0.45, Color("#f2fcff")]]:
				var across: Vector2 = way.orthogonal() * layer[0]
				draw_colored_polygon(PackedVector2Array([at - way * layer[0] * 2.3, at - across, at + way * layer[0], at + across]), layer[1])


func _photographer() -> void:
	var wide := 300.0
	var tall := wide * CREW.get_height() / CREW.get_width()
	Props.contact_shadow(self, Vector2(1120, 690), 240.0)
	var bob := 0.0 if still else 4.0 * sin(age * 2.4)
	draw_texture_rect(CREW, Rect2(Vector2(1120 - wide * 0.5, 690 - tall - bob), Vector2(wide, tall + bob)), false)
	draw_texture_rect_region(PROPS, Rect2(930, 494, 214, 214), CAMERA)
	if round_state.phase != "play" or round_state.stage != "tease": return
	_call_out(str(round_state.call_out))


## Flat: mark
func _call_out(text: String) -> void:
	var area := Rect2(1000, 318, 240, 66)
	draw_rect(area.grow(5), INK)
	draw_colored_polygon(PackedVector2Array([Vector2(1090, 386), Vector2(1126, 386), Vector2(1112, 414)]), INK)
	draw_rect(area, Paper.TICKET)
	words(text, area.position + Vector2(0, 44), 32, INK, area.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _judge() -> void:
	var picture: Dictionary = round_state.pictures[-1]
	for index in round_state.seats.size():
		var seat := round_state.seats[index]
		var good: bool = picture.faces[seat] == "open"
		var text := "+2" if seat == picture.best else "+1" if good else "閉眼了"
		var shown := 1.0 if still else 1.0 - pow(1.0 - clampf((round_state.stage_time - 0.2 - index * 0.07) * 4.0, 0.0, 1.0), 3.0)
		_portrait(seat, str(picture.faces[seat]), text, good, Vector2(_spot(index).x, lerpf(-160.0, 136.0, shown)), 0.05 * (index % 3 - 1))


## What the octopus got: only the face, much too close.
## Flat: mark
func _portrait(seat: int, face: String, text: String, good: bool, at: Vector2, turn: float) -> void:
	draw_set_transform(at, turn)
	draw_rect(Rect2(-79, 6, 164, 190), Color(0.1, 0.02, 0.05, 0.4))
	draw_rect(Rect2(-82, 0, 164, 190), Paper.TICKET)
	draw_rect(Rect2(-73, 9, 146, 132), Cast.tint(seat).darkened(0.3))
	# In units of the card: from the fringe to the chin.
	draw_texture_rect_region(cast.pose(seat, &"idle", FACES[face]), Rect2(-73, 9, 146, 132), Rect2(12.5, 18.0, 26.0, 23.5))
	draw_string(Paper.font(), Vector2(-82, 178), text, HORIZONTAL_ALIGNMENT_CENTER, 164, 38 if good else 30, Cast.deep(seat) if good else Color("#c8352f"))
	draw_set_transform(Vector2.ZERO)
