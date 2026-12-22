extends "res://game/minigames/arcade/arcade_challenge.gd"
## What the twelve harbor games share: held keys from ArcadeChallenge, and a
## comic beat that leaves the sea moving while the player lies in it.

## Foley cues of arcade_foley.gd, next to the chime pitches.
const LATCH := 128
const SPLASH := 129
const THUNDER := 130
const GULL := 131
const CROWD := 132

var down_at := -99.0
var down_for := 1.0


func _restart() -> void:
	down_at = -99.0
	down_for = 1.0
	super._restart()


## The joke of this game: `seconds` in which the player cannot do a thing.
func fall(word: String, seconds: float) -> void:
	down_at = clock
	down_for = seconds
	funny_fail(word)


func down() -> bool:
	return clock - down_at < down_for


## True once the player has done something; nothing pays before that.
func earns() -> bool:
	return stage == "play" and touched


func _snapshot(into: Dictionary) -> void:
	super._snapshot(into)
	into.down_at = down_at
	into.down_for = down_for
	into.down = down()
