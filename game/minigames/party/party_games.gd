extends RefCounted
## The games people can play together. Another game is another line here: its rules
## (extends party_round.gd), its picture (extends party_round_view.gd), its music.
## An evening draws three of them, first the ones that have not come up yet.

const HERE := "res://game/minigames/party/"
const EVENING := 3
const LIST := [
	{"id": "balloon", "rules": HERE + "balloon_round.gd", "view": HERE + "balloon_view.gd", "music": "toy"},
	{"id": "director", "rules": HERE + "director_round.gd", "view": HERE + "director_view.gd", "music": "cinema"},
	{"id": "squeeze", "rules": HERE + "squeeze_round.gd", "view": HERE + "squeeze_view.gd", "music": "circus"},
	{"id": "chairs", "rules": HERE + "chairs_round.gd", "view": HERE + "chairs_view.gd", "music": "welcome"},
	{"id": "fish", "rules": HERE + "fish_round.gd", "view": HERE + "fish_view.gd", "music": "garden"},
	{"id": "stare", "rules": HERE + "stare_round.gd", "view": HERE + "stare_view.gd", "music": "theatre"},
	{"id": "duck", "rules": HERE + "duck_round.gd", "view": HERE + "duck_view.gd", "music": "harbor"},
	{"id": "treats", "rules": HERE + "treats_round.gd", "view": HERE + "treats_view.gd", "music": "candy"},
]

## Not played yet since everything was last mixed.
var _bag: Array[Dictionary] = []


## Three different games. When the bag runs out in the middle, the rest is mixed again.
func draw(dice: RandomNumberGenerator) -> Array[Dictionary]:
	var evening: Array[Dictionary] = []
	while evening.size() < mini(EVENING, LIST.size()):
		if _bag.is_empty(): _mix(evening, dice)
		evening.append(_bag.pop_back())
	return evening


func _mix(without: Array[Dictionary], dice: RandomNumberGenerator) -> void:
	for row: Dictionary in LIST:
		if row not in without: _bag.insert(dice.randi_range(0, _bag.size()), row)


## By name, for tests and tools.
static func named(ids: PackedStringArray) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for id in ids:
		for row: Dictionary in LIST:
			if row.id == id: found.append(row)
	return found
