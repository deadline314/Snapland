extends "res://game/minigames/arcade/theatre_view.gd"

const FLOWERS := [Color("#ff807e"),Color("#ffca45"),Color("#61f7e3"),Color("#bb99ff"),Color("#fbadd7")]
const HEAD := Vector2(640, 431)


func _init() -> void:
	super()
	location = SetPiece.NIGHT
	word_anchor = Vector2(640, 256)


func _draw_scene() -> void:
	var foot := Vector2(640, 613)
	spotlight(foot, 115, true)
	if state.missed:
		_rebound(foot)
		return
	actor(foot, 3.8, &"up" if age(float(state.hit_at)) < 0.4 else &"idle", "plain", 0.0, false)
	for bloom: Dictionary in state.blooms:
		_flower(_at(bloom), bloom.age, bloom.quality, bloom.index)
	for i in state.stars.size():
		var star: Dictionary = state.stars[i]
		if star.wait <= star.duration:
			_rise(star, i == 0)
	if state.stars.size() > 1:
		aside(marquee.bind(Vector2(644, 362), "一次兩顆　分開按", 207, LAMP, 22))


func _at(star: Dictionary, before := 0.0) -> Vector2:
	var t := clampf((star.wait + before) / star.duration, -0.45, 1.0)
	var sway := 59.0 * sin(2.4 * PI * t) * t if star.sway and not reduced_motion else 0.0
	return Vector2(star.x + sway, star.y + (578 - star.y) * t * t)


func _rise(star: Dictionary, first: bool) -> void:
	var p := _at(star)
	var color: Color = FLOWERS[star.index]
	var top := Vector2(star.x, star.y)
	var prime: bool = first and absf(star.wait) <= state.opening
	for i in 10:
		var prev := _at(star, 0.045 * (i+1))
		var side := Vector2(5 if i % 2 == 0 else -5, 0)
		draw_circle(prev + side, 7.0 - i * 0.49, Color(color, 0.83 - i * 0.073))
	if first:
		var radius := 26 + clampf(star.wait - state.opening, 0, 1) * 56
		draw_arc(top, radius, 0, TAU, 42, MINT if prime else KRAFT, 4)
		if prime:
			readout(top - Vector2(0, 51), "現在！", 24, MINT)
		else:
			direction_mark(top - Vector2(0, 51), Vector2.DOWN, CREAM, 3.0)
	draw_circle(p, 21 if first else 15, color)
	sparkle(p, 26 if first else 19, CREAM)


func _flower(p: Vector2, seconds: float, quality: float, kind: int) -> void:
	var tone: Color = FLOWERS[kind]
	var span := 51 + quality * 119
	var age_f := 0.48 if reduced_motion else clampf(seconds / 1.3, 0, 1)
	var radius := span * (1.0 - pow(1.0 - age_f, 4.0))
	var fade := 1.0 - smoothstep(0.71, 1.34, seconds)
	var fall := Vector2(0, age_f * age_f * 116)
	var petals := 5 + kind
	for i in 48:
		var angle := i * TAU / 48.0
		var distance := radius * (0.79 + 0.21 * cos(petals * angle))
		var axis := Vector2.from_angle(angle)
		var start := p + fall * 0.68 + axis * distance * 0.77
		var end := p + fall + axis * distance
		var color := Color(tone if i % 3 else LAMP, fade)
		draw_line(start, end, color, 3.6)
		draw_circle(end, 4.2, Color(CREAM, fade))
		if i % 3 == 0:
			sparkle(p + fall * 0.69 + axis * distance * 0.53, 9.0 * fade, color)
	if age_f < 0.55:
		sparkle(p + fall, 23, CREAM)


func _rebound(foot: Vector2) -> void:
	var phase := miss_phase(0.73)
	actor(foot, 4, &"up", "shocked")
	if phase < 0.33 and not state.stars.is_empty():
		var origin := _at(state.stars[0])
		sparkle(origin.lerp(HEAD, pow(phase / 0.33, 2)), 23)
		return
	_flower(HEAD, phase - 0.3, 0.83, 0)
	for i in 6:
		var puff := Vector2(31 * sin(i * 3.7 + phase * 7), -i * 24 - phase * 38)
		bead(HEAD + puff, Vector2.ONE * (24 - 2 * i), Color("#848298"))
	readout(Vector2(424, 558), "下次早一點按！", 24, LAMP)
