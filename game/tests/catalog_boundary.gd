extends RefCounted
## A real-looking ID immediately beyond the delivered catalog. Do not use
## size + 1: district lists may have empty slots or be reordered.
const Games = preload("res://game/core/game_catalog.gd")
static var _next := ""


static func undelivered() -> String:
	if _next.is_empty():
		var last := 0
		for row in Games.all_definitions():
			last = maxi(last, str(row.id).trim_prefix("game-").to_int())
		_next = "game-%03d" % (last + 1)
	return _next
