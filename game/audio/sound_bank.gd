extends RefCounted
## What each synthesised effect is allowed to do at run time. Loudness is baked
## into the files by tools/audio, so this table holds behaviour only.
##
## takes: round-robin files. rank: who keeps a voice when the pool is full.
## gate: milliseconds before the same id may start again. twin: simultaneous
## copies. bend: random pitch in semitones either way.
const ROOT := "res://assets/audio/sfx/"
const COMBAT := {
	&"swing_light": {"takes": 4, "rank": 1, "gate": 45, "twin": 2, "bend": 0.7},
	&"swing_heavy": {"takes": 3, "rank": 2, "gate": 60, "twin": 2, "bend": 0.5},
	&"dash_slash": {"takes": 3, "rank": 3, "gate": 60, "twin": 2, "bend": 0.4},
	&"dodge": {"takes": 3, "rank": 2, "gate": 60, "twin": 2, "bend": 0.6},
	&"hit_light": {"takes": 4, "rank": 4, "gate": 28, "twin": 3, "bend": 0.7},
	&"hit_heavy": {"takes": 4, "rank": 6, "gate": 35, "twin": 2, "bend": 0.4},
	&"hit_finisher": {"takes": 3, "rank": 9, "gate": 90, "twin": 1, "bend": 0.2, "duck": [0.42, 0.22, 0.6]},
	&"hit_metal": {"takes": 4, "rank": 4, "gate": 40, "twin": 2, "bend": 0.6},
	&"launch": {"takes": 3, "rank": 5, "gate": 50, "twin": 2, "bend": 0.4},
	&"slam": {"takes": 3, "rank": 7, "gate": 70, "twin": 1, "bend": 0.3, "duck": [0.6, 0.12, 0.4]},
	&"guard_break": {"takes": 3, "rank": 8, "gate": 80, "twin": 1, "bend": 0.2, "duck": [0.6, 0.14, 0.45]},
	&"shutter_push": {"takes": 3, "rank": 6, "gate": 60, "twin": 1, "bend": 0.25},
	&"shutter_perfect": {"takes": 2, "rank": 9, "gate": 90, "twin": 1, "bend": 0.0, "duck": [0.3, 0.5, 0.8]},
	&"shutter_empty": {"takes": 2, "rank": 3, "gate": 90, "twin": 1, "bend": 0.4},
	&"enemy_telegraph": {"takes": 2, "rank": 8, "gate": 60, "twin": 2, "bend": 0.15},
	&"enemy_attack": {"takes": 3, "rank": 5, "gate": 50, "twin": 2, "bend": 0.5},
	&"enemy_down": {"takes": 3, "rank": 6, "gate": 60, "twin": 2, "bend": 0.5},
	&"dismantle": {"takes": 2, "rank": 7, "gate": 80, "twin": 1, "bend": 0.2},
	&"evidence": {"takes": 2, "rank": 7, "gate": 80, "twin": 1, "bend": 0.0},
	&"player_hurt": {"takes": 3, "rank": 9, "gate": 60, "twin": 1, "bend": 0.4},
	&"player_down": {"takes": 1, "rank": 10, "gate": 500, "twin": 1, "bend": 0.0, "duck": [0.3, 1.0, 1.4]},
	&"pickup_part": {"takes": 3, "rank": 2, "gate": 40, "twin": 3, "bend": 0.8},
	&"pickup_film": {"takes": 2, "rank": 3, "gate": 60, "twin": 2, "bend": 0.3},
	&"wave_start": {"takes": 1, "rank": 8, "gate": 500, "twin": 1, "bend": 0.0},
	&"boss_intro": {"takes": 1, "rank": 10, "gate": 1000, "twin": 1, "bend": 0.0, "duck": [0.25, 1.8, 1.2]},
	&"encounter_snap": {"takes": 1, "rank": 10, "gate": 500, "twin": 1, "bend": 0.0, "duck": [0.12, 1.0, 0.5]},
	&"charge_ready": {"takes": 1, "rank": 5, "gate": 120, "twin": 1, "bend": 0.0},
	&"photo_snap": {"takes": 2, "rank": 6, "gate": 60, "twin": 1, "bend": 0.2},
}
## Held sounds: one file, looped, driven with set_loop.
const LOOPS := {
	&"charge_loop": {"takes": 1},
	&"pen_loop": {"takes": 1},
}
## Feedback for every minigame without a sound set of its own.
const GAMES := {
	&"game_touch": {"takes": 3, "rank": 2, "gate": 40, "twin": 2, "bend": 0.5},
	&"game_score": {"takes": 3, "rank": 4, "gate": 40, "twin": 3, "bend": 0.0},
	&"small_win": {"takes": 1, "rank": 5, "gate": 120, "twin": 1, "bend": 0.0},
	&"game_miss": {"takes": 2, "rank": 4, "gate": 60, "twin": 1, "bend": 0.3},
}
## The sticker machine at work.
const STICKERS := {
	&"sticker_stamp": {"takes": 4, "rank": 4, "gate": 40, "twin": 3, "bend": 0.4},
	&"sticker_print": {"takes": 2, "rank": 5, "gate": 200, "twin": 1, "bend": 0.1},
	&"sticker_drop": {"takes": 2, "rank": 5, "gate": 200, "twin": 1, "bend": 0.3},
}
## A name of the shift register goes dark. Held down they come close together, and stay small.
const STORY := {
	&"record_out": {"takes": 4, "rank": 1, "gate": 24, "twin": 4, "bend": 0.35},
}
## The hero's boots: one id per ground, always the first to give up a voice.
const STEPS := {
	&"step_stone": {"takes": 4, "rank": 0, "gate": 90, "twin": 2, "bend": 0.8},
	&"step_dirt": {"takes": 4, "rank": 0, "gate": 90, "twin": 2, "bend": 0.8},
	&"step_sand": {"takes": 4, "rank": 0, "gate": 90, "twin": 2, "bend": 0.8},
	&"step_metal": {"takes": 4, "rank": 0, "gate": 90, "twin": 2, "bend": 0.6},
	&"step_wood": {"takes": 4, "rank": 0, "gate": 90, "twin": 2, "bend": 0.8},
	&"step_wet": {"takes": 4, "rank": 0, "gate": 90, "twin": 2, "bend": 0.8},
}
## Terminal sounds use their own two voices and keep working while the game is paused.
const TERMINAL := {
	&"ui_move": {"takes": 4, "rank": 1, "gate": 45, "twin": 1, "bend": 0.4},
	&"ui_confirm": {"takes": 3, "rank": 3, "gate": 40, "twin": 1, "bend": 0.2},
	&"ui_back": {"takes": 2, "rank": 3, "gate": 60, "twin": 1, "bend": 0.2},
	&"ui_deny": {"takes": 2, "rank": 4, "gate": 90, "twin": 1, "bend": 0.0},
	&"ui_open": {"takes": 2, "rank": 4, "gate": 90, "twin": 1, "bend": 0.0},
	&"ui_unlock": {"takes": 1, "rank": 6, "gate": 200, "twin": 1, "bend": 0.0},
	&"module_equip": {"takes": 2, "rank": 6, "gate": 120, "twin": 1, "bend": 0.0},
}


static func rule(id: StringName) -> Dictionary:
	if COMBAT.has(id): return COMBAT[id]
	if GAMES.has(id): return GAMES[id]
	if STICKERS.has(id): return STICKERS[id]
	if STORY.has(id): return STORY[id]
	if STEPS.has(id): return STEPS[id]
	if TERMINAL.has(id): return TERMINAL[id]
	return LOOPS.get(id, {})


static func path(id: StringName, take: int) -> String:
	return "%s%s_%d.wav" % [ROOT, id, take + 1]


static func paths(ids: Array) -> PackedStringArray:
	var found := PackedStringArray()
	for id: StringName in ids:
		for take in int(rule(id).get("takes", 0)):
			found.append(path(id, take))
	return found
