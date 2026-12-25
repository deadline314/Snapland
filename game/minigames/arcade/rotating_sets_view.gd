extends "res://game/minigames/arcade/house_band_view.gd"

const PITCH := 212.0
var scenery: Texture2D


func _init() -> void:
	super()
	word_anchor = Vector2(640, 190)


func _ready() -> void:
	super()
	scenery = DistrictArt.open(DistrictArt.FLATS)


func _draw_scene() -> void:
	if state.missed:
		_ghost_house()
		return
	var anchor := 534.0 if state.duo else 640.0
	var panels := 2 if state.duo else 1
	var winner: bool = state.aligned
	var trim := MINT if winner else GOLD
	var motion := float(state.wheel) if not reduced_motion else roundf(float(state.wheel) * 4) * 0.25
	_turntable(motion)
	for i in 10:
		var offset := wrapf(i - motion, -5, 5)
		if absf(offset) > 3.6:
			continue
		var diff := (anchor - 640) / PITCH + offset
		var center := Vector2(640 + PITCH * diff, 283 - minf(65, diff * diff * 7.0))
		var scale_factor := maxf(0.69, 1.0 - diff * diff * 0.029)
		_flat(i, center, scale_factor)
	var direction := Vector2(-float(state.direction), 0)
	for side in [-1, 1]:
		direction_mark(Vector2(640 + side * 430, 451), direction, LAMP)
		direction_mark(Vector2(640 + side * 430, 451) + direction * 33, direction, GOLD)
	for j in panels:
		var x := anchor + j * PITCH
		var zone := posmod(int(state.target) + j, 10)
		var aim := Rect2(x - 104, 176, 208, 235)
		draw_rect(aim, NAVY, false, 13)
		draw_rect(aim, trim, false, 7)
		var feet := Vector2(x, 555)
		spotlight(feet, 97, winner)
		musician(zone, feet, 145)
		marquee(feet + Vector2(0, 44), PARKS[zone], 159, trim)
		if winner:
			sparkle(aim.position, 14)
			sparkle(aim.end, 14)
	readout(Vector2(246, 560), "停！" if winner else "等他的家鄉轉進框裡", 28, trim)


func _turntable(motion: float) -> void:
	# A timber platform with a brass skirt. Rotate seams under the scenery,
	# leaving the alignment marks fixed against the stage.
	var centre := Vector2(640, 354)
	var rim := Vector2(629, 91)
	draw_set_transform(centre, 0, Vector2(1, rim.y / rim.x))
	draw_circle(Vector2(0, 223), rim.x + 3, INK)
	draw_circle(Vector2(0, 174), rim.x, VELVET)
	draw_circle(Vector2(0, 20), rim.x + 4, GILT)
	draw_circle(Vector2.ZERO, rim.x - 3, Color("#754033"))
	draw_set_transform(Vector2.ZERO)
	for i in 48:
		var angle := (i / 48.0 - motion / 20.0) * TAU
		var ray := Vector2.from_angle(angle) * rim
		draw_line(centre, centre + ray * 0.991, Color("#4f2b33"), 4)
		draw_line(centre, centre + ray * 0.991 + Vector2(3, 0), Color(0.98, 0.68, 0.42, 0.28), 2)
		if ray.y > 0:
			var lamp := centre + ray + Vector2(0, 14)
			draw_circle(lamp, 7, INK)
			draw_circle(lamp, 5, LAMP)
			if i % 3 == 0:
				sparkle(lamp, 10, CREAM)


func _flat(zone: int, center: Vector2, zoom: float) -> void:
	var half := Vector2.ONE * 95 * zoom
	var photo := Rect2(center - half, half * 2)
	draw_rect(photo.grow(6), NAVY)
	draw_rect(photo.grow(3), KRAFT)
	if scenery:
		draw_texture_rect_region(scenery, photo, DistrictArt.cell(scenery, zone, 2))
	else:
		draw_rect(photo, COLORS[zone])
	var nameplate := Vector2(center.x, center.y + half.y - 8)
	panel(Rect2(nameplate - Vector2(63, 19), Vector2(126, 38)), "velvet", NAVY, GILT, 3)
	label(nameplate, PARKS[zone], 23)


func _ghost_house() -> void:
	var phase := miss_phase(0.72)
	_flat(7, Vector2(465, 355), 1.71)
	var jump := smoothstep(0.14, 0.8, phase)
	var hit := smoothstep(0.45, 0.69, phase)
	actor(Vector2(783, 551), 4.26, &"up", "shocked", 1.27 * hit)
	var foot := Vector2(443 + 286 * jump, 544 - sin(PI * jump) * 164)
	musician(2, foot, 193)
	label(foot - Vector2(0, 219), "咦！", 35, GOLD)
	if phase > 0.56:
		sparkle(Vector2(787, 451), 39, GOLD)
	marquee(Vector2(642, 602), "糖果工廠怎麼變成鬼屋？", 414)
