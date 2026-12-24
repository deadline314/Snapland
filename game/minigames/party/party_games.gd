extends RefCounted
## The games of an evening, in order. Another game is another line here: its rules
## (extends party_round.gd), its picture (extends party_round_view.gd), its music.

const LIST := [
	{"rules": "res://game/minigames/party/balloon_round.gd", "view": "res://game/minigames/party/balloon_view.gd", "music": "toy"},
	{"rules": "res://game/minigames/party/director_round.gd", "view": "res://game/minigames/party/director_view.gd", "music": "cinema"},
	{"rules": "res://game/minigames/party/squeeze_round.gd", "view": "res://game/minigames/party/squeeze_view.gd", "music": "circus"},
]
