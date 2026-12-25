extends Node3D
## One ride where it stands in the park: the machine, its gate and sticker
## machine, the ground it keeps clear, and the person who came back from it.
## With nobody aboard it turns by itself, empty seats and all, until the stickers
## have brought enough people back to fill them.
const Catalog := preload("res://game/rides/ride_catalog.gd")
const Front := preload("res://game/rides/ride_front.gd")
const Rider := preload("res://game/rides/rider.gd")
const Homecomers := preload("res://game/world/homecomers.gd")
const PropTouch := preload("res://game/world/prop_touch.gd")
## A full ride still keeps a seat or two free.
const FULL := 0.8
## Seconds between arms down and arms up.
const CHEER := 2.3

const REST := 5.0
## Nights without its sticker a ride runs slower and half dark.
const WORN := 0.4
## Before the park has any power a ride only keeps a few dead bulbs.
const COLD := 0.0
const WHOLE := 1.0

var id := ""
var row: Dictionary = {}
var rig: Node3D
var front: Node3D
var awake := false
var boarded := false
var still := false
## Second of the run the machine shows; negative while it rests between runs.
var clock := -REST
## The light all those bulbs throw on the ground and on whoever stands there.
var _spill: OmniLight3D
var _night := 1.0
var _whole := false
## Whether the park has power at all; without it nothing turns and nobody boards.
var live := true
## What a cutscene has turned the power to, 0 (a power cut) to 1; below zero the
## park decides.
var _staged := -1.0
## People who came back and got on: sprites in the seats, and who they are.
var riders: Array[Rider] = []
var aboard: Array[String] = []
var _cheer := false


func assemble(ride_id: String) -> void:
	id = ride_id
	row = Catalog.ROWS[id]
	name = "Ride_" + id
	position = Vector3(row.at.x, float(row.get("y", 0.0)), row.at.y)
	rotation.y = deg_to_rad(float(row.get("yaw", 0.0)))
	rig = Catalog.build(id)
	add_child(rig)
	front = Front.new()
	front.name = "Front"
	front.title = str(row.name)
	front.radius = float(row.radius)
	front.tint = row.tint
	front.gate = row.gate
	front.booth = row.booth
	front.paved = bool(row.get("paved", true))
	add_child(front)
	front.assemble()
	_block()
	_spill = OmniLight3D.new()
	_spill.name = "BulbSpill"
	_spill.light_color = rig.glow
	_spill.light_specular = 0.2
	_spill.omni_attenuation = 1.3
	_spill.distance_fade_enabled = true
	_spill.distance_fade_begin = 48.0
	_spill.distance_fade_length = 12.0
	add_child(_spill)


## Tell the paint where its light is. Call once the site stands in the tree.
func settle() -> void:
	rig.settle()
	_spill.position = rig.heart + Vector3(0, 0.8, 1.2)
	_spill.omni_range = clampf(rig.reach * 1.7, 9.0, 18.0)
	_light_up()
	front.settle()


func set_whole(whole: bool) -> void:
	_whole = whole
	_feed()


## The power of the whole park coming on, or not there yet.
func set_live(value: bool, seconds := 0.0) -> void:
	if live == value: return
	live = value
	clock = -0.4
	_halt()
	_feed()
	_switch(seconds)


## Show another power than the park has, 0 to 1. unstage() gives the park's back.
func stage(power: float) -> void:
	_staged = clampf(power, 0.0, 1.0)
	_feed()
	_switch()


func unstage() -> void:
	if _staged < 0.0: return
	_staged = -1.0
	_halt()
	_feed()
	_switch()


## Something is there to turn the machine: the park's power, or a cutscene.
func runs() -> bool:
	return live or _staged >= 0.0


func _power() -> float:
	if _staged >= 0.0: return _staged
	return COLD if not live else WHOLE if _whole else WORN


## Without anything to turn it the machine is back at its platform.
func _halt() -> void:
	if runs() or boarded: return
	clock = -0.4
	rig.pose(0.0)


func _switch(seconds := 0.0) -> void:
	rig.set_lit(1.0 if runs() else 0.0, seconds)
	front.set_lit(1.0 if runs() else 0.0, seconds)


func _feed() -> void:
	var power := _power()
	rig.set_power(power)
	front.set_power(clampf(power * 1.55, 0.0, 1.0))
	rig.set_night(_night)
	front.set_night(_night)
	front.dim_signs(_staged >= 0.0)
	_light_up()


## Jump to a second of the run; it goes on from there.
func hold_at(second: float) -> void:
	clock = clampf(second, 0.0, rig.seconds)
	rig.pose(clock)


## Fill the free seats with people of `ids`, as many as `share` (0..1) asks for.
## The player's own seat and the one that was never empty are not given away.
func fill(ids: Array[String], share: float) -> void:
	var free: Array[int] = []
	for number in rig.seats.size():
		if number != 0 and number != int(row.get("guest", 1)): free.append(number)
	# At least as many stay on the ground, or nobody would be left to meet.
	var many := mini(ceili(free.size() * clampf(share, 0.0, 1.0) * FULL), ids.size() / 2)
	if many == riders.size() and aboard.all(func(who: String) -> bool: return who in ids): return
	for piece in riders: piece.queue_free()
	riders.clear()
	aboard.clear()
	ids = _mixed(ids)
	for index in many:
		# Spread out over the ride, not all in the first car.
		var made := Rider.new()
		rig.seats[free[index * free.size() / many]].add_child(made)
		riders.append(made)
		aboard.append(ids[index])
	_seat_riders()
	_light_riders()


## Everybody who looks like nobody before them first, so no twins share a car.
static func _mixed(ids: Array[String]) -> Array[String]:
	var seen := {}
	var twins: Array[String] = []
	var order: Array[String] = []
	for who in ids:
		var look := Homecomers.drawing(who)
		(twins if seen.has(look) else order).append(who)
		seen[look] = true
	order.append_array(twins)
	return order


func _seat_riders() -> void:
	var standing := bool(row.get("standing", false))
	for index in riders.size():
		# Arms go up only where nobody can see that the picture stands.
		var glad := _cheer and index % 3 != 0 and (standing or riders[index].get_parent().has_meta("bar"))
		var cell := "pose" if glad else "look" if standing else "sit"
		Homecomers.dress(riders[index], aboard[index], cell)
		riders[index].dressed(0.0 if standing or cell == "sit" else Homecomers.sink(aboard[index]))


func _light_riders() -> void:
	for made in riders: made.modulate = Color.WHITE.lerp(Color("#8f97b4"), clampf((_night - 0.25) / 0.75, 0.0, 1.0))


## Turn everyone aboard to `lens`, and let them throw their arms up now and then.
func face_riders(lens: Camera3D, at: float) -> void:
	if riders.is_empty(): return
	var cheer: bool = at > 3.0 and at < rig.seconds - 3.0 and fposmod(at, CHEER * 2.0) > CHEER
	if cheer != _cheer:
		_cheer = cheer
		_seat_riders()
	for made in riders: made.face(lens)


func set_night(share: float) -> void:
	rig.set_night(share)
	front.set_night(share)
	_night = share
	_light_riders()
	_light_up()


func _light_up() -> void:
	var power := _power()
	_spill.light_energy = _night * (remap(power, WORN, WHOLE, 1.7, 3.2) if power >= WORN else 1.7 * power / WORN)
	_spill.visible = _night > 0.3 and power > 0.0


func set_still(value: bool) -> void:
	still = value
	rig.set_motion(not value)
	front.set_motion(not value)
	if value and not boarded: rig.pose(0.0)


func wake(value: bool) -> void:
	awake = value
	visible = value or bool(row.get("landmark", false))
	set_process(value)


func _process(delta: float) -> void:
	if boarded or still or not runs(): return
	# Worn machines take their time.
	clock += delta * lerpf(0.72, 1.0, rig.power)
	if clock >= rig.seconds: clock = -REST
	rig.pose(maxf(clock, 0.0))


func _block() -> void:
	var body := StaticBody3D.new()
	body.name = "Keepout"
	add_child(body)
	for area: Rect2 in row.block:
		_box(body, Vector3(area.get_center().x, 1.0, area.get_center().y), Vector3(area.size.x, 2.4, area.size.y))
	_box(body, (row.booth as Vector3) + Vector3(0, 1.0, 0), Vector3(1.9, 2.4, 1.2))
	for side: float in [-1.0, 1.0]: _box(body, (row.gate as Vector3) + Vector3(side * 1.75, 1.0, -0.75), Vector3(0.45, 2.4, 0.45))
	_answer("flash", row.booth, 1.5)
	for side: float in [-1.0, 1.0]: _answer("lamp", (row.gate as Vector3) + Vector3(side * 1.75, 0.0, -0.75), 0.9)


## Whoever bumps into the machine or a gate post gets an answer.
func _answer(kind: String, at: Vector3, reach: float) -> void:
	var park := get_parent().get("world") as Node3D
	if park != null: PropTouch.add(park, kind, park.to_local(to_global(at)), reach, 1.4)


func _box(body: StaticBody3D, at: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)
