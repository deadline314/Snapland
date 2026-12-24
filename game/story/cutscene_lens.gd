extends RefCounted
## Where the lens stands at any moment of a shot. Pure arithmetic: the player, the
## review reel and the tests all ask here.
const Book := preload("res://game/story/cutscene_book.gd")


## {eye, look, height} at `share` (0..1) of a shot whose places are measured from `origin`.
static func view(shot: Dictionary, origin: Vector3, share: float) -> Dictionary:
	var at := eased(share, str(shot.get("ease", "both")))
	var spots: Array = Book.places(shot.look).map(func(row: Array) -> Vector3: return Book.spot(row))
	var look: Vector3 = origin + track(spots, at)
	var yaw := deg_to_rad(number(shot.yaw, at))
	var pitch := deg_to_rad(number(shot.pitch, at))
	var from := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	return {"eye": look + from * number(shot.away, at), "look": look, "height": number(shot.height, at)}


## The picture of a camera that is already standing somewhere.
static func of(lens: Camera3D) -> Dictionary:
	var depth: float = lens.focus_depth if "focus_depth" in lens else 29.4
	return {"eye": lens.global_position, "look": lens.global_position - lens.global_basis.z * depth, "height": lens.size, "lift": lens.v_offset}


## Between two pictures; exactly `to` at 1.
static func blend(from: Dictionary, to: Dictionary, share: float) -> Dictionary:
	return {
		"eye": (from.eye as Vector3).lerp(to.eye, share), "look": (from.look as Vector3).lerp(to.look, share),
		"height": lerpf(from.height, to.height, share), "lift": lerpf(float(from.get("lift", 0.0)), float(to.get("lift", 0.0)), share),
	}


static func aim(lens: Camera3D, picture: Dictionary) -> void:
	var eye: Vector3 = picture.eye
	var look: Vector3 = picture.look
	if eye.is_equal_approx(look): return
	lens.global_position = eye
	lens.look_at(look)
	lens.focus_depth = eye.distance_to(look)
	lens.size = float(picture.height)
	lens.v_offset = float(picture.get("lift", 0.0))
	lens.refresh()


static func eased(share: float, ease: String) -> float:
	var at := clampf(share, 0.0, 1.0)
	match ease:
		"in": return at * at
		"out": return 1.0 - (1.0 - at) * (1.0 - at)
		"none": return at
	return at * at * (3.0 - 2.0 * at)


static func number(value: Variant, at: float) -> float:
	return float(track(value, at)) if value is Array else float(value)


## A smooth pass through every key, evenly spaced; straight between two.
static func track(keys: Array, at: float) -> Variant:
	if keys.size() == 1: return keys[0]
	var last := keys.size() - 1
	var place := clampf(at, 0.0, 1.0) * last
	var index := mini(int(place), last - 1)
	var share := place - index
	if last == 1: return lerp(keys[0], keys[1], share)
	var a: Variant = keys[maxi(index - 1, 0)]
	var b: Variant = keys[index]
	var c: Variant = keys[index + 1]
	var d: Variant = keys[mini(index + 2, last)]
	var squared := share * share
	return 0.5 * (2.0 * b + (c - a) * share + (2.0 * a - 5.0 * b + 4.0 * c - d) * squared + (3.0 * b - a - 3.0 * c + d) * squared * share)
