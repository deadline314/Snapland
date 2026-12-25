extends "res://game/minigames/jobs/job_view.gd"
## Picture for 押注翻牌: the back room table, a dealer who cannot keep his face
## still, and other people's passport photos.

const CARD := Vector2(96, 120)
const ROW_Y := 566.0
const DECK_AT := Vector2(1010, 470)
const DEALER := Vector2(640, 508)
const TABLE := 470.0


func _set_the_stage() -> void:
	word_anchor = Vector2(300, 300)


func _draw_backdrop() -> void:
	scenery("cards_bg")


func _draw_scene() -> void:
	var bust := age(state.bust_at)
	var losing := bust >= 0.0 and bust < float(state.bust)
	_draw_dealer(losing, bust)
	# The table edge in front of his arms.
	glow(Vector2(640, 520), Vector2(560, 150), Color("#d9ffe6"), 0.16)
	_draw_deck()
	var shown: Array = state.shown
	for index in shown.size(): _draw_card(index, shown.size(), losing)
	_draw_pot(losing)
	_draw_losses()
	if losing: draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0.5, 0.02, 0.02, 0.22 * (1.0 - bust / float(state.bust))))
	vignette(0.5)


func _draw_dealer(losing: bool, bust: float) -> void:
	var face := str(state.face)
	var art := "dealer_idle"
	if losing and bust > 0.35: art = "dealer_smirk"
	elif face == "smirk": art = "dealer_smirk"
	elif face == "sweat": art = "dealer_sweat"
	var breath := 0.0 if reduced_motion else 0.006 * sin(now * 2.2)
	var twitch := jitter(1.6, 23.0) if face == "sweat" else Vector2.ZERO
	# Winning, he comes in over the table for the pot.
	var lean := smoothstep(0.35, 0.65, bust) if losing else 0.0
	figure(art, DEALER + twitch + Vector2(-46, 26) * lean, Vector2.ONE * (1.0 + 0.16 * lean) + Vector2(0, breath), Color(0.92, 0.95, 0.98))
	# The near half of the table goes back over the slab he leans on.
	var room := piece("cards_bg")
	if room != null: draw_texture_rect_region(room, Rect2(0, TABLE, 1280, 720 - TABLE), Rect2(0, TABLE * 0.5, 640, 360 - TABLE * 0.5))
	if face == "sweat":
		var drip := fposmod(now * 0.9, 1.0) if not reduced_motion else 0.3
		draw_circle(DEALER + Vector2(56, -218 + 60 * drip), 5, COLD)


func _draw_deck() -> void:
	var left := int(state.left)
	for index in left: _back(Rect2(DECK_AT + Vector2(-48 - index * 1.5, -60 - index * 3.0), CARD))
	readout(DECK_AT + Vector2(0, 92), "剩 %d 張" % left, 22, CREAM)
	readout(DECK_AT + Vector2(0, 120), "查票員 %d 張" % int(state.inspectors), 22, RED)


func _back(rect: Rect2) -> void:
	draw_rect(Rect2(rect.position + Vector2(3, 5), rect.size), Color(0, 0, 0, 0.45))
	draw_rect(rect, Color("#d8ccb0"))
	draw_rect(rect.grow(-6), Color("#27424a"))
	for line in 5: draw_line(rect.position + Vector2(6, 18 + line * 22), rect.position + Vector2(rect.size.x - 6, 12 + line * 22), Color("#3c6570"), 3.0)


func _draw_card(index: int, count: int, losing: bool) -> void:
	var pitch := minf(108.0, 800.0 / maxf(1.0, count))
	var place := Vector2(500 + (index - (count - 1) * 0.5) * pitch, ROW_Y)
	var newest := index == count - 1
	var turned := 1.0
	if newest:
		turned = clampf(age(state.flip_at) / float(state.flip), 0.0, 1.0)
		if reduced_motion: turned = 1.0 if turned > 0.5 else 0.0
		place = DECK_AT.lerp(place, smoothstep(0.0, 1.0, turned))
		place.y -= sin(turned * PI) * 70.0
	var wide := absf(cos(turned * PI))
	var inspector: bool = state.shown[index]
	var tilt := (fposmod(index * 0.37, 1.0) - 0.5) * 0.12
	if losing and not inspector: place.y += 130.0 * maxf(0.0, age(state.bust_at) - 0.5)
	draw_set_transform(place, tilt, Vector2(maxf(0.04, wide), 1.0) * (1.0 + 0.16 * float(inspector) * float(turned >= 1.0)))
	var rect := Rect2(CARD * -0.5, CARD)
	if turned < 0.5:
		_back(rect)
	else:
		draw_rect(Rect2(rect.position + Vector2(4, 6), rect.size), Color(0, 0, 0, 0.45))
		draw_rect(rect, Color("#ece2cb"))
		var photo := Rect2(rect.position + Vector2(7, 7), Vector2(CARD.x - 14, CARD.y - 30))
		if inspector:
			var picture := piece("id_inspector")
			if picture != null: draw_texture_rect(picture, photo, false)
			draw_rect(rect, RED, false, 5.0)
		else:
			var sheet := piece("id_faces")
			if sheet != null:
				var cell := sheet.get_size() / Vector2(4, 2)
				var face := int(state.faces[index])
				draw_texture_rect_region(sheet, photo, Rect2(Vector2(face % 4, face / 4) * cell + cell * Vector2(0.08, 0.04), cell * Vector2(0.84, 0.92)))
		draw_rect(Rect2(rect.position + Vector2(10, CARD.y - 17), Vector2(CARD.x * 0.6, 4)), Color("#7a705c"))
		draw_rect(Rect2(rect.position + Vector2(10, CARD.y - 10), Vector2(CARD.x * 0.4, 4)), Color("#7a705c"))
	draw_set_transform(Vector2.ZERO)


func _draw_pot(losing: bool) -> void:
	var at := Vector2(196, 470)
	var pot := 0 if losing else int(state.pot)
	var going := fade(state.take_at, state.take)
	if going > 0.0: pot = int(state.taken)
	var lift := Vector2(-20, 190) * (1.0 - going) if going > 0.0 else Vector2.ZERO
	for index in mini(16, ceili(pot / 25.0)):
		var column := index / 6
		var chip := at + lift + Vector2(-48 + column * 48, 40 - (index % 6) * 10)
		draw_set_transform(chip, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2(0, 8), 24, Color("#3a1210"))
		draw_circle(Vector2.ZERO, 24, [Color("#a8382c"), Color("#c49a3f"), Color("#3f8f8a")][column % 3])
		draw_arc(Vector2.ZERO, 17, 0, TAU, 14, CREAM, 3.0)
	draw_set_transform(Vector2.ZERO)
	aside(terminal_plate.bind(Rect2(96, 356, 200, 74)))
	readout(Vector2(196, 380), "桌上", 20, TERM_DIM)
	readout(Vector2(196, 408), str(pot), 36, WARM if pot > 0 else TERM_DIM, 1.0 + 0.25 * fade(state.flip_at, 0.2), 1.0, false, _digits)
	if pot > 0 and going <= 0.0 and not losing: readout(Vector2(196, 450), "再翻一張 %d" % int(state.next_pot), 20, CREAM)
	if bool(state.doubled): readout(Vector2(196, 336), "賭注 ×2", 26, RED)


func _draw_losses() -> void:
	var gone: Array = state.losses
	for index in mini(gone.size(), int(state.lost)):
		var tag := Rect2(1084, 226 + index * 38, 150, 32)
		draw_rect(tag, Color("#c9b88f"))
		draw_circle(tag.position + Vector2(12, 16), 5, Color("#14100c"))
		label(tag.get_center() + Vector2(8, 0), "押掉%s" % gone[index], 20, Color("#2a1d12"), 1.0, 1.0, false)
