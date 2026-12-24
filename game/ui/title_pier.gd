extends "res://game/world/pier.gd"
## The long pier as the title shows it. The coaster runs behind it there, so the
## station's roof gets a floor of its own.


func _station(s: Kit.Sculpt) -> void:
	super(s)
	var floor_area := Rect2(-10.5, 0.2, 3.6, 10.6)
	_boards(s, floor_area)
	_piles(s, floor_area)
