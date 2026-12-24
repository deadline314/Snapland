extends "res://game/rides/ride_front.gd"
## The sticker machine alone, without a ride behind it.


func _shape() -> void:
	booth = Vector3.ZERO
	heart = Vector3(0.3, 1.6, 0.8)
	reach = 4.0
	glow = PINK.lightened(0.2)
	var s := Kit.Sculpt.new()
	_machine(s)
	part("Booth", s, body(0.45, 0.12, 0.3))
