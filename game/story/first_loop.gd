extends RefCounted
## The first trip round what the game is about: play a game for photographs, print
## one, and see the park get its power back because of it. Pure rules over the plain
## state NextStop reads, so the note, the rides and the menu always agree.
##
## Leading: the note walks the player round. Powered: the park has its lights. A
## save with a print, or one that skipped the trip, is always powered and never led.

## Kept with the lessons once the trip has been seen, or skipped.
const DONE := "first-loop"
## One key, one minute, and the closest game to where the player reports.
const GAME := "game-003"
## The machine that can be seen turning from all over the avenue.
const RIDE := "pier_swing"
const REPORT := "photo-welcome-story-1"
const GAMES := "photo-welcome-game-"
const WITNESS := "quest-002"
## Whoever has this many has found their own way round.
const LED_UNTIL := 6


static func powered(state: Dictionary) -> bool:
	return int(state.get("prints", 0)) > 0 or bool(state.get("loop_done", false))


static func leading(state: Dictionary) -> bool:
	return not powered(state) and int(state.get("cards", 0)) < LED_UNTIL and int((state.get("steps", {}) as Dictionary).get(WITNESS, 0)) == 0


## The game of the trip has been won: a photograph is waiting to be printed.
static func has_picture(state: Dictionary) -> bool:
	return (state.get("photos", {}) as Dictionary).keys().any(func(id: String) -> bool: return id.begins_with(GAMES))
