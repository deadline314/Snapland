extends Node3D
## One ride where it stands in the park: the machine, its gate and sticker
## machine, the ground it keeps clear, and the person who came back from it.
## With nobody aboard it turns by itself, empty seats and all.
const Catalog := preload("res://game/rides/ride_catalog.gd")
const Front := preload("res://game/rides/ride_front.gd")

const REST := 5.0
## Nights without its sticker a ride runs slower and half dark.
const WORN := 0.4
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
	rig.set_power(WHOLE if whole else WORN)
	front.set_power(WHOLE if whole else 0.62)
	_whole = whole
	_light_up()


func set_night(share: float) -> void:
	rig.set_night(share)
	front.set_night(share)
	_night = share
	_light_up()


func _light_up() -> void:
	_spill.light_energy = _night * (3.2 if _whole else 1.7)
	_spill.visible = _night > 0.3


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
	if boarded or still: return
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


func _box(body: StaticBody3D, at: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)
