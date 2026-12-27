extends RefCounted
## Arcade expressions and hand signs on the registered 144 × 180 card.
## Shoulder seams and hands are fixed to the idle cel. Keep the entire face,
## costume hem and both boots in their original positions. Only the resting
## sleeve and fingers on the moving side give way to the gesture.
const INK := Color("#100f22")
const LIP := Color("#511f2e")
const CUFF := Color("#de5238")
const LIGHT := Color("#fffbeb")
const WATER := Color("#96edff")
const LEATHER := Color("#623622")
const TEAL := Color("#388298")
const SWATCH := {"outfit-tide": TEAL, "outfit-rainvest": TEAL, "outfit-gold": Color("#ce9d42"),
	"outfit-navy": Color("#385080"), "outfit-coral": Color("#dc685a")}
var skin: Color
var cloth: Color
var rain: bool
var _raised := {}


func _init(complexion: Color, outfit: String) -> void:
	skin = complexion
	cloth = SWATCH.get(outfit, TEAL)
	rain = outfit == "outfit-rainvest"


func perform(card: Image, pose: StringName, front: bool, mood: String) -> void:
	if front and mood != "plain": _face(card, mood)
	if pose == &"left" or pose == &"up" or (pose == &"nose" and front):
		_sleeve(card, pose, front, -1)
	if pose == &"right" or pose == &"up":
		_sleeve(card, pose, front, 1)


## A cuff lies in front of the strap. Reveal the coat and the side of the
## satchel when the hand leaves the camera. The yellow raincoat opens higher.
func _lapel(card: Image, front: bool, side: int) -> void:
	var centre := 74 if front else 72
	var seam := (9 if front else 16)
	var end := (124 if front else 125) if rain else (130 if front else 128)
	var edge := 24 if front else 23
	var slate := cloth.darkened(0.29)
	var lining := cloth.darkened(0.55)
	for y in range(103, end):
		var width := edge + maxi(0, y - 120) / 3
		var outer := 34 if y > 110 else (29 + (y - 103) / 2)
		var line := centre + width * side
		var start := centre + seam * side
		var extent := centre + outer * side
		card.fill_rect(Rect2i(mini(start, extent), y, outer - seam + 1, 1), Color.TRANSPARENT)
		card.fill_rect(Rect2i(mini(start, line), y, width - seam + 1, 1), INK)
		if front:
			card.fill_rect(Rect2i(start + (2 if side > 0 else -13), y, 12, 1), slate)
			card.set_pixel(start + side * 2, y, lining)
			if y < 114:
				var strap := centre + side * (15 + (112 - y) / 3)
				card.fill_rect(Rect2i(strap - 3, y, 7, 1), LEATHER)
		else:
			card.fill_rect(Rect2i(start + (2 if side > 0 else -6), y, 5, 1), slate)
		card.set_pixel(line - side * 2, y, lining)


## Shared hand pivots in card pixels. Props use these same points after
## lean or landing squash. The fingers do not move with the hit area.
static func grip(pose: StringName, side: int) -> Vector2:
	match pose:
		&"carry": return Vector2(72 + side * 54, 68)
		&"up": return Vector2(72 + side * 43, 69)
		&"nose": return Vector2(75, 91)
		&"idle": return Vector2(74 + side * 15, 118)
		_: return Vector2(72 + side * 53, 105)


func _sleeve(card: Image, pose: StringName, front: bool, side: int) -> void:
	_lapel(card, front, side)
	var up := pose == &"up"
	var nose := pose == &"nose"
	var shoulder := Vector2(73 + side * 20, 109)
	var elbow := Vector2(73 + side * 37, 108)
	var hand := grip(pose, side)
	if up:
		elbow = Vector2(72 + side * 38, 91)
	elif nose:
		elbow = Vector2(53, 122)
	_arm(card, shoulder, elbow, hand, side, up, nose)


## In profile the near hand stays on the camera. Place just the far arm
## behind the original, with its glove visible beyond the brim. The complete
## coat, bag, swinging cuff and both walking legs stay on top of that arm.
func carry(profile: Image, side: int) -> Image:
	if not _raised.has(side):
		var under := Image.create_empty(profile.get_width(), profile.get_height(), false, Image.FORMAT_RGBA8)
		var elbow := Vector2(72 + side * 45, 96)
		_arm(under, Vector2(72 + side * 10, 107), elbow, grip(&"carry", side), side, true, false)
		var bounds := under.get_used_rect()
		_raised[side] = {"box":bounds, "arm":under.get_region(bounds)}
	var area: Rect2i = _raised[side].box
	var sleeve: Image = _raised[side].arm
	var mix := sleeve.duplicate() as Image
	mix.blend_rect(profile, area, Vector2i.ZERO)
	# Avoid roundoff even in transparent pixels outside the sleeve.
	profile.blit_rect_mask(mix, sleeve, Rect2i(Vector2i.ZERO, area.size), area.position)
	return profile


func _arm(card: Image, shoulder: Vector2, elbow: Vector2, hand: Vector2, side: int, up: bool, nose: bool) -> void:
	var end := hand.move_toward(elbow, 11)
	var wrist := hand.move_toward(elbow, 6)
	var trim := hand.move_toward(elbow, 14)
	var shade := cloth.darkened(0.28)
	_line(card, shoulder, elbow, 10, INK)
	_line(card, elbow, end, 10, INK)
	_line(card, shoulder, elbow, 8, shade)
	_line(card, elbow, end, 8, shade)
	_line(card, shoulder + Vector2(0, -2), elbow + Vector2(0, -2), 6, cloth)
	_line(card, elbow + Vector2(0, -2), end + Vector2(0, -2), 6, cloth)
	_line(card, shoulder + Vector2(0, -6), elbow + Vector2(0, -6), 1, cloth.lightened(0.23))
	_line(card, trim, wrist, 8, INK)
	_line(card, trim, wrist, 6, CUFF.darkened(0.28))
	_line(card, trim + Vector2(0, -2), wrist + Vector2(0, -2), 4, CUFF)
	_disk(card, hand, 9, INK)
	_disk(card, hand, 7, skin.darkened(0.24))
	_disk(card, hand - Vector2(0, 2), 5, skin)
	_disk(card, hand - Vector2(side * 2, 5), 2, skin.lightened(0.21))
	var thumb := hand + (Vector2(-side * 6, 2) if up else Vector2(-side * 3, -6))
	_disk(card, thumb, 4, INK)
	_disk(card, thumb, 2, skin)
	if nose: _line(card, hand, hand + Vector2(3, -5), 2, skin)


func _face(card: Image, mood: String) -> void:
	var mouth := Vector2(76, 92)
	if mood == "shocked":
		_disk(card, mouth, 5, INK)
		_disk(card, mouth, 3, LIP)
		_line(card, mouth + Vector2(-1, 2), mouth + Vector2(1, 2), 1, Color("#ff988a"))
		for x in [68, 85]:
			_disk(card, Vector2(x, 84), 6, LIGHT)
			_disk(card, Vector2(x, 84), 4, INK)
			_disk(card, Vector2(x + 1, 82), 1, Color.WHITE)
	elif mood == "tongue":
		_line(card, mouth - Vector2(6, 0), mouth + Vector2(6, 0), 2, INK)
		_line(card, mouth, mouth + Vector2(0, 5), 5, INK)
		_line(card, mouth, mouth + Vector2(0, 5), 3, Color("#ff7f91"))
		_line(card, mouth, mouth + Vector2(0, 2), 1, Color("#ba4161"))
	elif mood == "blink":
		for x in [68, 85]:
			_disk(card, Vector2(x, 84), 6, skin)
			for step in range(-5, 6): _disk(card, Vector2(x + step, 87 - step * step / 9), 1, INK)
	elif mood in ["sorry", "soaked", "stinky"]:
		for side in [-1, 1]:
			var eye := Vector2(68 if side == -1 else 85, 84)
			_disk(card, eye, 6, skin)
			var inside := eye - Vector2(side * 4, -1)
			_line(card, inside, eye + Vector2(side * 5, -3), 1, INK)
			_line(card, inside, eye + Vector2(side * 5, 3), 1, INK)
			_disk(card, eye + Vector2(side * 4, 5), 2, WATER)
			_line(card, mouth, mouth + Vector2(side * 4, 2), 1, LIP)
		if mood == "soaked":
			_drop(card, Vector2(42, 73))
			_drop(card, Vector2(102, 82))
			_drop(card, Vector2(93, 49))


static func startled_profile(card: Image) -> void:
	_drop(card, Vector2(44, 79))


static func _drop(card: Image, at: Vector2) -> void:
	_disk(card, at, 4, INK)
	_line(card, at, at - Vector2(0, 6), 1, WATER)
	_disk(card, at, 3, WATER)
	_disk(card, at - Vector2(1, 1), 1, LIGHT)


static func _line(card: Image, a: Vector2, b: Vector2, radius: int, tone: Color) -> void:
	var ticks := maxi(1, ceili(a.distance_to(b) / maxf(1.0, radius * 0.48)))
	for i in ticks + 1: _disk(card, a.lerp(b, float(i) / ticks), radius, tone)


static func _disk(card: Image, center: Vector2, radius: int, color: Color) -> void:
	var at := Vector2i(center.round())
	for y in range(-radius, radius + 1):
		var span := roundi(sqrt(float(radius * radius - y * y)))
		card.fill_rect(Rect2i(at.x - span, at.y + y, 2 * span + 1, 1), color)
